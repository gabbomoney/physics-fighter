class_name GameFlow
extends Node
## The game itself: menus, free fights, career, rounds, judges and feedback.

enum Page { TITLE, PLAYER, FOE, SETUP, OUTFIT, CAREER, FIGHT, RESULT, COLOSSEUM, CAREERS }

const Seg := BodyProfile.Seg
const SAVE_PATH := "user://settings.cfg"
const FORMATS: Array[Dictionary] = [
	{name = "3 round", rounds = 3, time = 90.0, text = "Da un minuto e mezzo. Se nessuno crolla decidono i giudici."},
	{name = "5 round", rounds = 5, time = 90.0, text = "La distanza dei titoli: qui conta il fiato."},
	{name = "Ultimo sangue", rounds = 1, time = 0.0, text = "Niente round, niente tempo, niente giudici. Finisce quando uno non si rialza."}]
const LEVELS: Array[Dictionary] = [
	{name = "Dilettante", level = 0}, {name = "Pro", level = 5}, {name = "Campione", level = 11}, {name = "Spietato", level = 22}]

var persist := true               ## Tests switch this off.
var page := Page.TITLE
var match_node: Match
var rules: FightRules
var blood: BloodSystem
var air: AirFx
var sound: SoundKit
var menu: MenuScreen
var hud: FightHud
var touch_hud: TouchHud
var demo: OpponentBrain           ## Plays the left fighter behind the title.
## Four careers side by side; `career` is the one being played.
var careers: Array[Career] = []
var career_slot := 0
var career: Career:
	get: return careers[career_slot]
var story := Story.new()
var portraits := {}               ## Look of a career -> its photograph.
var hub_tab := 0                  ## Room open in the gym or in the barracks.
var shelf := "arma"               ## Shelf open in the armoury.

# --- Free fight choices
var picks: Array[int] = [0, 6]
var outfits := {}                 ## Roster index -> customised Build dictionary.
var place := 3
var format := 0
var difficulty := 0
var gore := 2

# --- Colosseum
var in_colosseum := false
var arena_foe := 0
var blades: BladeRules

# --- Current fight
var in_career := false
var career_rank := 0
var round_number := 0
var clock := 90.0
var scores: Array[int] = [0, 0]
var result_won := false

var _message: Banner
var _pause: Button
var _busy := false                ## Between rounds: rules and clock are stopped.
var _slow_token := 0
var _feet: Array[bool] = [true, true, true, true]
var _last_impact: Array[float] = [0.0, 0.0]
var _show_off := 0.0
var _run := 0                     ## Cancels pending sequences when leaving.
var _outfit_from := Page.PLAYER
var _new_career := false
var _heat := 0.0
var _facing := 0.0                ## Rotation of the figure shown in the menus.
var outfit_tab := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in Career.SLOTS:
		var c := Career.new()
		c.slot = i
		c.persist = persist
		careers.append(c)
	story.persist = persist
	if persist:
		_load()
		for c in careers:
			c.load_saved()
		story.load_saved()
	match_node = Match.new()
	match_node.name = "Match"
	match_node.dev_ui = false
	match_node.arena_id = Arena.IDS[place]
	match_node.player_profile = _profile(picks[0])
	match_node.opponent_profile = _profile(picks[1])
	match_node.player_build = _build(picks[0])
	match_node.opponent_build = _build(picks[1])
	add_child(match_node)
	demo = OpponentBrain.new()
	demo.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(demo)
	rules = FightRules.new()
	rules.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(rules)
	rules.bind(match_node)
	blood = BloodSystem.new()
	blood.process_mode = Node.PROCESS_MODE_PAUSABLE
	blood.level = gore
	match_node.add_child(blood)
	blood.bind([match_node.player, match_node.opponent])
	_make_blades()
	air = AirFx.new()
	air.process_mode = Node.PROCESS_MODE_PAUSABLE
	match_node.add_child(air)
	air.fighters = [match_node.player, match_node.opponent]
	sound = SoundKit.new()
	add_child(sound)
	_build_interface()
	match_node.fighters_changed.connect(func() -> void:
		blood.bind([match_node.player, match_node.opponent])
		air.clear()
		air.fighters = [match_node.player, match_node.opponent])
	match_node.tracker.hit_started.connect(_on_impact)
	rules.damaged.connect(_on_damaged)
	rules.drew_blood.connect(func(hit: HitEvent, victim: int, power: float, cut: float) -> void:
		blood.on_hit(hit, power, victim, 100.0 - rules.health[victim], cut))
	rules.perfect_dodge.connect(_on_perfect_dodge)
	rules.strike_thrown.connect(_on_thrown)
	rules.dodge_started.connect(func(_who: int) -> void: sound.play(&"slip", 0.40))
	rules.knocked_down.connect(_on_knocked_down)
	rules.knocked_out.connect(func(who: int) -> void:
		_slow(0.22, 1.0)
		_end_round(1 - who, true))
	rules.counted.connect(_count)
	rules.combo_changed.connect(func(who: int, count: int) -> void:
		if count >= 2:
			hud.pop_combo(who))
	show_title()


