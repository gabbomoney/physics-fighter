class_name StepController
extends RefCounted
## Decides when and where feet move. Feet are never slid or teleported: a swing
## foot is pulled along its path by a force whose reaction goes into the torso.

const Seg := BodyProfile.Seg
const SWING_TIME := 0.20
const LIFT := 0.07
const MAX_STRIDE := 0.52
const WALK_SHORTEN := 0.23            ## Seconds of travel left uncaptured while walking.

var rig: RagdollRig
var balance: BalanceController
var swinging := -1                    ## Side currently in the air, or -1.
var lifted := -1                      ## Leg held in the air by a kick, or -1.
var swing_t := 0.0                    ## 0..1 progress of the swing.
## Foot about to be lifted calmly while the weight moves onto the other one, or -1.
var preparing := -1
var calm := false                     ## The current swing started from a weight shift.
var _prepare_time := 0.0
var foot_ref: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]  ## Sole reference points.
var ideal: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var steps_taken := 0
var _planted_mode := false            ## The footing controller carries the balance: just walk.
var _last := -1                      ## Foot that moved most recently.
var _start := Vector3.ZERO
var _cooldown := 0.0
var _prev_ref := Vector3.ZERO


func _init(p_rig: RagdollRig, p_balance: BalanceController) -> void:
	rig = p_rig
	balance = p_balance


func reset() -> void:
	swinging = -1
	lifted = -1
	preparing = -1
	calm = false
	swing_t = 0.0
	_cooldown = 0.2
	for side in 2:
		foot_ref[side] = rig.sole_position(side)


func is_planted(side: int) -> bool:
	return swinging != side and lifted != side


## Side that must carry the whole weight for a calm step, or -1.
func weight_on() -> int:
	if lifted >= 0:
		return 1 - lifted
	if preparing >= 0:
		return 1 - preparing
	return 1 - swinging if swinging >= 0 and calm else -1


## A kick takes one leg away; putting it down is an ordinary step.
func lift(side: int) -> void:
	if side == lifted:
		return
	var before := lifted
	lifted = side
	if side >= 0:
		swinging = -1
		preparing = -1
		calm = false
	elif before >= 0:
		_begin_swing(before)


## facing: yaw basis. drift: extra centre-of-mass travel expected (walk intention).
func update(dt: float, facing: Basis, desired_vel: Vector3, enabled: bool, footing := 0.0) -> void:
	_planted_mode = footing > 0.5
	_cooldown = maxf(_cooldown - dt, 0.0)
	_prepare_time += dt
	if absf(desired_vel.x) > 0.1 or balance.capture_offset > 0.05 and swinging < 0 or not enabled:
		preparing = -1
		calm = false
	# While the feet already contain the motion there is no reason to chase it.
	var contained := swinging < 0 and balance.capture_offset < 0.005 and absf(desired_vel.x) < 0.1
	_compute_ideals(facing, desired_vel, contained)
	if lifted >= 0:
		for side in 2:
			foot_ref[side] = rig.sole_position(side)
		return
	if _planted_mode and enabled:
		_release_stretched_feet()
	if swinging >= 0:
		if enabled:
			_advance_swing(dt)
		else:
			swinging = -1
	elif preparing >= 0:
		_shift_weight()
	elif enabled:
		_maybe_start(facing, desired_vel, balance.capture_offset)
	for side in 2:
		if swinging != side:
			foot_ref[side] = rig.sole_position(side)


