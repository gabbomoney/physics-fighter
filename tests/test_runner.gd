extends Node3D
## Headless physics test suite. Every scenario is independent, so they can run in
## parallel processes (see tests/run_all.sh):
##   godot --headless --fixed-fps 120 --path . res://tests/test_runner.tscn -- <scenario>

const Seg := BodyProfile.Seg
const SCENARIOS: Array[String] = [
	"momentum", "stand", "push", "walk", "arm_tracking", "strikes", "guard_block", "knockdown",
	"fall_recover", "repeated_hits", "chaos", "quality", "touch", "desktop", "sparring", "solid", "reach", "dodge", "swipe", "guided", "counter", "free_aim", "career", "bodies", "follow", "loading", "gestures", "crosstalk", "kicks", "saves", "ladder", "ladder_more", "ladder_last", "ladder_hard", "gladiators", "gladiators_more", "gladiators_deep", "gladiators_last", "tempers", "training", "falls", "walls", "fairness", "wits", "roles", "roles_more", "arms", "honours", "flesh", "manners", "giants", "career_road", "weights", "corner_trap",
]

var m: Match
var a: Fighter
var b: Fighter
var failures := 0
var scenario := ""
var max_separation := 0.0
var worst_joint := ""
var _hits: Array[HitEvent] = []


func _ready() -> void:
	process_physics_priority = 100
	var args := OS.get_cmdline_user_args()
	scenario = args[0] if args.size() > 0 else "stand"
	if not scenario in SCENARIOS:
		print("Unknown scenario. Available: ", ", ".join(SCENARIOS))
		get_tree().quit(2)
		return
	m = load("res://scenes/playground.tscn").instantiate()
	add_child(m)
	a = m.player
	b = m.opponent
	m.router.player = null   # Tests write the intent directly.
	m.tracker.hit_finished.connect(func(h: HitEvent) -> void: _hits.append(h))
	seed(12345)
	m.brain._rng.seed = 777
	if args.size() > 1:
		Tuning.set_param(&"physics_quality", float(args[1]))   # 0 = what phone browsers use.
	await ticks(2)
	await call(scenario)
	print("%s %s" % ["PASS" if failures == 0 else "FAIL", scenario])
	get_tree().quit(0 if failures == 0 else 1)


func _physics_process(_dt: float) -> void:
	for f: Fighter in [a, b]:
		if f:
			for s in range(1, Seg.COUNT):
				var gap := f.rig.joint_position(s).distance_to(f.rig.joint_position_from_parent(s))
				if gap > max_separation:
					max_separation = gap
					worst_joint = "%s after %d ticks" % [Seg.keys()[s], Engine.get_physics_frames()]


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func secs(t: float) -> void:
	await ticks(int(t * Engine.physics_ticks_per_second))


func check(label: String, ok: bool, detail := "") -> void:
	print("  %s %s  %s" % ["ok  " if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func shove(f: Fighter, dv: Vector3) -> void:
	for body in f.rig.bodies:
		body.linear_velocity += dv


func place(distance: float) -> void:
	a.spawn_x = -distance * 0.5
	b.spawn_x = distance * 0.5
	m.reset()
	_hits.clear()
	await secs(0.5)


## Drives one hand along straight segments, like a finger would.
func draw_path(f: Fighter, side: int, points: Array, seconds: Array) -> void:
	f.intent.arm_active[side] = true
	var from := f.intent.arm_offset[side]
	for i in points.size():
		var n := maxi(int(seconds[i] * Engine.physics_ticks_per_second), 1)
		for k in n:
			f.intent.arm_offset[side] = from.lerp(points[i], (k + 1.0) / n)
			await get_tree().physics_frame
		from = points[i]


func release(f: Fighter, side: int) -> void:
	f.intent.arm_active[side] = false
	f.intent.arm_offset[side] = Vector2.ZERO


# --- Scenarios -------------------------------------------------------------------

func momentum() -> void:
	Tuning.set_param(&"gravity", 0.0)
	a.auto_recover = false
	b.auto_recover = false
	await place(3.0)
	for f: Fighter in [a, b]:
		for body in f.rig.bodies:
			body.global_position.y += 4.0      # High enough never to touch the floor.
	await ticks(50)   # The footing lets go shortly after leaving the ground.
	var p0 := a.rig.com_vel * a.rig.total_mass
	for i in 360:
		a.intent.arm_active = [true, true]
		a.intent.arm_offset = [Vector2(sin(i * 0.1) * 0.4, cos(i * 0.13) * 0.3), Vector2(sin(i * 0.12) * 0.4, -0.2)]
		await get_tree().physics_frame
	var p := (a.rig.com_vel * a.rig.total_mass - p0).length()
	check("airborne arms create no momentum", p < 0.2, "P=%.3f N·s" % p)


func stand() -> void:
	await place(3.0)
	var start := a.rig.com
	var steps := a.steps.steps_taken
	await secs(15.0)
	check("no drift", a.rig.com.distance_to(start) < 0.05, "%.3f m" % a.rig.com.distance_to(start))
	check("no nervous steps", a.steps.steps_taken == steps, str(a.steps.steps_taken - steps))
	check("still", a.rig.com_vel.length() < 0.02, "%.4f m/s" % a.rig.com_vel.length())
	check("stable state", a.state == Fighter.State.STABLE)
	check("joints tight", max_separation < 0.01, "%.4f m %s" % [max_separation, worst_joint])


func push() -> void:
	Tuning.set_param(&"stability", 0.0)
	for dv: Vector3 in [Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0), Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0),
			Vector3(1.8, 0, 0), Vector3(-1.8, 0, 0), Vector3(0, 0, 0.7), Vector3(0, 0, -0.7)]:
		await place(5.0)
		var before := a.steps.steps_taken
		shove(a, dv)
		var worst := 0
		for i in 360:
			await get_tree().physics_frame
			worst = maxi(worst, a.state)
		check("recovers from %s" % dv, worst < Fighter.State.FALLING,
			"steps=%d end=%s v=%.2f z=%.2f" % [a.steps.steps_taken - before, Fighter.STATE_NAMES[a.state], a.rig.com_vel.length(), a.rig.com.z])


func walk() -> void:
	for dir: float in [1.0, -1.0]:
		await place(9.0)
		a.intent.move.x = dir if dir > 0.0 else 1.0
		if dir < 0.0:
			await secs(2.5)
			a.intent.move.x = -1.0
			await secs(0.8)
		else:
			await secs(0.5)
		var x0 := a.rig.com.x
		var worst := 0
		for i in 180:
			await get_tree().physics_frame
			worst = maxi(worst, a.state)
		var v := (a.rig.com.x - x0) / 1.5
		a.intent.move.x = 0.0
		var stop_x := a.rig.com.x
		await secs(3.0)
		check("walks %+.0f" % dir, v * dir > Tuning.move_speed * (0.6 if dir > 0.0 else 0.5), "%.2f m/s" % v)
		check("does not fall", worst < Fighter.State.FALLING)
		check("stops", a.rig.com_vel.length() < 0.15 and a.state == Fighter.State.STABLE,
			"v=%.2f dist=%.2f st=%s" % [a.rig.com_vel.length(), absf(a.rig.com.x - stop_x), Fighter.STATE_NAMES[a.state]])
		check("keeps its lane", absf(a.rig.com.z) < 0.25, "z=%.2f" % a.rig.com.z)


func arm_tracking() -> void:
	for side in 2:
		var hand := Seg.HAND_L + side * 3
		for p: Vector2 in [Vector2(0.25, 0.0), Vector2(0.2, 0.35), Vector2(0.2, -0.35), Vector2(-0.25, -0.05), Vector2(0.4, 0.1), Vector2(-0.1, 0.4)]:
			await place(4.0)
			await draw_path(a, side, [p], [0.4])
			await secs(0.7)
			var e := a.rig.pos[hand].distance_to(a.arms.hand_target[side])
			check("arm %d holds %s" % [side, p], e < (0.10 if p.x < 0.0 else 0.05), "err=%.3f m  state=%s" % [e, Fighter.STATE_NAMES[a.state]])
		# A fast flick must become a fast fist; a slow drag must stay slow.
		for spec: Array in [[0.05, 6.0, 14.0], [0.8, 0.0, 2.8]]:
			await place(4.0)
			await draw_path(a, side, [Vector2(-0.2, 0.0)], [0.25])
			await secs(0.3)
			var peak := 0.0
			a.intent.arm_active[side] = true
			var n := int(spec[0] * Engine.physics_ticks_per_second)
			for i in n + 24:
				a.intent.arm_offset[side] = Vector2(-0.2, 0.0).lerp(Vector2(0.42, 0.05), minf((i + 1.0) / n, 1.0))
				await get_tree().physics_frame
				peak = maxf(peak, (a.rig.vel[hand] - a.rig.com_vel).length())
			check("arm %d %.2fs drag speed" % [side, spec[0]], peak > spec[1] and peak < spec[2], "peak %.1f m/s" % peak)
		# Latency: time for the fist to reach 1 m/s after the target starts moving.
		await place(4.0)
		var t := 0
		a.intent.arm_active[side] = true
		while a.rig.vel[hand].x < 1.0 and t < 60:
			a.intent.arm_offset[side] = Vector2(0.4, 0.0)
			await get_tree().physics_frame
			t += 1
		check("arm %d response" % side, t <= 6, "%d ms" % (t * 1000 / Engine.physics_ticks_per_second))
	check("joints tight", max_separation < 0.02, "%.4f m %s" % [max_separation, worst_joint])


func _strike(distance: float, side: int, windup: Vector2, end: Vector2, t: float, foe_guard := false) -> Dictionary:
	await place(distance)
	b.intent.guard = foe_guard
	# Opponent keeps its hands low unless guarding, so the head is reachable.
	var far := -INF
	if not foe_guard:
		b.intent.arm_active = [true, true]
		b.intent.arm_offset = [Vector2(0.20, -0.55), Vector2(0.20, -0.55)]
	await secs(0.5)
	await draw_path(a, side, [windup, end], [0.18, t])
	var head_v := Vector3.ZERO
	var spin := Vector3.ZERO
	var pelvis_x := b.rig.pos[0].x
	for i in 14:
		await get_tree().physics_frame
		far = maxf(far, a.rig.pos[Seg.HAND_L + side * 3].x - b.rig.pos[Seg.HEAD].x)
		if b.rig.vel[Seg.HEAD].length() > head_v.length():
			head_v = b.rig.vel[Seg.HEAD]
		if b.rig.ang[Seg.HEAD].length() > spin.length():
			spin = b.rig.ang[Seg.HEAD]
	release(a, side)
	await secs(0.3)
	var head := 0.0
	var body := 0.0
	var arms := 0.0
	var speed := 0.0
	var text := ""
	for h in _hits:
		if h.attacker != a:
			continue
		speed = maxf(speed, h.approach_speed)
		text += " %s>%s %.1f(+%.1f)m/s %.1fNs" % [Seg.keys()[h.striker], Seg.keys()[h.target], h.approach_speed, h.slip_speed, h.impulse]
		if h.blocked: arms += h.impulse
		elif h.target in [Seg.HEAD, Seg.NECK]: head += h.impulse
		else: body += h.impulse
	return {head = head, body = body, arms = arms, speed = speed, head_v = head_v, spin = spin,
		moved = b.rig.pos[0].x - pelvis_x, shock = b.shock, state = b.state, text = text}


func strikes() -> void:
	var straight: Dictionary = await _strike(0.76, 1, Vector2(0, 0), Vector2(0.55, 0.17), 0.09)
	print("  straight ", straight)
	check("straight reaches the head", straight.head > 3.0)
	var soft: Dictionary = await _strike(0.76, 1, Vector2(0, 0), Vector2(0.55, 0.17), 0.7)
	print("  slow     ", soft)
	check("slow push is much weaker", soft.head < straight.head * 0.6)
	var body: Dictionary = await _strike(0.76, 1, Vector2(-0.12, -0.1), Vector2(0.55, -0.28), 0.09)
	print("  body     ", body)
	check("body shot lands on the torso", body.body > 3.0 and body.head < 1.0)
	var hook: Dictionary = await _strike(0.70, 1, Vector2(-0.32, 0.05), Vector2(0.46, 0.17), 0.10)
	print("  hook     ", hook)
	check("wound-up strike still lands on the head", hook.head > 3.0, "%.1f N·s" % hook.head)
	var upper: Dictionary = await _strike(0.76, 1, Vector2(-0.05, -0.40), Vector2(0.32, 0.45), 0.10)
	print("  uppercut ", upper)
	check("rising strike lands solidly", upper.head + upper.body > 5.0, "head %.1f body %.1f N·s" % [upper.head, upper.body])
	var jab: Dictionary = await _strike(0.76, 0, Vector2(0, 0), Vector2(0.46, 0.17), 0.07)
	print("  jab      ", jab)
	check("lead hand reaches the head", jab.head > 2.0)
	check("joints tight", max_separation < 0.04, "%.4f m %s" % [max_separation, worst_joint])
	# A burst of clean head shots must visibly break the balance; nothing scripts it.
	await place(0.76)
	var worst := 0
	var top := 0.0
	for i in 6:
		b.intent.arm_active = [true, true]
		b.intent.arm_offset = [Vector2(0.20, -0.55), Vector2(0.20, -0.55)]
		var gap := b.rig.com.x - a.rig.com.x
		a.intent.move.x = clampf((gap - 0.72) * 4.0, -1.0, 1.0)
		await draw_path(a, i % 2, [Vector2(-0.35, 0), Vector2(0.55, 0.17)], [0.18, 0.09])
		for k in 26:
			await get_tree().physics_frame
			worst = maxi(worst, b.state)
			top = maxf(top, b.shock)
		release(a, i % 2)
	print("  burst: worst=%s top shock=%.2f b.x=%.2f" % [Fighter.STATE_NAMES[worst], top, b.rig.com.x])
	check("burst stuns", top > 0.3, "%.2f" % top)


func guard_block() -> void:
	var opened := 0.0
	var guarded := 0.0
	var on_arms := 0.0
	for y: float in [0.10, 0.14, 0.18]:
		var o: Dictionary = await _strike(0.76, 1, Vector2(-0.12, 0), Vector2(0.55, y), 0.09)
		var g: Dictionary = await _strike(0.76, 1, Vector2(-0.12, 0), Vector2(0.55, y), 0.09, true)
		opened += o.head
		guarded += g.head
		on_arms += g.arms
		print("  open:", o.text, "\n  guard:", g.text)
	check("guard absorbs with the arms", on_arms > 3.0, "%.1f N·s" % on_arms)
	check("guard protects the head", guarded < opened * 0.5, "%.1f vs %.1f N·s" % [guarded, opened])


## Throws up to `count` head shots; returns how many it took to drop the opponent (0 = none).
func _flurry(first_side: int, guarded: bool, count: int, energy := 100.0) -> int:
	await place(0.76)
	var rules := FightRules.new()     # As in a real fight: loaded punches stun more.
	add_child(rules)
	rules.bind(m)
	for hit in count:
		rules.start_round()             # Same energy every time: this is about balance.
		rules.health[1] = energy
		rules.active = true
		b.intent.guard = guarded
		if not guarded:
			b.intent.arm_active = [true, true]
			b.intent.arm_offset = [Vector2(0.2, -0.55), Vector2(0.2, -0.55)]
		var side := (hit + first_side) % 2
		a.intent.move.x = clampf((b.rig.com.x - a.rig.com.x - 0.70) * 5.0, -1.0, 1.0)
		await draw_path(a, side, [Vector2(-0.38, 0), Vector2(0.55, 0.17)], [0.18, 0.10])
		for k in 22:
			await get_tree().physics_frame
			if b.state >= Fighter.State.FALLING:
				release(a, side)
				rules.queue_free()
				return hit + 1
		release(a, side)
	rules.queue_free()
	return 0


func knockdown() -> void:
	for side in 2:
		var worn: int = await _flurry(side, false, 14, 35.0)
		check("clean head shots drop a worn man", worn > 1, "after %d" % worn)
		var fresh: int = await _flurry(side, false, 6)
		check("a fresh one stands longer", fresh == 0 or fresh > worn, "%d" % fresh)
		var closed: int = await _flurry(side, true, 14, 35.0)
		check("a guard lasts much longer", closed == 0 or closed >= worn * 2, "%d" % closed)