func _build_interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	touch_hud = TouchHud.new()
	touch_hud.touch = match_node.router.touch
	touch_hud.show_caption = false
	layer.add_child(touch_hud)
	hud = FightHud.new()
	hud.rules = rules
	layer.add_child(hud)
	_message = Banner.new()
	layer.add_child(_message)
	_pause = Style.button("II", toggle_pause, false, 20)
	layer.add_child(_pause)
	menu = MenuScreen.new()
	menu.flow = self
	layer.add_child(menu)
	var notice := RotateNotice.new()
	layer.add_child(notice)
	notice.entered.connect(match_node.router.release_all)
	match_node.router.touch.blocked_rects = [func() -> Rect2: return _pause.get_global_rect().grow(10)]
	get_viewport().size_changed.connect(_layout)
	_layout.call_deferred()


func _layout() -> void:
	var r := Platform.safe_rect()
	_pause.position = Vector2(r.get_center().x - _pause.size.x * 0.5, r.position.y + 92.0)


# --- Fighters ------------------------------------------------------------------------------

func _profile(index: int) -> BodyProfile:
	return Roster.profile(Roster.FIGHTERS[index], Roster.FIGHTERS[index].stats)


func _build(index: int) -> Build:
	var b := Build.from_dict(outfits[index]) if outfits.has(index) else Roster.build(index)
	b.dressed = Roster.build(index).dressed
	return b


func _stage_free() -> void:
	_leave_colosseum()
	match_node.set_fighters(_profile(picks[0]), _profile(picks[1]), _build(picks[0]), _build(picks[1]))


func _stage_career(at: int) -> void:
	_leave_colosseum()
	var foe := career.opponent(mini(at, 10))
	match_node.set_fighters(Roster.profile(career.entry(), career.stats), Roster.profile(foe, foe.stats), career.build(), Build.from_dict(foe.look))


func pick_fighter(index: int) -> void:
	picks[1 if page == Page.FOE else 0] = index
	_stage_free()
	_open_selection(page)


# --- Pages -----------------------------------------------------------------------------------

func _enter(next: Page) -> void:
	page = next
	_run += 1
	_busy = true
	get_tree().paused = false
	_set_time(1.0)
	rules.active = false
	var fighting := next == Page.FIGHT
	match_node.router.release_all()
	match_node.router.set_kicking(false)
	match_node.router.enabled = fighting
	match_node.brain.mode = OpponentBrain.Mode.PASSIVE
	match_node.brain.calm()
	demo.fighter = null
	hud.visible = fighting
	touch_hud.visible = fighting and Platform.show_touch_controls
	_pause.visible = fighting
	_message.wipe()
	match_node.player.visible = next != Page.FOE
	match_node.opponent.visible = not next in [Page.PLAYER, Page.OUTFIT, Page.CAREER, Page.COLOSSEUM]
	for who in 2:
		if rules.fighter(who).visual:
			rules.fighter(who).visual.turn = 0.0
	match_node.camera.drama = 0.0
	match_node.camera.side_shift = {Page.TITLE: 0.85, Page.SETUP: 1.5}.get(next, 0.0)
	if fighting:
		menu.clear()


## Whole figure beside the menu, turned toward us. frame: height looked at, distance.
func _present(who: int, frame := Vector2(0.95, 3.85), angle := 0.9, panel := MenuScreen.PANEL) -> void:
	var cam := match_node.camera
	cam.shot = FightCamera.Shot.DRESS
	cam.subject = who
	cam.panel = panel
	cam.frame = frame
	_facing = -angle if who == 0 else angle
	_apply_turn()


## The finger turns the figure like a statue on a stand.
func turn_figure(pixels: float) -> void:
	_facing += pixels * 0.009
	_apply_turn()


func _apply_turn() -> void:
	var v := rules.fighter(match_node.camera.subject).visual
	if v:
		v.turn = _facing


func _portrait(who: int) -> void:
	match_node.camera.shot = FightCamera.Shot.PORTRAIT
	match_node.camera.subject = who


func show_title() -> void:
	in_career = false
	_new_career = false
	_stage_free()
	_enter(Page.TITLE)
	blood.clear()
	match_node.reset()
	match_node.camera.shot = FightCamera.Shot.FIGHT
	menu.show_title()
	# Attract mode: the computer plays both sides.
	demo.fighter = match_node.player
	demo.level = 6
	demo.mode = OpponentBrain.Mode.SKILLED
	match_node.brain.level = 6
	match_node.brain.mode = OpponentBrain.Mode.SKILLED


func open_free() -> void:
	in_career = false
	_new_career = false
	_stage_free()
	_open_selection(Page.PLAYER)


func _open_selection(which: Page) -> void:
	_enter(which)
	blood.clear()
	match_node.reset()
	_present(1 if which == Page.FOE else 0)
	_show_off = 0.8
	if which == Page.FOE:
		menu.show_fighters("Contro chi?", picks[1], "Avanti", true)
	elif _new_career:
		menu.show_fighters("Chi porti dalla strada alla cintura?", picks[0], "Inizia la carriera", true)
	else:
		menu.show_fighters("Chi sei?", picks[0], "Avanti", true)


func go_back() -> void:
	match page:
		Page.FOE: _open_selection(Page.PLAYER)
		Page.SETUP: _open_selection(Page.FOE)
		Page.PLAYER: open_careers() if _new_career else show_title()
		_: show_title()


func go_next() -> void:
	match page:
		Page.PLAYER:
			if _new_career:
				career.start(picks[0], _build(picks[0]))
				_new_career = false
				open_career()
			else:
				_open_selection(Page.FOE)
		Page.FOE: show_setup()
		Page.SETUP: start_free_fight()


