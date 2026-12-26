class_name Gym
extends Node3D
## Training that is played: a real bag to hit, a trainer whose punches must be dodged, a
## rope to jump, a barbell to lift. Each session gets a grade; the more sessions somebody
## has done, the harder they are, so there is always something left to do better.

signal finished(score: int, grade: int)

const Seg := BodyProfile.Seg
const SPOTS: Array[float] = [1.60, 1.33, 1.06]      ## Heights on the bag: face, ribs, belly.
const SPOT_NAMES: Array[String] = ["TESTA", "COSTOLE", "PANCIA"]

var flow: GameFlow
var hud: GymHud
var id := &""
var hard := 0.0                 ## 0..1 from the first session to the hundredth.
var running := false
var score := 0
var left := 0.0                 ## Seconds or repetitions still to go.
var held := false
var _good := 0                  ## Things done right, out of...
var _all := 0
var _t := 0.0
var _me: Fighter
var _partner: Fighter
var _things: Array[Node] = []

# Bag
var _bag: RigidBody3D
var _spot := 0
var _spot_left := 0.0
var _glow: MeshInstance3D
var _last_hit := 0.0
# Trainer
var _pause := 1.2
var _hit := false
var _dodged := false
# Rope
var _angle := 0.0
var _rope: MeshInstance3D
var _hop := -9.0
var _stuck := 0.0
var _streak := 0
# Barbell
var _bar: Node3D
var _depth := 0.0
var _zone := 0.6
var _state := 0                 ## 0 waiting, 1 going down, 2 going up.
var _quality := 0.0


func _ready() -> void:
	process_physics_priority = -8


func begin(which: StringName, sessions: int) -> void:
	stop()
	id = which
	hard = 1.0 - exp(-sessions / 9.0)
	_me = flow.match_node.player
	_partner = flow.match_node.opponent
	_me.grit = 0.12
	_t = -2.0
	score = 0
	_good = 0
	_all = 0
	held = false
	match id:
		&"bag": _setup_bag()
		&"mitts":
			left = 14
			_pause = 0.9
			flow.match_node.tracker.hit_started.connect(_on_trainer_hit)
		&"rope": _setup_rope()
		&"squat": _setup_bar()
	hud.gym = self
	hud.visible = true
	running = true


func stop() -> void:
	running = false
	hud.visible = false
	if flow.match_node.tracker.hit_started.is_connected(_on_trainer_hit):
		flow.match_node.tracker.hit_started.disconnect(_on_trainer_hit)
	for n in _things:
		if is_instance_valid(n):
			n.queue_free()
	_things.clear()
	_bag = null
	_rope = null
	_bar = null
	if _me and is_instance_valid(_me):
		_me.squat = 0.0
		_me.grit = 1.0


func _end() -> void:
	running = false
	var share := _good / maxf(_all, 1.0)
	finished.emit(score, 3 if share >= 0.88 else (2 if share >= 0.65 else (1 if share >= 0.38 else 0)))


func _add(n: Node) -> Node:
	add_child(n)
	_things.append(n)
	return n


## Nobody is there, but the body still needs somebody to face.
func _hide_partner(x: float) -> void:
	_partner.visible = false
	for b in _partner.rig.bodies:
		b.collision_layer = 0
		b.collision_mask = 1
	_partner.intent.move.x = clampf((x - _partner.rig.com.x) * 4.0, -1.0, 1.0)


# --- One press, whatever it comes from --------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not running or not id in [&"rope", &"squat"]:
		return
	if event is InputEventScreenTouch or event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION \
			or event is InputEventKey and event.physical_keycode == KEY_SPACE and not event.echo:
		if event is InputEventScreenTouch or event is InputEventMouseButton:
			if hud.exit_rect().has_point(event.position):
				return
		if event.pressed and not held:
			held = true
			if id == &"rope":
				_jump()
		elif not event.pressed:
			held = false


func _physics_process(dt: float) -> void:
	if not running:
		return
	_t += dt
	if _t < 0.0:
		if id != &"mitts":
			_hide_partner(_bag.global_position.x if _bag else _me.rig.com.x + 1.2)
		return
	match id:
		&"bag": _run_bag(dt)
		&"mitts": _run_trainer(dt)
		&"rope": _run_rope(dt)
		&"squat": _run_bar(dt)


# --- The heavy bag ------------------------------------------------------------------------------------

