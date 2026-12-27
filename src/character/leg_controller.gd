class_name LegController
extends RefCounted
## Kicks, by the same rule as punches: the foot goes where the finger goes.
##
## Pressing lifts the knee (the chamber every kick starts from); the drag then carries the
## foot from there, pulled by a limited force between it and the pelvis. The other leg
## really holds the weight meanwhile, so a kick caught at the wrong moment costs balance.

const Seg := BodyProfile.Seg
## Lifted foot from the pelvis: forward, up, right. [left, right]
const CHAMBER: Array[Vector3] = [Vector3(0.22, -0.30, -0.08), Vector3(0.15, -0.31, 0.11)]
const REACH := Vector2(1.45, 1.70)    ## Foot metres per metre of drag: legs are longer than arms.
const BESIDE := 0.24
const TOP_SPEED := 12.5
const STIFF := 9000.0
const DAMP := 330.0
const FORCE := 1500.0

var rig: RagdollRig
var side := -1                        ## Leg in the air, or -1.
var effort: Array[float] = [0.0, 0.0]
var offset: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var thrust: Array[float] = [0.0, 0.0]
var extension: Array[float] = [0.0, 0.0]
var load: Array[float] = [0.0, 0.0]   ## 0..1 wind-up behind the current kick.
var height := 0.0                     ## 0 low .. 1 head height.
var step_in := 0.0                    ## Ground (m) the hips give to a long or loaded kick.
var target := Vector3.ZERO

var _command := Vector3.ZERO
var _velocity := Vector3.ZERO
var _since := 0.0
var _finish := 0.0
var _asked := Vector2.ZERO
var _rising := 0.0                    ## The finger is still going up: wait with the reach.
var _start := Vector3.ZERO
var _spent := 0.0
var _touching := 0.0
var _commit := 0.0
var _line_z := 0.0
var _swing := 0.0                     ## 0..1 turn of a high kick, from the side to the front.
var _muscles: MuscleController


func _init(p_rig: RagdollRig, p_muscles: MuscleController) -> void:
	rig = p_rig
	_muscles = p_muscles


func reset() -> void:
	_put_down()
	for s in 2:
		effort[s] = 0.0
		thrust[s] = 0.0
		load[s] = 0.0
		extension[s] = 0.0
		offset[s] = Vector2.ZERO
	step_in = 0.0
	height = 0.0


func _put_down() -> void:
	if side >= 0:
		rig.pull_foot(side, rig.pos[Seg.FOOT_L + side * 3], 0.0, 0.0, 0.0)
		_muscles.leg_boost[side] = 1.0
	side = -1
	_finish = 0.0
	_commit = 0.0