func show_setup() -> void:
	_enter(Page.SETUP)
	match_node.reset()
	match_node.camera.shot = FightCamera.Shot.WIDE
	menu.show_setup()


func set_place(index: int) -> void:
	place = index
	match_node.set_arena(Arena.IDS[index])
	menu.show_setup()


func save_settings() -> void:
	_save()


## 1 = the fist covers on screen the same distance as the finger.
func set_sensitivity(value: float) -> void:
	Tuning.set_param(&"arm_sensitivity", clampf(value, 0.5, 2.0))
	_save()


func set_gore(value: int) -> void:
	gore = value
	blood.level = value
	_save()


# --- Look -------------------------------------------------------------------------------------

func _editing() -> Build:
	return match_node.opponent_build if _outfit_from == Page.FOE else match_node.player_build


func open_outfit() -> void:
	_outfit_from = page
	var who := 1 if page == Page.FOE else 0
	_enter(Page.OUTFIT)
	match_node.player.visible = who == 0
	match_node.opponent.visible = who == 1
	outfit_tab = 0
	show_outfit_tab(0)


## Each tab frames what it changes.
func show_outfit_tab(which: int) -> void:
	outfit_tab = which
	var who := 1 if _outfit_from == Page.FOE else 0
	var f := rules.fighter(who)
	# Hands down, so that the clothes can be seen.
	f.intent.arm_active = [true, true]
	var down := Vector2(-0.24 * f.facing_basis().x.x, -0.62)
	f.intent.arm_offset = [down, down]
	if MenuScreen.TABS[which] == "Extra":
		f.intent.clear()              # In guard, as the camera sees him when he fights.
	match MenuScreen.TABS[which]:
		"Testa": _present(who, Vector2(1.60, 1.48), 1.0)
		"Extra": _present(who, Vector2(1.28, 2.45), 0.25)
		_: _present(who)
	menu.show_outfit(_editing())


func restyle(key: String, value: Variant) -> void:
	var b := _editing().copy()
	b.set(key, value)
	if key == "shoes":
		b.barefoot = false
	match_node.redress(1 if _outfit_from == Page.FOE else 0, b)
	if _outfit_from == Page.CAREER:
		career.outfit = b.to_dict()
		career.save()
	else:
		outfits[picks[1 if _outfit_from == Page.FOE else 0]] = b.to_dict()
	_apply_turn()
	menu.show_outfit(b)


func close_outfit() -> void:
	rules.fighter(0).intent.clear()
	rules.fighter(1).intent.clear()
	_save()
	if _outfit_from == Page.CAREER:
		open_career()
	else:
		_open_selection(_outfit_from)


# --- Career ---------------------------------------------------------------------------------------

## The four cards.
func open_careers() -> void:
	in_career = false
	_new_career = false
	_stage_free()
	_enter(Page.CAREERS)
	blood.clear()
	match_node.reset()
	match_node.camera.shot = FightCamera.Shot.FIGHT
	menu.show_careers()
	_photograph()


## A second tap on the chosen card opens it.
func pick_slot(index: int) -> void:
	var again := index == career_slot
	career_slot = index
	_save()
	if again or not career.active:
		continue_career()
	else:
		menu.show_careers()


func continue_career() -> void:
	hub_tab = 0
	if career.active:
		open_career()
	else:
		_new_career = true
		_stage_free()
		_open_selection(Page.PLAYER)


func open_career() -> void:
	if not career.active:
		open_careers()
		return
	in_career = true
	_stage_career(maxi(career.rank - 1, 0))
	_enter(Page.CAREER)
	blood.clear()
	match_node.reset()
	_present(0, Vector2(0.98, 3.7), 0.75, 0.0)
	_show_off = 1.0
	menu.show_career()


func erase_career() -> void:
	career.erase()
	open_careers()


## Rooms of the gym and of the barracks.
func open_hub_tab(which: int) -> void:
	if page == Page.COLOSSEUM:
		hub_tab = which
		if which == 0:
			arena_foe = mini(story.step, Gladiators.CHAPTERS.size() - 1)
		menu.show_colosseum()
	elif which == 2:
		open_outfit()
	else:
		hub_tab = which
		menu.show_career()


func leave_hub() -> void:
	hub_tab = 0
	if page == Page.CAREER:
		open_careers()
	else:
		show_title()


# --- Portraits -----------------------------------------------------------------------------------

func portrait_key(c: Career) -> String:
	return "%d %d %s" % [c.base, c.weight, JSON.stringify(c.outfit).md5_text()]


## Takes the missing photographs, one man at a time, behind the cards.
func _photograph() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var run := _run
	for c in careers:
		if not c.active or portraits.has(portrait_key(c)):
			continue
		match_node.set_fighters(Roster.profile(c.entry(), c.stats), match_node.opponent_profile, c.build(), match_node.opponent_build)
		match_node.opponent.visible = false
		await _pause_for(0.25)
		if run != _run:
			return
		var shot: Texture2D = await _shoot(match_node.player)
		if run != _run:
			return
		portraits[portrait_key(c)] = shot
		menu.refresh_careers()


