class_name GameFlow
extends Node
## The game itself: title, selections, rounds, endless ladder of challenges.

enum Page { TITLE, CHARACTER, PLACE, FIGHT, RESULT }

const SAVE_PATH := "user://progress.cfg"
const ROUND_TIME := 60.0
const ROUNDS_TO_WIN := 2

var persist := true               ## Tests switch this off.
var page := Page.TITLE
var match_node: Match
var rules: FightRules
var sound: SoundKit
var effects: HitEffects
var menu: MenuScreen
var hud: FightHud
var touch_hud: TouchHud
var demo: OpponentBrain           ## Plays the left fighter while menus are open.

var character := 0
var place := 0
var level := 0
var streak := 0
var best := 0
var fights := 0
var wins: Array[int] = [0, 0]
var round_number := 0
var clock := ROUND_TIME

var _message: Label
var _hint: Label
var _pause: Button
var _layer: CanvasLayer
var _busy := false                ## Between rounds: rules and clock are stopped.
var _slow_token := 0
var _last_impact: Array[float] = [0.0, 0.0]
var _show_off := 0.0
var _lesson := 0
var _run := 0                     ## Cancels pending round sequences when leaving.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	match_node = Match.new()
	match_node.name = "Match"
	match_node.dev_ui = false
	match_node.arena_id = Arena.IDS[place]
	match_node.player_profile = Roster.profile(character)
	match_node.opponent_profile = Roster.profile(1 - character)
	add_child(match_node)
	demo = OpponentBrain.new()
	demo.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(demo)
	rules = FightRules.new()
	rules.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(rules)
	rules.bind(match_node)
	sound = SoundKit.new()
	add_child(sound)
	effects = HitEffects.new()
	match_node.add_child(effects)
	_build_interface()
	match_node.tracker.hit_started.connect(_on_impact)
	rules.damaged.connect(_on_damaged)
	rules.perfect_dodge.connect(_on_perfect_dodge)
	rules.strike_thrown.connect(func(_who: int) -> void: sound.play(&"whoosh", 0.55))
	rules.dodge_started.connect(func(_who: int) -> void: sound.play(&"dodge", 0.5))
	rules.knocked_down.connect(_on_knocked_down)
	rules.knocked_out.connect(_on_knocked_out)
	rules.combo_changed.connect(func(who: int, count: int) -> void:
		if count >= 2:
			hud.pop_combo(who))
	show_title()


func _build_interface() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	touch_hud = TouchHud.new()
	touch_hud.touch = match_node.router.touch
	_layer.add_child(touch_hud)
	hud = FightHud.new()
	hud.rules = rules
	_layer.add_child(hud)
	_hint = Style.text("", 25, Style.CREAM, true)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hint.add_theme_constant_override(&"outline_size", 10)
	_hint.add_theme_color_override(&"font_outline_color", Style.INK)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layer.add_child(_hint)
	_message = Style.text("", 118, Style.CREAM, true)
	_message.add_theme_constant_override(&"outline_size", 26)
	_message.add_theme_color_override(&"font_outline_color", Style.INK)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message.offset_bottom = -250.0   # Above the fighters' heads.
	_layer.add_child(_message)
	_pause = Style.button("II", toggle_pause, false, 24)
	_layer.add_child(_pause)
	menu = MenuScreen.new()
	_layer.add_child(menu)
	menu.play_pressed.connect(_tap(show_character))
	menu.character_changed.connect(func(i: int) -> void:
		sound.play(&"tick")
		character = i
		_dress_fighters(1 - character)
		show_character())
	menu.character_confirmed.connect(_tap(show_place))
	menu.place_changed.connect(func(i: int) -> void:
		sound.play(&"tick")
		place = i
		match_node.set_arena(Arena.IDS[i])
		show_place())
	menu.place_confirmed.connect(_tap(start_fight))
	menu.back_pressed.connect(_tap(func() -> void: show_character() if page == Page.PLACE else show_title()))
	menu.next_pressed.connect(_tap(start_fight))
	menu.menu_pressed.connect(_tap(show_character))
	var notice := RotateNotice.new()
	_layer.add_child(notice)
	notice.entered.connect(match_node.router.release_all)
	match_node.router.touch.blocked_rects = [func() -> Rect2: return _pause.get_global_rect().grow(10)]
	get_viewport().size_changed.connect(_layout)
	_layout.call_deferred()


