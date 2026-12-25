extends Node3D
## Headless physics test suite. Every scenario is independent, so they can run in
## parallel processes (see tests/run_all.sh):
##   godot --headless --fixed-fps 120 --path . res://tests/test_runner.tscn -- <scenario>

const Seg := BodyProfile.Seg
const SCENARIOS: Array[String] = [
	"momentum", "stand", "push", "walk", "arm_tracking", "strikes", "guard_block", "knockdown",
	"fall_recover", "repeated_hits", "chaos", "quality", "touch", "desktop", "sparring", "solid", "reach", "dodge", "swipe", "guided", "counter", "ladder",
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
			body.global_position.y += 1.0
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
			check("arm %d holds %s" % [side, p], e < (0.08 if p.x < 0.0 else 0.05), "err=%.3f m  state=%s" % [e, Fighter.STATE_NAMES[a.state]])
		# A fast flick must become a fast fist; a slow drag must stay slow.
		for spec: Array in [[0.05, 6.0, 14.0], [0.8, 0.0, 2.2]]:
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
	var straight: Dictionary = await _strike(0.76, 1, Vector2(0, 0), Vector2(0.45, 0.17), 0.09)
	print("  straight ", straight)
	check("straight reaches the head", straight.head > 3.0)
	var soft: Dictionary = await _strike(0.76, 1, Vector2(0, 0), Vector2(0.45, 0.17), 0.7)
	print("  slow     ", soft)
	check("slow push is much weaker", soft.head < straight.head * 0.6)
	var body: Dictionary = await _strike(0.76, 1, Vector2(-0.12, -0.1), Vector2(0.45, -0.28), 0.09)
	print("  body     ", body)
	check("body shot lands on the torso", body.body > 3.0 and body.head < 1.0)
	var hook: Dictionary = await _strike(0.70, 1, Vector2(-0.32, 0.05), Vector2(0.36, 0.17), 0.10)
	print("  hook     ", hook)
	var side_share := func(v: Vector3) -> float: return absf(v.z) / maxf(v.length(), 0.01)
	check("wound-up strike pushes the head sideways, straight pushes it back", side_share.call(hook.head_v) > side_share.call(straight.head_v) + 0.1,
		"%.2f vs %.2f" % [side_share.call(hook.head_v), side_share.call(straight.head_v)])
	var upper: Dictionary = await _strike(0.76, 1, Vector2(-0.05, -0.40), Vector2(0.24, 0.40), 0.10)
	print("  uppercut ", upper)
	check("rising strike lands solidly", upper.head + upper.body > 5.0, "head %.1f body %.1f N·s" % [upper.head, upper.body])
	var jab: Dictionary = await _strike(0.76, 0, Vector2(0, 0), Vector2(0.36, 0.17), 0.07)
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
		await draw_path(a, i % 2, [Vector2(-0.12, 0), Vector2(0.45, 0.17)], [0.14, 0.08])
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
		var o: Dictionary = await _strike(0.76, 1, Vector2(-0.12, 0), Vector2(0.45, y), 0.09)
		var g: Dictionary = await _strike(0.76, 1, Vector2(-0.12, 0), Vector2(0.45, y), 0.09, true)
		opened += o.head
		guarded += g.head
		on_arms += g.arms
		print("  open:", o.text, "\n  guard:", g.text)
	check("guard absorbs with the arms", on_arms > 3.0, "%.1f N·s" % on_arms)
	check("guard protects the head", guarded < opened * 0.5, "%.1f vs %.1f N·s" % [guarded, opened])


## Throws up to `count` head shots; returns how many it took to drop the opponent (0 = none).
func _flurry(first_side: int, guarded: bool, count: int) -> int:
	await place(0.76)
	for hit in count:
		b.intent.guard = guarded
		if not guarded:
			b.intent.arm_active = [true, true]
			b.intent.arm_offset = [Vector2(0.2, -0.55), Vector2(0.2, -0.55)]
		var side := (hit + first_side) % 2
		a.intent.move.x = clampf((b.rig.com.x - a.rig.com.x - 0.70) * 5.0, -1.0, 1.0)
		await draw_path(a, side, [Vector2(-0.1, 0), Vector2(0.45, 0.17)], [0.12, 0.08])
		for k in 22:
			await get_tree().physics_frame
			if b.state >= Fighter.State.FALLING:
				release(a, side)
				return hit + 1
		release(a, side)
	return 0


func knockdown() -> void:
	for side in 2:
		var open: int = await _flurry(side, false, 14)
		check("clean head shots drop an unguarded opponent", open > 1, "after %d" % open)
		var closed: int = await _flurry(side, true, 14)
		check("a guard lasts much longer", closed == 0 or closed >= open * 2, "%d" % closed)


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
			await place(0.82)
		_hits.clear()
		await draw_path(a, i % 2, [Vector2(-rng.randf_range(0, 0.3), rng.randf_range(-0.2, 0.1)), Vector2(0.45, rng.randf_range(-0.3, 0.3))], [0.12, rng.randf_range(0.05, 0.14)])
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
		var s: Dictionary = await _strike(0.76, 1, Vector2(-0.12, 0), Vector2(0.45, 0.17), 0.09)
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
	_slide(1, left, left + Vector2(90, 0))
	_slide(2, right, right + Vector2(0, -120))
	_finger(3, Vector2(1000, 250), true)
	await ticks(16)
	check("four fingers tracked", t.fingers.size() == 4, str(t.fingers.size()))
	check("walks while both arms move", a.intent.move.x > 0.8 and a.intent.arm_active[0] and a.intent.arm_active[1] and a.intent.guard)
	var expected := Platform.canvas_to_hand_metres(Vector2(90, 120))
	check("horizontal drag extends", absf(a.intent.arm_offset[0].x - expected.x) < 0.02 and absf(a.intent.arm_offset[0].y) < 0.01, str(a.intent.arm_offset[0]))
	check("vertical drag raises", absf(a.intent.arm_offset[1].y - expected.y) < 0.02 and absf(a.intent.arm_offset[1].x) < 0.01, str(a.intent.arm_offset[1]))
	# Drag far across the screen, over other buttons: control must not be lost.
	_slide(1, left + Vector2(90, 0), Vector2(1270, 20))
	await ticks(2)
	var far := a.intent.arm_offset[0].x
	check("leaving the button keeps control", a.intent.arm_active[0] and far > 0.25)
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
	rng.seed = 5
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
					falls.append("%s shock=%.2f" % [f.name, f.shock]))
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
	check("always looks at the opponent", lost_ticks < upright * 0.02, "%.1f%% of the time off" % (100.0 * lost_ticks / maxi(upright, 1)))
	check("stays on the fighting line", off_lane < 0.40, "%.2f m" % off_lane)