## A second camera in the same world, without any menu in front of it.
func _shoot(f: Fighter) -> Texture2D:
	var room := SubViewport.new()
	room.size = Vector2i(330, 470)
	room.msaa_3d = Viewport.MSAA_2X
	match_node.add_child(room)
	var cam := Camera3D.new()
	room.add_child(cam)
	cam.fov = 26.0
	var at := f.rig.pos[Seg.PELVIS]
	var eye := Vector3(at.x + 1.35, 1.52, 2.35)
	cam.look_at_from_position(eye, Vector3(at.x + 0.03, 1.27, at.z))
	cam.make_current()
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var picture := ImageTexture.create_from_image(room.get_texture().get_image())
	room.queue_free()
	return picture


# --- Recovery codes --------------------------------------------------------------------------------

func make_code(kind: String) -> String:
	return SaveStore.to_code(kind, career.to_dict() if kind == "career" else story.to_dict())


func copy_code(code: String) -> bool:
	if OS.has_feature("web"):
		# The old way still works everywhere, also where the clipboard needs a permission.
		return JavaScriptBridge.eval("(function(t){try{navigator.clipboard&&navigator.clipboard.writeText(t)}catch(e){}try{var a=document.createElement('textarea');a.value=t;a.style.position='fixed';a.style.opacity=0;document.body.appendChild(a);a.focus();a.select();a.setSelectionRange(0,t.length);var ok=document.execCommand('copy');a.remove();document.getElementById('canvas')&&document.getElementById('canvas').focus();return ok||navigator.clipboard?1:0}catch(e){return 0}})(%s)" % JSON.stringify(code)) == 1
	DisplayServer.clipboard_set(code)
	return true


func ask_code() -> void:
	var typed: Variant = JavaScriptBridge.eval("window.prompt('Incolla qui il codice di recupero')||''") if OS.has_feature("web") else DisplayServer.clipboard_get()
	use_code(str(typed) if typed != null else "")


## A career goes to the chosen card if it is free, otherwise to the first free one.
func use_code(text: String) -> bool:
	var found := SaveStore.from_code(text)
	var back := open_colosseum if page == Page.COLOSSEUM else open_careers
	if text.strip_edges() == "":
		return false
	match found.get("kind", ""):
		"career":
			var slot := career_slot if not career.active else -1
			for i in Career.SLOTS:
				if slot < 0 and not careers[i].active:
					slot = i
			if slot < 0:
				menu.show_message("Tutto pieno", "Le quattro carriere sono occupate. Cancellane una, poi riprova con il codice.", back)
				return false
			careers[slot].from_dict(found.data)
			careers[slot].save()
			career_slot = slot
			_save()
			open_careers()
			return true
		"story":
			story.from_dict(found.data)
			story.save()
			open_colosseum()
			return true
	menu.show_message("Codice sbagliato", "Manca un pezzo o c'è una lettera di troppo. Copialo di nuovo per intero.", back)
	return false


func train(which: int) -> void:
	if career.train(which):
		sound.play(&"body", 0.8)
		match_node.redress(0, career.build())
		match_node.player.profile.power = Roster.profile(career.entry(), career.stats).power
		menu.show_career()


func career_move_up() -> void:
	career.move_up()
	open_career()


func career_fight(at: int) -> void:
	in_career = true
	career_rank = at
	_stage_career(at)
	# From back alleys to the bright lights.
	var where := 3 if at == 0 else (2 if career.rank > 7 else (1 if at > 2 else 0))
	match_node.set_arena(Arena.IDS[where])
	_begin(1 if at == 0 else 0, career.level_of(at))


# --- Colosseum --------------------------------------------------------------------------------------

func _make_blades() -> void:
	blades = BladeRules.new(rules, blood)
	blades.parried.connect(func(hit: HitEvent, _by_shield: bool) -> void:
		if hit.defender == match_node.opponent:
			match_node.brain.on_was_hit())
	blades.opened.connect(func(hit: HitEvent, victim: int, quality: float) -> void: blood.gash(hit, victim, quality))
	blades.armour_struck.connect(func(hit: HitEvent, broke: bool) -> void:
		if broke:
			sound.play(&"clank", 1.0, 0.8)
			air.sparks(hit.point, hit.cut, 1.0)
			match_node.arena.cheer(0.5)
			if page == Page.FIGHT:
				_slow(0.35, 0.18))
	blades.severed.connect(_on_severed)


var _limbs := 0                   ## Taken in this fight.

func _on_severed(victim: int, side: int, hit: HitEvent) -> void:
	_limbs += victim
	var f := rules.fighter(victim)
	f.rig.sever_arm(side)
	if f.visual:
		f.visual.sever_arm(side)
	var way := hit.cut.limit_length(6.0)
	for seg: int in [Seg.FOREARM_L + side * 3, Seg.HAND_L + side * 3]:
		f.rig.bodies[seg].linear_velocity = f.rig.vel[Seg.PELVIS] + way * 0.22 + Vector3(0, 1.7, 0.6)
		f.rig.bodies[seg].angular_velocity = Vector3(randf_range(-3, 3), randf_range(-2, 2), -signf(way.x) * randf_range(3.0, 7.0))
	blood.sever(victim, side, way)
	air.mist(hit.point, way)
	f.shock = maxf(f.shock, 0.5)
	sound.play(&"slash", 1.2, 0.8)
	sound.play(&"grunt", 0.8, 0.85)
	sound.play(&"cheer", 0.7)
	match_node.arena.cheer(1.0)
	match_node.camera.push_in(hit.point, 1.0)
	_slow(0.14, 1.0)