func fall_recover() -> void:
	# Pure physical balance, without the gameplay footing.
	Tuning.set_param(&"stability", 0.0)
	for wall in get_tree().get_nodes_in_group(&"arena_limits"):
		wall.collision_layer = 0
	for dv: Vector3 in [Vector3(3.5, 0, 0), Vector3(-3.5, 0, 0), Vector3(1, 0, 3.2)]:
		Tuning.set_param(&"stability", 0.0)
		a.spawn_x = 0.0
		b.spawn_x = 9.0
		m.reset()
		await secs(0.5)
		shove(a, dv)
		var fell := false
		var up_at := -1.0
		for i in 1000:
			await get_tree().physics_frame
			fell = fell or a.state >= Fighter.State.FALLING
			if fell:
				Tuning.set_param(&"stability", 1.0)
			if fell and a.state == Fighter.State.STABLE:
				up_at = i / 120.0
				break
		check("shove %s makes it fall" % dv, fell)
		check("gets back up", up_at > 0.0, "after %.1f s" % up_at)
		await secs(1.5)
		check("stays up", a.state == Fighter.State.STABLE, Fighter.STATE_NAMES[a.state])


func repeated_hits() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var landed := 0
	var falls := 0
	var top_force := 0.0
	await place(0.82)
	b.state_changed.connect(func(s: Fighter.State) -> void:
		if s == Fighter.State.FALLING:
			falls += 1)
	for i in 40:
		if a.state != Fighter.State.STABLE or absf(a.rig.com.x - b.rig.com.x) > 1.0 or b.state >= Fighter.State.FALLING:
			await place(0.72)
		_hits.clear()
		await draw_path(a, i % 2, [Vector2(-rng.randf_range(0, 0.3), rng.randf_range(-0.2, 0.1)), Vector2(0.55, rng.randf_range(-0.3, 0.3))], [0.12, rng.randf_range(0.05, 0.14)])
		await ticks(8)
		release(a, i % 2)
		await ticks(20)
		for h in _hits:
			landed += 1
			top_force = maxf(top_force, h.peak_force)
	print("  hits=%d falls=%d top force=%.0f N shock=%.2f" % [landed, falls, top_force, b.shock])
	check("strikes connect", landed >= 20, str(landed))
	check("both finite", a.rig.is_finite_state() and b.rig.is_finite_state())
	check("joints hold", max_separation < 0.06, "%.4f m %s" % [max_separation, worst_joint])


func chaos() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var top_speed := 0.0
	for round_index in 3:
		if round_index == 1:
			Tuning.set_param(&"arm_strength", 3.0)
			Tuning.set_param(&"arm_speed", 20.0)
			Tuning.set_param(&"impact_multiplier", 4.0)
			Tuning.set_param(&"joint_stiffness", 3.0)
		elif round_index == 2:
			Tuning.set_param(&"joint_damping", 0.1)
			Tuning.set_param(&"body_mass", 0.5)
			Tuning.set_param(&"muscle_strength", 3.0)
		await place(0.8)
		for i in 150:
			for f: Fighter in [a, b]:
				f.intent.move = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
				f.intent.guard = rng.randf() < 0.2
				f.intent.dodge = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) if rng.randf() < 0.2 else Vector2.ZERO
				f.intent.arm_active = [rng.randf() < 0.8, rng.randf() < 0.8]
				f.intent.arm_offset = [Vector2(rng.randf_range(-0.46, 0.46), rng.randf_range(-0.6, 0.5)), Vector2(rng.randf_range(-0.46, 0.46), rng.randf_range(-0.6, 0.5))]
			await ticks(rng.randi_range(2, 14))
			for f: Fighter in [a, b]:
				for s in Seg.COUNT:
					top_speed = maxf(top_speed, f.rig.vel[s].length())
		var inside := true
		for f: Fighter in [a, b]:
			for s in Seg.COUNT:
				inside = inside and absf(f.rig.pos[s].x) < 5.3 and absf(f.rig.pos[s].z) < 2.5 and f.rig.pos[s].y > -0.05 and f.rig.pos[s].y < 3.0
		check("round %d stays in the arena" % round_index, inside and a.rig.is_finite_state() and b.rig.is_finite_state(),
			"top speed %.1f m/s, max joint gap %.3f m" % [top_speed, max_separation])
		if round_index == 0:
			check("normal settings stay solid", top_speed < 25.0 and max_separation < 0.07, worst_joint)
	# Rounds 1 and 2 use absurd settings on purpose: they may look ugly, not break.
	check("no explosion", max_separation < 0.4, worst_joint)
	Tuning.reset_to_defaults()
	a.intent.clear()
	b.intent.clear()
	await place(3.0)
	await secs(1.0)
	check("reset restores a clean stance", a.state == Fighter.State.STABLE and a.rig.com_vel.length() < 0.05, "v=%.3f" % a.rig.com_vel.length())


func quality() -> void:
	for level in 3:
		Tuning.set_param(&"physics_quality", float(level))
		await place(3.0)
		await secs(2.0)
		var hz := Engine.physics_ticks_per_second
		check("%d Hz stands" % hz, a.state == Fighter.State.STABLE and a.rig.com_vel.length() < 0.05)
		shove(a, Vector3(-1.2, 0, 0))
		await secs(2.5)
		check("%d Hz recovers" % hz, a.state == Fighter.State.STABLE, Fighter.STATE_NAMES[a.state])
		var s: Dictionary = await _strike(0.76, 1, Vector2(-0.12, 0), Vector2(0.55, 0.17), 0.09)
		check("%d Hz strike" % hz, s.head > 3.0, s.text)


