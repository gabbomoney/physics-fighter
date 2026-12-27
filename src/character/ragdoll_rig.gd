class_name RagdollRig
extends Node3D
## Builds and owns the physical body: rigid bodies, joints, collision filtering
## and a per-tick cache of the simulated state. Contains no behaviour.

const Seg := BodyProfile.Seg
const SOLE_HALF := Vector2(0.115, 0.042)  ## Usable half extents of the sole (forward, side).

var profile: BodyProfile
var bodies: Array[RigidBody3D] = []
var joints: Array[RID] = []
var hand_drives: Array[RID] = []        ## Linear drives: chest to fists, pelvis to feet [l, r, l, r].
var _drive_sent: Array[Vector3] = [Vector3(-1, -1, -1), Vector3(-1, -1, -1), Vector3(-1, -1, -1), Vector3(-1, -1, -1)]
var _arms_solid := true
var _foe_arms := 0
var _foe_body := 0
var segments: Array[BodyProfile.SegmentDef] = []
var joint_defs: Array[BodyProfile.JointDef] = []

# --- State cache, refreshed by sense() -----------------------------------------
var pos: PackedVector3Array = []
var rot: Array[Basis] = []
var vel: PackedVector3Array = []
var ang: PackedVector3Array = []
var prev_vel: PackedVector3Array = []   ## Velocities one tick earlier (pre-impact).
var prev_ang: PackedVector3Array = []
var com := Vector3.ZERO
var com_vel := Vector3.ZERO
var foot_contact: Array[bool] = [false, false]
var total_mass := 0.0
var masses: PackedFloat32Array = []
var _spin: PackedFloat32Array = []       ## Mean moment of inertia per segment.
var _wrench_force := Vector3.ZERO
var _wrench_torque := Vector3.ZERO

const CORE: Array[int] = [Seg.PELVIS, Seg.ABDOMEN, Seg.CHEST, Seg.NECK, Seg.HEAD]


func build(p_profile: BodyProfile, team: int) -> void:
	profile = p_profile
	segments = profile.build_segments()
	joint_defs = profile.build_joints()
	pos.resize(Seg.COUNT)
	vel.resize(Seg.COUNT)
	ang.resize(Seg.COUNT)
	prev_vel.resize(Seg.COUNT)
	prev_ang.resize(Seg.COUNT)
	rot.resize(Seg.COUNT)
	var own_body := 1 << (1 + team * 2)
	var own_arms := 1 << (2 + team * 2)
	var foe_body := 1 << (3 - team * 2)
	_foe_arms = 1 << (4 - team * 2)
	_foe_body = foe_body
	var skin := PhysicsMaterial.new()
	skin.friction = 0.35
	skin.bounce = 0.0
	var sole := PhysicsMaterial.new()
	sole.friction = 1.0
	for i in Seg.COUNT:
		var body := RigidBody3D.new()
		body.name = Seg.keys()[i].to_pascal_case()
		body.mass = segments[i].mass
		body.inertia = segments[i].inertia
		body.can_sleep = false
		body.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
		body.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
		body.linear_damp = 0.0
		body.angular_damp = 0.4
		body.physics_material_override = sole if is_foot(i) else skin
		# Forearms and hands collide with their own torso. Masks MUST be symmetric:
		# with a one-sided mask the engine gives the other body infinite mass, which
		# silently creates momentum (this once made the fighter drift sideways).
		var striker := is_striker(i)
		var arm := i >= Seg.UPPER_ARM_L and i <= Seg.HAND_R
		body.collision_layer = own_arms if arm else own_body
		body.collision_mask = 1 | foe_body | _foe_arms | (own_body if arm else own_arms)
		var shape := CollisionShape3D.new()
		shape.shape = segments[i].shape
		body.add_child(shape)
		if i == Seg.ABDOMEN and profile.fat > Flesh.LEAST:
			# Fists stop where the belly begins, not at the spine. The weight stays where it was.
			var belly := CollisionShape3D.new()
			belly.shape = Flesh.shape(profile.fat, profile.scale, segments[i].center)
			body.add_child(belly)
			body.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
			body.center_of_mass = Vector3.ZERO
		if striker or is_foot(i) or i == Seg.SHIN_L or i == Seg.SHIN_R:
			body.contact_monitor = true
			body.max_contacts_reported = 6
		if striker or is_foot(i):   # Fast fists, and feet pressed hard into the floor.
			body.continuous_cd = true
		body.set_meta(&"segment", i)
		body.position = segments[i].center
		add_child(body)
		bodies.append(body)
	for side in 2:
		var a := Seg.UPPER_ARM_L + side * 3
		bodies[a].add_collision_exception_with(bodies[a + 1])
		bodies[a].add_collision_exception_with(bodies[a + 2])
		# Upper arms never collide with the own torso and legs.
		for part: int in Seg.COUNT:
			if part < Seg.UPPER_ARM_L or part > Seg.HAND_R:
				bodies[a].add_collision_exception_with(bodies[part])
				bodies[part].add_collision_exception_with(bodies[a])
	_build_joints()
	_build_hand_drives()
	refresh_mass()