func _layout() -> void:
	var r := Platform.safe_rect()
	_pause.position = Vector2(r.get_center().x - _pause.size.x * 0.5, r.position.y + 66.0)
	# Bottom centre, in the gap between the stick and the punch buttons.
	var left := r.position.x + 300.0
	_hint.position = Vector2(left, r.end.y - 126.0)
	_hint.size = Vector2(r.end.x - 480.0 - left, 100)


func _tap(action: Callable) -> Callable:
	return func() -> void:
		sound.play(&"tick")
		action.call()


# --- Pages -----------------------------------------------------------------------

func _enter(next: Page) -> void:
	page = next
	_run += 1
	_busy = true
	get_tree().paused = false
	_set_time(1.0)
	rules.active = false
	var fighting := next == Page.FIGHT
	match_node.router.release_all()
	match_node.router.enabled = fighting
	match_node.brain.mode = OpponentBrain.Mode.PASSIVE
	match_node.brain.calm()
	demo.fighter = null
	hud.visible = fighting
	touch_hud.visible = fighting and Platform.show_touch_controls
	_pause.visible = fighting
	_message.text = ""
	_hint.text = ""
	match_node.opponent.visible = next != Page.CHARACTER
	match_node.camera.side_shift = 0.85 if next == Page.TITLE else (1.5 if next == Page.PLACE else 0.0)
	if fighting:
		menu.clear()


func show_title() -> void:
	_enter(Page.TITLE)
	match_node.reset()
	match_node.camera.shot = FightCamera.Shot.FIGHT
	menu.show_title(level, best)
	# Attract mode: the computer plays both sides.
	demo.fighter = match_node.player
	demo.level = 6
	demo.mode = OpponentBrain.Mode.SKILLED
	match_node.brain.level = 6
	match_node.brain.mode = OpponentBrain.Mode.SKILLED


func show_character() -> void:
	_enter(Page.CHARACTER)
	match_node.reset()
	match_node.camera.shot = FightCamera.Shot.PORTRAIT
	match_node.camera.subject = 0
	_show_off = 0.8
	menu.show_character(character)


func show_place() -> void:
	_enter(Page.PLACE)
	match_node.reset()
	match_node.camera.shot = FightCamera.Shot.WIDE
	menu.show_place(place)


func _dress_fighters(foe: int) -> void:
	match_node.set_fighters(Roster.profile(character), Roster.profile(foe))


func start_fight() -> void:
	# Every third challenge is against your own double.
	_dress_fighters(character if level % 3 == 2 else 1 - character)
	_enter(Page.FIGHT)
	_save()
	wins = [0, 0]
	round_number = 0
	rules.reset_stats()
	match_node.brain.level = level
	rules.damage_scale = [1.0, lerpf(0.60, 1.12, match_node.brain.skill())]
	hud.names = [match_node.player_profile.display_name, match_node.opponent_profile.display_name]
	hud.wins = wins
	touch_hud.show_caption = fights < 3
	_lesson = 0 if fights == 0 else 99
	match_node.camera.shot = FightCamera.Shot.WIDE
	match_node.camera.snap()
	match_node.camera.shot = FightCamera.Shot.FIGHT
	_next_round()


func _next_round() -> void:
	var run := _run
	round_number += 1
	_busy = true
	rules.active = false
	match_node.router.release_all()
	match_node.router.enabled = false
	match_node.brain.mode = OpponentBrain.Mode.PASSIVE
	match_node.brain.calm()
	match_node.reset()
	rules.start_round()
	clock = ROUND_TIME
	hud.clock = clock
	say("SFIDA %d" % (level + 1) if round_number == 1 else "ROUND %d" % round_number, 1.0)
	await _pause_for(1.15)
	if run != _run:
		return
	say("COMBATTI!", 0.6, Style.RED)
	sound.play(&"bell", 0.8, 1.0)
	_busy = false
	rules.active = true
	match_node.router.enabled = true
	match_node.brain.calm()
	match_node.brain.mode = OpponentBrain.Mode.SKILLED
	_teach()