func _finger(index: int, at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = pressed
	get_viewport().push_input(e, true)


func _slide(index: int, from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = to
	e.relative = to - from
	get_viewport().push_input(e, true)


func touch() -> void:
	m.router.player = a
	await place(4.0)
	m.router.player = a
	var t := m.router.touch
	var R := TouchInput.Role
	var left: Vector2 = t.centers[R.ARM_L]
	var right: Vector2 = t.centers[R.ARM_R]
	var stick: Vector2 = t.centers[R.STICK]
	_finger(0, stick, true)
	_slide(0, stick, stick + Vector2(100, 0))
	_finger(1, left, true)
	_finger(2, right, true)
	_slide(1, left, left + Vector2(45, 0))
	_slide(2, right, right + Vector2(0, -60))
	_finger(3, Vector2(1000, 250), true)
	await ticks(16)
	check("four fingers tracked", t.fingers.size() == 4, str(t.fingers.size()))
	check("walks while both arms move", a.intent.move.x > 0.8 and a.intent.arm_active[0] and a.intent.arm_active[1] and a.intent.guard)
	var expected := Platform.canvas_to_hand_metres(Vector2(45, 60))
	check("horizontal drag extends", absf(a.intent.arm_offset[0].x - expected.x) < 0.02 and absf(a.intent.arm_offset[0].y) < 0.01, str(a.intent.arm_offset[0]))
	check("vertical drag raises", absf(a.intent.arm_offset[1].y - expected.y) < 0.02 and absf(a.intent.arm_offset[1].x) < 0.01, str(a.intent.arm_offset[1]))
	# The fist covers on screen what the finger covered.
	# Drag far across the screen, over other buttons: control must not be lost.
	_slide(1, left + Vector2(45, 0), Vector2(1270, 20))
	await ticks(2)
	var far := a.intent.arm_offset[0].x
	check("leaving the button keeps control", a.intent.arm_active[0] and far > 0.12, "%.2f" % far)
	_slide(1, Vector2(1270, 20), Vector2(1240, 20))
	await ticks(2)
	check("reversing after overshoot is immediate", a.intent.arm_offset[0].x < far - 0.03, "%.3f" % a.intent.arm_offset[0].x)
	_finger(2, right, false)
	await ticks(2)
	check("releasing one arm leaves the others", not a.intent.arm_active[1] and a.intent.arm_active[0] and a.intent.move.x > 0.8)
	_finger(0, stick, false)
	_finger(1, left, false)
	_finger(3, stick, false)
	await secs(1.0)
	var neutral := a.arms.offset[0].length()
	check("arm returns to neutral", neutral < 0.02 and a.intent.move == Vector2.ZERO and not a.intent.guard, "%.3f" % neutral)
	_finger(5, m.ui.bar_rect().get_center(), true)
	check("top bar does not start gameplay touches", t.fingers.is_empty())
	_finger(5, Vector2.ZERO, false)


func _mouse(button: MouseButton, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = Vector2(500, 400)
	get_viewport().push_input(e, true)


func _key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)


func desktop() -> void:
	await place(4.0)
	m.router.player = a
	_key(KEY_D, true)
	_mouse(MOUSE_BUTTON_LEFT, true)
	var move := InputEventMouseMotion.new()
	move.relative = Vector2(150, -60)
	get_viewport().push_input(move, true)
	await ticks(4)
	check("left button drives only the left arm", a.intent.arm_active[0] and not a.intent.arm_active[1])
	check("mouse moves the target", a.intent.arm_offset[0].x > 0.1 and a.intent.arm_offset[0].y > 0.03, str(a.intent.arm_offset[0]))
	check("D walks right", a.intent.move.x > 0.9)
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await ticks(3)
	check("both arms together", a.intent.arm_active[0] and a.intent.arm_active[1])
	_mouse(MOUSE_BUTTON_LEFT, false)
	_mouse(MOUSE_BUTTON_RIGHT, false)
	_key(KEY_D, false)
	_key(KEY_SHIFT, true)
	_key(KEY_SPACE, true)
	await ticks(3)
	check("guard and dodge keys", a.intent.guard and a.intent.dodge != Vector2.ZERO and not a.intent.arm_active[0])
	_key(KEY_SHIFT, false)
	_key(KEY_SPACE, false)
	_key(KEY_T, true)
	await ticks(3)
	check("slow motion key", Tuning.time_scale < 0.5)
	_key(KEY_T, false)
	_key(KEY_T, true)
	await ticks(3)
	check("back to normal speed", is_equal_approx(Tuning.time_scale, 1.0))
	_key(KEY_F3, true)
	await ticks(2)
	check("panel opens", m.ui.panel.visible)
	_key(KEY_R, true)
	await ticks(5)
	check("reset key", absf(a.rig.com.x - a.spawn_x) < 0.1)
	_key(KEY_ESCAPE, true)
	await get_tree().process_frame
	await get_tree().process_frame
	check("pause key", get_tree().paused)
	get_tree().paused = false


func sparring() -> void:
	m.brain.mode = OpponentBrain.Mode.ACTIVE
	await place(1.3)
	var lowest := 0
	for i in 3000:
		a.intent.guard = i % 600 < 300
		await get_tree().physics_frame
		lowest = maxi(lowest, a.state)
	var on_player := 0
	for h in _hits:
		if h.attacker == b:
			on_player += 1
	check("active opponent lands physical hits", on_player >= 5, str(on_player))
	check("both finite", a.rig.is_finite_state() and b.rig.is_finite_state())
	print("  worst player state: ", Fighter.STATE_NAMES[lowest], "  controller cost: %.0f + %.0f µs/tick" % [a.control_usec, b.control_usec])


func _facing_error(f: Fighter) -> float:
	var to_foe := signf(f.opponent.rig.com.x - f.rig.com.x)
	var fwd: Vector3 = f.rig.rot[Seg.HEAD].x
	return rad_to_deg(Vector3(to_foe, 0, 0).angle_to(Vector3(fwd.x, 0, fwd.z).normalized()))


## The complaint that started this: falling for no reason and losing the opponent.
func solid() -> void:
	for dv: Vector3 in [Vector3(-1.5, 0, 0), Vector3(1.5, 0, 0), Vector3(0, 0, 1.2), Vector3(-2.5, 0, 0)]:
		await place(2.5)
		shove(a, dv)
		var worst := 0
		for i in 180:
			await get_tree().physics_frame
			worst = maxi(worst, a.state)
		check("absorbs %s" % dv, worst < Fighter.State.FALLING and absf(a.rig.com.z) < 0.08 and a.rig.com_vel.length() < 0.1,
			"z=%.2f v=%.2f" % [a.rig.com.z, a.rig.com_vel.length()])
	# Forty seconds of careless play from both sides.
	var rng := RandomNumberGenerator.new()
	rng.seed = int(OS.get_cmdline_user_args()[2]) if OS.get_cmdline_user_args().size() > 2 else 5
	await place(1.2)
	var groundless := 0
	var lost_ticks := 0
	var off_lane := 0.0
	var upright := 0
	var falls := [0]
	for f: Fighter in [a, b]:
		f.state_changed.connect(func(s: Fighter.State) -> void:
			if s == Fighter.State.FALLING:
				falls[0] += 1
				if f.shock < 0.55:
					falls.append("%s shock=%.2f legs=%.2f h=%.2f crouch=%.2f up=%.2f/%.2f run=%.2f foot=%.2f gap=%.2f v=%s" % [f.name, f.shock, f.leg_shock, f.rig.pos[0].y, f._crouch, f.rig.rot[0].y.y, f.rig.rot[2].y.y, f.balance.runaway, f.footing.strength, absf(f.opponent.rig.pos[0].x - f.rig.pos[0].x), f.rig.com_vel.snapped(Vector3.ONE * 0.1)]))
	for i in 320:
		for f: Fighter in [a, b]:
			f.intent.move.x = rng.randf_range(-1, 1)
			f.intent.guard = rng.randf() < 0.3
			f.intent.dodge = Vector2.from_angle(rng.randf() * TAU) if rng.randf() < 0.2 else Vector2.ZERO
			for side in 2:
				f.intent.arm_active[side] = rng.randf() < 0.4
				f.intent.arm_offset[side] = Vector2(rng.randf_range(-0.3, 0.46) * f.facing_basis().x.x, rng.randf_range(-0.4, 0.3))
		for k in 15:
			await get_tree().physics_frame
			for f: Fighter in [a, b]:
				if f.state <= Fighter.State.STUMBLING and f._state_time > 0.5:
					upright += 1
					off_lane = maxf(off_lane, absf(f.rig.com.z))
					if _facing_error(f) > 60.0:
						lost_ticks += 1
						if lost_ticks % 40 == 1:
							print("    lost: %s st=%s t=%.2f dx=%.2f yaw=%.2f pelvis=%.0f chest=%.0f head=%.0f shock=%.2f dodge=%s" % [f.name, Fighter.STATE_NAMES[f.state], f._state_time, f.opponent.rig.com.x - f.rig.com.x, f.facing_yaw, rad_to_deg(f.rig.rot[0].get_euler().y), rad_to_deg(f.rig.rot[2].get_euler().y), rad_to_deg(f.rig.rot[4].get_euler().y), f.shock, f._dodge])
	groundless = falls.size() - 1
	check("never falls without being stunned", groundless == 0, str(falls))
	check("always looks at the opponent", lost_ticks < upright * 0.04, "%.1f%% of the time off" % (100.0 * lost_ticks / maxi(upright, 1)))
	check("stays on the fighting line", off_lane < 0.40, "%.2f m" % off_lane)


## Gestures at arm's length must land; from further away one has to walk in.
func reach() -> void:
	for kind: String in ["flick", "drag"]:
		var landed := 0
		var total := 0
		var speeds := ""
		for gap: float in ([0.58, 0.62, 0.66, 0.70] if kind == "flick" else [0.72, 0.80, 0.88, 0.96, 1.02]):
			for side in 2:
				await place(gap)
				a.intent.arm_active[side] = true
				a.intent.arm_offset[side] = Vector2.ZERO
				if true:
					var n := 7 if kind == "flick" else 14
					for i in n:
						a.intent.arm_offset[side] = Vector2(0.34, 0.09) * (1.0 if kind == "flick" else 1.75) * (i + 1.0) / n
						await get_tree().physics_frame
				if kind == "drag":
					await ticks(24)
				a.intent.arm_active[side] = false
				await ticks(50)
				total += 1
				var best := 0.0
				for h in _hits:
					if h.attacker == a:
						best = maxf(best, h.approach_speed)
				if best > 1.5:
					landed += 1
				speeds += " %.1f" % best
		check("%s lands" % kind, landed >= total - 1, "%d/%d  m/s:%s" % [landed, total, speeds])


## The same straight punch, dodged in every direction versus not dodged at all.
func dodge() -> void:
	var base := 0.0
	for d: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(0.7, -0.7)]:
		var got := 0.0
		var detail := ""
		for side in 2:
			await place(0.85)
			b.intent.arm_active = [true, true]
			b.intent.arm_offset = [Vector2(0.2, -0.55), Vector2(0.2, -0.55)]
			await secs(0.3)
			_hits.clear()
			b.intent.dodge = d
			await ticks(12)
			a.intent.arm_active[side] = true
			for i in 11:
				a.intent.arm_offset[side] = Vector2(0.50, 0.12) * (i + 1.0) / 11.0
				await get_tree().physics_frame
			a.intent.arm_active[side] = false
			await ticks(34)
			for h in _hits:
				if h.attacker == a and h.target in [Seg.HEAD, Seg.NECK] and h.approach_speed >= FightRules.MIN_STRIKE_SPEED:
					got += h.impulse
					detail += " %s>%s %.1fm/s %.1fNs head.y=%.2f" % [Seg.keys()[h.striker], Seg.keys()[h.target], h.approach_speed, h.impulse, h.point.y]
			b.intent.dodge = Vector2.ZERO
		if d == Vector2.ZERO:
			base = got
			check("undodged punches hit the head", base > 8.0, "%.1f N·s" % base)
		else:
			check("dodge %s avoids most of it" % d, got < base * (0.35 if d.x == 0.0 else 0.5), "%.1f N·s  state=%s%s" % [got, Fighter.STATE_NAMES[b.state], detail])


func swipe() -> void:
	await place(4.0)
	m.router.player = a
	var t := m.router.touch
	for spec: Array in [[Vector2(-70, 5), Vector2(-1, 0)], [Vector2(70, 0), Vector2(1, 0)], [Vector2(0, 70), Vector2(0, -1)], [Vector2(5, -70), Vector2(0, 1)]]:
		var at := Vector2(1000, 260)
		_finger(0, at, true)
		_slide(0, at, at + spec[0] * 0.5)
		_slide(0, at + spec[0] * 0.5, at + spec[0])
		await ticks(2)
		check("swipe %s" % spec[0], a.intent.dodge.is_equal_approx(spec[1]) and not a.intent.guard, str(a.intent.dodge))
		_finger(0, at, false)
		await secs(0.5)
		check("dodge ends", a.intent.dodge == Vector2.ZERO)
	_finger(0, Vector2(1000, 260), true)
	await secs(0.2)
	check("holding still guards", a.intent.guard and a.intent.dodge == Vector2.ZERO)
	_finger(0, Vector2.ZERO, false)
	await ticks(3)
	check("lifting drops the guard", not a.intent.guard)
	# A bare tap is not a punch.
	_finger(1, t.centers[TouchInput.Role.ARM_R], true)
	await ticks(5)
	_finger(1, t.centers[TouchInput.Role.ARM_R], false)
	var far := 0.0
	for i in 30:
		await get_tree().physics_frame
		far = maxf(far, a.arms.offset[1].length())
	check("a bare tap does not throw a punch", far < 0.03, "%.2f" % far)



## Finger-drawn strikes of every kind: they must land square on the head, not graze it.
func guided() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var total := 0
	var head := 0
	var clean := 0
	var missed := 0
	for i in 48:
		await place(rng.randf_range(0.66, 0.92))
		b.intent.arm_active = [true, true]
		b.intent.arm_offset = [Vector2(0.2, -0.5), Vector2(0.2, -0.5)]
		await secs(0.25)
		_hits.clear()
		var side := i % 2
		var windup := Vector2(-rng.randf_range(0.0, 0.3), rng.randf_range(-0.15, 0.1))
		var end := Vector2(rng.randf_range(0.42, 0.62), rng.randf_range(0.08, 0.24))
		await draw_path(a, side, [windup, end], [0.16, rng.randf_range(0.06, 0.2)])
		await ticks(26)
		release(a, side)
		await ticks(8)
		total += 1
		var best: HitEvent = null
		for h in _hits:
			if h.attacker == a and h.target in [Seg.HEAD, Seg.NECK] and (best == null or h.impulse > best.impulse):
				best = h
		if best == null:
			missed += 1
			continue
		head += 1
		# Height is the player's choice; sideways misses would be the game's fault.
		# Punches loaded from behind come around like hooks and may land on the side.
		if best.approach_speed > 2.0 and (absf(best.normal.z) < 0.75 or windup.x < -0.12):
			clean += 1
	print("  head=%d clean=%d missed=%d of %d" % [head, clean, missed, total])
	check("guided strikes reach the head", head >= total * 0.9, "%d/%d" % [head, total])
	check("they do not slide off sideways", clean >= total * 0.65, "%d/%d" % [clean, total])


## Whole fights of the real game, computer against computer: every format must reach a
## result, last a sensible time, and get harder with the level.
func ladder_more() -> void:
	await ladder([[1, 7]])


func ladder_last() -> void:
	await ladder([[2, 7]])


## One long fight each, so that they can run side by side. The margin is printed.
func ladder_hard() -> void:
	await ladder([[0, 26]])


func ladder(specs := [[0, 2]]) -> void:
	m.queue_free()
	await get_tree().process_frame
	a = null
	b = null
	var margin: Array[float] = []
	for spec: Array in specs:
		var g: GameFlow = load("res://scenes/main.tscn").instantiate()
		g.persist = false
		add_child(g)
		g.picks = [4, 3]
		g.gore = 2
		g._stage_free()
		g._begin(spec[0], spec[1])
		g.match_node.brain._rng.seed = 100
		g.demo._rng.seed = 200
		g.demo.level = 6             # A decent human.
		# Against a beginner, somebody who plays the way people do: two computers of nearly
		# the same level would only toss a coin.
		var bot: HumanBot = null
		if spec == [0, 2]:
			bot = HumanBot.new()
			bot.rules = g.rules
			bot.good = 0.7
			bot.rng.seed = 200
		var ticks_played := 0
		for t in 60000:
			await get_tree().physics_frame
			if g.page == GameFlow.Page.RESULT:
				break
			var on := not g._busy
			ticks_played += 1 if on else 0
			g.match_node.router.enabled = false
			g.demo.fighter = g.match_node.player if on and bot == null else null
			g.demo.mode = OpponentBrain.Mode.SKILLED
			if bot and on:
				bot.f = g.match_node.player
				bot.step(1.0 / Engine.physics_ticks_per_second)
		var label: String = GameFlow.FORMATS[spec[0]].name
		check("%s, level %d finishes" % [label, spec[1]], g.page == GameFlow.Page.RESULT)
		print("  %s level %d: %s in round %d after %d s, health %.0f-%.0f, score %d-%d, landed %d-%d, stains %d" % [label, spec[1],
			"won" if g.result_won else "lost", g.round_number, ticks_played / 120, g.rules.health[0], g.rules.health[1], g.scores[0], g.scores[1],
			g.rules.landed[0], g.rules.landed[1], g.blood._stain_count])
		if spec[0] == 0:
			margin.append(g.rules.health[0] - g.rules.health[1])
		check("the floor is stained", g.blood._stain_count > 10, str(g.blood._stain_count))
		var won := g.result_won
		get_tree().paused = false
		Engine.time_scale = 1.0
		g.queue_free()
		await get_tree().process_frame
		# A decent player beats a beginner and does not beat a merciless man.
		if spec == [0, 2]:
			check("a beginner can be beaten", won, str(margin))
		elif spec == [0, 26]:
			check("a merciless man cannot, not like this", margin[0] < 0.0, str(margin))


## Survival in the Colosseum, computer against computer: bare hands, things from the sky,
## no armour, bodies of every size, and somebody always dies.
func gladiators_more() -> void:
	await gladiators(2)


func gladiators_deep() -> void:
	await gladiators(4)


func gladiators_last() -> void:
	await gladiators(6)


func gladiators(first := 0) -> void:
	m.queue_free()
	await get_tree().process_frame
	a = null
	b = null
	var total := {thrown = 0, taken = 0, broken = 0, stone = 0, cut = 0, inside = 0, limb = 0}
	for round_no in range(first, first + 2):
		var g: GameFlow = load("res://scenes/main.tscn").instantiate()
		g.persist = false
		add_child(g)
		g.gore = 2
		g.blood.level = 2
		# From the first man to the giants, with what the hero has by then.
		var depth: int = [0, 4, 7, 14, 2, 9, 12, 19][round_no]
		g.story.best = depth
		g.story.run = {depth = depth, health = 100.0, gifts = [], seed = 11 + round_no * 5, owed = false}
		for k in depth:
			g.story.stats[Story.GROWS[k % 4]] = mini(g.story.stats[Story.GROWS[k % 4]] + 1, 10)
			g.story.run.gifts.append(["pugni", "pelle", "gambe", "polmoni"][k % 4])
		g.drops.thrown.connect(func(_s: String) -> void: total.thrown += 1)
		g.drops.taken.connect(func(_w: int, _id: String) -> void: total.taken += 1)
		g.drops.broken.connect(func(_w: int, _id: String) -> void: total.broken += 1)
		g.rules.stoned.connect(func(_w: int, _h: HitEvent) -> void: total.stone += 1)
		g.blades.opened.connect(func(_h: HitEvent, _v: int, _q: float) -> void: total.cut += 1)
		g.blades.impaled.connect(func(_h: HitEvent, _v: int, _q: float) -> void: total.inside += 1)
		g.blades.crushed.connect(func(_h: HitEvent, _v: int, _q: float) -> void: total.cut += 1)
		g.blades.severed.connect(func(_v: int, _s: int, _h: HitEvent) -> void: total.limb += 1)
		g.colosseum_fight()
		g.drops._rng.seed = 7 + round_no
		g.match_node.brain._rng.seed = 40 + round_no
		g.demo._rng.seed = 90 + round_no
		g.demo.level = 6 + depth
		var foe := g.arena_foe
		var played := 0
		var spread := 0.0
		var wide := 0
		var where := ""
		var plated := false
		while g.page != GameFlow.Page.RESULT and played < Engine.physics_ticks_per_second * 220:
			await get_tree().physics_frame
			if g.page != GameFlow.Page.FIGHT:
				break
			var on := not g._busy
			played += int(on)
			g.match_node.router.enabled = false
			g.demo.fighter = g.match_node.player if on else null
			g.demo.mode = OpponentBrain.Mode.SKILLED
			g.demo.greed = 0.7
			g.demo.tempt(g.drops.prize())
			if on and played == Engine.physics_ticks_per_second * 4:
				g.drops.throw(["sasso", "gladio", "mazza", "sica"][round_no % 4])
			for f: Fighter in [g.match_node.player, g.match_node.opponent]:
				plated = plated or f.gear != null and f.gear.kit.size() > 1
				for s in range(1, Seg.COUNT):
					if not f.rig.is_lost(s):
						var gap := f.rig.joint_position(s).distance_to(f.rig.joint_position_from_parent(s))
						if gap > spread:
							spread = gap
							where = "%s of %d at %d (state %d)" % [Seg.keys()[s], f.team, played, f.state]
						wide += int(gap > 0.05)
		print("  %d %s, %s: %s after %d s, health %.0f-%.0f, joints %.0f mm, landed %d-%d, %s" % [depth + 1, foe.name, foe.title, "won" if g.result_won else "lost",
			played / Engine.physics_ticks_per_second, g.rules.health[0], g.rules.health[1], spread * 1000.0, g.rules.landed[0], g.rules.landed[1], total])
		check("fight %d finishes" % round_no, g.page == GameFlow.Page.RESULT)
		check("fight %d: bodies hold together" % round_no, spread < 0.10, "%.0f mm %s, %d ticks over 5 cm" % [spread * 1000.0, where, wide])
		check("fight %d: nobody wears armour" % round_no, not plated)
		check("fight %d: the run goes on or ends" % round_no, g.story.run.depth == (depth + 1 if g.result_won else 0) and g.story.best == (depth + 1 if g.result_won else depth), str(g.story.run))
		get_tree().paused = false
		Engine.time_scale = 1.0
		g.queue_free()
		await get_tree().process_frame
	check("things fall from the sky", total.thrown >= 2, str(total))
	check("somebody picks them up", total.taken >= 1, str(total))
	check("they are used", total.stone + total.cut > 0, str(total))
	check("limbs are rare", total.limb <= 2, str(total.limb))


## Nothing the player has won may ever be lost.
func saves() -> void:
	var name := "test_%d" % OS.get_process_id()
	var path := "user://%s.json" % name
	var c := Career.new()
	c.persist = false
	c.start(4, Roster.build(4))
	_night(c, true)
	_night(c, false)
	c.train(1)
	check("a save is written", SaveStore.write(name, c.to_dict()))
	var d := Career.new()
	d.from_dict(SaveStore.read(name))
	check("a career comes back identical", JSON.stringify(d.to_dict()) == JSON.stringify(c.to_dict()), JSON.stringify(d.to_dict()).left(90))
	SaveStore.write(name, c.to_dict())
	var broken := FileAccess.open(path, FileAccess.WRITE)
	broken.store_string("{\"time\": 99999")
	broken.close()
	d.from_dict(SaveStore.read(name))
	check("a broken file falls back to the copy", d.wins == 1 and d.step == c.step and d.money == c.money)
	for p: String in [path, path + ".old", path + ".new"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	check("nothing saved, nothing read", SaveStore.read(name).is_empty())
	# Codes.
	var code := SaveStore.to_code("career", c.to_dict())
	var back := SaveStore.from_code("  " + code.insert(40, "\n") + " ")
	d = Career.new()
	d.from_dict(back.data)
	check("a code brings everything back", back.kind == "career" and JSON.stringify(d.to_dict()) == JSON.stringify(c.to_dict()), "%d characters" % code.length())
	var wrong := code.substr(0, 60) + ("A" if code[60] != "A" else "B") + code.substr(61)
	check("a wrong letter is noticed", SaveStore.from_code(wrong).is_empty() and SaveStore.from_code("ciao").is_empty() and SaveStore.from_code("").is_empty())
	d.from_dict({active = true, base = 999, rank = -5, stats = [99, "x", 3, 3], outfit = {skin = 400, hair = -9, top = 77, mask = 3}, belts = [7, 1, 1], met = {a = 3}})
	check("absurd values are put right", d.base < Roster.FIGHTERS.size() and d.stats[0] == 12 and d.outfit.skin < Build.SKINS.size() and d.titles == ["europa|1"] and d.build().mask == 0)
	d.from_dict({active = true, base = 11, origin = "gelo", act = 40, league = "luna", table = {luna = [1], acl = [0, 99, "x"]}, titles = ["acl|7", "acl|1", 4], queue = ["meet:9", "event:nulla", "arrive:x:3", 8], coach = "nessuno", manager = "", next = {health = -900, foe = 99}, offers = [{league = "acl"}, 3], deal = 7, edge = 50, rival_score = "x"})
	check("an impossible story too", d.act == 2 and d.league == "" and d.titles == ["acl|1"] and d.coach == "zima" and d.manager == "mila" and d.next.health == -40.0 and d.edge == 1.5 and d.offers.is_empty() and JSON.stringify(d.table) == '{"acl":[0,11,0]}', str([d.act, d.league, d.titles, d.coach, d.manager, d.next, d.edge, d.offers]))
	check("and it goes on from there", d.scene().get("who", "") == "zub" and d.needs_deal() and d.proposals().size() >= 2, str([d.scene(), d.left, d.proposals().size()]))
	# Careers of the version before had ranks, no story.
	d.from_dict({active = true, base = 11, weight = 1, rank = 8, wins = 4, losses = 1, stats = [7, 6, 5, 5]})
	check("an old beginner meets his story", d.origin == "marciapiede" and d.act == 0 and d.step == 2 and d.wins == 4 and d.stats == [7, 6, 5, 5] and d.moved and str(d.queue[0]) == "intro:0")
	d.from_dict({active = true, base = 3, weight = 2, rank = 0, belts = [1, 2], wins = 30, stats = [11, 11, 11, 11]})
	check("an old champion keeps his belts", d.licensed() and d.rank == 0 and d.titles == ["europa|1", "europa|2"] and d.left == 3 and d.bouts().any(func(b: Dictionary) -> bool: return b.kind == "final"))
	BodyMesh.create(Roster.profile(d.entry(), d.stats), d.build(), null)
	# The arena: a run is one life, records are for ever.
	var s := Story.new()
	s.persist = false
	check("he starts a slave with nothing", s.rank().name == "Schiavo" and s.run.depth == 0 and s.starts() == [0])
	var ranks := {}
	var kinds := {}
	for k in 50:
		var foe := s.foe()
		kinds[foe.title] = true
		check_quiet(Gladiators.is_giant(k) == Gladiators.GIANTS.any(func(g: Dictionary) -> bool: return g.id == foe.id))
		var offers := s.offers()
		check_quiet(offers.size() == Gladiators.CHOICES and offers.all(func(id: String) -> bool: return offers.count(id) == 1))
		check_quiet(s.won(60.0).stat >= 0)
		check_quiet(s.owed() == (2 if Gladiators.is_giant(k) else 1))
		while s.owed() > 0:
			s.take(s.offers()[k % Gladiators.CHOICES])
		s.take("pugni")                 # One gift each time, two for a giant, and no more.
		ranks[s.rank().name] = true
	check("every man is a different one", kinds.size() == Gladiators.KINDS.size() + Gladiators.GIANTS.size(), "%d kinds" % kinds.size())
	check("a new name at each step", ranks.keys() == Gladiators.RANKS.slice(0, 9).map(func(r: Dictionary) -> String: return r.name), str(ranks.keys()))
	for id: String in Gladiators.GIFTS:
		check_quiet(s.run.gifts.count(id) <= int(Gladiators.GIFTS[id].get("most", 999)) and not Gladiators.GIFTS[id].has("next") or not id in s.run.gifts)
	check("one gift for each man, two for a giant", s.run.gifts.size() <= 60 and s.run.owed == 0, str(s.run.gifts.size()))
	var again := Story.new()
	again.persist = false
	again.from_dict(SaveStore.from_code(SaveStore.to_code("story", s.to_dict())).data)
	check("the run comes back identical", JSON.stringify(again.to_dict()) == JSON.stringify(s.to_dict()))
	check("the same man is waiting", again.foe().name == s.foe().name and again.foe().title == s.foe().title)
	var strength: Array = s.stats.duplicate()
	check("death ends the run, not what was learned", s.died() == 50 and s.run.depth == 0 and s.run.gifts.is_empty() and s.best == 50 and s.stats == strength)
	s.begin(15)
	check("he may start from a door already open", s.run.depth == 15 and s.starts() == range(0, 51, 5) and s.run.gifts.size() == 9)
	s.begin(400)
	check("but not further", s.run.depth == 50)
	again.from_dict({step = 7, stats = [6, 5, 5, 6], wins = 9, owned = ["spada laser", "gladio", "sasso"], worn = {arma = "elmo", elmo = "gladio"}})
	check("a story of the first version keeps its record", again.best == 7 and again.stats == [6, 5, 5, 6] and again.wins == 9 and again.owned == ["rudis", "gladio", "sasso"] and again.run.depth == 0, str(again.owned))
	s.look = {hair = 4, skin = 3, bottom_color = 7}
	again.from_dict(SaveStore.from_code(SaveStore.to_code("story", s.to_dict())).data)
	var dressed := Gladiators.build(again.hero())
	check("his looks are kept", dressed.hair == 4 and dressed.skin == 3 and dressed.bottom_color == 7 and dressed.top == 0 and dressed.barefoot)
	again.from_dict({look = {hair = 99, top = 3, barefoot = false, muscle = 1.0, skin = "blu"}})
	dressed = Gladiators.build(again.hero())
	check("chest and feet stay bare, strength is not for sale", dressed.top == 0 and dressed.barefoot and dressed.muscle < 0.6 and dressed.hair == Build.HAIRS.size() - 1, str(again.look))
	again.from_dict({best = 3, run = {depth = 90, health = -4, gifts = ["pugni", "oro", 7, "ristoro"], seed = "x"}})
	check("absurd runs are put right", again.run.depth == 3 and again.run.health == 1.0 and again.run.gifts == ["pugni"], str(again.run))
	# Changing clothes many times leaves the man as he was.
	await place(2.0)
	var heavy := a.rig.segments[Seg.HAND_R].mass
	var quick := a.profile.quickness
	for k in 6:
		Gear.arm(a, {arma = ["ascia", "gladio", "sica"][k % 3], scudo = ["scutum", "", "parma"][k % 3], corazza = "corazza"})
	a.gear.strip()
	check("weights are given back", absf(a.rig.segments[Seg.HAND_R].mass - heavy) < 0.001 and is_equal_approx(a.profile.quickness, quick) and a.rig.bodies[Seg.HAND_R].get_shape_owners().size() == 1)


## One career fight, without fighting it.
func _night(c: Career, won: bool, which := 0, facts := {}) -> Dictionary:
	var able := c.bouts()
	var f := {left = 60.0, rounds = 1, ko = won, perfects = 1, kicks = 0.0, body = 0.1, downs = 0, with = 2, bonus = false}
	f.merge(facts, true)
	return c.close(able[mini(which, able.size() - 1)], won, f)


func _raw(base := 4, heavy := -1) -> Career:
	var c := Career.new()
	c.persist = false
	c.start(base, Roster.build(base), heavy)
	return c


## Career rules, no graphics involved.
func career() -> void:
	seed(3)
	var c := _raw()
	check("starts raw, in the street", c.outfit["muscle"] <= 0.34 and c.points == 2 and not c.licensed() and c.here() in ["strada", "messico", "russia"])
	var before: float = c.outfit["muscle"]
	c.train(3)
	check("weights build muscle", c.outfit["muscle"] > before and c.points == 1)
	var fat: float = c.outfit["fat"]
	c.points = 3
	c.train(2, 2)
	check("running burns fat", c.outfit["fat"] < fat)
	var wind: int = c.stats[2]
	c.train(2, 0)
	check("a lazy session is only a part of a step", c.stats[2] == wind and c.xp[2] == 40)
	c.train(2, 3)
	check("a perfect one is more than a step", c.stats[2] == wind + 1 and c.xp[2] == 90)
	# Two men to choose from: the harder one pays more.
	var able := c.bouts()
	check("there is a choice, and it has a price", able.size() == 2 and able[1].purse > able[0].purse and able[1].level > able[0].level and able[0].foe.name != able[1].foe.name)
	var foe: String = able[0].foe.name
	var paid := _night(c, false)
	check("who loses down there gets nothing", paid.money == 0 and c.money == 0 and c.step == 0 and c.history(foe) == [0, 1])
	c.queue.clear()
	paid = _night(c, true)
	check("who wins is paid", paid.money > 0 and c.money == paid.money and c.step == 1 and c.kos == 1 and c.fame > 0)
	check("he remembers what beat him", c.grudge(foe) == 2 and c.grudge("nobody") == -1)
	# He is measured by how he wins.
	var easy := _raw()
	var hard := _raw()
	var level: int = easy.bouts()[0].level
	for i in 3:
		_night(easy, true, 0, {left = 95.0})
		_night(hard, false)
	check("whoever walks through them meets better ones", easy.edge > 0.5 and hard.edge < -0.2, "%.2f %.2f" % [easy.edge, hard.edge])
	check("whoever falls gets a hand", hard.bouts()[0].level < level, "%d %d" % [hard.bouts()[0].level, level])
	# Contracts.
	c = _raw(11)
	c.act = 2
	c.manager = "sal"
	c.fame = 60
	c.queue.clear()
	var offers := c.proposals().duplicate(true)
	check("three leagues on the table", offers.size() == 3 and c.needs_deal() and c.bouts().is_empty())
	check("the same tomorrow", JSON.stringify(c.proposals()) == JSON.stringify(offers))
	var said := {}
	for i in 60:
		seed(i)
		c.offers = offers.duplicate(true)
		said[c.haggle(0)] = true
	check("asking for more may go well, badly or nowhere", said.size() == 3, str(said.keys()))
	c.offers = offers.duplicate(true)
	c.offers[0].clause = "tutto"
	c.sign_deal(0)
	c.queue.clear()
	check("signed", c.league == offers[0].league and c.left == offers[0].fights and c.rank == 11 and c.bouts().size() == 2)
	check("all or nothing means nothing", _night(c, false).money == 0)
	var purse: int = c.money
	paid = _night(c, true)
	check("the manager takes his part", c.rank == 10 and paid.cut > 0 and c.money == purse + paid.money)
	c.left = 50
	while c.rank > 0:
		_night(c, true)
	check("the belt", c.has_title(c.league, 1) and c.bouts()[0].kind == "defence")
	var man: String = c.bouts()[0].foe.name
	_night(c, true)
	check("a champion has challengers, always new", c.defences == 1 and c.bouts()[0].foe.name != man)
	c.set_weight(2)
	check("another weight, another ladder", c.rank == 11 and c.titles.size() == 1)
	c.set_weight(1)
	check("and back", c.rank == 0)
	_night(c, false)
	check("a belt can be lost, not forgotten", c.rank == 1 and c.titles.size() == 1)
	# Whoever stands at the corner is felt in the fight.
	for id: String in People.COACHES:
		var rules := FightRules.new()
		var plain := JSON.stringify([rules.effort, rules.craft, rules.guarded, rules.agility, rules.counter_time, rules.rhythm, rules.mend])
		c.coach = id
		c.arm(rules)
		check_quiet(plain != JSON.stringify([rules.effort, rules.craft, rules.guarded, rules.agility, rules.counter_time, rules.rhythm, rules.mend]))
		rules.free()
	c.money = 100
	check("a trainer has a price", not c.hire("ada") and c.coach != "zurda")


## Every story, walked to the end more than once, with whatever happens on the way.
func career_road() -> void:
	var events := {}
	var foes := {}
	var broken := []
	var longest := 0
	var origins := {}
	for id: String in Saga.ORIGINS:
		for turn in 6:
			seed(100 + turn)
			var c := Career.new()
			c.persist = false
			c.start(11, Roster.build(11), turn % 3)
			c.queue.clear()
			c.seen.clear()
			c._begin_story(id)
			var stages := {}
			var nights := 0
			var told := 0
			while not c.legend and nights < 140:
				for guard_ in 30:
					var s := c.scene()
					if s.is_empty():
						break
					told += 1
					check_quiet(not "{" in s.say and Circuits.PLACES.has(s.place) and (s.who == "" or not People.find(s.who).is_empty()))
					if str(c.queue[0]).begins_with("event"):
						events[c.queue[0]] = true
					var reply := c.answer(randi() % s.choices.size() if s.has("choices") else -1)
					check_quiet(reply.is_empty() != s.has("choices") and not "{" in str(reply.get("say", "")))
				if c.needs_deal() and not c.ready_for_last():
					var list := c.proposals()
					check_quiet(list.size() >= 2 and list.all(func(o: Dictionary) -> bool: return c.fame >= int(Circuits.PLACES[o.league].needs) and o.purse > 0))
					if randf() < 0.4:
						c.haggle(0)
					c.sign_deal(randi() % c.proposals().size())
					continue
				stages[c.here()] = true
				var able := c.bouts()
				if able.is_empty():
					check("%s: somebody to fight" % id, false, str([c.act, c.step, c.left, c.league]))
					break
				var which := randi() % able.size()
				var b: Dictionary = able[which]
				check_quiet(b.level >= 1 and b.purse > 0 and b.foe.stats.size() == 4 and Temper.KINDS.has(b.foe.temper) and b.arena in Arena.IDS and b.foe.name != c.entry().name)
				check_quiet(c.task(b).has("id") and not (b.boxing and c.task(b).id == "kicks"))
				foes[b.foe.name] = true
				_night(c, randf() < 0.80, which, {ko = randf() < 0.5, left = randf_range(15, 95), rounds = randi_range(1, 3), kicks = randf() * 0.4, body = randf() * 0.5, perfects = randi() % 5})
				nights += 1
				if nights % 9 == 0:            # Closing and opening the game changes nothing.
					var again := Career.new()
					again.persist = false
					again.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
					for key in Career.KEYS:
						if not key in broken and JSON.stringify(again.get(key)) != JSON.stringify(c.get(key)) and not (c.get(key) is float and is_equal_approx(again.get(key), c.get(key))):
							broken.append(key)
							check("a save half way keeps %s" % key, false, "%s | %s" % [again.get(key), c.get(key)])
			longest = maxi(longest, nights)
			origins[id] = maxi(int(origins.get(id, 0)), nights)
			check_quiet(stages.size() >= Saga.ORIGINS[id].route.size())
			if not c.legend or c.queue.is_empty():
				check("%s ends" % id, false, "%d nights, %s" % [nights, c.titles])
			else:
				# And after the end it goes on.
				c.answer(-1)
				for more in 12:
					while not c.scene().is_empty():
						c.answer(0)
					if c.needs_deal():
						c.sign_deal(0)
					_night(c, randf() < 0.8)
				check_quiet(c.bouts().size() > 0 or c.needs_deal())
	check("every story ends, and goes on", true, str(origins))
	check("many different men on the road", foes.size() > 120, str(foes.size()))
	check("nearly everything that may happen happens", events.size() >= Saga.EVENTS.size() - 3, "%d of %d" % [events.size(), Saga.EVENTS.size()])
	var friends := {}
	for who: String in ["Gabriele D.", "Flavio C.", "Maser B.", "Mattia T."]:
		friends[Saga.origin_for(who, [], 5)] = true
	check("the four friends live four different lives", friends.size() == 4)
	var names := {}
	for league in Circuits.LEAGUES:
		for w in 3:
			var here := {}
			var tempers_ := {}
			for at in 11:
				var man := Rivals.ranked(league, w, at)
				here[man.name] = true
				tempers_[man.temper] = true
				names[man.name] = true
			check_quiet(here.size() == 11 and tempers_.size() >= 8)
	check("ladders are full of different people", names.size() >= 130, str(names.size()))
	check("same ladder every time", Rivals.ranked("acl", 1, 5) == Rivals.ranked("acl", 1, 5) and Rivals.ranked("acl", 1, 5).name != Rivals.ranked("acl", 1, 5, 1).name)


## Three classes, three bodies: always lean, a statue, full.
func weights() -> void:
	var raw := []
	var done := []
	for w in 3:
		var o := {}
		Physique.shape(o, w, [2, 2, 2, 2])
		raw.append(o)
		o = {}
		Physique.shape(o, w, [12, 12, 12, 12])
		done.append(o)
		check("%s: training shows" % Roster.CLASSES[w], Physique.progress(done[w], w) > 0.99 and Physique.progress(raw[w], w) < 0.01 and done[w].muscle > raw[w].muscle and done[w].fat < raw[w].fat)
	check("the light one stays lean", done[0].muscle < raw[2].muscle and done[0].fat == 0.0 and done[0].tone == 1.0)
	check("the middle one becomes a statue", done[1].muscle == 1.0 and done[1].fat == 0.0 and Physique.rate(done[1], 1) == "Statua greca")
	check("the heavy one stays full", done[2].muscle > 1.2 and done[2].fat > 0.3)
	var c := _raw(11, 0)
	var p := [c.profile()]
	for w in [1, 2]:
		c.set_weight(w)
		p.append(c.profile())
	check("weight, speed and power follow", p[0].total_mass < p[1].total_mass and p[1].total_mass < p[2].total_mass and p[0].quickness > p[1].quickness and p[1].quickness > p[2].quickness and p[0].power < p[1].power and p[1].power < p[2].power)
	# The three of them stand, walk and hit.
	for w in 3:
		c.set_weight(w)
		m.set_fighters(c.profile(), BodyProfile.new(), c.build(), Build.new())
		m.router.player = null
		a = m.player
		b = m.opponent
		await place(0.76)
		_hits.clear()
		await draw_path(a, 1, [Vector2(-0.26, 0.0), Vector2(0.86, 0.13)], [0.14, 0.10])
		await ticks(30)
		release(a, 1)
		await secs(0.6)
		check("%s: he hits and stands" % Roster.CLASSES[w], a.state == Fighter.State.STABLE and _hits.any(func(h: HitEvent) -> bool: return h.attacker == a), "%s %s" % [a.state, _hits.map(func(h: HitEvent) -> int: return h.striker)])


## With his back to the wall, against somebody who hits him every time he gets up.
func corner_trap() -> void:
	var rules := FightRules.new()
	add_child(rules)
	rules.bind(m)
	var falls_ := 0
	var shoves := [0]
	rules.shoved.connect(func(_w: int) -> void: shoves[0] += 1)
	for k in 3:
		seed(k)
		await place(1.0)
		var wall := Arena.limit - 0.55
		a.spawn_x = wall - 0.95
		b.spawn_x = wall
		a.reset()
		b.reset()
		rules.start_round()
		rules.reset_stats()
		rules.active = true
		await ticks(20)
		for i in 200:
			b.shock = 1.0
			await get_tree().physics_frame
			if b.state >= Fighter.State.FALLING:
				break
		for i in Engine.physics_ticks_per_second * 9:
			await get_tree().physics_frame
			rules.health = [100.0, 40.0]
			rules.stamina = [1.0, 1.0]
			# One loaded right hand after another, as soon as he stands.
			var t := i % 90
			var close := absf(b.rig.com.x - a.rig.com.x) < 1.15
			a.intent.move.x = signf(b.rig.com.x - a.rig.com.x) * (1.0 if not close else 0.0)
			a.intent.arm_active[1] = b.state < Fighter.State.FALLING
			a.intent.arm_offset[1] = Vector2(-0.40 if t < 60 else 0.70, 0.12) * Vector2(signf(b.rig.com.x - a.rig.com.x), 1.0)
		a.intent.clear()
		falls_ += rules.falls[1]
	check("he makes himself room", shoves[0] >= 2, str(shoves[0]))
	check("one blow does not put him down each time", falls_ <= 7, "%d falls in 27 seconds" % falls_)
	rules.queue_free()


## Ten different men, each complete, and a rival who remembers.
func tempers() -> void:
	for id: StringName in Temper.KINDS:
		var t: Dictionary = Temper.KINDS[id]
		check_quiet(t.love.size() == 9 and t.ways.size() == 3 and t.name != "" and Temper.WORDS.has(id))
		for moment: String in ["hello", "hurt", "ahead", "risen", "won", "lost"]:
			check_quiet(Temper.line(id, moment) != "")
	check("every temper is complete", true)
	var seen := {}
	for at in range(5, 11):
		seen[Rivals.ranked("acl", 1, at).temper] = true
		check_quiet(Rivals.ranked("acl", 1, at).temper != Rivals.ranked("acl", 1, at - 1).temper)
	check("the ladder is full of different characters", seen.size() >= 5, str(seen.keys()))
	var brain := m.brain
	brain.become(&"maestro", 2)
	check("he waits for the blow that beat him", brain.known(2) > brain.known(0) + 0.15)
	for i in 14:
		brain._habits[3] += 1.0
	check("and learns what keeps coming", brain.known(3) > 0.25, "%.2f" % brain.known(3))
	brain.become(&"picchiatore")
	check("a new man knows nothing", brain.known(3) < 0.05)
	# Against a clear, loaded punch a good evader is hit much less than a brawler.
	var hits := {}
	for id: StringName in [&"fantasma", &"picchiatore"]:
		hits[id] = 0
		for i in 14:
			await place(0.72)
			brain.level = 12
			brain.become(id)
			brain._rng.seed = 40 + i
			brain.mode = OpponentBrain.Mode.SKILLED
			brain.calm()
			brain._wait = 9.0
			_hits.clear()
			await draw_path(a, i % 2, [Vector2(-0.26, 0.0), Vector2(0.86, 0.13)], [0.12, 0.08])
			await ticks(12)
			release(a, i % 2)
			await ticks(14)
			brain.mode = OpponentBrain.Mode.PASSIVE
			brain.calm()
			hits[id] += int(_hits.any(func(h: HitEvent) -> bool: return h.attacker == a and h.target <= Seg.HEAD and h.approach_speed > 2.0))
	check("the ghost is harder to hit than the brawler", hits[&"fantasma"] < hits[&"picchiatore"] and hits[&"fantasma"] <= 7, str(hits))


## The four trainings, played well and then not played at all.
func training() -> void:
	m.queue_free()
	await get_tree().process_frame
	a = null
	b = null
	var g: GameFlow = load("res://scenes/main.tscn").instantiate()
	g.persist = false
	add_child(g)
	await get_tree().physics_frame
	g.career.start(11, Roster.build(11))
	g.career.queue.clear()
	var got := [-1, -1]
	g.gym.finished.connect(func(score: int, grade: int) -> void:
		got[0] = score
		got[1] = grade)
	for lazy in 2:
		for which in 4:
			g.career.points = 1
			g.career.xp = [0, 0, 0, 0]
			got[1] = -1
			g.train(which)
			var gym := g.gym
			var worst := 0
			var phase := 0.0
			var side := 0
			for t in 7000:
				await get_tree().physics_frame
				if got[1] >= 0:
					break
				g.match_node.router.enabled = false
				var me := g.match_node.player
				worst = maxi(worst, me.state)
				if lazy or gym._t < 0.1:
					continue
				match gym.id:
					&"bag":
						phase += 1.0 / Engine.physics_ticks_per_second
						if phase > 0.55:
							phase = 0.0
							side = 1 - side
						var to := Vector2(0.62, clampf(gym.SPOTS[gym._spot] - 1.50, -0.5, 0.2))
						var from := Vector2(-0.25, minf(to.y, 0.0) * 0.6)
						me.intent.arm_active = [false, false]
						me.intent.arm_active[side] = phase < 0.30
						me.intent.arm_offset[side] = from * minf(phase / 0.12, 1.0) if phase < 0.12 else from.lerp(to, minf((phase - 0.12) / 0.09, 1.0))
						me.intent.move.x = clampf((-0.24 - me.rig.com.x) * 4.0, -1.0, 1.0)
					&"mitts":
						var brain := g.match_node.brain
						me.intent.dodge = Vector2(-1, 0) if brain._time > brain._prepare - 0.05 else Vector2.ZERO
						me.intent.move.x = 0.0 if me.rig.com.x > -0.9 else 0.5
					&"rope":
						if gym._until_feet() > 0.0 and gym._until_feet() < 0.08 and gym._t - gym._hop > 0.3:
							gym._jump()
					&"squat":
						gym.held = gym._state == 0 or gym._state == 1 and gym._depth < gym._zone - 0.01
			var id: StringName = Career.TRAININGS[which].id
			if lazy:
				check("%s: doing nothing is worth nothing" % id, got[1] <= 0 or id == &"squat" and got[1] < 0, str(got))
			else:
				check("%s: well done, well graded" % id, got[1] >= 2, str(got))
				check("   on his feet all the time", worst < Fighter.State.FALLING)
			gym.stop()
			await secs(0.1)
			g.open_career()
			await ticks(2)
	check("sessions are counted", g.career.done[0] == 2 and g.career.done[3] == 1, str(g.career.done))
	g.queue_free()


## However he goes down, the arms must end where arms can be.
func falls() -> void:
	var ugly := 0
	var highest := 0.0
	var slowest := 0.0
	for k in 10:
		seed(k)
		await place(1.0)
		b.intent.guard = k % 3 == 0
		if k % 3 == 1:
			b.intent.arm_active[1] = true
			b.intent.arm_offset[1] = Vector2(0.45, 0.1)
		await ticks(24)
		b.auto_recover = false
		b.shock = 1.0
		b.drop(Vector3(1, 0, 0), k % 2 == 0)
		b.rig.bodies[Seg.HEAD].apply_central_impulse(Vector3(14 + 2 * (k % 4), [3, 10, -2][k % 3], [2, -6, 7, 0][k % 4]))
		var took := 0.0
		for i in 260:
			await get_tree().physics_frame
			if b.rig.com.y > 0.40:
				took = i / float(Engine.physics_ticks_per_second)
		b.intent.clear()
		slowest = maxf(slowest, took)
		for side in 2:
			var arm := Seg.UPPER_ARM_L + side * 3
			var rel := b.rig.rot[Seg.CHEST].transposed() * b.rig.rot[arm]
			var turn := (Basis(Quaternion(Vector3.DOWN, -rel.y)).transposed() * rel).get_rotation_quaternion()
			var twist := absf(rad_to_deg(wrapf(2.0 * atan2(turn.y, turn.w), -PI, PI)))
			var behind := rad_to_deg(asin(clampf(rel.y.x, -1.0, 1.0)))
			ugly += int(twist > 95.0 or behind > 60.0)
			highest = maxf(highest, b.rig.pos[arm + 2].y)
	b.auto_recover = true
	check("no arm is left twisted", ugly == 0, str(ugly))
	check("no hand is left in the air", highest < 0.48, "%.2f m" % highest)
	check("down in a moment, without floating", slowest < 1.6, "%.2f s" % slowest)


## Every look must build a clean mesh, quickly enough for a menu.
func bodies() -> void:
	var slowest := 0
	for i in Roster.FIGHTERS.size():
		for top in (range(Build.TOPS.size()) if i < 23 else [i % 7, (i * 3 + 2) % 7]):
			var b := Roster.build(i)
			b.top = top
			b.hands = top % 3
			b.barefoot = top % 2 == 0
			b.bottom = top % 3
			var t0 := Time.get_ticks_msec()
			var mesh := BodyMesh.create(Roster.profile(Roster.FIGHTERS[i], Roster.FIGHTERS[i].stats), b, null)
			slowest = maxi(slowest, Time.get_ticks_msec() - t0)
			var arrays := mesh.surface_get_arrays(0)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bad := 0
			for p in v:
				if not p.is_finite() or p.length() > 2.6:
					bad += 1
			if bad > 0:
				check("%s top %d is clean" % [Roster.FIGHTERS[i].name, top], false, "%d bad points of %d" % [bad, v.size()])
			if i == 0 and top == 2:
				print("  vertices: ", v.size())
	check("all looks build", true)
	# Left and right limbs must be shaded alike.
	var pair := BodyMesh.create(BodyProfile.new(), Build.new(), null).surface_get_arrays(0)
	var light := [0.0, 0.0]
	var count := [0, 0]
	var points: PackedVector3Array = pair[Mesh.ARRAY_VERTEX]
	var tints: PackedColorArray = pair[Mesh.ARRAY_COLOR]
	var outward := [0, 0]
	var dirs: PackedVector3Array = pair[Mesh.ARRAY_NORMAL]
	for i in points.size():
		if points[i].y > 1.0 and points[i].y < 1.4 and absf(points[i].z) > 0.19 + 0.02:
			var side := 0 if points[i].z < 0.0 else 1
			light[side] += tints[i].get_luminance()
			count[side] += 1
			outward[side] += 1 if dirs[i].z * points[i].z > 0.0 else 0
	check("both arms have the same shade", absf(light[0] / count[0] - light[1] / count[1]) < 0.01, "%.3f %.3f" % [light[0] / count[0], light[1] / count[1]])
	check("their surfaces face outward", outward[0] > count[0] * 0.95 and outward[1] > count[1] * 0.95, str(outward))
	check("fast enough", slowest < 900, "slowest %d ms" % slowest)
	# A wound painted on the simulated body must land where it was made.
	await place(2.0)
	var nose := a.rig.pos[Seg.HEAD] + a.rig.rot[Seg.HEAD] * Vector3(0.10, 0.0, 0.0)
	var uv := BodyMesh.atlas_uv(a.rig, Seg.HEAD, nose)
	check("the front of the head maps to the middle of the face", uv.distance_to(BodyMesh.HEAD.get_center()) < 0.04, str(uv))


func check_quiet(ok: bool) -> void:
	if not ok:
		check("a detail, line %d" % get_stack()[1].line if get_stack().size() > 1 else "a detail", false)


## The key skill: read the wind-up, dodge it, punish.
func counter() -> void:
	var rules := FightRules.new()
	add_child(rules)
	rules.bind(m)
	var perfect := [0]
	var dealt := []
	rules.perfect_dodge.connect(func(who: int) -> void:
		if who == 0:
			perfect[0] += 1)
	rules.damaged.connect(func(victim: int, amount: float, _hit: HitEvent, was_counter: bool) -> void:
		if victim == 1 and amount > 0.0:
			dealt.append([amount, was_counter]))
	for d: Vector2 in [Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1)]:
		await place(0.95)
		rules.start_round()
		rules.active = true
		perfect[0] = 0
		b.intent.arm_active[1] = true
		for i in 22:                       # Visible wind-up.
			b.intent.arm_offset[1] = Vector2(0.22 * i / 22.0, 0.0)
			await get_tree().physics_frame
			if i == 14:
				a.intent.dodge = d
		for i in 14:
			b.intent.arm_offset[1] = Vector2(lerpf(0.22, -0.44, i / 13.0), 0.1)
			await get_tree().physics_frame
		await ticks(16)
		b.intent.arm_active[1] = false
		a.intent.dodge = Vector2.ZERO
		await ticks(12)
		check("dodging %s on the wind-up is perfect" % d, perfect[0] == 1 and rules.health[0] >= 95.0, "perfect=%d health=%.0f" % [perfect[0], rules.health[0]])
		rules.active = false
	# No strike coming: no reward.
	await place(0.95)
	rules.start_round()
	rules.active = true
	perfect[0] = 0
	a.intent.dodge = Vector2(-1, 0)
	await ticks(40)
	a.intent.dodge = Vector2.ZERO
	await ticks(30)
	check("dodging nothing earns nothing", perfect[0] == 0)
	# Punching without pause empties the lungs and weakens the arms.
	await place(3.0)
	rules.start_round()
	for i in 14:
		a.intent.arm_active[i % 2] = true
		for k in 6:
			a.intent.arm_offset[i % 2] = Vector2(0.28, 0.08) * (k + 1.0) / 6.0
			await get_tree().physics_frame
		a.intent.arm_active[i % 2] = false
		await ticks(22)
	check("spamming exhausts", rules.stamina[0] < 0.25 and a.arms.vigor < 0.7, "%.2f" % rules.stamina[0])
	await secs(5.0)
	check("resting recovers", rules.stamina[0] > 0.9, "%.2f" % rules.stamina[0])
	rules.active = false


## The fist must follow the drawn line at any height, next to a real opponent, and
## pressing alone must not send it anywhere.
func free_aim() -> void:
	for side in 2:
		await place(0.95)
		var hand := Seg.HAND_L + side * 3
		var rest := a.rig.pos[hand] - a.rig.pos[Seg.CHEST]
		a.intent.arm_active[side] = true
		a.intent.arm_offset[side] = Vector2.ZERO
		await secs(0.6)
		var moved := a.rig.pos[hand] - a.rig.pos[Seg.CHEST] - rest
		check("holding still keeps arm %d still" % side, Vector2(moved.x, moved.y).length() < 0.05, str(moved))
		release(a, side)
		for y: float in [-0.40, -0.20, 0.0, 0.15, 0.35]:
			await place(2.5)           # Out of reach: nothing stops the fist.
			await draw_path(a, side, [Vector2(0.24, y)], [0.10])
			await ticks(20)
			var shoulder := a.rig.joint_position(Seg.UPPER_ARM_L + side * 3)
			var wanted := a.rig.pos[Seg.PELVIS].y + ArmController.REST[side].y + y
			var got := a.rig.pos[hand].y
			check("arm %d goes to height %+.2f" % [side, y], absf(got - wanted) < 0.07, "off by %.3f m" % (got - wanted))
	# Same gesture, three heights, opponent in range: different things get hit.
	var hit_at := []
	for y: float in [-0.42, -0.12, 0.17]:
		await place(0.76)
		b.intent.arm_active = [true, true]
		b.intent.arm_offset = [Vector2(0.2, -0.55), Vector2(0.2, -0.55)]
		await secs(0.4)
		_hits.clear()
		await draw_path(a, 1, [Vector2(0.54, y)], [0.10])
		await ticks(24)
		var first := -1
		for h in _hits:
			if h.attacker == a and first < 0:
				first = h.target
		hit_at.append(first)
	print("  low/mid/high first hit: ", hit_at.map(func(x: int) -> String: return Seg.keys()[x] if x >= 0 else "-"))
	check("low goes to the body, high to the head", not hit_at[0] in [Seg.HEAD, Seg.NECK] and hit_at[2] in [Seg.HEAD, Seg.NECK])


## The fist must do on screen what the finger does: same direction, same distance,
## nothing before it moves and nothing after it stops.
func follow() -> void:
	for side in 2:
		var hand := Seg.HAND_L + side * 3
		await place(3.2)
		await secs(0.5)
		# 1. Pressing moves nothing.
		var body := a.rig.pos[Seg.PELVIS]
		var start := a.rig.pos[hand] - body
		a.intent.arm_active[side] = true
		a.intent.arm_offset[side] = Vector2.ZERO
		var jump := 0.0
		for i in 60:
			await get_tree().physics_frame
			var d := a.rig.pos[hand] - a.rig.pos[Seg.PELVIS] - start
			jump = maxf(jump, Vector2(d.x, d.y).length())
		check("arm %d: pressing alone moves nothing" % side, jump < 0.03, "%.1f cm" % (jump * 100))
		# 2. Paths drawn slowly and quickly, compared point by point.
		for path: Array in [["line up", 0.6], ["circle slow", 1.6], ["circle fast", 0.6], ["zigzag", 1.4]]:
			var n := int(path[1] * Engine.physics_ticks_per_second)
			var worst := 0.0
			var total := 0.0
			var shape: String = path[0]
			for i in n:
				var t := (i + 1.0) / n
				var p := Vector2.ZERO
				if shape == "line up":
					p = Vector2(0.10, 0.25) * sin(t * PI)
				elif shape.begins_with("circle"):
					p = Vector2(0.10 - 0.10 * cos(t * TAU), 0.12 * sin(t * TAU))
				else:
					p = Vector2(0.18 * sin(t * PI), 0.12 * sin(t * TAU * 2.0))
				a.intent.arm_offset[side] = p
				await get_tree().physics_frame
				var d := a.rig.pos[hand] - a.rig.pos[Seg.PELVIS] - start
				var e := Vector2(d.x, d.y).distance_to(p)
				worst = maxf(worst, e)
				total += e
			check("arm %d follows %s" % [side, shape], total / n < 0.05 and worst < 0.11, "mean %.1f cm, worst %.1f cm" % [total / n * 100, worst * 100])
			a.intent.arm_offset[side] = Vector2.ZERO
			await secs(0.4)
		# 3. Stops where the finger stops, and the body does not walk by itself.
		for goal: Vector2 in [Vector2(0.15, 0.0), Vector2(0.22, 0.20), Vector2(0.15, -0.25), Vector2(-0.12, 0.0)]:
			for i in 24:
				a.intent.arm_offset[side] = goal * (i + 1.0) / 24.0
				await get_tree().physics_frame
			await secs(0.35)
			var d := a.rig.pos[hand] - a.rig.pos[Seg.PELVIS] - start
			check("arm %d stops at %s" % [side, goal], Vector2(d.x, d.y).distance_to(goal) < 0.035, "off %.1f cm" % (Vector2(d.x, d.y).distance_to(goal) * 100))
			a.intent.arm_offset[side] = Vector2.ZERO
			await secs(0.4)
		check("arm %d: the body stayed put" % side, absf(a.rig.pos[Seg.PELVIS].x - body.x) < 0.06, "%.1f cm" % ((a.rig.pos[Seg.PELVIS].x - body.x) * 100))
		release(a, side)


## Pulling the arm back to load a punch, as far as a thumb likes, then letting it go.
func loading() -> void:
	for side in 2:
		var hand := Seg.HAND_L + side * 3
		for goal: Vector2 in [Vector2(-0.2, 0.0), Vector2(-0.35, 0.0), Vector2(-0.50, 0.05), Vector2(-0.9, -0.1), Vector2(-0.4, 0.25), Vector2(-0.35, -0.3)]:
			await place(3.2)
			var rest := a.rig.pos[hand] - a.rig.pos[Seg.PELVIS]
			a.intent.arm_active[side] = true
			for i in 20:
				a.intent.arm_offset[side] = goal * (i + 1.0) / 20.0
				await get_tree().physics_frame
			await secs(0.45)
			var lo := Vector3.ONE * 9.0
			var hi := -lo
			for i in 40:
				await get_tree().physics_frame
				var q := a.rig.pos[hand] - a.rig.pos[Seg.PELVIS]
				lo = lo.min(q)
				hi = hi.max(q)
			var moved := (lo + hi) * 0.5 - rest
			var wanted := Vector2(maxf(goal.x, -0.50), goal.y)
			check("arm %d loads %s without shaking" % [side, goal], (hi - lo).length() < 0.03, "%.1f cm" % ((hi - lo).length() * 100))
			check("   and really goes there", moved.x < maxf(wanted.x, -0.44) + 0.09 and absf(moved.y - goal.y) < 0.09, "hand moved (%.2f, %.2f)" % [moved.x, moved.y])
			release(a, side)
	# The same punch, short or loaded, at the head and at the belly: loading must pay.
	var rules := FightRules.new()
	add_child(rules)
	rules.bind(m)
	var hurt := [0.0, ""]
	rules.damaged.connect(func(victim: int, amount: float, hit: HitEvent, _c: bool) -> void:
		if victim == 1:
			hurt[0] += amount
			hurt[1] += " " + Seg.keys()[hit.target])
	for height: Array in [["head", 0.16], ["belly", -0.29]]:
		var power := []
		for back: float in [0.0, -0.45]:
			hurt[0] = 0.0
			hurt[1] = ""
			for side in 2:
				await place(0.76)
				var away := Vector2(0.25, 0.1) if height[0] == "belly" else Vector2(0.2, -0.55)
				b.intent.arm_active = [true, true]
				b.intent.arm_offset = [away, away]
				await secs(0.3)
				rules.start_round()
				rules.active = true
				await draw_path(a, side, [Vector2(back, height[1] * 0.4), Vector2(0.55, height[1])], [0.22, 0.12 if back < 0.0 else 0.07])
				await ticks(30)
				release(a, side)
				rules.active = false
			power.append(hurt[0] * 0.5)
			print("  %s, wind-up %.2f: %.1f damage each,%s" % [height[0], back, hurt[0] * 0.5, hurt[1]])
		check("%s: loading a punch pays" % height[0], power[1] > power[0] * 1.3 and power[1] > 3.0)
	# The real chain: a thumb that swings far left and comes back to the button.
	await place(3.0)
	m.router.player = a
	var t := m.router.touch
	var at: Vector2 = t.centers[TouchInput.Role.ARM_R]
	_finger(0, at, true)
	for i in 30:
		_slide(0, at - Vector2(20.0 * i, 0), at - Vector2(20.0 * (i + 1), 0))
		await get_tree().physics_frame
	var far: float = a.intent.arm_offset[1].x
	for i in 8:
		_slide(0, at - Vector2(600.0 - 20.0 * i, 0), at - Vector2(600.0 - 20.0 * (i + 1), 0))
		await get_tree().physics_frame
	check("a wide pull stays pulled", far < -0.5 and a.intent.arm_offset[1].x > far + 0.2, "%.2f then %.2f" % [far, a.intent.arm_offset[1].x])
	_finger(0, at, false)


## What a real thumb does: wide, imprecise gestures on the real buttons. Each kind of
## punch must be possible, and the loaded ones must be worth the time they take.
func gestures() -> void:
	m.router.player = a
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var t := m.router.touch
	var worth := {}
	for g: Array in [["straight", Vector2(-30, 0), Vector2(230, -50), 5], ["loaded", Vector2(-240, -10), Vector2(230, -60), 5],
			["hook", Vector2(-220, -80), Vector2(220, -70), 5], ["uppercut", Vector2(-40, 130), Vector2(130, -200), 4], ["belly", Vector2(-150, 20), Vector2(230, 100), 5]]:
		var rules := FightRules.new()
		add_child(rules)
		rules.bind(m)
		var got := [0, 0.0]
		rules.damaged.connect(func(victim: int, amount: float, _h: HitEvent, _c: bool) -> void:
			if victim == 1 and amount > 0.0:
				got[0] += 1
				got[1] += amount)
		for rep in 6:
			await place(0.95)
			rules.start_round()
			rules.active = true
			var at: Vector2 = t.centers[TouchInput.Role.ARM_R if rep % 2 else TouchInput.Role.ARM_L]
			var p := at
			var back: Vector2 = at + g[1] + Vector2(rng.randf_range(-25, 25), rng.randf_range(-25, 25))
			var to: Vector2 = at + g[2] + Vector2(rng.randf_range(-35, 35), rng.randf_range(-30, 30))
			_finger(0, at, true)
			for leg: Array in [[at, back, 0.18], [back, back, 0.07], [back, to, 0.11]]:
				var n := int(leg[2] * Engine.physics_ticks_per_second)
				for i in n:
					var q: Vector2 = (leg[0] as Vector2).lerp(leg[1], (i + 1.0) / n)
					_slide(0, p, q)
					p = q
					await get_tree().physics_frame
			_finger(0, p, false)
			await secs(0.35)
		rules.active = false
		rules.queue_free()
		worth[g[0]] = got[1] / maxi(got[0], 1)
		check("a thumb can throw a %s" % g[0], got[0] >= g[3], "%d/6, %.1f damage each" % [got[0], worth[g[0]]])
	check("loading is worth it", worth["loaded"] > worth["straight"] * 2.0)


## Controls must never get in each other's way on a phone.
func crosstalk() -> void:
	await place(4.0)
	m.router.player = a
	var t := m.router.touch
	var R := TouchInput.Role
	var left: Vector2 = t.centers[R.ARM_L]
	var right: Vector2 = t.centers[R.ARM_R]
	var stick: Vector2 = t.centers[R.STICK]
	# Wind up the right arm over the left button, lift there, press again at once.
	_finger(0, right, true)
	_slide(0, right, left + Vector2(20, 0))
	await ticks(3)
	check("dragging over SX keeps DX", a.intent.arm_active[1] and not a.intent.arm_active[0])
	_finger(0, left, false)
	await ticks(4)
	_finger(1, right.lerp(left, 0.70), true)
	await ticks(3)
	check("a stray thumb still throws the right", a.intent.arm_active[1] and not a.intent.arm_active[0])
	_finger(1, right, false)
	await ticks(4)
	_finger(2, left, true)
	await ticks(3)
	check("SX itself is always the left", a.intent.arm_active[0] and not a.intent.arm_active[1])
	_finger(2, left, false)
	# The phone never reports that a finger was lifted.
	_finger(3, right, true)
	await ticks(3)
	_finger(4, right, true)
	await ticks(3)
	check("a ghost finger does not switch arm", a.intent.arm_active[1] and not a.intent.arm_active[0] and t.fingers.size() == 1)
	_finger(4, right, false)
	await ticks(3)
	check("and lets go", not a.intent.arm_active[1])
	_finger(5, stick, true)
	_finger(6, stick, true)
	_slide(6, stick, stick + Vector2(95, 0))
	await ticks(3)
	check("a ghost does not block walking", a.intent.move.x > 0.9)
	_slide(6, stick + Vector2(95, 0), stick + Vector2(400, 0))
	await ticks(3)
	check("the stick base stays put", t.stick_origin == stick and a.intent.move.x > 0.9)
	_slide(6, stick + Vector2(400, 0), stick - Vector2(60, 0))
	await ticks(3)
	check("and turns as soon as the thumb crosses it", a.intent.move.x < -0.4)
	_finger(6, stick, false)
	_finger(7, Vector2(60, 200), true)
	await ticks(3)
	check("no stick away from its place", t.fingers.is_empty() and a.intent.move == Vector2.ZERO)
	_finger(7, stick, false)
	# Around the buttons everything is a punch, never a dodge.
	for spot: Vector2 in [right + Vector2(100, 60), right + Vector2(0, 150), left - Vector2(110, 0), left + Vector2(0, 140)]:
		await secs(0.8)
		_finger(8, spot, true)
		_slide(8, spot, spot + Vector2(60, 0))
		await ticks(12)
		check("missing the button at %s is still a punch" % (spot - right), (a.intent.arm_active[0] or a.intent.arm_active[1]) and not a.intent.guard and a.intent.dodge == Vector2.ZERO)
		_finger(8, spot, false)
	# Browsers report nonsense as "relative" when two fingers move together.
	await secs(0.8)
	_finger(1, stick, true)
	_finger(2, right, true)
	for i in 10:
		for id in [1, 2]:
			var e := InputEventScreenDrag.new()
			e.index = id
			e.position = stick + Vector2(6.0 * i, 0) if id == 1 else right - Vector2(16.0 * i, 0)
			e.relative = Vector2(700, 90) * (1.0 if id == 1 else -1.0)
			get_viewport().push_input(e, true)
		await ticks(1)
	await ticks(2)
	var pulled := Platform.canvas_to_hand_metres(Vector2(-144, 0)).x
	check("walking does not disturb the punch", absf(a.intent.arm_offset[1].x - pulled) < 0.02 and a.intent.move.x > 0.3, "%.2f wanted %.2f" % [a.intent.arm_offset[1].x, pulled])
	_finger(1, stick, false)
	_finger(2, right, false)


## Kicks through the real buttons: every height must be possible with either leg, the
## kicker must stay on his feet, and the switch must give the arms back.
func kicks() -> void:
	m.router.player = a
	var t := m.router.touch
	var R := TouchInput.Role
	_finger(9, t.centers[R.SWITCH], true)
	_finger(9, t.centers[R.SWITCH], false)
	await ticks(2)
	check("the switch turns SX and DX into legs", m.router.kicking and t.kicking)
	var rules := FightRules.new()
	add_child(rules)
	rules.bind(m)
	var got := ["", 0.0]
	rules.damaged.connect(func(victim: int, amount: float, h: HitEvent, _c: bool) -> void:
		if victim == 1 and amount > 0.0 and RagdollRig.limb_of(h.striker) >= 2:
			got[0] += " " + Seg.keys()[h.target]
			got[1] += amount)
	for g: Array in [["low", Vector2(-130, 0), Vector2(200, 75), [Seg.THIGH_L, Seg.THIGH_R, Seg.SHIN_L, Seg.PELVIS]], ["push", Vector2(-40, 0), Vector2(215, -20), [Seg.PELVIS, Seg.ABDOMEN, Seg.CHEST, Seg.THIGH_L]],
			["high", Vector2(-120, 0), Vector2(195, -235), [Seg.CHEST, Seg.NECK, Seg.HEAD]]]:
		for side in 2:
			await place(0.92)
			b.intent.arm_active = [true, true]
			b.intent.arm_offset = [Vector2(0.1, -0.5), Vector2(0.1, -0.5)]
			rules.start_round()
			rules.active = true
			got[0] = ""
			got[1] = 0.0
			var at: Vector2 = t.centers[R.ARM_R if side else R.ARM_L]
			var p := at
			var worst := 0
			_finger(0, at, true)
			for leg: Array in [[at, at + g[1], 0.20], [at + g[1], at + g[1], 0.06], [at + g[1], at + g[2], 0.13], [at + g[2], at + g[2], 0.20]]:
				var n := int(leg[2] * Engine.physics_ticks_per_second)
				for i in n:
					var q: Vector2 = (leg[0] as Vector2).lerp(leg[1], (i + 1.0) / n)
					_slide(0, p, q)
					p = q
					await get_tree().physics_frame
					worst = maxi(worst, a.state)
			_finger(0, p, false)
			for i in 100:
				await get_tree().physics_frame
				worst = maxi(worst, a.state)
			rules.active = false
			var right: bool = g[3].any(func(s: int) -> bool: return got[0].contains(Seg.keys()[s]))
			check("%s kick, %s leg" % [g[0], ["left", "right"][side]], right and got[1] > (0.5 if g[0] == "push" else 1.0), "%.1f damage,%s" % [got[1], got[0]])
			check("   and stays up", worst < Fighter.State.FALLING and a.rig.foot_contact[0] and a.rig.foot_contact[1])
	_finger(9, t.centers[R.SWITCH], true)
	_finger(9, t.centers[R.SWITCH], false)
	_finger(0, t.centers[R.ARM_R], true)
	await ticks(3)
	check("back to fists", a.intent.arm_active[1] and not a.intent.leg_active[1] and a.legs.side < 0)
	_finger(0, t.centers[R.ARM_R], false)
	check("joints tight", max_separation < 0.05, "%.3f %s" % [max_separation, worst_joint])


## The sides of every place are real: thrown men hit them, ropes throw them back, and
## whoever is cornered can slip out and trap the other.
func walls() -> void:
	var rules := FightRules.new()
	add_child(rules)
	rules.bind(m)
	var got := []
	rules.slammed.connect(func(who: int, amount: float, speed: float, side: float, soft: bool) -> void: got.append([who, amount, speed, side, soft]))
	for id: StringName in [&"cage", &"ring", &"alley", &"stage", &"colosseum"]:
		await place(1.2)                # Nobody may stand where the next wall will be.
		m.set_arena(id)
		await ticks(3)
		for side: float in [1.0, -1.0]:
			var victim := b if side > 0.0 else a
			var other := a if side > 0.0 else b
			victim.spawn_x = side * (Arena.limit - 0.9)
			other.spawn_x = side * (Arena.limit - 1.9)
			m.reset()
			rules.start_round()
			rules.active = true
			await secs(0.5)
			got.clear()
			victim.wall.send(side, 4.6)
			var far := 0.0
			for i in int(1.2 * Engine.physics_ticks_per_second):
				await ticks(1)
				for s: int in [Seg.PELVIS, Seg.CHEST, Seg.HEAD]:
					far = maxf(far, victim.rig.pos[s].x * side)
			var hit: bool = got.size() == 1 and got[0][3] == side and got[0][4] == Arena.soft
			check("%s %+d: he hits it once" % [id, int(side)], hit, str(got))
			check("%s %+d: and does not go through" % [id, int(side)], far < Arena.limit + (0.45 if Arena.soft else 0.12), "%.2f of %.2f" % [far, Arena.limit])
			if Arena.soft:
				check("the ropes throw him back", victim.wall.room() > 0.45 and got[0][1] == 0.0, "%.2f m" % victim.wall.room())
			else:
				check("it hurts, and it does not kill", hit and got[0][1] > 0.5 and got[0][1] < 10.0)
	# A loaded punch really sends him there.
	var reached := 0
	var landed := []
	rules.damaged.connect(func(_v: int, amount: float, h: HitEvent, _c: bool) -> void: landed.append([snappedf(amount, 0.1), Seg.keys()[h.target], snappedf(b.wall.sent, 0.1)]))
	for k in 4:
		b.spawn_x = Arena.limit - 1.15
		a.spawn_x = b.spawn_x - 0.95
		m.reset()
		rules.start_round()
		rules.active = true
		got.clear()
		await secs(0.4)
		b.intent.arm_active = [true, true]
		b.intent.arm_offset = [Vector2(0.20, -0.55), Vector2(0.20, -0.55)]
		await secs(0.3)
		await draw_path(a, 1, [Vector2(-0.40, 0.0), Vector2(0.64, 0.12)], [0.22, 0.09])
		await secs(1.2)
		reached += int(got.size() > 0)
	check("a loaded punch puts him against the wall", reached >= 3, "%d of 4 %s" % [reached, landed])
	# The way out, on both sides.
	for way: Array in [[1.0, 0.85], [-1.0, 0.85], [1.0, 1.35], [-1.0, 1.60]]:
		var side: float = way[0]
		var victim := b if side > 0.0 else a
		var other := a if side > 0.0 else b
		victim.spawn_x = side * (Arena.limit - 0.40)
		other.spawn_x = victim.spawn_x - side * float(way[1])
		m.reset()
		await secs(0.6)
		check("he is cornered, the other is not", victim.wall.cornered() and not other.wall.cornered())
		victim.intent.dodge = Vector2(-side, 0)
		await secs(0.30)
		victim.intent.dodge = Vector2.ZERO
		await secs(0.9)
		check("he slips past and the places are swapped", (victim.rig.com.x - other.rig.com.x) * side < -0.4, "%.2f %.2f" % [victim.rig.com.x, other.rig.com.x])
		check("now the other has the wall behind", other.wall.room() < 2.0 and victim.wall.room() > 3.0, "%.2f" % other.wall.room())
		check("both on their feet, solid again", victim.state == Fighter.State.STABLE and other.state == Fighter.State.STABLE and victim.wall.passing == 0.0 and not victim.rig._ghost and not other.rig._ghost)
	# In the open the same gesture is only a lean forward.
	await place(1.0)
	b.intent.dodge = Vector2(-1, 0)
	await secs(0.5)
	check("no tricks in the open", b.wall.passing == 0.0 and b.rig.com.x > a.rig.com.x)
	check("joints hold", max_separation < 0.09, "%.3f %s" % [max_separation, worst_joint])


## What the arena promises: weapons are a rarity, one blow never decides, heavy men stand
## where they are unless the punch is perfect, and the light never changes.
func fairness() -> void:
	var drops := SkyDrops.new()
	add_child(drops)
	drops._rng.seed = 5
	var steel := 0
	var stones := 0
	for k in 4000:
		drops._coming = ""
		drops.plan(3 + k % 20)
		steel += int(drops._coming in SkyDrops.BLADES)
		stones += int(drops._coming == "sasso")
	check("a weapon in about one fight out of twenty", steel > 150 and steel < 260, "%d of 4000" % steel)
	check("a stone in about one out of five", stones > 680 and stones < 920, "%d of 4000" % stones)
	drops._coming = ""
	for k in 500:
		drops.plan(k % 3)
		check_quiet(not drops._coming in SkyDrops.BLADES)
	drops.queue_free()
	m.queue_free()
	await get_tree().process_frame
	a = null
	b = null
	# A giant with a curved sword, the best thrust he has, a man with all his health.
	var worst := 0.0
	var pierced := [0]
	var met := []
	for id: String in ["sica", "gladio", "ascia", "sasso"]:
		var g: GameFlow = load("res://scenes/main.tscn").instantiate()
		g.persist = false
		add_child(g)
		g.story.best = 4
		g.story.run = {depth = 4, health = 100.0, gifts = [], seed = 3, owed = false}
		g.blades.impaled.connect(func(_h: HitEvent, _v: int, _q: float) -> void: pierced[0] += 1)
		g.colosseum_fight()
		while g._busy:
			await ticks(1)
		g.match_node.router.enabled = false
		g.match_node.brain.mode = OpponentBrain.Mode.PASSIVE
		check_quiet(g.match_node.router.touch.centers.has(TouchInput.Role.SWITCH))
		g.match_node.router.set_kicking(false)
		g.match_node.router.enabled = true
		g.match_node.router.set_kicking(true)
		check("kicks are allowed down there", g.match_node.router.kicking)
		g.match_node.router.set_kicking(false)
		g.match_node.router.enabled = false
		var man := g.match_node.player
		var giant := g.match_node.opponent
		for k in 3:
			giant.spawn_x = 0.60 + 0.10 * k
			man.spawn_x = -0.60
			g.match_node.reset()
			g.rules.health = [100.0, 100.0]
			g.blades.reset()
			Gear.arm(giant, {arma = id})
			await secs(0.6)
			giant.intent.arm_active[1] = true
			var back := Vector2(0.30, 0.0) if id != "ascia" else Vector2(0.28, 0.32)
			var there := Vector2(-0.64, 0.02) if id != "ascia" else Vector2(-0.55, -0.35)
			for i in 26:
				giant.intent.arm_offset[1] = back * minf(i / 22.0, 1.0)
				await ticks(1)
			for i in 40:
				giant.intent.arm_offset[1] = back.lerp(there, minf(i / 13.0, 1.0))
				await ticks(1)
			giant.intent.arm_active[1] = false
			await secs(2.5)
			worst = maxf(worst, 100.0 - g.rules.health[0])
			met.append("%s %.0f" % [id, 100.0 - g.rules.health[0]])
		get_tree().paused = false
		Engine.time_scale = 1.0
		g.queue_free()
		await get_tree().process_frame
	check("the blade still goes in", pierced[0] > 1, "%d %s" % [pierced[0], met])
	check("one blow, however good, leaves three quarters of a man", worst > 4.0 and worst < 26.0, "%.1f" % worst)
	# Weight. The same punches on three men.
	m = load("res://scenes/playground.tscn").instantiate()
	add_child(m)
	m.router.player = null
	var rules := FightRules.new()
	add_child(rules)
	rules.bind(m)
	var moved := {}
	for kg: float in [70.0, 84.0, 130.0, 145.0]:
		for full: bool in [false, true]:
			var foe := BodyProfile.new()
			foe.total_mass = kg
			var me := BodyProfile.new()
			me.total_mass = 82.0
			m.set_fighters(me, foe, null, null)
			m.router.player = null
			a = m.player
			b = m.opponent
			var most := 0.0
			for k in 2:
				await place(0.95)
				rules.start_round()
				rules.active = true
				b.intent.arm_active = [true, true]
				b.intent.arm_offset = [Vector2(0.20, -0.55), Vector2(0.20, -0.55)]
				await secs(0.4)
				a.intent.arm_active[1] = true
				var pull := Vector2(-0.44, 0.0) if full else Vector2(-0.24, 0.0)
				await draw_path(a, 1, [pull, Vector2(0.64, 0.12)], [0.24, 0.09])
				for i in 40:
					await ticks(1)
					most = maxf(most, b.wall.sent)
				a.intent.arm_active[1] = false
			moved["%d %s" % [kg, "full" if full else "half"]] = snappedf(most, 0.1)
	print("  ", moved)
	check("light men fly", moved["70 full"] > 2.0 and moved["84 full"] > 1.8)
	check("a giant ignores an ordinary good punch", moved["130 half"] == 0.0 and moved["145 half"] == 0.0)
	check("a perfect one moves him a little", moved["130 full"] > 0.6 and moved["130 full"] < moved["84 full"] * 0.75)
	# The light. However slow the machine, the sun keeps its shadows.
	m.set_arena(&"colosseum")
	Platform.is_mobile = true
	for i in 200:
		Platform._watch = 9.0
		Platform._slow_time = 9.0
		Platform._process(0.1)
	var suns := m.arena.get_children().filter(func(n: Node) -> bool: return n is DirectionalLight3D and n.shadow_enabled)
	check("a slow phone loses sharpness, never light", suns.size() == 1 and get_viewport().scaling_3d_scale > 0.55, "%.2f" % get_viewport().scaling_3d_scale)
	Platform.is_mobile = false


## Thinking men: they put real series together, they do not watch a heavy punch being
## loaded, and in the arena not everybody thinks as much.
func wits() -> void:
	var brain := m.brain
	brain.fighter = b
	brain.level = 14
	var reacted := [0, 0]
	for clever in 2:
		brain.become(&"maestro")
		brain.wits = float(clever)
		for k in 14:
			brain.mode = OpponentBrain.Mode.PASSIVE
			await place(1.05)
			brain.calm()
			brain._wait = 9.0
			brain.mode = OpponentBrain.Mode.SKILLED
			a.intent.arm_active[1] = true
			var did := false
			for i in 42:
				a.intent.arm_offset[1] = Vector2(-0.44, 0.0) * minf(i / 16.0, 1.0)
				brain._wait = 9.0
				await ticks(1)
				did = did or brain._time >= 0.0 or b.intent.dodge.x > 0.0
			a.intent.arm_active[1] = false
			reacted[clever] += int(did)
	check("a loaded punch is jabbed or avoided", reacted[1] >= 9, "%d of 14, without thinking %d" % [reacted[1], reacted[0]])
	var longest := [0, 0]
	for clever in 2:
		brain.become(&"maestro")
		brain.wits = float(clever)
		for k in 8:
			brain.mode = OpponentBrain.Mode.PASSIVE
			await place(1.0)
			brain.calm()
			brain.mode = OpponentBrain.Mode.SKILLED
			var blows := 0
			var before := -1.0
			for i in 5 * Engine.physics_ticks_per_second:
				await ticks(1)
				b.arms.vigor = 1.0
				a.shock = 0.0
				if brain._time >= 0.0 and brain._time < before or brain._time >= 0.0 and before < 0.0:
					blows += 1
					longest[clever] = maxi(longest[clever], blows)
				if brain.phase != OpponentBrain.Phase.STRIKE:
					blows = 0
				before = brain._time
	check("he puts at least four together", longest[1] >= 4, "%d, without thinking %d" % [longest[1], longest[0]])
	var clever_ones := 0
	var plain := 0
	for sd in 12:
		for depth in 12:
			var foe := Gladiators.foe(depth, sd)
			check_quiet(foe.wits >= 0.0 and foe.wits <= 1.0 and (foe.moves as Array).size() > 0)
			for series: Array in foe.moves:
				for blow: int in series:
					check_quiet(blow >= 0 and blow <= OpponentBrain.HIGH_KICK)
			if depth >= 4:
				clever_ones += int(foe.wits > 0.85)
				plain += int(foe.wits < 0.68)
	check("some think, some do not", clever_ones > 20 and plain > 20, "%d and %d" % [clever_ones, plain])


## Every role does what it says, and has something to say.
## A thumb with a weapon: what has a point goes in, from close and from far, also when the
## gesture is crooked. What has none is swung, breaks, and never goes through anybody.
func arms() -> void:
	m.queue_free()
	await get_tree().process_frame
	a = null
	b = null
	var g: GameFlow = load("res://scenes/main.tscn").instantiate()
	g.persist = false
	add_child(g)
	g.story.run.seed = 5
	g.colosseum_fight()
	while g._busy:
		await ticks(1)
	g.match_node.router.enabled = false
	g.match_node.brain.mode = OpponentBrain.Mode.PASSIVE
	var p := g.match_node.player
	var o := g.match_node.opponent
	var got := {inside = 0, broken = 0}
	g.blades.impaled.connect(func(_h: HitEvent, _v: int, _q: float) -> void: got.inside += 1)
	g.blades.crushed.connect(func(_h: HitEvent, _v: int, _q: float) -> void: got.broken += 1)
	var rate := Engine.physics_ticks_per_second / 90.0
	for id: String in ["gladio", "sica", "mazza"]:
		got.inside = 0
		got.broken = 0
		var tries := 0
		var flat := 0
		for gesture: Array in [[Vector2.ZERO, Vector2(0.55, 0.05), 2], [Vector2(-0.42, 0.0), Vector2(0.64, 0.12), 20], [Vector2(-0.30, -0.18), Vector2(0.55, 0.12), 12], [Vector2(-0.30, 0.18), Vector2(0.55, -0.10), 12]]:
			for gap: float in [0.72, 1.0, 1.15]:
				p.spawn_x = -gap * 0.5
				o.spawn_x = gap * 0.5
				g.match_node.reset()
				g.rules.health = [100.0, 100.0]
				g.blades.reset()
				Gear.arm(p, {arma = id})
				o.intent.guard = tries % 2 == 0
				await secs(0.42)
				tries += 1
				p.intent.arm_active[1] = true
				var back := int(gesture[2] * rate)
				for i in back:
					p.intent.arm_offset[1] = (gesture[0] as Vector2) * (i + 1.0) / back
					await ticks(1)
				if id == "mazza" and back > 8 and p.gear.blade_axis().dot(p.facing_basis().x) > 0.5:
					flat += 1                # Held forward like a dagger before the blow.
				for i in int(26 * rate):
					p.intent.arm_offset[1] = (gesture[0] as Vector2).lerp(gesture[1], minf((i + 1.0) / (9.0 * rate), 1.0))
					await ticks(1)
					Engine.time_scale = 1.0
				p.intent.arm_active[1] = false
				await secs(0.25)
		if id == "mazza":
			check("the mace never goes in, it breaks", got.inside == 0 and got.broken >= tries * 0.7, "%d inside, %d broken of %d" % [got.inside, got.broken, tries])
			check("and it is not held like a dagger", flat == 0, "%d times" % flat)
		else:
			check("the %s goes in" % id, got.inside >= tries * 0.85, "%d of %d" % [got.inside, tries])


## The round ones: hands, elbows and other people's fists stay out of the belly.
func flesh() -> void:
	m.queue_free()
	await get_tree().process_frame
	a = null
	b = null
	for kind: StringName in [&"botte", &"colosso"]:
		var g: GameFlow = load("res://scenes/main.tscn").instantiate()
		g.persist = false
		add_child(g)
		g.story.best = 60
		g.story.run.seed = 5
		while g.story.foe().id != kind:
			g.story.run.depth += 1
		g.colosseum_fight()
		while g._busy:
			await ticks(1)
		g.match_node.router.enabled = false
		var p := g.match_node.player
		var o := g.match_node.opponent
		var brain := g.match_node.brain
		var sunk := func(f: Fighter, point: Vector3) -> float: return f.visual._clear(point, 0.0, 1.0).distance_to(point)
		brain.mode = OpponentBrain.Mode.PASSIVE
		var worst := 0.0
		for pose: Vector2 in [Vector2(-0.1, -0.5), Vector2(-0.35, 0.0), Vector2(-0.06, -0.36), Vector2(0.55, -0.28)]:
			o.intent.arm_active = [true, true]
			o.intent.arm_offset = [Vector2(-pose.x, pose.y), Vector2(-pose.x, pose.y)]
			await secs(0.6)
			o.visual._follow()
			for side in 2:
				var bone := func(i: int) -> Vector3: return o.visual._skeleton.get_bone_pose(i) * (o.rig.joint_defs[i].anchor - o.rig.segments[i].center)
				var elbow: Vector3 = bone.call(Seg.FOREARM_L + side * 3)
				var hand := o.visual._skeleton.get_bone_pose(Seg.HAND_L + side * 3).origin
				for k in 4:
					worst = maxf(worst, sunk.call(o, elbow.lerp(hand, k / 3.0)))
		o.intent.clear()
		check("%s: arms outside the belly" % kind, worst < 0.02, "%.0f mm" % (worst * 1000.0))
		p.spawn_x = -0.40
		o.spawn_x = 0.40
		g.match_node.reset()
		await secs(0.4)
		var got := [0]
		g.match_node.tracker.hit_started.connect(func(h: HitEvent) -> void: got[0] += int(h.attacker == p and not h.blocked and h.target in [Seg.CHEST, Seg.ABDOMEN]))
		var deep := 0.0
		p.intent.arm_active[1] = true
		for i in 80:
			p.intent.arm_offset[1] = Vector2(-0.24, -0.12).lerp(Vector2(0.62, -0.28), clampf((i - 24) / 14.0, 0.0, 1.0))
			await ticks(1)
			o.visual._follow()
			deep = maxf(deep, sunk.call(o, p.rig.pos[Seg.HAND_R]))
		check("%s: a fist stops at the skin" % kind, got[0] > 0 and deep < 0.05, "%d hits, %.0f mm" % [got[0], deep * 1000.0])
		get_tree().paused = false
		Engine.time_scale = 1.0
		g.queue_free()
		await get_tree().process_frame


## Twice the weight, the same control: whoever slips past or gets up stays upright, on the
## line, with nobody inside him.
func giants() -> void:
	m.queue_free()
	await get_tree().process_frame
	a = null
	b = null
	for depth: int in [49, 24, 4]:
		var g: GameFlow = load("res://scenes/main.tscn").instantiate()
		g.persist = false
		add_child(g)
		g.story.best = 150
		g.story.run.depth = depth
		g.story.run.seed = 7
		g.colosseum_fight()
		while g._busy:
			await ticks(1)
		g.match_node.router.enabled = false
		g.match_node.brain.mode = OpponentBrain.Mode.PASSIVE
		var p := g.match_node.player
		var o := g.match_node.opponent
		var tilt := 0.0
		var solid_at := 9.0
		var passed := 0
		var late := 0.0
		for k in 6:
			var who := o if k % 2 else p
			var other := p if k % 2 else o
			var way := -1.0 if k % 2 else 1.0
			who.spawn_x = -way * (Arena.limit - 0.55)
			other.spawn_x = who.spawn_x + way * (0.8 + 0.1 * k)
			g.match_node.reset()
			g.rules.health = [100.0, 100.0]
			await secs(0.3)
			who.intent.dodge = Vector2(way, 0.0)
			var before := false
			for i in int(1.6 * Engine.physics_ticks_per_second):
				if i == int(0.25 * Engine.physics_ticks_per_second):
					who.intent.dodge = Vector2.ZERO
				await ticks(1)
				Engine.time_scale = 1.0
				tilt = maxf(tilt, absf(o.rig.rot[Seg.CHEST].y.z))
				if before and not o.rig._ghost:
					solid_at = minf(solid_at, absf(o.rig.pos[0].x - p.rig.pos[0].x))
				before = o.rig._ghost
				check_quiet(o.rig._ghost == p.rig._ghost)
			passed += int((who.rig.com.x - other.rig.com.x) * way > 0.0)
			late = maxf(late, maxf(absf(p.rig.com.z), absf(o.rig.com.z)))
		check("%s: past each other, upright" % g.arena_foe.title, passed == 6 and tilt < 0.55, "%d of 6, tilt %.2f" % [passed, tilt])
		check("%s: solid again only when apart" % g.arena_foe.title, solid_at > 0.50 and late < 0.05, "%.2f m, %.2f off the line" % [solid_at, late])
		p.spawn_x = -1.2
		o.spawn_x = 0.6
		var off := 0.0
		for k in 3:
			g.match_node.reset()
			await secs(0.3)
			o.shock = 1.0
			for body in o.rig.bodies:
				body.linear_velocity += Vector3(0.6, 0.3, 1.6)
			var fell := false
			for i in 9 * Engine.physics_ticks_per_second:
				await ticks(1)
				g.rules.health = [100.0, 100.0]
				fell = fell or o.state >= Fighter.State.FALLING
				if fell and o.state == Fighter.State.STABLE:
					break
			off = maxf(off, absf(o.rig.com.z) if fell else 0.0)
		check("%s: gets up on the line" % g.arena_foe.title, off < 0.25, "%.2f m" % off)
		get_tree().paused = false
		Engine.time_scale = 1.0
		g.queue_free()
		await get_tree().process_frame


## Gestures, small talk and gifts: they happen, they stop when they must, they work.
func manners() -> void:
	m.queue_free()
	await get_tree().process_frame
	a = null
	b = null
	var g: GameFlow = load("res://scenes/main.tscn").instantiate()
	g.persist = false
	add_child(g)
	g.story.best = 60
	g.story.run.seed = 5
	while g.story.foe().id != &"ercole":
		g.story.run.depth += 1
	g.colosseum_fight()
	while g._busy:
		await ticks(1)
	g.match_node.router.enabled = false
	var brain := g.match_node.brain
	var o := g.match_node.opponent
	var p := g.match_node.player
	var shown := []
	brain.performed.connect(func(w: StringName) -> void: shown.append(w))
	var said := {}
	brain.level = 3
	for i in 28 * Engine.physics_ticks_per_second:
		await ticks(1)
		g.rules.health = [100.0, 100.0]
		if absf(p.rig.com.x - o.rig.com.x) < 1.5:
			p.intent.move.x = -0.7
		else:
			p.intent.move.x = 0.0
		if g.hud._words_age < 1.0:
			said[g.hud._words] = true
	check("he shows himself", shown.size() >= 2 and shown.all(func(w: StringName) -> bool: return w in Mime.OF[&"ercole"]), str(shown))
	check("and talks", said.size() >= 2, str(said.keys()))
	brain.mode = OpponentBrain.Mode.PASSIVE
	p.intent.clear()
	g.match_node.reset()
	brain.mime.play(&"bicipiti")
	await secs(0.9)
	check("arms up", o.rig.pos[Seg.HAND_L].y > o.rig.pos[Seg.HEAD].y - 0.05 * o.profile.scale and o.rig.pos[Seg.HAND_R].y > o.rig.pos[Seg.HEAD].y - 0.05 * o.profile.scale, "%.2f %.2f %.2f" % [o.rig.pos[Seg.HAND_L].y, o.rig.pos[Seg.HAND_R].y, o.rig.pos[Seg.HEAD].y])
	brain.on_was_hit()
	await secs(0.35)
	check("a blow ends the show", o.act == 0.0 and o.arms.pose_weight == 0.0)
	for w: StringName in Mime.LONG:
		brain.mime.play(w)
		await secs(float(Mime.LONG[w]) * 0.5)
		check_quiet(o.state < Fighter.State.FALLING)
	check("no gesture makes him fall", o.state == Fighter.State.STABLE)
	# Whoever is dying always finds what saves him, first of all.
	var s := g.story
	for k in 200:
		var gifts := ["mento", "ferro"] if k % 2 else []
		check_quiet(Gladiators.offers(k % 90, k * 31, 5.0 + k % 44, gifts, s.stats)[0] == "medico")
		check_quiet(Gladiators.offers(k % 90, k * 31, 51.0 + k % 28, gifts, s.stats)[0] == "ristoro")
		check_quiet(not "medico" in Gladiators.offers(k % 90, k * 31, 90.0, gifts, s.stats))
	s.run.gifts = []
	s.run.next = []
	s.run.health = 24.0
	s.run.owed = 1
	s.take("medico")
	check("the surgeon saves him", s.run.health == 90.0 and s.owed() == 0, str(s.run))
	s.run.depth = 4
	s.won(30.0)
	check("a giant is worth two", s.owed() == 2)
	var first := s.offers()
	s.take(first[1])
	check("the second time, other things", s.owed() == 1 and s.offers() != first)
	s.take(s.offers()[1])
	check("and no more", s.owed() == 0)
	s.run.gifts = ["mento", "mento", "costato", "mulo", "serie", "passo", "passo", "braccia", "muro", "presa", "nome", "nome", "vendetta", "grazia", "cicatrice"]
	s.run.next = ["sabbia", "anfora", "notte"]
	g.colosseum_fight()
	var r := g.rules
	check("gifts are at work", is_equal_approx(r.softness[0].chin, 0.82) and is_equal_approx(r.softness[0].body, 0.90) and is_equal_approx(r.craft[0][4], 1.10) and is_equal_approx(r.rhythm[0], 0.09)
		and is_equal_approx(r.agility[0], 0.44) and is_equal_approx(r.effort[0], 0.91) and r.bruise[1] > 1.3 and g.drops.firm == 1 and r.breath[0] > 1.5 and brain.dazed > 5.0 and brain.tipsy > 0.5)
	while g._busy:
		await ticks(1)
	var full := 48.0 if g.quirk.id == &"glass" else 100.0
	check("his name has already hurt him", is_equal_approx(r.health[1], full - 10.0), str(r.health[1]))
	r.health[0] = 20.0
	g._might()
	check("an old scar", is_equal_approx(r.guarded[0], 0.86), str(r.guarded[0]))
	r.health = [90.0, 15.0]
	g._wronged = 1.0
	g._might()
	check("no mercy, and revenge", is_equal_approx(r.damage_scale[0], 1.15 * 1.20), str(r.damage_scale[0]))
	check("a lot to say", Banter.count() > 450, str(Banter.count()))


## What a man has won: worn, celebrated once, never more than its limit.
func honours() -> void:
	m.queue_free()
	await get_tree().process_frame
	a = null
	b = null
	var g: GameFlow = load("res://scenes/main.tscn").instantiate()
	g.persist = false
	add_child(g)
	var s := g.story
	for i in Gladiators.RANKS.size():
		s.best = Gladiators.RANKS[i].at
		check_quiet(Gladiators.rank_at(s.best) == i and (i == 0 or Gladiators.RANKS[i].gain != ""))
		var look := Gladiators.build(s.hero())
		check_quiet(look.top == 0 and look.barefoot)
	check("the last one has everything", Gladiators.build(s.hero()).crown == 3 and Gladiators.build(s.hero()).cloak == 3 and Gladiators.build(s.hero()).ink == 1)
	s.pride = 1
	check("he may keep only what is on the skin", Gladiators.build(s.hero()).crown == 0 and Gladiators.build(s.hero()).cloak == 0 and Gladiators.build(s.hero()).scars == 3)
	check("no code gives a crown", Build.sanitize({crown = 3, cloak = 2, skin = 1}) == {skin = 1, crown = 0, cloak = 0})
	# The save of somebody who was far beyond the old last rank, with eight times the same gift.
	s.from_dict({best = 92, stats = [10, 10, 10, 10], beaten = {"toro": 3}, run = {depth = 60, health = 80, seed = 7, gifts = ["sangue", "sangue", "sangue", "sangue", "sangue", "sangue", "sangue", "sangue", "pugni"]}})
	check("eight become three, the others something else", s.run.gifts.count("sangue") == 3 and s.run.gifts.size() == 9 and s.crowned == 6, str(s.run.gifts))
	g.open_colosseum()
	await secs(0.3)
	check("his ceremony was waiting", s.crowned == Gladiators.rank_at(92) and Gladiators.RANKS[s.crowned].name == "Semidio")
	check("and it comes once", not g._ceremony(Callable()))
	var arena := g.match_node.arena as ColosseumArena
	check("the arena knows him", arena._fame.get_child_count() == 4)
	for tab in 4:
		g.open_hub_tab(tab)
		await secs(0.05)
	check("he keeps something of whom he beat", Mementos.found(s) == 1 and Mementos.all().all(func(k: Dictionary) -> bool: return Mementos.THINGS.has(k.id)), "%d %s" % [Mementos.found(s), s.beaten])
	# Everything he could have: still four things to choose from, none wasted.
	for id: String in Gladiators.GIFTS:
		if Story.lasting(id):
			while Gladiators.useful(id, s.run.gifts, s.stats):
				s.run.gifts.append(id)
	for k in 30:
		s.run.seed = k
		var three := s.offers()
		check_quiet(three.size() == Gladiators.CHOICES and three[0] != three[1] and three[2] != three[3] and three.all(func(id: String) -> bool: return Gladiators.useful(id, s.run.gifts, s.stats)))
	s.run.gifts = ["ancora", "furore", "radici", "radici"]
	s.run.owed = true
	s.take("vino")
	g.colosseum_fight()
	while g._busy:
		await ticks(1)
	check("wine is for the next man", is_equal_approx(g.rules.damage_scale[0], 1.22) and s.run.next == ["vino"], "%.2f" % g.rules.damage_scale[0])
	check("roots hold him", is_equal_approx(g.rules.rooted[0], 0.52))
	g.rules.hurt(0, 500.0)
	check("he does not die the first time", g.rules.health[0] == 28.0 and g.rules.active and not "ancora" in s.run.gifts)
	g.rules.hurt(0, 500.0)
	await secs(0.2)
	check("he does the second", g._busy and g.match_node.player.knocked_out)
	s.won(50.0)
	check("the wine is finished", s.run.next.is_empty())
	# The band: never the same piece twice in a row.
	var played := {}
	for place: StringName in SoundKit.MOODS:
		var last := ""
		for k in 12:
			g.sound._mood = &""
			g.sound.mood(place)
			check_quiet(g.sound._playing != last)
			last = g.sound._playing
			played[last] = true
	check("a real repertoire", played.size() == 10, str(played.keys()))


func roles_more() -> void:
	await roles([&"thief", &"glass", &"coward", &"mocker", &"monk", &"noble"])


func roles(only := [&"vampire", &"fuse", &"sleeper", &"actor", &"medic", &"mirror"]) -> void:
	m.queue_free()
	await get_tree().process_frame
	a = null
	b = null
	for kind: Dictionary in Gladiators.KINDS + Gladiators.GIANTS:
		for moment: String in ["hello", "hurt", "ahead", "won", "lost"]:
			check_quiet(Voices.line(kind.id, moment) != "")
		for moment: String in ["mid", "hit", "ouch", "brink"]:
			check_quiet(Banter.line(kind.id, moment) != "")
		check_quiet(Mime.OF.has(kind.id) and (Mime.OF[kind.id] as Array).all(func(m: StringName) -> bool: return Mime.LONG.has(m)))
		check_quiet((Voices.LINES[kind.id].hello as Array).size() >= 3 and not (kind.has("quirk") and Voices.LINES[kind.id].get("quirk", ["x"]).is_empty()))
	for quirk: StringName in only:
		var g: GameFlow = load("res://scenes/main.tscn").instantiate()
		g.persist = false
		add_child(g)
		g.story.best = 6
		g.story.run = {depth = 6, health = 100.0, gifts = [], seed = 0, owed = false}
		while g.story.foe().get("quirk", &"") != quirk:
			g.story.run.seed += 1
		g.colosseum_fight()
		while g._busy:
			await ticks(1)
		g.match_node.router.enabled = false
		var rules := g.rules
		var brain := g.match_node.brain
		var me := g.match_node.player
		var him := g.match_node.opponent
		var hit := HitEvent.new()
		hit.attacker = me
		hit.defender = him
		hit.target = Seg.CHEST
		var label := "%s (%s)" % [g.arena_foe.title, quirk]
		match quirk:
			&"vampire":
				rules.health[1] = 40.0
				rules.damaged.emit(0, 10.0, hit, false)
				check(label + " heals on what he takes", rules.health[1] > 44.0 and rules.health[1] < 48.0, "%.1f" % rules.health[1])
			&"thief":
				rules.stamina = [0.8, 0.5]
				rules.damaged.emit(0, 5.0, hit, false)
				check(label + " walks away with the breath", rules.stamina[0] < 0.70 and rules.stamina[1] > 0.6, str(rules.stamina))
			&"glass":
				check(label + " has half a life and twice the hand", rules.health[1] == 48.0 and g.quirk._base > 1.0)
			&"fuse":
				await secs(0.1)
				var calm := rules.damage_scale[1]
				rules.health[1] = 12.0
				await secs(0.1)
				check(label + " burns at the end", rules.damage_scale[1] > calm * 1.6, "%.2f %.2f" % [calm, rules.damage_scale[1]])
			&"sleeper":
				brain._rng.seed = 3
				var thrown := rules.thrown[1]
				await secs(4.0)
				check(label + " sleeps", rules.thrown[1] == thrown and brain.still > 0.0)
				rules.damaged.emit(1, 4.0, hit, false)
				await secs(6.0)
				check(label + " wakes in a bad mood", brain.still <= 0.0 and rules.thrown[1] > thrown and rules.damage_scale[1] > 0.0)
			&"actor":
				rules.health[1] = 2.0
				rules.hurt(1, 30.0)
				check(label + " is not dead", g.page == GameFlow.Page.FIGHT and rules.active and rules.health[1] > 0.0)
				await secs(1.0)
				check(label + " looks dead", him.state >= Fighter.State.FALLING)
				var up := false
				for i in 14 * Engine.physics_ticks_per_second:
					await ticks(1)
					brain.mode = OpponentBrain.Mode.PASSIVE
					up = up or him.state == Fighter.State.STABLE and rules.health[1] > 20.0
					if up:
						break
				check(label + " gets up once", up, "state %d health %.0f" % [him.state, rules.health[1]])
				rules.hurt(1, 90.0)
				await secs(0.3)
				check(label + " and only once", not rules.active and rules.health[1] <= 0.0)
			&"medic":
				brain.mode = OpponentBrain.Mode.PASSIVE
				me.spawn_x = -1.3
				him.spawn_x = 1.3
				g.match_node.reset()
				rules.health[1] = 40.0
				await secs(3.5)
				check(label + " heals from afar", rules.health[1] > 47.0, "%.1f" % rules.health[1])
			&"mirror":
				check(label + " has my face", him.visual.build.hair == me.visual.build.hair and him.visual.build.skin == me.visual.build.skin and him.visual.build.beard == me.visual.build.beard)
			&"coward":
				rules.health[1] = 40.0
				brain.calm()
				brain._wait = 9.0
				var begged := false
				var struck := false
				for i in 5 * Engine.physics_ticks_per_second:
					await ticks(1)
					rules.health[1] = 40.0
					begged = begged or brain.still > 0.5
					struck = struck or begged and brain.still <= 0.0 and rules.damage_scale[1] > g.quirk._base * 1.5
				check(label + " begs, then strikes", begged and struck, "%s %s" % [begged, struck])
			&"mocker":
				var mocked := false
				for i in 13 * Engine.physics_ticks_per_second:
					await ticks(1)
					rules.health = [100.0, 100.0]
					mocked = mocked or brain.mocking > 0.0
				check(label + " puts his hands down", mocked)
			&"monk":
				me.spawn_x = -0.75
				him.spawn_x = 0.75
				g.match_node.reset()
				var before := rules.thrown[1]
				await secs(5.0)
				check(label + " lets you begin", rules.thrown[1] == before, str(rules.thrown[1] - before))
			&"noble":
				var was := g.quirk._base
				rules.health[1] = 60.0
				await secs(0.2)
				check(label + " takes offence", g.quirk._base > was and brain.wits == 1.0)
		get_tree().paused = false
		Engine.time_scale = 1.0
		g.queue_free()
		await get_tree().process_frame
	# One arm worth two.
	var arm := Gladiators.KINDS.filter(func(k: Dictionary) -> bool: return k.id == &"braccio")[0] as Dictionary
	check("one arm is worth more than the rest of him", arm.limbs[1] > 2.0 * arm.limbs[0])