## How far the shoulders may go, 0 = anywhere a guided fist asks, 1 = only where a loose
## arm really hangs: no turning around itself, no folding behind the back.
var _shoulder_grip := 0.0

func hold_shoulders(amount: float) -> void:
	if is_equal_approx(amount, _shoulder_grip):
		return
	_shoulder_grip = amount
	for side in 2:
		var i := Seg.UPPER_ARM_L + side * 3
		var d := joint_defs[i]
		for axis in 3:
			var most: float = lerpf(d.upper[axis], [0.85, 1.25, 1.45][axis], amount)
			PhysicsServer3D.generic_6dof_joint_set_param(joints[i], axis, PhysicsServer3D.G6DOF_JOINT_ANGULAR_LOWER_LIMIT, -most)
			PhysicsServer3D.generic_6dof_joint_set_param(joints[i], axis, PhysicsServer3D.G6DOF_JOINT_ANGULAR_UPPER_LIMIT, most)


var _self_collision := true


## Whether forearms and hands collide with the own torso, head and thighs.
func set_arm_self_collision(on: bool) -> void:
	if on == _self_collision:
		return
	_self_collision = on
	for arm: int in [Seg.FOREARM_L, Seg.HAND_L, Seg.FOREARM_R, Seg.HAND_R]:
		for part: int in [Seg.PELVIS, Seg.ABDOMEN, Seg.CHEST, Seg.NECK, Seg.HEAD, Seg.THIGH_L, Seg.THIGH_R]:
			if on:
				bodies[arm].remove_collision_exception_with(bodies[part])
				bodies[part].remove_collision_exception_with(bodies[arm])
			else:
				bodies[arm].add_collision_exception_with(bodies[part])
				bodies[part].add_collision_exception_with(bodies[arm])


func _build_joints() -> void:
	joints.resize(Seg.COUNT)
	for i in Seg.COUNT:
		if joint_defs[i]:
			_build_joint(i)