## Returns the leg in the air after this tick, or -1. allowed: standing and in control.
func update(dt: float, intent: FighterIntent, facing: Basis, foe: RagdollRig, allowed: bool, vigor: float) -> int:
	var to_local := facing.transposed()
	var root := rig.pos[Seg.PELVIS]
	var sign_x := signf(facing.x.x) if absf(facing.x.x) > 0.01 else 1.0
	var size := rig.profile.scale
	for s in 2:
		effort[s] = move_toward(effort[s], 1.0 if s == side else 0.0, dt / (0.05 if s == side else 0.12))
		thrust[s] = maxf(thrust[s] - dt * 9.0, 0.0)
		load[s] = maxf(load[s] - dt * 1.3, 0.0)
		if s != side:
			extension[s] = move_toward(extension[s], 0.0, dt * 5.0)
			offset[s] = Vector2.ZERO
	if not allowed:
		_put_down()
		step_in = 0.0
		return -1
	if foe:
		_line_z = lerpf(_line_z, clampf((to_local * (foe.pos[Seg.CHEST] - root)).z, -0.3, 0.3), 1.0 - exp(-dt / 0.06))
	# One leg at a time: the newest press wins only once the other foot is down.
	if side < 0:
		for s in 2:
			if intent.leg_active[s] and rig.foot_contact[1 - s]:
				side = s
				_since = 0.0
				_start = to_local * (rig.pos[Seg.FOOT_L + s * 3] - root)
				_command = _start
				_velocity = Vector3.ZERO
				_commit = 0.0
				_swing = 0.0
				_rising = 0.0
				_asked = Vector2(intent.leg_offset[s].x * sign_x, intent.leg_offset[s].y)
				load[s] = 0.0
				break
	if side < 0:
		step_in = move_toward(step_in, 0.0, dt * 1.6)
		return -1
	var held := intent.leg_active[side]
	var foot := to_local * (rig.pos[Seg.FOOT_L + side * 3] - root)
	if held:
		var last := _asked
		_asked = Vector2(intent.leg_offset[side].x * sign_x, intent.leg_offset[side].y)
		_finish = 0.24
		var speed := (_asked.y - last.y) / dt if _since > 0.0 else 0.0
		_rising = move_toward(_rising, smoothstep(0.8, 2.2, speed), dt / 0.03)
	else:
		# The thumb flicks and lifts: the foot still gets where it was sent.
		_finish -= dt
		if _finish <= 0.0 or _touching > 0.0 or _asked.x < 0.10 or foot.x > _goal(size).x - 0.08:
			_put_down()
			return -1
	_since += dt
	offset[side] = _asked
	# The turn starts when the foot is nearly at height and the finger wants it forward.
	var up := clampf(CHAMBER[side].y + _asked.y * REACH.y, -0.8, 0.80)
	if _asked.x > 0.12 and up > 0.10:
		if _command.y / size > up - 0.34:
			_swing = minf(_swing + dt / 0.125 * rig.profile.quickness, 1.0)
		_commit = maxf(_commit, maxf(load[side], 0.45))
	else:
		_swing = maxf(_swing - dt / 0.10, 0.0)
	var goal := _goal(size)
	goal = _start.lerp(goal, smoothstep(0.0, 0.13, _since))
	var hip := to_local * (rig.joint_position(Seg.THIGH_L + side * 3) - root)
	goal = hip + _within(goal - hip, rig.profile.leg_length() * 0.985)
	goal.y = maxf(goal.y, 0.10 - root.y)          # Never through the floor.
	var before := _command
	_command = before.move_toward(before.lerp(goal, 1.0 - exp(-dt / 0.012)), TOP_SPEED * rig.profile.quickness * lerpf(0.80, 1.0, vigor) * dt)
	_velocity = _velocity.lerp((_command - before) / dt, 0.5)
	target = root + facing * _command
	_describe(dt, to_local, size)
	_pull(dt, facing, root)
	_shape(facing)
	return side


func _goal(size: float) -> Vector3:
	var p := CHAMBER[side] + Vector3(_asked.x * REACH.x, _asked.y * REACH.y, 0.0)
	# A push drawn straight forward climbs to the belly as the knee opens.
	p.y += 0.32 * smoothstep(-0.10, 0.10, _asked.x) * smoothstep(-0.07, -0.01, _asked.y) * smoothstep(0.22, 0.04, _asked.y)
	# Low kicks aim for the thigh: two pairs of shins pass through each other.
	p.y = clampf(p.y, lerpf(-0.80, -0.47, smoothstep(0.22, 0.50, p.x)), 0.80)
	var outward := -1.0 if side == 0 else 1.0
	# Up to the belt the foot rises first and then goes in.
	var high := smoothstep(0.10, 0.34, p.y) * smoothstep(0.10, 0.24, _asked.x)
	var climb := clampf((p.y - _command.y / size - 0.10) / 0.42, 0.0, 1.0)
	var straight := p
	straight.x = lerpf(p.x, minf(p.x, 0.32), maxf(climb, _rising))
	var around := smoothstep(-0.24, 0.12, p.y)
	var near := lerpf(CHAMBER[side].z, outward * 0.30, around)
	straight.z = lerpf(outward * BESIDE, lerpf(near, _line_z, smoothstep(0.34, 0.66, straight.x)), smoothstep(0.02, 0.34, straight.x))
	if high <= 0.0:
		return straight * size
	# Above it the whole leg turns about the hip like a door, from the side to the front.
	var flat := sqrt(maxf(0.84 - p.y * p.y, 0.04))
	var angle := lerpf(1.45, 0.0, smoothstep(0.0, 1.0, _swing))
	var far := lerpf(0.42, 1.0, clampf(1.0 - climb, 0.0, 1.0)) * minf(flat, maxf(p.x, 0.35) + 0.1)
	var turning := Vector3(cos(angle) * far, p.y, lerpf(outward * 0.10, _line_z, _swing) + outward * sin(angle) * far)
	return straight.lerp(turning, high) * size


