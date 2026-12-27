class_name ImpactTracker
extends Node
## Reads the contacts the physics solver produced between fighters and turns them
## into HitEvents. It never decides a reaction: bodies are already moving because
## of the solver. Its only effects are the optional impact multiplier (equal and
## opposite impulse) and telling the defender how hard it was hit (muscle shock).

signal hit_started(hit: HitEvent)
signal hit_finished(hit: HitEvent)

const MIN_SPEED := 0.9         ## Below this closing speed a contact is just a push.
const WINDOW := 0.07           ## Seconds during which one strike accumulates impulse.
const REARM := 0.10            ## Seconds without contact before the same pair can hit again.

var fighters: Array[Fighter] = []
var last_hit: HitEvent
var _active := {}              ## key -> HitEvent (null when it is only a push)
var _last_seen := {}           ## key -> time of last contact
var _time := 0.0


func _ready() -> void:
	process_physics_priority = 10  # After both fighters refreshed their state.


func clear() -> void:
	_active.clear()
	_last_seen.clear()
	last_hit = null


func _physics_process(dt: float) -> void:
	_time += dt
	for f in fighters:
		for first: int in [BodyProfile.Seg.UPPER_ARM_L, BodyProfile.Seg.UPPER_ARM_R]:
			if not f.rig.severed[0 if first == BodyProfile.Seg.UPPER_ARM_L else 1]:
				_scan_arm(f, first, dt)
		if f.gear and f.gear.bladed() and f.gear.seeking() and f.opponent and f.opponent.state < Fighter.State.FALLING and f.state < Fighter.State.FALLING:
			var seg := f.gear.crosses(f.opponent)
			var key := f.team * 4096 + BodyProfile.Seg.HAND_R * 64 + maxi(seg, 0) + 32768
			if seg >= 0:
				if not _last_seen.has(key):
					_active[key] = _open(f, f.opponent, BodyProfile.Seg.HAND_R, seg, f.opponent.rig.pos[seg] - f.gear.blade_axis() * 0.13, f.gear.blade_axis(), 1, 0, true)
				_last_seen[key] = _time
		for side in 2:
			if f.legs.effort[side] > 0.3:
				_scan_arm(f, BodyProfile.Seg.THIGH_L + side * 3, dt)
	for key: int in _last_seen.keys():
		var hit: HitEvent = _active[key]
		if hit and hit.age >= 0.0:
			hit.age += dt
			if hit.age > WINDOW:
				hit.age = -1.0
				hit_finished.emit(hit)
		if _time - _last_seen[key] > REARM:
			_last_seen.erase(key)
			_active.erase(key)


## Collects every contact of one arm (fist and forearm) before using them: a fist
## touching head and neck together delivers its momentum once, shared between both.
func _scan_arm(f: Fighter, first: int, dt: float) -> void:
	var contacts: Array[Dictionary] = []
	var reported_sum := 0.0
	for seg: int in [first + 1, first + 2]:
		var state := PhysicsServer3D.body_get_direct_state(f.rig.bodies[seg].get_rid())
		for c in state.get_contact_count():
			var other := state.get_contact_collider_object(c) as RigidBody3D
			if other == null or not other.has_meta(&"segment"):
				continue
			var foe := other.get_parent().get_parent() as Fighter
			if foe == null or foe == f:
				continue
			var target: int = other.get_meta(&"segment")
			if foe.rig.is_lost(target):
				continue
			# Two arms touching would be reported from both sides: count it once.
			if RagdollRig.is_striker(target) and _speed(f, seg) < _speed(foe, target):
				continue
			var normal := -state.get_contact_local_normal(c)
			var reported := absf(state.get_contact_impulse(c).dot(normal))
			reported_sum += reported
			contacts.append({mine = state.get_contact_local_shape(c), theirs = state.get_contact_collider_shape(c), seg = seg, foe = foe, target = target, body = other, normal = normal,
				point = state.get_contact_collider_position(c), reported = reported})
	for contact in contacts:
		var share: float = contact.reported / reported_sum if reported_sum > 1e-4 else 1.0 / contacts.size()
		_use_contact(f, first, contact, share, dt)