func _build_joint(i: int) -> void:
		var d := joint_defs[i]
		var j := PhysicsServer3D.joint_create()
		PhysicsServer3D.joint_make_generic_6dof(j,
			bodies[d.parent].get_rid(), Transform3D(d.frame_a, d.anchor - segments[d.parent].center),
			bodies[i].get_rid(), Transform3D(d.frame_b, d.anchor - segments[i].center))
		PhysicsServer3D.joint_disable_collisions_between_bodies(j, true)
		for axis in 3:
			PhysicsServer3D.generic_6dof_joint_set_flag(j, axis, PhysicsServer3D.G6DOF_JOINT_FLAG_ENABLE_LINEAR_LIMIT, true)
			PhysicsServer3D.generic_6dof_joint_set_flag(j, axis, PhysicsServer3D.G6DOF_JOINT_FLAG_ENABLE_ANGULAR_LIMIT, true)
			# Godot's 6DOF limits use the opposite rotation sign (verified on 4.8 + Jolt).
			PhysicsServer3D.generic_6dof_joint_set_param(j, axis, PhysicsServer3D.G6DOF_JOINT_ANGULAR_LOWER_LIMIT, -d.upper[axis])
			PhysicsServer3D.generic_6dof_joint_set_param(j, axis, PhysicsServer3D.G6DOF_JOINT_ANGULAR_UPPER_LIMIT, -d.lower[axis])
			PhysicsServer3D.generic_6dof_joint_set_flag(j, axis, PhysicsServer3D.G6DOF_JOINT_FLAG_ENABLE_ANGULAR_SPRING, true)
		joints[i] = j


## Arms cut off at the elbow, [left, right].
var severed: Array[bool] = [false, false]
var _layers := {}                      ## Collision of a lost limb before it was lost.


## A weapon needs a grip.
func stiffen_wrists(by: float) -> void:
	for hand: int in [Seg.HAND_L, Seg.HAND_R]:
		joint_defs[hand].stiffness *= by
		joint_defs[hand].damping *= by
		joint_defs[hand].max_torque *= by


## Something heavy in the hand. inertia in kg m2, the same around every axis.
func load_hand(side: int, mass: float, inertia: float) -> void:
	segments[Seg.HAND_L + side * 3].mass += mass
	segments[Seg.HAND_L + side * 3].inertia += Vector3.ONE * inertia
	refresh_mass()


## The forearm and what it holds become a thing among things.
func sever_arm(side: int) -> void:
	if severed[side]:
		return
	var fore := Seg.FOREARM_L + side * 3
	_drive(side, Seg.CHEST, pos[fore + 1], 0.0, 0.0, 0.0)
	set_ghost(false)
	severed[side] = true
	PhysicsServer3D.free_rid(joints[fore])
	joints[fore] = RID()
	for seg: int in [fore, fore + 1]:
		_layers[seg] = [bodies[seg].collision_layer, bodies[seg].collision_mask]
		bodies[seg].collision_layer = 0
		bodies[seg].collision_mask = 1
	refresh_mass()


func mend() -> void:
	for side in 2:
		if severed[side]:
			severed[side] = false
			_build_joint(Seg.FOREARM_L + side * 3)
			for seg: int in [Seg.FOREARM_L + side * 3, Seg.HAND_L + side * 3]:
				bodies[seg].collision_layer = _layers[seg][0]
				bodies[seg].collision_mask = _layers[seg][1]
	refresh_mass()


## True for a segment that no longer belongs to the body.
func is_lost(seg: int) -> bool:
	return severed[0] and (seg == Seg.FOREARM_L or seg == Seg.HAND_L) or severed[1] and (seg == Seg.FOREARM_R or seg == Seg.HAND_R)


## Linear drive between chest and fist. Unlike angular springs it has no awkward poses.
func _build_hand_drives() -> void:
	var server := PhysicsServer3D
	for pair: Array in [[Seg.CHEST, Seg.HAND_L], [Seg.CHEST, Seg.HAND_R], [Seg.PELVIS, Seg.FOOT_L], [Seg.PELVIS, Seg.FOOT_R]]:
		var j := server.joint_create()
		server.joint_make_generic_6dof(j, bodies[pair[0]].get_rid(), Transform3D.IDENTITY,
			bodies[pair[1]].get_rid(), Transform3D.IDENTITY)
		server.joint_disable_collisions_between_bodies(j, false)
		for axis in 3:
			server.generic_6dof_joint_set_flag(j, axis, server.G6DOF_JOINT_FLAG_ENABLE_LINEAR_LIMIT, false)
			server.generic_6dof_joint_set_flag(j, axis, server.G6DOF_JOINT_FLAG_ENABLE_ANGULAR_LIMIT, false)
			server.generic_6dof_joint_set_flag(j, axis, server.G6DOF_JOINT_FLAG_ENABLE_LINEAR_SPRING, true)
			server.generic_6dof_joint_set_param(j, axis, server.G6DOF_JOINT_LINEAR_DRIVE_FORCE_LIMIT, 0.0)
		hand_drives.append(j)


