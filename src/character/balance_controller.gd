class_name BalanceController
extends RefCounted
## Keeps the body up using only forces the feet can really exchange with the floor.
##
## Every tick it asks for a corrective force (height, centre of mass) and a moment
## (torso attitude), then limits them to what is physically available:
##   * only feet that touch the ground can push;
##   * the centre of pressure must stay inside the soles;
##   * horizontal force is limited by friction.
## The resulting force acts on the torso and its exact opposite on the feet, so no
## momentum is invented. If the centre of mass leaves the support, the available
## force cannot bring it back and the character stumbles or falls by itself.

const Seg := BodyProfile.Seg
const FRICTION := 0.85

var rig: RagdollRig
var activation := 1.0                 ## Leg effort, lowered by shock and when falling.

# --- Outputs for steps, state machine and debug --------------------------------
var supported := false
var cop := Vector3.ZERO               ## Centre of pressure actually used.
var capture_point := Vector3.ZERO     ## Where the body would come to rest.
var capture_offset := 0.0             ## Distance of the capture point from the support.
## How far past the hips the body will travel before it can be stopped, ignoring the
## speed the player asked for. Compared with the longest possible stride.
var runaway := 0.0
var ground_force := Vector3.ZERO
var foot_load: Array[float] = [0.0, 0.0]
var _ramp: Array[float] = [0.0, 0.0]


func _init(p_rig: RagdollRig) -> void:
	rig = p_rig


func reset() -> void:
	_ramp = [1.0, 1.0]
	activation = 1.0


func sense(dt: float, steps: StepController, desired_vel: Vector3) -> void:
	for side in 2:
		var on := steps.is_planted(side) and rig.foot_contact[side]
		_ramp[side] = minf(_ramp[side] + dt / 0.04, 1.0) if on else 0.0
	supported = _ramp[0] > 0.0 or _ramp[1] > 0.0
	var h := maxf(rig.com.y, 0.25)
	capture_point = rig.com + rig.com_vel * sqrt(h / maxf(Tuning.gravity, 1.0))
	capture_point.y = 0.0
	# Speeds between standing still and the requested walk are intentional.
	var vx := rig.com_vel.x
	var excess_x := vx - clampf(vx, minf(0.0, desired_vel.x), maxf(0.0, desired_vel.x))
	runaway = Vector2(excess_x, rig.com_vel.z).length() * sqrt(h / maxf(Tuning.gravity, 1.0))
	capture_offset = capture_point.distance_to(_project(capture_point)) if supported else 1.0