func _compute_ideals(facing: Basis, desired_vel: Vector3, contained: bool) -> void:
	var center := Vector3(rig.com.x, 0, rig.com.z)
	if _planted_mode:
		center += Vector3(desired_vel.x, 0, desired_vel.z) * 0.13 \
			+ Vector3(rig.com_vel.x - desired_vel.x, 0, rig.com_vel.z) * 0.06
	elif not contained:
		# Inverted pendulum: while standing on one foot the capture point runs away
		# from the pivot exponentially. Aim where it will be at touchdown; landing
		# there stops the body, landing short of it keeps the wanted walking speed.
		var omega := sqrt(maxf(Tuning.gravity, 1.0) / maxf(rig.com.y, 0.4))
		var remaining := maxf(0.85 - swing_t, 0.0) * SWING_TIME if swinging >= 0 else 0.0
		var pivot := Vector3(balance.cop.x, 0, balance.cop.z)
		var escape := (balance.capture_point - pivot).limit_length(0.7) * exp(omega * remaining)
		center = (pivot + escape if remaining > 0.0 else balance.capture_point) \
			- Vector3(desired_vel.x, 0, desired_vel.z) * WALK_SHORTEN
		# Landing slightly further out tips the body back toward the fighting plane.
		if absf(desired_vel.x) > 0.1:
			center.z += clampf(rig.com.z * 0.15, -0.05, 0.05)
	var offsets := [rig.profile.lead_foot_offset, rig.profile.rear_foot_offset]
	for side in 2:
		var o: Vector2 = offsets[side]
		var p := center + facing * Vector3(o.x, 0, o.y) * rig.profile.scale
		p.y = 0.0
		var hip := rig.joint_position(Seg.THIGH_L + side * 3)
		var from_hip := Vector3(p.x - hip.x, 0, p.z - hip.z).limit_length(MAX_STRIDE * rig.profile.scale)
		ideal[side] = Vector3(hip.x + from_hip.x, 0, hip.z + from_hip.z)
	if calm and swinging >= 0:
		ideal[swinging] = _beside_other_foot(swinging, facing)
	for side in 2:                      # Nobody can put a foot inside a wall.
		ideal[side].x = clampf(ideal[side].x, -Arena.limit + 0.13, Arena.limit - 0.13)


## Correct stance position of a foot measured from where the other one stands.
func _beside_other_foot(side: int, facing: Basis) -> Vector3:
	var lead := rig.profile.lead_foot_offset
	var rear := rig.profile.rear_foot_offset
	var o := (lead - rear) if side == 0 else (rear - lead)
	var p := rig.sole_position(1 - side) + facing * Vector3(o.x, 0, o.y) * rig.profile.scale
	return Vector3(p.x, 0, p.z)


## Standing still with an untidy stance: move the weight first, then the foot.
func _tidy_stance(facing: Basis, still: bool) -> void:
	if not (rig.foot_contact[0] and rig.foot_contact[1]):
		return
	var error := _beside_other_foot(0, facing) - rig.sole_position(0)
	# After a long recovery stride the trailing foot follows while the body still moves.
	if Vector2(error.x, error.z).length() < (0.14 if still else 0.32):
		return
	var at := balance.capture_point
	var to_left := Vector2(at.x - rig.sole_position(0).x, at.z - rig.sole_position(0).z).length()
	var to_right := Vector2(at.x - rig.sole_position(1).x, at.z - rig.sole_position(1).z).length()
	preparing = 1 if to_left < to_right else 0
	_prepare_time = 0.0


func _shift_weight() -> void:
	var stance := rig.sole_position(1 - preparing)
	var gap := Vector2(balance.capture_point.x - stance.x, balance.capture_point.z - stance.z).length()
	# A stretched trailing leg holds the body back, so wide stances cannot shift fully.
	var width := rig.sole_position(0).distance_to(rig.sole_position(1))
	var reachable := maxf(0.05, (width - 0.58) * 0.8)
	if gap < reachable or _prepare_time > 0.6 and gap < reachable + 0.08:
		_begin_swing(preparing)
		calm = true
		preparing = -1
	elif _prepare_time > 1.2:
		preparing = -1
		_cooldown = 0.5