func _setup_bag() -> void:
	left = 30.0
	var x := 0.62
	var hook: StaticBody3D = _add(StaticBody3D.new())
	hook.position = Vector3(x, 2.75, 0)
	_bag = RigidBody3D.new()
	_bag.mass = 38.0
	_bag.linear_damp = 0.5
	_bag.angular_damp = 1.6
	_bag.collision_layer = 1 << 3
	_bag.collision_mask = (1 << 1) | (1 << 2)
	_bag.contact_monitor = true
	_bag.max_contacts_reported = 8
	_bag.position = Vector3(x, 1.28, 0)
	var shape := CollisionShape3D.new()
	var tube := CylinderShape3D.new()
	tube.radius = 0.19
	tube.height = 1.15
	shape.shape = tube
	_bag.add_child(shape)
	_add(_bag)
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color("6b1518")
	leather.roughness = 0.55
	var tape := StandardMaterial3D.new()
	tape.albedo_color = Color("1a1a1c")
	MeshKit.add(_bag, MeshKit.cylinder(0.19, 0.19, 1.15, 24), leather)
	for y: float in [-0.52, 0.52, 0.0]:
		MeshKit.add(_bag, MeshKit.cylinder(0.194, 0.194, 0.05 if y == 0.0 else 0.09, 24), tape, Vector3(0, y, 0))
	for k in 3:
		var a := TAU * k / 3.0
		var chain := MeshKit.add(_bag, MeshKit.cylinder(0.008, 0.008, 0.92, 6), tape, Vector3(cos(a) * 0.08, 1.02, sin(a) * 0.08))
		chain.rotation = Vector3(-sin(a) * 0.17, 0, cos(a) * 0.17)
	_glow = MeshKit.add(_bag, MeshKit.cylinder(0.200, 0.200, 0.20, 24), MeshKit.glow(Color("ffb629"), 1.4))
	var pin := PinJoint3D.new()
	pin.position = hook.position
	_add(pin)
	pin.node_a = pin.get_path_to(hook)
	pin.node_b = pin.get_path_to(_bag)
	_bag.body_entered.connect(_on_bag)
	_next_spot()


func _next_spot() -> void:
	_spot = (_spot + 1 + randi() % 2) % 3
	_spot_left = lerpf(1.9, 0.95, hard) * lerpf(1.0, 0.82, clampf(_t / 30.0, 0.0, 1.0))
	_glow.position.y = SPOTS[_spot] - 1.28
	_all += 1


func _run_bag(dt: float) -> void:
	_hide_partner(0.62)
	left -= dt
	_spot_left -= dt
	if left <= 0.0:
		_all -= 1                      # The last one never had its time.
		_end()
	elif _spot_left <= 0.0:
		_streak = 0
		hud.pop("TARDI", Style.DIM)
		_next_spot()


func _on_bag(body: Node) -> void:
	if not running or _t < 0.0 or not body.has_meta(&"segment") or _t - _last_hit < 0.12:
		return
	var seg: int = body.get_meta(&"segment")
	if not RagdollRig.is_striker(seg) and not (seg in [Seg.SHIN_L, Seg.SHIN_R, Seg.FOOT_L, Seg.FOOT_R] and _me.legs.side >= 0):
		return
	var speed := maxf(_me.rig.prev_vel[seg].length(), _me.rig.vel[seg].length())
	if speed < 2.2:
		return
	_last_hit = _t
	var limb := RagdollRig.limb_of(seg)
	if limb < 2:
		_me.arms.on_contact(limb, false)
	else:
		_me.legs.on_contact(limb - 2, false)
	var at := _me.rig.pos[seg]
	var power := clampf((speed - 2.0) / 8.0, 0.0, 1.0)
	var load := _me.limb_load(limb)
	flow.sound.blow(Seg.ABDOMEN, power, load, true, 1.0)
	flow.air.impact(at, Vector3.RIGHT, power, load)
	flow.match_node.camera.shake(0.006 + 0.022 * power)
	if absf(at.y - SPOTS[_spot]) < 0.19:
		var worth := 10 + roundi(20.0 * power) + (15 if load > 0.45 else 0)
		_streak += 1
		score += worth + 2 * mini(_streak, 10)
		_good += 1
		hud.pop("%s!" % ["BENE", "FORTE", "BOMBA"][clampi(int(power * 1.6 + load * 1.4), 0, 2)], Style.GOLD)
		_next_spot()
	else:
		hud.pop(SPOT_NAMES[_spot], Style.CREAM)


# --- The trainer ---------------------------------------------------------------------------------------