## A tap or a quick flick must land from any sensible distance.
func reach() -> void:
	for kind: String in ["tap", "flick", "drag"]:
		var landed := 0
		var total := 0
		var speeds := ""
		for gap: float in [0.65, 0.8, 0.95, 1.1, 1.25]:
			for side in 2:
				await place(gap)
				a.intent.arm_active[side] = true
				a.intent.arm_offset[side] = Vector2.ZERO
				if kind == "tap":
					await ticks(6)
				else:
					var n := 7 if kind == "flick" else 14
					for i in n:
						a.intent.arm_offset[side] = Vector2(0.26 if kind == "flick" else 0.45, 0.05) * (i + 1.0) / n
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
		for side in 2:
			await place(0.85)
			b.intent.arm_active = [true, true]
			b.intent.arm_offset = [Vector2(0.2, -0.55), Vector2(0.2, -0.55)]
			await secs(0.3)
			_hits.clear()
			b.intent.dodge = d
			await ticks(12)
			a.intent.arm_active[side] = true
			a.intent.arm_offset[side] = Vector2.ZERO
			await ticks(5)
			a.intent.arm_active[side] = false
			await ticks(34)
			for h in _hits:
				if h.attacker == a and h.target in [Seg.HEAD, Seg.NECK]:
					got += h.impulse
			b.intent.dodge = Vector2.ZERO
		if d == Vector2.ZERO:
			base = got
			check("undodged punches hit the head", base > 8.0, "%.1f N·s" % base)
		else:
			check("dodge %s avoids most of it" % d, got < base * (0.35 if d.x == 0.0 else 0.5), "%.1f N·s  state=%s" % [got, Fighter.STATE_NAMES[b.state]])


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
	# Press and release inside the same tick must still punch.
	_finger(1, t.centers[TouchInput.Role.ARM_R], true)
	_finger(1, t.centers[TouchInput.Role.ARM_R], false)
	await ticks(3)
	var far := 0.0
	for i in 30:
		await get_tree().physics_frame
		far = maxf(far, a.arms.offset[1].x)
	check("instant tap throws a full punch", far > 0.40, "%.2f" % far)