## Height is kept as asked; distance gives way when the leg is fully stretched.
func _within(p: Vector3, reach: float) -> Vector3:
	p.y = clampf(p.y, -reach, reach * 0.93)
	var flat := sqrt(maxf(reach * reach - p.y * p.y, 0.0))
	var room := sqrt(maxf(flat * flat - p.z * p.z, 0.01))
	p.x = clampf(p.x, -room, room)
	return p


func _describe(dt: float, to_local: Basis, size: float) -> void:
	var moved := _command / size - CHAMBER[side]
	extension[side] = clampf(maxf(moved.x, _asked.x * REACH.x) / 0.60, 0.0, 1.0)
	height = lerpf(height, clampf((_command.y / size + 0.30) / 0.92, 0.0, 1.0), 1.0 - exp(-dt / 0.05))
	var v := to_local * (rig.vel[Seg.FOOT_L + side * 3] - rig.vel[Seg.PELVIS])
	if _command.x > 0.15 * size:
		thrust[side] = maxf(thrust[side], effort[side] * smoothstep(2.6, 4.6, maxf(maxf(v.x, v.y * 0.9), absf(v.z) * float(_swing > 0.15))))
	load[side] = maxf(load[side], clampf(-moved.x / 0.42, 0.0, 1.0))
	if _velocity.x > 2.5:
		_commit = maxf(_commit, maxf(load[side], 0.35))
	var over := clampf((CHAMBER[side].x + _asked.x * REACH.x) - 0.78, 0.0, 0.25)
	step_in = move_toward(step_in, (over + (0.20 + 0.24 * height) * _commit) * size, dt * 2.6)


func _pull(dt: float, facing: Basis, root: Vector3) -> void:
	_spent = maxf(_spent - dt, 0.0)
	_touching = maxf(_touching - dt, 0.0)
	var heft := rig.profile.heft()
	var force := FORCE * heft * rig.profile.strength * _muscles.tone[MuscleController.Group.LEG_L + side] * effort[side]
	if _touching > 0.0:
		force = minf(force, 420.0)
	if _spent > 0.0:
		force = minf(force, 160.0)
	var strain := 0.0
	for seg: int in [Seg.THIGH_L + side * 3, Seg.SHIN_L + side * 3, Seg.FOOT_L + side * 3]:
		strain = maxf(strain, rig.joint_position(seg).distance_to(rig.joint_position_from_parent(seg)))
	force *= 1.0 - 0.95 * smoothstep(0.012, 0.040, strain)
	var point := root + facing * _command
	var wanted := facing * _velocity + rig.vel[Seg.PELVIS]
	var hips := rig.vel[Seg.PELVIS] + rig.ang[Seg.PELVIS].cross(point - root)
	rig.pull_foot(side, point + wanted * dt + (wanted - hips).limit_length(16.0) * (DAMP / STIFF), STIFF * heft, DAMP * heft, force)


## The springs of hip and knee only keep the knee where a kicker's knee would be.
func _shape(facing: Basis) -> void:
	var p := rig.profile
	var l := Seg.THIGH_L + side * 3
	var outward := -1.0 if side == 0 else 1.0
	var hip := rig.joint_position(l)
	var ankle := rig.pos[l + 2]
	var pole := (facing * Vector3(0.75, 0.75, outward * lerpf(0.15, 0.55, height))).normalized()
	var bones := LimbIK.solve(hip, ankle, p.thigh * p.scale, p.shin * p.scale, pole, -1.0)
	_muscles.aim_world(l, bones[0])
	_muscles.aim_relative(l + 1, bones[0], bones[1])
	# Toes back for a push, stretched for a kick that comes around.
	_muscles.target[l + 2] = Quaternion(Vector3.BACK, lerpf(0.10, -0.55, smoothstep(0.25, 0.65, height)))
	_muscles.leg_boost[side] = lerpf(1.0, 0.40, effort[side])


func on_contact(which: int, blocked: bool) -> void:
	if which != side:
		return
	if _touching <= 0.0:
		_spent = 0.18 if blocked else 0.10
	_touching = 0.12