func _run_trainer(dt: float) -> void:
	var brain := flow.match_node.brain
	brain.mode = OpponentBrain.Mode.DRILL
	brain.level = int(2 + 12 * hard)
	if _me.intent.dodge != Vector2.ZERO:
		_dodged = true
	if brain.drilling():
		return
	if _pause > 90.0:
		# His blow is over: what happened?
		_all += 1
		left -= 1
		if _hit:
			_streak = 0
			hud.pop("PRESO", Style.RED.lightened(0.2))
		else:
			_streak += 1
			_good += 1
			score += (30 if _dodged else 15) + 3 * mini(_streak, 10)
			hud.pop("SCHIVATO!" if _dodged else "PARATO", Style.GOLD if _dodged else Style.CREAM)
			flow.sound.play(&"slip", 0.5)
		if left <= 0:
			_end()
			return
		_pause = randf_range(0.45, 1.25) * lerpf(1.0, 0.55, hard)
	_pause -= dt
	if _pause <= 0.0 and brain.ready_to_drill():
		_hit = false
		_dodged = false
		_pause = 99.0
		brain.drill([Temper.JAB, Temper.CROSS, Temper.HOOK, Temper.UPPERCUT, Temper.BODY].pick_random())


func _on_trainer_hit(hit: HitEvent) -> void:
	if hit.attacker == _partner and not hit.blocked and hit.approach_speed > 2.2:
		_hit = true


# --- The rope -------------------------------------------------------------------------------------------

func _setup_rope() -> void:
	left = 40
	_angle = PI * 0.6
	_stuck = 0.0
	_streak = 0
	_hop = -9.0
	_rope = _add(MeshInstance3D.new())
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("e4e0d6")
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rope.material_override = m
	_rope.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _turns_per_second() -> float:
	return lerpf(1.05, 1.5, hard) + 0.55 * clampf(_all / 40.0, 0.0, 1.0)


## Seconds until the rope is under the feet (negative = just gone by).
func _until_feet() -> float:
	var away := wrapf(-_angle, -PI, PI)
	return away / (TAU * _turns_per_second())


func _jump() -> void:
	if _t < 0.0 or _t - _hop < 0.20 or _stuck > 0.0:
		return
	_hop = _t
	if _me.rig.foot_contact[0] or _me.rig.foot_contact[1]:
		for b in _me.rig.bodies:
			b.apply_central_impulse(Vector3.UP * b.mass * 1.35)


func _run_rope(dt: float) -> void:
	_hide_partner(_me.rig.com.x + 1.2)
	var spin := Vector2.from_angle(-_angle) * 0.035
	for side in 2:
		_me.intent.arm_active[side] = true
		_me.intent.arm_offset[side] = Vector2(-0.24 + 0.10 * side, -0.30) + spin
	if _stuck > 0.0:
		_stuck -= dt
		if _stuck <= 0.0:
			_angle = PI * 0.7
		return
	var before := wrapf(_angle, -PI, PI)
	_angle += TAU * _turns_per_second() * dt
	var now := wrapf(_angle, -PI, PI)
	# A hop covers a short while after the tap: that is the window.
	var window := lerpf(0.30, 0.21, hard)
	if before < 0.0 and now >= 0.0 and before > -1.0:
		_all += 1
		left -= 1
		var early := _t - _hop
		if early <= window:
			_good += 1
			_streak += 1
			var neat := early > 0.05 and early < window * 0.62
			score += (12 if neat else 7) + mini(_streak, 12)
			flow.sound.play(&"step", 0.8, 1.3)
			if _streak % 10 == 0:
				hud.pop("%d DI FILA" % _streak, Style.GOLD)
		else:
			_streak = 0
			_stuck = 0.55
			hud.pop("INCIAMPO", Style.RED.lightened(0.2))
			flow.sound.play(&"slip", 0.6, 0.7)
		if left <= 0:
			_end()


func _process(_dt: float) -> void:
	if _rope and is_instance_valid(_rope):
		_draw_rope()
	if _bar and is_instance_valid(_bar):
		var chest := _me.rig.bodies[Seg.CHEST].get_global_transform_interpolated()
		_bar.global_position = chest.origin + chest.basis * Vector3(-0.13, 0.135, 0.0)
		_bar.rotation = Vector3(0, 0, 0)