## target: desired torso orientation. pelvis_height: desired pelvis height.
## com_target: desired centre of mass (xz). desired_vel: walking velocity.
func update(dt: float, target: Basis, pelvis_height: float, com_target: Vector3,
		desired_vel: Vector3) -> void:
	ground_force = Vector3.ZERO
	foot_load = [0.0, 0.0]
	if not supported or activation < 0.02:
		return
	var strength := Tuning.balance_strength * rig.profile.strength
	var mass := rig.total_mass - rig.bodies[Seg.FOOT_L].mass - rig.bodies[Seg.FOOT_R].mass
	var weight := mass * Tuning.gravity
	var com := rig.com
	var h := maxf(com.y, 0.25)

	# 1. Vertical: carry the weight, hold the pelvis height.
	var fy := weight + mass * (95.0 * (pelvis_height - rig.pos[Seg.PELVIS].y) - 15.0 * rig.com_vel.y)
	fy = clampf(fy, weight * 0.1, weight * 1.9) * activation
	if fy < 1.0:
		return

	# 2. Horizontal: walk at the desired speed, or hold the centre of mass.
	var walk := clampf(absf(desired_vel.x) / 0.4, 0.0, 1.0)
	var hold := (com_target - com) * 26.0 - rig.com_vel * 8.0
	var follow := Vector3((desired_vel.x - rig.com_vel.x) * 6.5, 0.0, hold.z)
	var acc := hold.lerp(follow, walk)
	acc.y = 0.0
	var push := (acc * mass).limit_length(mass * 5.0 * strength)

	# 3. Moment: keep the torso at the target attitude.
	var torso := rig.rot[Seg.PELVIS].orthonormalized().slerp(rig.rot[Seg.CHEST].orthonormalized(), 0.5)
	var error := (target * torso.transposed()).get_rotation_quaternion()
	if error.w < 0.0:
		error = -error
	var err_vec := error.get_axis() * error.get_angle() if absf(error.w) < 0.99999 else Vector3.ZERO
	var omega := (rig.ang[Seg.PELVIS] + rig.ang[Seg.CHEST]) * 0.5
	var inertia := Vector3(5.0, 1.1, 5.0) * Tuning.body_mass * rig.profile.bulk()
	var moment := inertia * (err_vec * 90.0 - omega * 16.0)
	var yaw := inertia.y * (err_vec.y * 240.0 - omega.y * 26.0)
	moment.y = 0.0
	moment = moment.limit_length(190.0 * strength * rig.profile.bulk()) * activation

	# 4. Centre of pressure that would deliver all of the above, limited to the soles.
	var wanted := Vector3(
		com.x + (moment.z - h * push.x) / fy, 0.0,
		com.z - (moment.x + h * push.z) / fy)
	cop = _project(wanted)
	# 5. Attitude has priority; the horizontal force becomes whatever this centre of
	#    pressure implies (this is what makes the body topple when it is overloaded).
	push.x = (moment.z - (cop.x - com.x) * fy) / h
	push.z = -(moment.x + (cop.z - com.z) * fy) / h
	push = push.limit_length(FRICTION * fy)
	# Turning: with both feet down they push sideways against each other (a couple);
	# on one foot only the twist friction of the sole is left.
	var a := _sole(0)
	var b := _sole(1)
	var both := _ramp[0] > 0.0 and _ramp[1] > 0.0
	var arm := a.distance_to(b) if both else 0.0
	var share := _foot_shares(cop)
	var couple := 0.55 * fy * minf(share[0], share[1]) * arm if both else 0.0
	var twist := 0.06 * fy
	yaw = clampf(yaw, -(couple + twist), couple + twist) * activation
	var by_couple := clampf(yaw, -couple, couple)
	var by_twist := yaw - by_couple
	ground_force = Vector3(push.x, fy, push.z)

	# 6. Exchange it: +force on the torso, -force on the soles.
	for side in 2:
		var part := share[side] * _ramp[side]
		if part <= 0.0:
			continue
		foot_load[side] = part * fy
		var foot := rig.bodies[Seg.FOOT_L + side * 3]
		var point := _clamp_to_sole(side, cop - _ground_line_point(cop) + _sole(side))
		foot.apply_force(-ground_force * part, point - rig.pos[Seg.FOOT_L + side * 3])
		foot.apply_torque(Vector3(0, -by_twist * part, 0))
		rig.apply_core_wrench(ground_force * part, Vector3(0, by_twist * part, 0), point)
	if arm > 0.1 and absf(by_couple) > 0.01:
		var across := Vector3.UP.cross((b - a) / arm) * (by_couple / arm)
		rig.bodies[Seg.FOOT_R].apply_central_force(-across)
		rig.bodies[Seg.FOOT_L].apply_central_force(across)
		rig.apply_core_wrench(Vector3.ZERO, Vector3(0, by_couple, 0), rig.com)


## Fraction of the weight each foot carries for a given centre of pressure.
func _foot_shares(point: Vector3) -> Array[float]:
	var l := _ramp[0] > 0.0
	var r := _ramp[1] > 0.0
	if l and r:
		var a := _sole(0)
		var ab := _sole(1) - a
		var t := clampf((point - a).dot(ab) / maxf(ab.length_squared(), 1e-4), 0.0, 1.0)
		return [1.0 - t, t]
	return [1.0 if l else 0.0, 1.0 if r else 0.0]


func _ground_line_point(point: Vector3) -> Vector3:
	var share := _foot_shares(point)
	return _sole(0) * share[0] + _sole(1) * share[1]


## Closest point of the (slightly shrunk) support area.
func _project(point: Vector3) -> Vector3:
	var share := _foot_shares(point)
	var base := _sole(0) * share[0] + _sole(1) * share[1]
	var residual := point - base
	var out := base
	for side in 2:
		if share[side] > 0.0:
			out += (_clamp_to_sole(side, _sole(side) + residual) - _sole(side)) * share[side]
	return out


func _sole(side: int) -> Vector3:
	var p := rig.sole_position(side)
	return Vector3(p.x, 0.0, p.z)


func _clamp_to_sole(side: int, point: Vector3) -> Vector3:
	var fwd := rig.rot[Seg.FOOT_L + side * 3].x
	fwd = Vector3(fwd.x, 0.0, fwd.z).normalized()
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var center := _sole(side)
	var d := point - center
	var half := RagdollRig.SOLE_HALF * rig.profile.scale
	return center + fwd * clampf(d.dot(fwd), -half.x, half.x) + right * clampf(d.dot(right), -half.y, half.y)


## Corners of the soles in contact, for the debug overlay.
func support_corners() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for side in 2:
		if _ramp[side] <= 0.0:
			continue
		for c: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)]:
			var p := _clamp_to_sole(side, _sole(side) + rig.rot[Seg.FOOT_L + side * 3] * Vector3(c.x, 0, c.y))
			pts.append(Vector2(p.x, p.z))
	return pts