## Pulls a fist toward a world point with limited force; the chest takes the reaction.
func pull_hand(side: int, point: Vector3, stiffness: float, damping: float, force: float) -> void:
	_drive(side, Seg.CHEST, point, stiffness, damping, force)


## The same for a foot; the pelvis takes the reaction. Force 0 lets go.
func pull_foot(side: int, point: Vector3, stiffness: float, damping: float, force: float) -> void:
	_drive(2 + side, Seg.PELVIS, point, stiffness, damping, force)


func _drive(index: int, anchor: int, point: Vector3, stiffness: float, damping: float, force: float) -> void:
	if index < 2 and severed[index]:
		return
	var server := PhysicsServer3D
	var j := hand_drives[index]
	var wanted := Vector3(stiffness, damping, force)
	if not wanted.is_equal_approx(_drive_sent[index]):
		_drive_sent[index] = wanted
		for axis in 3:
			server.generic_6dof_joint_set_param(j, axis, server.G6DOF_JOINT_LINEAR_SPRING_STIFFNESS, stiffness)
			server.generic_6dof_joint_set_param(j, axis, server.G6DOF_JOINT_LINEAR_SPRING_DAMPING, damping)
			server.generic_6dof_joint_set_param(j, axis, server.G6DOF_JOINT_LINEAR_DRIVE_FORCE_LIMIT, force)
	var local := rot[anchor].transposed() * (point - pos[anchor])
	for axis in 3:
		server.generic_6dof_joint_set_param(j, axis, server.G6DOF_JOINT_LINEAR_SPRING_EQUILIBRIUM_POINT, local[axis])


## Arms of the two fighters only get in each other's way while somebody is guarding.
## Otherwise tangled limbs would keep stealing the fist from whoever is steering it.
func set_arms_solid(on: bool) -> void:
	if on == _arms_solid:
		return
	_arms_solid = on
	if _ghost:
		return                       # Put right when the bodies meet again.
	for i in range(Seg.UPPER_ARM_L, Seg.HAND_R + 1):
		if is_lost(i):
			continue
		bodies[i].collision_mask = bodies[i].collision_mask | _foe_arms if on else bodies[i].collision_mask & ~_foe_arms


var _ghost := false

## Two men passing each other: while it lasts their bodies do not touch. Always for both,
## masks must stay symmetric.
func set_ghost(on: bool) -> void:
	if on == _ghost:
		return
	_ghost = on
	for i in Seg.COUNT:
		if is_lost(i):
			continue
		var arm := i >= Seg.UPPER_ARM_L and i <= Seg.HAND_R
		var foes := _foe_body | (_foe_arms if _arms_solid or not arm else 0)
		bodies[i].collision_mask = bodies[i].collision_mask & ~(_foe_body | _foe_arms) if on else bodies[i].collision_mask | foes


var _legs_catch := true

## Lowered arms do not stop a kick; a guard does.
func set_legs_catch(foe: RagdollRig, on: bool) -> void:
	if on == _legs_catch:
		return
	_legs_catch = on
	for leg: int in [Seg.THIGH_L, Seg.SHIN_L, Seg.FOOT_L, Seg.THIGH_R, Seg.SHIN_R, Seg.FOOT_R]:
		for arm in range(Seg.UPPER_ARM_L, Seg.HAND_R + 1):
			if on:
				bodies[leg].remove_collision_exception_with(foe.bodies[arm])
				foe.bodies[arm].remove_collision_exception_with(bodies[leg])
			else:
				bodies[leg].add_collision_exception_with(foe.bodies[arm])
				foe.bodies[arm].add_collision_exception_with(bodies[leg])