## From hand to hand around the body; angle 0 = under the feet, PI = overhead.
func _draw_rope() -> void:
	var a := _me.rig.bodies[Seg.HAND_L].get_global_transform_interpolated().origin
	var b := _me.rig.bodies[Seg.HAND_R].get_global_transform_interpolated().origin
	var middle := (a + b) * 0.5
	var foot := minf(_me.rig.sole_position(0).y, _me.rig.sole_position(1).y)
	var down := middle.y - 0.015 if _stuck <= 0.0 else middle.y - foot - 0.02
	var out := Vector3(-sin(_angle), -cos(_angle), 0.0)
	var reach := lerpf(1.12, down, clampf(0.5 + 0.5 * cos(_angle), 0.0, 1.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := PackedVector3Array()
	for i in 25:
		var t := i / 24.0
		var swell := pow(sin(t * PI), 0.62)
		var p := a.lerp(b, t) + out * reach * swell + Vector3(0, 0, (t - 0.5) * 0.55 * sin(t * PI))
		p.y = maxf(p.y, 0.012)
		var ring := PackedVector3Array()
		for k in 5:
			var c := Vector2.from_angle(TAU * k / 5.0) * 0.011
			ring.append(p + Vector3(c.x, c.y, 0) if absf(t - 0.5) < 0.4 else p + Vector3(c.x, 0, c.y))
		if last.size():
			for k in 5:
				var n := (k + 1) % 5
				for v: Vector3 in [last[k], ring[k], ring[n], last[k], ring[n], last[n]]:
					st.set_normal((v - p).normalized())
					st.add_vertex(v)
		last = ring
	_rope.mesh = st.commit()


# --- The barbell -----------------------------------------------------------------------------------------

func _setup_bar() -> void:
	left = 12
	_state = 0
	_depth = 0.0
	_new_zone()
	_bar = _add(Node3D.new())
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("9a9da5")
	steel.metallic = 0.6
	steel.roughness = 0.35
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("19191c")
	iron.roughness = 0.6
	var rod := MeshKit.add(_bar, MeshKit.cylinder(0.014, 0.014, 1.75, 10), steel)
	rod.rotation.x = PI * 0.5
	for s: float in [-1.0, 1.0]:
		for k in 2 + roundi(3.0 * hard):
			var disc := MeshKit.add(_bar, MeshKit.cylinder(0.205 - 0.02 * k, 0.205 - 0.02 * k, 0.042, 26), iron, Vector3(0, 0, s * (0.66 + k * 0.050)))
			disc.rotation.x = PI * 0.5
			var ring := MeshKit.add(_bar, MeshKit.cylinder(0.09, 0.09, 0.046, 20), steel, Vector3(0, 0, s * (0.66 + k * 0.050)))
			ring.rotation.x = PI * 0.5


func _new_zone() -> void:
	_zone = randf_range(0.52, 0.82)


func zone_half() -> float:
	return lerpf(0.105, 0.055, hard)


func _run_bar(dt: float) -> void:
	_hide_partner(_me.rig.com.x + 1.3)
	for side in 2:
		_me.intent.arm_active[side] = true
		_me.intent.arm_offset[side] = Vector2(-0.27 + 0.10 * side, 0.06)
	var pace := lerpf(0.75, 1.15, hard) * lerpf(1.0, 1.35, clampf(_all / 12.0, 0.0, 1.0))
	match _state:
		0:
			if held:
				_state = 1
		1:
			_depth += dt * pace
			if not held or _depth >= 1.0:
				var off := absf(_depth - _zone)
				_quality = clampf(1.0 - off / (zone_half() * 2.0), 0.0, 1.0) if _depth < 1.0 else 0.0
				_state = 2
				_all += 1
				left -= 1
				if off <= zone_half() and _depth < 1.0:
					_good += 1
					_streak += 1
					score += 20 + roundi(20.0 * _quality) + 3 * mini(_streak, 10)
					hud.pop("PULITO!" if _quality > 0.8 else "BUONA", Style.GOLD)
					flow.sound.play(&"exhale", 0.6, 0.9)
				else:
					_streak = 0
					hud.pop("TROPPO GIÙ" if _depth > _zone else "TROPPO POCO", Style.RED.lightened(0.2))
					flow.sound.play(&"grunt", 0.5, 0.9)
		2:
			_depth = move_toward(_depth, 0.0, dt * (1.7 if _quality > 0.0 else 0.85))
			if _depth <= 0.0 and not held:
				if left <= 0:
					_end()
					return
				_new_zone()
				_state = 0
	_me.squat = 0.40 * _depth