## Finger-drawn strikes of every kind: they must land square on the head, not graze it.
func guided() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var total := 0
	var head := 0
	var clean := 0
	var missed := 0
	for i in 48:
		await place(rng.randf_range(0.68, 1.05))
		b.intent.arm_active = [true, true]
		b.intent.arm_offset = [Vector2(0.2, -0.5), Vector2(0.2, -0.5)]
		await secs(0.25)
		_hits.clear()
		var side := i % 2
		var windup := Vector2(-rng.randf_range(0.0, 0.3), rng.randf_range(-0.15, 0.1))
		var end := Vector2(rng.randf_range(0.28, 0.46), rng.randf_range(0.0, 0.32))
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
		if best.approach_speed > 2.0 and best.slip_speed < best.approach_speed:
			clean += 1
	print("  head=%d clean=%d missed=%d of %d" % [head, clean, missed, total])
	check("guided strikes reach the head", head >= total * 0.9, "%d/%d" % [head, total])
	check("they land square, not grazing", clean >= total * 0.65, "%d/%d" % [clean, total])


## Whole matches of the real game, computer against computer: the flow must reach the
## result page, rounds must last a sensible time and difficulty must actually grow.
func ladder() -> void:
	m.queue_free()
	await get_tree().process_frame
	a = null
	b = null
	var share: Array[float] = []
	for level: int in [0, 5, 14]:
		var won := 0
		var lengths := ""
		var played := 0
		var total := 0.0
		for i in 2:
			var g: GameFlow = load("res://scenes/main.tscn").instantiate()
			g.persist = false
			add_child(g)
			g.character = i
			g.level = level
			g.fights = 9
			g.start_fight()
			g.match_node.brain._rng.seed = 100 + i
			g.demo._rng.seed = 200 + i
			g.demo.level = 5             # A decent human.
			var last := 0
			for t in 40000:
				await get_tree().physics_frame
				if g.page == GameFlow.Page.RESULT:
					break
				var on := not g._busy
				g.match_node.router.enabled = false
				g.demo.fighter = g.match_node.player if on else null
				g.demo.mode = OpponentBrain.Mode.SKILLED
				if g.wins[0] + g.wins[1] > last:
					last = g.wins[0] + g.wins[1]
					played += 1
					total += GameFlow.ROUND_TIME - g.clock
					lengths += " %d%s" % [GameFlow.ROUND_TIME - g.clock, "V" if g.wins[0] > won_before else "P"]
				won_before = g.wins[0]
			check("level %d match %d finishes" % [level, i], g.page == GameFlow.Page.RESULT)
			won += g.wins[0]
			lengths += " | landed %d-%d perfect %d-%d combo %d-%d" % [g.rules.landed[0], g.rules.landed[1], g.rules.perfects[0], g.rules.perfects[1], g.rules.best_combo[0], g.rules.best_combo[1]]
			won_before = 0
			get_tree().paused = false
			Engine.time_scale = 1.0
			g.queue_free()
			await get_tree().process_frame
		share.append(float(won) / maxi(played, 1))
		print("  level %d: rounds won %d/%d, average %.0f s:%s" % [level, won, played, total / maxi(played, 1), lengths])
	check("the ladder gets harder", share[0] > share[2], str(share))


var won_before := 0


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
		a.intent.arm_offset[i % 2] = Vector2.ZERO
		await ticks(5)
		a.intent.arm_active[i % 2] = false
		await ticks(22)
	check("spamming exhausts", rules.stamina[0] < 0.25 and a.arms.vigor < 0.7, "%.2f" % rules.stamina[0])
	await secs(5.0)
	check("resting recovers", rules.stamina[0] > 0.9, "%.2f" % rules.stamina[0])
	rules.active = false