func _stage_colosseum() -> void:
	var foe := Gladiators.CHAPTERS[arena_foe]
	var hero := story.hero()
	if match_node.arena_id != &"colosseum":
		match_node.set_arena(&"colosseum")
	match_node.set_fighters(Gladiators.profile(hero), Gladiators.profile(foe), Gladiators.build(hero), Gladiators.build(foe))
	Gear.arm(match_node.player, story.kit())
	var kit: Dictionary = (foe.kit as Dictionary).duplicate()
	kit.crest = foe.crest
	Gear.arm(match_node.opponent, kit)
	in_colosseum = true
	in_career = false
	rules.blades = blades
	blades.reset()
	blood.set_sand(true)


func _leave_colosseum() -> void:
	if not in_colosseum:
		return
	in_colosseum = false
	rules.blades = null
	blood.set_sand(false)
	hud.badge = "KO"
	match_node.set_arena(Arena.IDS[place])


func open_colosseum() -> void:
	if page != Page.COLOSSEUM:
		hub_tab = 0
		arena_foe = mini(story.step, Gladiators.CHAPTERS.size() - 1)
	_stage_colosseum()
	_enter(Page.COLOSSEUM)
	blood.clear()
	match_node.reset()
	_present(0, Vector2(0.98, 3.9), 0.85, 0.0)
	_stand_easy()
	menu.show_colosseum()


## Hands down, so that his face can be seen.
func _stand_easy() -> void:
	match_node.player.intent.arm_active[0] = true
	match_node.player.intent.arm_offset[0] = Vector2(-0.10, -0.42)
	match_node.player.intent.arm_active[1] = true
	match_node.player.intent.arm_offset[1] = Vector2(-0.02, -0.34)


func pick_gladiator(index: int) -> void:
	arena_foe = clampi(index, 0, mini(story.step, Gladiators.CHAPTERS.size() - 1))
	hub_tab = 0
	menu.show_colosseum()


func open_shelf(slot: String) -> void:
	shelf = slot
	hub_tab = 1
	menu.show_colosseum()


func wear(id: String) -> void:
	story.wear(shelf, id)
	Gear.arm(match_node.player, story.kit())
	sound.play(&"clank" if id != "" else &"step", 0.6)
	menu.show_colosseum()


func restart_story() -> void:
	story.reset()
	page = Page.TITLE
	open_colosseum()


func colosseum_fight() -> void:
	_save()
	_limbs = 0
	_stage_colosseum()
	hud.badge = "X"
	_begin(2, Gladiators.CHAPTERS[arena_foe].level)


# --- Fight ------------------------------------------------------------------------------------------

func start_free_fight() -> void:
	in_career = false
	_save()
	_stage_free()
	_begin(format, LEVELS[difficulty].level)


var _format := 0

func _begin(which: int, level: int) -> void:
	_format = which
	_enter(Page.FIGHT)
	blood.clear()
	rules.reset_stats()
	round_number = 0
	scores = [0, 0]
	_heat = 0.0
	match_node.brain.level = level
	rules.damage_scale = [1.0, lerpf(0.62, 1.10, match_node.brain.skill())]
	if in_colosseum:
		# The first men are as green as he is; the last ones forgive nothing.
		rules.damage_scale[1] *= lerpf(0.60, 0.95, arena_foe / (Gladiators.CHAPTERS.size() - 1.0))
	hud.names = [match_node.player_profile.display_name, match_node.opponent_profile.display_name]
	hud.endless = FORMATS[which].time <= 0.0
	match_node.camera.shot = FightCamera.Shot.WIDE
	match_node.camera.snap()
	match_node.camera.shot = FightCamera.Shot.FIGHT
	_next_round()


func _next_round() -> void:
	var run := _run
	var f := FORMATS[_format]
	round_number += 1
	_busy = true
	rules.active = false
	match_node.router.release_all()
	match_node.router.enabled = false
	match_node.brain.mode = OpponentBrain.Mode.PASSIVE
	match_node.brain.calm()
	match_node.camera.drama = 0.0
	match_node.reset()
	rules.start_round(round_number == 1)
	clock = f.time
	hud.clock = clock
	hud.round_text = "ROUND %d/%d" % [round_number, f.rounds] if not hud.endless else ("COLOSSEO" if in_colosseum else "ULTIMO SANGUE")
	say("COMBATTETE!" if in_colosseum else ("ROUND %d" % round_number if not hud.endless else "FINO ALLA FINE"), 1.0)
	await _pause_for(1.3)
	if run != _run:
		return
	sound.play(&"clash" if in_colosseum else &"bell", 0.8)
	_busy = false
	rules.active = true
	match_node.router.enabled = true
	match_node.brain.calm()
	match_node.brain.mode = OpponentBrain.Mode.SKILLED