func _exit_tree() -> void:
	for j in hand_drives:
		PhysicsServer3D.free_rid(j)
	hand_drives.clear()
	for j in joints:
		if j.is_valid():
			PhysicsServer3D.free_rid(j)
	joints.clear()


static func is_striker(seg: int) -> bool:
	return seg in [Seg.FOREARM_L, Seg.HAND_L, Seg.FOREARM_R, Seg.HAND_R]


## 0 left arm, 1 right arm, 2 left leg, 3 right leg.
static func limb_of(seg: int) -> int:
	if seg >= Seg.THIGH_L:
		return 2 if seg <= Seg.FOOT_L else 3
	return 0 if seg <= Seg.HAND_L else 1


static func is_foot(seg: int) -> bool:
	return seg == Seg.FOOT_L or seg == Seg.FOOT_R


func refresh_mass() -> void:
	total_mass = 0.0
	masses.resize(Seg.COUNT)
	_spin.resize(Seg.COUNT)
	for i in Seg.COUNT:
		bodies[i].mass = segments[i].mass * Tuning.body_mass
		bodies[i].inertia = segments[i].inertia * Tuning.body_mass
		masses[i] = bodies[i].mass
		_spin[i] = (bodies[i].inertia.x + bodies[i].inertia.y + bodies[i].inertia.z) / 3.0
		if not is_lost(i):
			total_mass += masses[i]


## Reads the simulated state once per tick; everything else uses this cache.
func sense() -> void:
	com = Vector3.ZERO
	com_vel = Vector3.ZERO
	for i in Seg.COUNT:
		var b := bodies[i]
		var t := b.global_transform
		prev_vel[i] = vel[i]
		prev_ang[i] = ang[i]
		pos[i] = t.origin
		rot[i] = t.basis
		vel[i] = b.linear_velocity
		ang[i] = b.angular_velocity
		if not is_lost(i):
			com += t.origin * masses[i]
			com_vel += vel[i] * masses[i]
	com /= total_mass
	com_vel /= total_mass
	for side in 2:
		_mend_ankle(Seg.FOOT_L + side * 3)
		if not severed[side]:            # The same for an arm caught under a falling man.
			_mend_ankle(Seg.FOREARM_L + side * 3, 0.065)
			_mend_ankle(Seg.HAND_L + side * 3, 0.065)
		foot_contact[side] = _touches_ground(bodies[Seg.FOOT_L + side * 3])


## A foot squeezed between a violent push and the floor can be torn off for an instant.
## Put it back on the ankle at once, moving with the shin.
func _mend_ankle(foot: int, limit := 0.04) -> void:
	var gap := joint_position_from_parent(foot) - joint_position(foot)
	if gap.length_squared() < limit * limit:
		return
	var body := bodies[foot]
	pos[foot] += gap
	vel[foot] = vel[foot - 1]
	ang[foot] = ang[foot - 1]
	PhysicsServer3D.body_set_state(body.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(rot[foot], pos[foot]))
	body.linear_velocity = vel[foot]
	body.angular_velocity = ang[foot]


func _touches_ground(foot: RigidBody3D) -> bool:
	var state := PhysicsServer3D.body_get_direct_state(foot.get_rid())
	for c in state.get_contact_count():
		if state.get_contact_local_normal(c).y > 0.5 and state.get_contact_collider_object(c) is StaticBody3D:
			return true
	return false


## World position of the pivot between a segment and its parent.
func joint_position(seg: int) -> Vector3:
	return pos[seg] + rot[seg] * (joint_defs[seg].anchor - segments[seg].center)