func _end_round(winner: int, by_ko: bool) -> void:
	if _busy:
		return
	var run := _run
	_busy = true
	rules.active = false
	wins[winner] += 1
	match_node.router.release_all()
	match_node.router.enabled = false
	match_node.player.intent.clear()
	match_node.brain.mode = OpponentBrain.Mode.PASSIVE
	match_node.brain.calm()
	_hint.text = ""
	say("K.O.!" if by_ko else "TEMPO!", 1.6, Style.RED if by_ko else Style.CREAM)
	if not by_ko:
		sound.play(&"bell", 0.8)
	sound.play(&"roar", 0.7)
	match_node.arena.cheer(1.0)
	await _pause_for(2.5)
	if run != _run:
		return
	if wins[winner] >= ROUNDS_TO_WIN:
		_finish(winner == 0)
	else:
		_next_round()


func _finish(won: bool) -> void:
	fights += 1
	if won:
		streak += 1
		level += 1
		best = maxi(best, streak)
	else:
		streak = 0
		level = maxi(level - 1, 0)
	_save()
	_enter(Page.RESULT)
	match_node.camera.shot = FightCamera.Shot.PORTRAIT
	match_node.camera.subject = 0 if won else 1
	if not won:
		match_node.camera.shot = FightCamera.Shot.WIDE
		match_node.camera.side_shift = 1.5
	menu.show_result(won, level, streak, best, rules)


func toggle_pause() -> void:
	if page != Page.FIGHT:
		return
	var on := not get_tree().paused
	match_node.router.release_all()
	get_tree().paused = on
	_pause.visible = not on
	touch_hud.visible = not on and Platform.show_touch_controls
	if on:
		menu.show_pause(toggle_pause, func() -> void:
			streak = 0
			show_title())
	else:
		menu.clear()


# --- Every frame -------------------------------------------------------------------

func _process(dt: float) -> void:
	if get_tree().paused:
		return
	if page == Page.FIGHT and not _busy:
		var before := clock
		clock = maxf(clock - dt, 0.0)
		hud.clock = clock
		if clock < 10.0 and ceili(before) != ceili(clock):
			sound.play(&"tick", 0.8, 1.3)
		if clock <= 0.0:
			_end_round(0 if rules.health[0] >= rules.health[1] else 1, false)
	elif page == Page.CHARACTER:
		# The candidate shows a few moves.
		_show_off -= dt
		var intent := match_node.player.intent
		if _show_off < 0.0:
			_show_off = randf_range(0.5, 1.5)
			var side := randi() % 2
			intent.arm_active[side] = true
			intent.arm_offset[side] = Vector2.ZERO
			get_tree().create_timer(0.06).timeout.connect(func() -> void: intent.arm_active[side] = false)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		toggle_pause()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and is_inside_tree() \
			and page == Page.FIGHT and not get_tree().paused and Platform.is_mobile:
		toggle_pause()


# --- Feedback ------------------------------------------------------------------------