## Down and out of energy, but not finished: the referee counts. The better he fought,
## the sooner he is up and the more he has left.
func _count(who: int) -> void:
	var run := _run
	match_node.camera.drama = 1.0
	touch_hud.visible = false
	_busy = true
	_slow(0.25, 0.7)
	match_node.router.release_all()
	match_node.router.enabled = false
	match_node.brain.mode = OpponentBrain.Mode.PASSIVE
	match_node.brain.calm()
	demo.fighter = null
	var fallen := rules.fighter(who)
	var standing := rules.fighter(1 - who)
	fallen.intent.clear()
	standing.intent.clear()
	await _pause_for(randf_range(0.8, 1.4))
	# Nobody knows beforehand when, or if, he will be up. A light blow: soon. A terrible one:
	# perhaps never. Some try too early and their legs fold again.
	var hurt := rules.damage_done(who)
	var tries_at := maxf(lerpf(1.2, 9.6, hurt) + randfn(0.0, 1.35), 0.6)
	var falters := randf() < clampf(hurt * 0.62 - 0.10, 0.0, 0.6)
	var trying := 0.0
	var number := 0
	var elapsed := 0.0
	var next_number := 0.0
	fallen.shock = 0.0
	while true:
		if run != _run:
			return
		standing.intent.move.x = -standing.facing_basis().x.x * 0.5 if absf(standing.rig.com.x - fallen.rig.com.x) < 1.5 and absf(standing.rig.com.x) < 2.0 else 0.0
		if elapsed >= next_number:
			number += 1
			if number > 10:
				break
			say(str(number), 0.34, Style.CREAM if number < 8 else Style.RED.lightened(0.15), 140.0)
			sound.play(&"tick", 0.8, 0.8)
			next_number = elapsed + randf_range(0.70, 0.92)      # A man counting, not a clock.
		if fallen.knocked_out and elapsed >= tries_at * 0.80:
			fallen.knocked_out = false
			trying = 0.0
		if not fallen.knocked_out:
			trying += 0.1
			if falters and fallen.state == Fighter.State.RISING and trying > 0.45:
				falters = false
				fallen.collapse()
				tries_at = elapsed / 0.80 + randf_range(1.6, 3.6)
			elif fallen.state == Fighter.State.STABLE and trying > 0.4:
				break
		elapsed += 0.1
		await _pause_for(0.1)
	standing.intent.clear()
	if fallen.state != Fighter.State.STABLE:
		fallen.collapse()
		_busy = false
		_end_round(1 - who, true)
		return
	match_node.camera.drama = 0.0
	rules.rise(who)
	fallen.shock = clampf(hurt * 0.45, 0.0, 0.42)          # Up, but the legs still remember.
	touch_hud.visible = Platform.show_touch_controls
	say("SI RIALZA!" if hurt > 0.6 else "IN PIEDI!", 0.8, Style.GOLD)
	sound.play(&"cheer", 0.5)
	await _pause_for(0.5)
	if run != _run:
		return
	_busy = false
	rules.active = true
	match_node.router.enabled = true
	match_node.brain.calm()
	match_node.brain.mode = OpponentBrain.Mode.SKILLED


## winner -1 = the bell rang.
func _end_round(winner: int, by_ko: bool) -> void:
	if _busy:
		return
	var run := _run
	_busy = true
	rules.active = false
	match_node.router.release_all()
	match_node.router.enabled = false
	match_node.player.intent.clear()
	match_node.brain.mode = OpponentBrain.Mode.PASSIVE
	match_node.brain.calm()
	var better := 0 if rules.round_damage[0] >= rules.round_damage[1] else 1
	scores[better] += 10
	scores[1 - better] += 9 - mini(rules.round_downs[1 - better], 2)
	if by_ko:
		match_node.camera.drama = 1.0
		if in_colosseum:
			say("VITTORIA" if winner == 0 else "SCONFITTA", 2.3, Style.GOLD if winner == 0 else Style.RED.lightened(0.12), 170.0)
		else:
			say("KO", 2.3, Style.RED.lightened(0.12), 330.0)
	else:
		sound.play(&"bell", 0.8)
		say("FINE ROUND", 1.2)
	sound.play(&"cheer", 0.6)
	match_node.arena.cheer(1.0)
	await _pause_for(3.4 if by_ko else 2.4)
	if run != _run:
		return
	if by_ko:
		_finish(winner == 0, true)
	elif round_number >= FORMATS[_format].rounds:
		_finish(scores[0] >= scores[1], false)
	else:
		_next_round()


func _finish(won: bool, by_ko: bool) -> void:
	result_won = won
	var how := "KO al round %d" % round_number if by_ko else "Decisione dei giudici: %d a %d" % [scores[0], scores[1]]
	if _format == 2:
		how = "Non si è più rialzato" if won else "Non ti sei più rialzato"
	var detail := ""
	var buttons := []
	var prizes := []
	if in_colosseum:
		var foe := Gladiators.CHAPTERS[arena_foe]
		var again := arena_foe < story.step
		var prize := story.record(arena_foe, won, _limbs)
		prizes = prize.items
		how = "%s non si rialza più" % foe.name if won else "%s ti ha battuto" % foe.name
		if won and not again:
			detail = "Più %s. " % (Roster.STAT_NAMES[prize.stat] as String).to_lower()
			if prize.rank != "":
				detail = "Da oggi sei %s. %s " % [(prize.rank as String).to_lower(), story.rank().text] + detail
			elif story.to_next_rank() > 0:
				detail += "Ancora %d vittori%s e sali di rango." % [story.to_next_rank(), "a" if story.to_next_rank() == 1 else "e"]
		elif not won:
			detail = "Il pubblico alza il pollice: ti lasciano vivere. Tieni premuto a destra per alzare lo scudo, e colpisci quando ha appena finito il suo."
		if won:
			buttons.append(menu._button("Scegli cosa indossare" if prizes.size() else "Avanti", _to_barracks.bind(prizes), true, 28))
		buttons.append(menu._button("Rivincita", colosseum_fight, not won, 28))
		if not won:
			buttons.append(menu._button("Armeria", _to_barracks.bind([]), false, 28))
		buttons.append(menu._button("Menu", show_title, false, 28))
	elif in_career:
		var before := career.rank
		var first_belt := career_rank == 0 and won and not career.weight in career.belts
		career.record_fight(career_rank, won, by_ko)
		if first_belt:
			detail = "La cintura dei pesi %s è tua." % Roster.CLASSES[career.weight].to_lower()
		elif won:
			detail = "Sali dal %s al numero %d." % ["fuori classifica" if before > 10 else "numero %d" % before, career.rank]
		else:
			detail = "Scendi in classifica, ma impari qualcosa: hai un allenamento in più."
		buttons = [menu._button("Torna in palestra", open_career, true, 30)]
	else:
		if not won:
			detail = _advice()
		buttons = [menu._button("Rivincita", start_free_fight, true, 30), menu._button("Cambia", open_free), menu._button("Menu", show_title)]
	_enter(Page.RESULT)
	_portrait(0 if won else 1)
	match_node.opponent.visible = true
	menu.show_result(won, how, detail, rules, buttons, prizes)