func _use_contact(f: Fighter, first: int, contact: Dictionary, share: float, dt: float) -> void:
	var seg: int = contact.seg
	var target: int = contact.target
	var normal: Vector3 = contact.normal
	var key: int = f.team * 4096 + seg * 64 + target + 8192 * int(contact.mine) + 16384 * int(contact.theirs)
	if not _last_seen.has(key):
		_active[key] = _open(f, contact.foe, seg, target, contact.point, normal, contact.mine, contact.theirs)
	_last_seen[key] = _time
	var hit: HitEvent = _active[key]
	if hit == null or hit.age < 0.0:
		return
	# The engine reports the impulse two *isolated* bodies would exchange, ignoring
	# the arm pushing behind the fist. What the whole arm lost in momentum during the
	# tick is closer to the truth, so the larger of the two is used.
	var lost := 0.0
	for s in range(first, first + 3):
		lost += (f.rig.prev_vel[s] - f.rig.vel[s]).dot(normal) * f.rig.masses[s]
	var j := maxf(contact.reported, lost * share)
	hit.impulse += j
	hit.peak_force = maxf(hit.peak_force, j / dt)
	_apply_multiplier(f, first, contact.body, contact.point, normal, j)
	contact.foe.receive_shock(target, j * Tuning.impact_multiplier)


## Adds (multiplier - 1) times the physical impulse to the target. The reaction goes
## to the whole striking side of the attacker, so total momentum is unchanged and a
## light fist is not catapulted away at high multipliers.
func _apply_multiplier(f: Fighter, first: int, other: RigidBody3D, point: Vector3, normal: Vector3, j: float) -> void:
	var extra := (Tuning.impact_multiplier - 1.0) * j
	extra = clampf(extra, -0.5 * j, 4.0 * other.mass)
	if absf(extra) < 0.001:
		return
	other.apply_impulse(normal * extra, point - other.global_position)
	var chain: Array[int] = [first, first + 1, first + 2, BodyProfile.Seg.CHEST if first < BodyProfile.Seg.THIGH_L else BodyProfile.Seg.PELVIS]
	var mass := 0.0
	for s in chain:
		mass += f.rig.bodies[s].mass
	for s in chain:
		f.rig.bodies[s].apply_central_impulse(-normal * extra * f.rig.bodies[s].mass / mass)


static func _speed(f: Fighter, seg: int) -> float:
	return f.rig.prev_vel[seg].length_squared()


func _open(f: Fighter, foe: Fighter, seg: int, target: int, point: Vector3, normal: Vector3, mine := 0, theirs := 0, going_in := false) -> HitEvent:
	var relative := f.rig.velocity_at(seg, point, true) - foe.rig.velocity_at(target, point, true)
	if f.gear != null and f.gear.bladed() and seg == BodyProfile.Seg.HAND_R and mine > 0:
		relative += f.gear.sweep(point)
	if going_in and relative.dot(normal) < 5.0:
		relative += normal * (5.0 - relative.dot(normal))      # The whole arm is behind a point, however slow it looks.
	var approach := relative.dot(normal)
	if approach < MIN_SPEED:
		return null
	var hit := HitEvent.new()
	hit.attacker = f
	hit.defender = foe
	hit.striker = seg
	hit.target = target
	hit.point = point
	hit.normal = normal
	hit.approach_speed = approach
	hit.slip_speed = (relative - normal * approach).length()
	hit.blocked = target >= BodyProfile.Seg.UPPER_ARM_L and target <= BodyProfile.Seg.HAND_R
	hit.cut = relative
	hit.blade = f.gear != null and f.gear.bladed() and seg == BodyProfile.Seg.HAND_R and mine > 0
	if foe.gear != null and foe.gear.bladed() and theirs > 0:
		hit.shield = target == BodyProfile.Seg.HAND_L
		hit.clash = target == BodyProfile.Seg.HAND_R
	if hit.blade:
		hit.blocked = hit.shield or hit.clash      # Bare arms do not stop an edge.
		if not hit.blocked and f.gear.pointed() and (target < BodyProfile.Seg.UPPER_ARM_L or target == BodyProfile.Seg.THIGH_L or target == BodyProfile.Seg.THIGH_R):
			var axis := f.gear.blade_axis()
			var along := relative.dot(axis)
			if going_in or along > 2.8 and along > (relative - axis * along).length() * (0.45 if f.gear.thrusting else 0.85) and f.gear.along_blade(point) > 0.5:
				hit.stab = true
				f.gear.pierce(foe, target)
	var limb := RagdollRig.limb_of(seg)
	var controller: RefCounted = f.arms if limb < 2 else f.legs
	if hit.stab:
		last_hit = hit
		hit_started.emit(hit)
		return hit                                 # Nothing stops the arm behind it.
	controller.on_contact(limb % 2,
		hit.shield or hit.clash or hit.blocked and foe.arms.is_guarding(0 if target <= BodyProfile.Seg.HAND_L else 1))
	last_hit = hit
	hit_started.emit(hit)
	return hit