func say(text: String, seconds: float, color := Style.CREAM) -> void:
	_message.text = text
	_message.add_theme_color_override(&"font_color", color)
	_message.pivot_offset = _message.size * 0.5
	_message.modulate.a = 1.0
	_message.scale = Vector2.ONE * 1.5
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(_message, "scale", Vector2.ONE, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(seconds)
	tw.tween_property(_message, "modulate:a", 0.0, 0.16)


func _pause_for(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, false, true).timeout


func _set_time(scale: float) -> void:
	_slow_token += 1
	Engine.time_scale = scale


## Brief slow-down in real seconds; the latest request wins.
func _slow(scale: float, seconds: float) -> void:
	_set_time(scale)
	var token := _slow_token
	await get_tree().create_timer(seconds, true, false, true).timeout
	if token == _slow_token:
		Engine.time_scale = 1.0


## Sound and spark at the very instant of contact.
func _on_impact(hit: HitEvent) -> void:
	var who := 0 if hit.attacker == match_node.player else 1
	var now := Time.get_ticks_msec() / 1000.0
	var speed := hit.approach_speed
	if speed < 2.0 or now - _last_impact[who] < 0.09 or page in [Page.CHARACTER, Page.PLACE]:
		return
	_last_impact[who] = now
	var volume := 0.35 if page == Page.TITLE else 1.0
	var power := clampf((speed - 2.0) / 8.0, 0.0, 1.0)
	var head := hit.target in [BodyProfile.Seg.HEAD, BodyProfile.Seg.NECK]
	if hit.blocked:
		sound.play(&"block", volume * lerpf(0.4, 0.9, power))
		effects.burst(hit.point, power * 0.45, Style.CREAM)
		return
	sound.play(&"heavy" if head and speed > 6.0 else (&"hit" if head else &"body"), volume * lerpf(0.5, 1.1, power))
	effects.burst(hit.point, power, Style.GOLD if head else Color("ff8a4a"))
	if page == Page.FIGHT and rules.active:
		match_node.camera.shake(0.012 + power * 0.035)
		if head and speed > 5.5:
			_slow(0.06, lerpf(0.035, 0.085, power))
			match_node.arena.cheer(power * 0.5)


func _on_damaged(victim: int, amount: float, hit: HitEvent, counter: bool) -> void:
	if victim == 1:
		match_node.brain.on_was_hit()
	if amount <= 0.0:
		return
	hud.flash(victim)
	var at := hit.defender.rig.pos[BodyProfile.Seg.HEAD] + Vector3(0, 0.22, 0.1)
	if counter:
		effects.word("CONTRATTACCO!", at, Style.GOLD, 0.24)
	elif amount > 9.5:
		effects.word("PULITO!", at, Style.CREAM, 0.20)


func _on_perfect_dodge(who: int) -> void:
	var f := rules.fighter(who)
	effects.word("SCHIVATA!", f.rig.pos[BodyProfile.Seg.HEAD] + Vector3(0, 0.22, 0.1), Style.GOLD if who == 0 else Style.CREAM, 0.20)
	if who == 0:
		sound.play(&"perfect", 0.7)
		_slow(0.35, 0.28)
		if _lesson == 3:
			_learn()


func _on_knocked_down(who: int) -> void:
	sound.play(&"fall", 0.9)
	match_node.camera.shake(0.04)
	match_node.arena.cheer(0.8)
	if rules.health[who] > 0.0:
		say("GIÙ!", 0.5)


func _on_knocked_out(who: int) -> void:
	_slow(0.22, 0.95)
	_end_round(1 - who, true)


# --- First fight lessons -----------------------------------------------------------------

func _teach() -> void:
	var touch := Platform.show_touch_controls
	match _lesson:
		0:
			_hint.text = "Tocca SX o DX: pugno. Tienilo e trascina: lo guidi tu" if touch else "Clic: pugno. Tieni premuto e muovi: lo guidi tu"
			rules.strike_thrown.connect(func(who: int) -> void:
				if who == 0 and _lesson == 0:
					_learn())
		1:
			_hint.text = "Scorri il dito a destra, dove vuoi: schivi in quella direzione" if touch else "Spazio + A, D, W o S: schivi in quella direzione"
			rules.dodge_started.connect(func(who: int) -> void:
				if who == 0 and _lesson == 1:
					_learn())
		2:
			_hint.text = "Tieni fermo il dito: guardia" if touch else "Tieni Maiusc: guardia"
			get_tree().create_timer(4.0).timeout.connect(func() -> void:
				if _lesson == 2:
					_learn())
		3:
			_hint.text = "Schiva mentre carica il pugno: il tuo contrattacco sarà fortissimo"
			get_tree().create_timer(9.0).timeout.connect(func() -> void:
				if _lesson == 3:
					_learn())
		_:
			_hint.text = ""


func _learn() -> void:
	_lesson += 1
	if page == Page.FIGHT and not _busy:
		_teach()


# --- Progress ------------------------------------------------------------------------------

func _save() -> void:
	if not persist:
		return
	var cfg := ConfigFile.new()
	for key: String in ["character", "place", "level", "streak", "best", "fights"]:
		cfg.set_value("progress", key, get(key))
	cfg.save(SAVE_PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for key: String in ["character", "place", "level", "streak", "best", "fights"]:
		set(key, int(cfg.get_value("progress", key, 0)))
	character = clampi(character, 0, Roster.NAMES.size() - 1)
	place = clampi(place, 0, Arena.IDS.size() - 1)