## After a fight: straight to the shelf of what was won.
func _to_barracks(prizes: Array) -> void:
	open_colosseum()
	if prizes.size():
		open_shelf(Armoury.ITEMS[prizes[0]].slot)


## Advice chosen from what actually happened.
func _advice() -> String:
	if rules.perfects[0] == 0:
		return "Guarda la spalla che si carica: schiva in quel momento e per un secondo colpisci molto più forte."
	if rules.landed[0] < rules.landed[1]:
		return "Colpisci subito dopo che ha mancato: in quell'istante è scoperto."
	return "Occhio al fiato: senza, i tuoi pugni non fanno più male."


func toggle_pause() -> void:
	if page != Page.FIGHT:
		return
	var on := not get_tree().paused
	match_node.router.release_all()
	get_tree().paused = on
	_pause.visible = not on
	hud.visible = not on
	touch_hud.visible = not on and Platform.show_touch_controls
	if on:
		menu.show_pause()
	else:
		menu.clear()


func give_up() -> void:
	get_tree().paused = false
	if in_colosseum:
		open_colosseum()
	elif in_career:
		career.record_fight(career_rank, false, false)
		open_career()
	else:
		show_title()


# --- Every frame ------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if get_tree().paused:
		return
	if page == Page.FIGHT:
		_footsteps()
		if not _busy:
			_heat = minf(_heat + dt / 110.0, 1.0)
			if not hud.endless:
				var before := clock
				clock = maxf(clock - dt, 0.0)
				hud.clock = clock
				if clock < 10.0 and ceili(before) != ceili(clock):
					sound.play(&"tick", 0.7, 1.3)
				if clock <= 0.0:
					_end_round(-1, false)
		for who in 2:
			var f := rules.fighter(who)
			if f.visual:
				f.visual.set_condition(clampf(0.12 + _heat * 0.75 + (1.0 - rules.stamina[who]) * 0.2, 0.0, 1.0), (100.0 - rules.health[who]) / 130.0)
	elif page in [Page.PLAYER, Page.FOE, Page.CAREER]:
		# The candidate shadow-boxes.
		_show_off -= dt
		if _show_off < 0.0:
			_show_off = randf_range(0.7, 1.9)
			_shadow_box(match_node.opponent if page == Page.FOE else match_node.player)


func _shadow_box(f: Fighter) -> void:
	var side := randi() % 2
	var to := Vector2(0.36 * f.facing_basis().x.x, randf_range(-0.12, 0.2))
	var run := _run
	f.intent.arm_active[side] = true
	for i in 9:
		if run != _run or not is_instance_valid(f):
			return
		f.intent.arm_offset[side] = to * (i + 1.0) / 9.0
		await get_tree().physics_frame
	if is_instance_valid(f):
		f.intent.arm_active[side] = false


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		toggle_pause()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and is_inside_tree() \
			and page == Page.FIGHT and not get_tree().paused and Platform.is_mobile:
		toggle_pause()


# --- Feedback --------------------------------------------------------------------------------------------

func say(text: String, seconds: float, color := Style.CREAM, tall := 118.0) -> void:
	_message.put(text, seconds, color, tall)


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