func _maybe_start(facing: Basis, desired_vel: Vector3, capture_offset: float) -> void:
	var losing_balance := capture_offset > 0.03
	if _cooldown > 0.0 and not losing_balance:
		return
	var moving := absf(desired_vel.x) > 0.1
	if _planted_mode:
		_walk_step(moving)
		return
	# Feet already in the right place to stop: stay planted and brake. Tidy up the
	# stance only once the body is nearly still.
	if not moving and not losing_balance:
		_tidy_stance(facing, Vector2(rig.com_vel.x, rig.com_vel.z).length() < 0.15)
		return
	var threshold := 0.09 if losing_balance else 0.10
	var best := -1
	var best_score := threshold
	for side in 2:
		if not rig.foot_contact[1 - side]:
			continue
		var error := ideal[side] - rig.sole_position(side)
		error.y = 0.0
		var score := error.length()
		# Prefer the foot that is furthest behind the direction of travel.
		if moving:
			score += 0.05 * signf(desired_vel.x) * signf(error.x)
		if side == _last and (moving or losing_balance):
			score -= 0.07
		if score > best_score:
			best_score = score
			best = side
	if best >= 0:
		_begin_swing(best)


## A dash can outrun a planted foot. Once the leg is fully stretched the foot must
## come along, or the solver would pull the ankle apart.
func _release_stretched_feet() -> void:
	var reach := rig.profile.leg_length() * 0.97
	for side in 2:
		var foot := Seg.FOOT_L + side * 3
		var to_hip := rig.joint_position(Seg.THIGH_L + side * 3) - rig.joint_position(foot)
		var excess := to_hip.length() - reach
		if excess <= 0.0:
			continue
		if swinging < 0:
			_begin_swing(side)
		var relative := rig.vel[Seg.PELVIS] - rig.vel[foot]
		var pull := (to_hip.normalized() * excess * 9000.0 + relative * 45.0).limit_length(650.0) * rig.profile.heft()
		rig.bodies[foot].apply_central_force(pull)
		rig.apply_core_wrench(-pull, Vector3.ZERO, rig.pos[foot])


## Plain stepping: whichever foot is furthest from where the stance wants it.
func _walk_step(moving: bool) -> void:
	var best := -1
	var best_score := 0.09 if moving else 0.12
	for side in 2:
		var error := ideal[side] - rig.sole_position(side)
		var score := Vector2(error.x, error.z).length() - (0.05 if side == _last else 0.0)
		if score > best_score:
			best_score = score
			best = side
	if best >= 0:
		_begin_swing(best)


func _begin_swing(side: int) -> void:
	swinging = side
	_last = side
	calm = false
	swing_t = 0.0
	steps_taken += 1
	_start = rig.sole_position(side)
	_prev_ref = _start


func _advance_swing(dt: float) -> void:
	var side := swinging
	swing_t += dt / (0.16 if _planted_mode else SWING_TIME)
	var s := clampf(swing_t, 0.0, 1.0)
	# The foot leaves the floor first, then travels.
	var glide := smoothstep(0.08, 0.88, s)
	var ref := _start.lerp(ideal[side], glide)
	ref.y = lerpf(_start.y, 0.0, s) + LIFT * sin(PI * pow(s, 0.75))
	if swing_t > 1.0:
		ref.y = -(swing_t - 1.0) * 0.15
	var ref_vel := (ref - _prev_ref) / dt
	_prev_ref = ref
	foot_ref[side] = ref
	var miss := Vector2(ideal[side].x - rig.sole_position(side).x, ideal[side].z - rig.sole_position(side).z).length()
	if rig.foot_contact[side] and (swing_t > 1.0 or swing_t > 0.6 and miss < 0.05) or swing_t > 1.8:
		swinging = -1
		_cooldown = 0.03
		return
	var f := Seg.FOOT_L + side * 3
	var sole := rig.sole_position(side)
	# Gains are limited by the timestep so that every quality level stays stable.
	var w := minf(36.0, 0.30 / dt)
	var leg_mass := rig.bodies[f].mass + rig.bodies[f - 1].mass * 0.6
	var force := leg_mass * ((ref - sole) * w * w + (ref_vel - rig.vel[f]) * 2.0 * w * 0.85)
	force.y += leg_mass * Tuning.gravity
	force = force.limit_length(750.0 * rig.profile.heft())
	rig.bodies[f].apply_central_force(force)
	rig.apply_core_wrench(-force, Vector3.ZERO, rig.pos[f])