## Same pivot computed from the parent side (difference = joint separation error).
func joint_position_from_parent(seg: int) -> Vector3:
	var parent := joint_defs[seg].parent
	return pos[parent] + rot[parent] * (joint_defs[seg].anchor - segments[parent].center)


func sole_position(side: int) -> Vector3:
	var f := Seg.FOOT_L + side * 3
	return pos[f] - rot[f].y * 0.04 * profile.scale


func velocity_at(seg: int, point: Vector3, previous := false) -> Vector3:
	if previous:
		return prev_vel[seg] + prev_ang[seg].cross(point - pos[seg])
	return vel[seg] + ang[seg].cross(point - pos[seg])


## Queues a force/torque for the torso. Everything queued during a tick is applied
## once by flush_core_wrench(), which is much cheaper than distributing each call.
func apply_core_wrench(force: Vector3, torque: Vector3, about: Vector3) -> void:
	_wrench_force += force
	_wrench_torque += torque + (about - com).cross(force)


## Distributes the queued wrench over the torso as if its muscles held it rigid. The
## sum of the applied forces/torques is exactly the queued one.
func flush_core_wrench() -> void:
	var force := _wrench_force
	var torque := _wrench_torque
	_wrench_force = Vector3.ZERO
	_wrench_torque = Vector3.ZERO
	if force == Vector3.ZERO and torque == Vector3.ZERO:
		return
	var mass := 0.0
	var center := Vector3.ZERO
	for i in CORE:
		mass += masses[i]
		center += pos[i] * masses[i]
	center /= mass
	var xx := 0.0
	var yy := 0.0
	var zz := 0.0
	var xy := 0.0
	var xz := 0.0
	var yz := 0.0
	for i in CORE:
		var m := masses[i]
		var r := pos[i] - center
		var spin := _spin[i]
		xx += m * (r.y * r.y + r.z * r.z) + spin
		yy += m * (r.x * r.x + r.z * r.z) + spin
		zz += m * (r.x * r.x + r.y * r.y) + spin
		xy -= m * r.x * r.y
		xz -= m * r.x * r.z
		yz -= m * r.y * r.z
	var tensor := Basis(Vector3(xx, xy, xz), Vector3(xy, yy, yz), Vector3(xz, yz, zz))
	var alpha := tensor.inverse() * (torque + (com - center).cross(force))
	var acc := force / mass
	for i in CORE:
		bodies[i].apply_central_force((acc + alpha.cross(pos[i] - center)) * masses[i])
		bodies[i].apply_torque(alpha * _spin[i])


## Places every segment from a pelvis position and world orientations, at rest.
func teleport(pelvis_position: Vector3, orientations: Array[Basis]) -> void:
	_wrench_force = Vector3.ZERO
	_wrench_torque = Vector3.ZERO
	for i in Seg.COUNT:
		var p := pelvis_position
		if i != Seg.PELVIS:
			var d := joint_defs[i]
			var pivot := pos[d.parent] + rot[d.parent] * (d.anchor - segments[d.parent].center)
			p = pivot - orientations[i] * (d.anchor - segments[i].center)
		pos[i] = p
		rot[i] = orientations[i]
		vel[i] = Vector3.ZERO
		ang[i] = Vector3.ZERO
		prev_vel[i] = Vector3.ZERO
		prev_ang[i] = Vector3.ZERO
		var b := bodies[i]
		var t := Transform3D(orientations[i], p)
		b.global_transform = t
		PhysicsServer3D.body_set_state(b.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, t)
		b.linear_velocity = Vector3.ZERO
		b.angular_velocity = Vector3.ZERO
		PhysicsServer3D.body_set_state(b.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
		PhysicsServer3D.body_set_state(b.get_rid(), PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, Vector3.ZERO)
		b.reset_physics_interpolation()


func is_finite_state() -> bool:
	for i in Seg.COUNT:
		if not pos[i].is_finite() or not vel[i].is_finite():
			return false
	return true