## Sound at the very instant of contact.
func _on_impact(hit: HitEvent) -> void:
	var who := 0 if hit.attacker == match_node.player else 1
	var now := Time.get_ticks_msec() / 1000.0
	var speed := hit.approach_speed
	if speed < 2.0 or now - _last_impact[who] < 0.09 or not page in [Page.FIGHT, Page.TITLE]:
		return
	_last_impact[who] = now
	var volume := 0.3 if page == Page.TITLE else 1.0
	var power := clampf((speed - 2.0) / 8.0, 0.0, 1.0)
	var head := hit.target in [BodyProfile.Seg.HEAD, BodyProfile.Seg.NECK]
	if hit.shield or hit.clash or hit.blade:
		var plated := hit.defender.gear != null and hit.defender.gear.covers(hit.target)
		var id := &"shield" if hit.shield else (&"clash" if hit.clash else (&"clank" if plated else &"slash"))
		sound.play(id, volume * lerpf(0.35, 1.0, power))
		if id != &"slash":
			air.sparks(hit.point, hit.cut, power)
		match_node.camera.shake(0.006 + power * 0.022)
		return
	if hit.blocked:
		sound.play(&"block", volume * lerpf(0.35, 0.85, power))
		return
	var limb := RagdollRig.limb_of(hit.striker)
	var weight := hit.attacker.limb_load(limb)
	air.impact(hit.point, hit.normal, power, weight)
	var look := hit.attacker.visual
	var target := hit.target
	if target == BodyProfile.Seg.CHEST and hit.point.y < hit.defender.rig.pos[target].y - 0.03:
		target = BodyProfile.Seg.ABDOMEN
	sound.blow(target, power, weight, limb < 2 and look != null and Build.HANDS[look.build.hands] == &"guantoni", volume)
	if page == Page.FIGHT and rules.active:
		match_node.camera.shake(0.008 + power * 0.028)
		if head and speed > 5.5:
			_slow(0.08, lerpf(0.030, 0.075, power))
			match_node.arena.cheer(power * 0.5)


## Air and effort: a jab hisses, a loaded swing is heard coming.
func _on_thrown(who: int) -> void:
	var weight := maxf(maxf(rules.fighter(who).arms.load[0], rules.fighter(who).arms.load[1]), 0.65 * float(rules.fighter(who).legs.side >= 0))
	sound.play(&"swing_heavy" if weight > 0.45 else &"swing", lerpf(0.22, 0.55, weight))
	if randf() < lerpf(0.25, 0.9, weight):
		sound.play(&"exhale", lerpf(0.18, 0.40, weight), 1.06 if who == 0 else 0.92)


func _footsteps() -> void:
	for who in 2:
		var f := rules.fighter(who)
		for side in 2:
			var down := f.steps.is_planted(side)
			var k := who * 2 + side
			if down and not _feet[k] and f.state < Fighter.State.FALLING:
				air.dust(f.rig.sole_position(side), clampf(absf(f.rig.com_vel.x) * 0.16 - 0.04, 0.0, 0.5))
				sound.play(&"step", clampf(0.10 + absf(f.rig.com_vel.x) * 0.10, 0.10, 0.30))
			_feet[k] = down


func _on_damaged(victim: int, amount: float, _hit: HitEvent, _counter: bool) -> void:
	if amount > 5.5 and _hit:
		match_node.camera.push_in(_hit.point, amount / 13.0)
		if page == Page.FIGHT and rules.health[victim] > 0.0:
			_slow(0.30, clampf(amount * 0.016, 0.09, 0.20))
	if amount > 4.0:
		sound.play(&"grunt", clampf(amount / 16.0, 0.25, 0.6), 1.05 if victim == 0 else 0.90)
	if victim == 1:
		match_node.brain.on_was_hit()
	if amount > 0.0:
		hud.flash(victim)


func _on_perfect_dodge(who: int) -> void:
	if who == 0:
		_slow(0.35, 0.28)


func _on_knocked_down(who: int) -> void:
	air.dust(rules.fighter(who).rig.com, 1.0)
	sound.play(&"fall", 0.9)
	sound.play(&"cheer", 0.45)
	match_node.camera.shake(0.035)
	match_node.arena.cheer(0.8)


# --- Settings ---------------------------------------------------------------------------------------------

const SAVED: Array[String] = ["picks", "outfits", "place", "format", "difficulty", "gore", "career_slot"]

func _save() -> void:
	if not persist:
		return
	var d := {sensitivity = Tuning.arm_sensitivity, levels = SoundKit.levels, keys = {}}
	for action: StringName in DesktopInput.bindings:
		d.keys[String(action)] = DesktopInput.bindings[action]
	for key in SAVED:
		d[key] = get(key)
	SaveStore.write("settings", d)


func _load() -> void:
	var d := SaveStore.read("settings")
	if d.is_empty():
		# File of the versions before.
		var cfg := ConfigFile.new()
		if cfg.load(SAVE_PATH) != OK:
			return
		for key in cfg.get_section_keys("game"):
			d[key] = cfg.get_value("game", key)
	for action: StringName in DesktopInput.DEFAULTS:
		var code: Variant = d.get("keys", {}).get(String(action), d.get("keys", {}).get(action))
		if code is int:
			DesktopInput.bindings[action] = code
	var levels: Array = d.get("levels", [])
	for i in mini(levels.size(), 3):
		SoundKit.levels[i] = clampf(levels[i], 0.0, 1.0)
	Tuning.arm_sensitivity = clampf(float(d.get("sensitivity", 1.0)), 0.5, 2.0)
	var most := {"place": Arena.IDS.size() - 1, "format": FORMATS.size() - 1, "difficulty": LEVELS.size() - 1, "gore": 2, "career_slot": Career.SLOTS - 1}
	for key: String in most:
		if d.has(key):
			set(key, clampi(int(d[key]), 0, most[key]))
	if d.get("picks") is Array and d.picks.size() == 2:
		for i in 2:
			picks[i] = clampi(int(d.picks[i]), 0, Roster.FIGHTERS.size() - 1)
	if d.get("outfits") is Dictionary:
		for k: Variant in d.outfits:
			if d.outfits[k] is Dictionary and int(k) < Roster.FIGHTERS.size():
				outfits[int(k)] = Build.sanitize(d.outfits[k])
