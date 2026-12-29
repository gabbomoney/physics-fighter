class_name GameFlow
extends Node
## The game itself: menus, free fights, career, rounds, judges and feedback.

enum Page { TITLE, PLAYER, FOE, SETUP, OUTFIT, CAREER, FIGHT, RESULT, COLOSSEUM, CAREERS, TRAIN, SCENE, WEIGHT }

const Seg := BodyProfile.Seg
const SAVE_PATH := "user://settings.cfg"
const FORMATS: Array[Dictionary] = [
	{name = "3 round", rounds = 3, time = 90.0, text = "Da un minuto e mezzo. Se nessuno crolla decidono i giudici."},
	{name = "5 round", rounds = 5, time = 90.0, text = "La distanza dei titoli: qui conta il fiato."},
	{name = "Ultimo sangue", rounds = 1, time = 0.0, text = "Niente round, niente tempo, niente giudici. Finisce quando uno non si rialza."}]
const TOLL := 0.55                ## Fists and kicks on the street: a fight must have time to be one.
const DARK_TOLL := 0.80         ## Where nobody rings a bell it has to end sooner...
const DARK_DOWNS := 1             ## ...and nobody counts to ten more than once.
const ARENA_TOLL := 0.80      ## In the arena every blow counts more.
const LEVELS: Array[Dictionary] = [
	{name = "Dilettante", level = 2}, {name = "Pro", level = 7}, {name = "Campione", level = 14}, {name = "Spietato", level = 26}]

var persist := true               ## Tests switch this off.
var ceremonies := true            ## Presentations and corner talk. Off together with persist.
var page := Page.TITLE
var match_node: Match
var rules: FightRules
var blood: BloodSystem
var air: AirFx
var sound: SoundKit
var menu: MenuScreen
var gym: Gym
var training := 0                 ## Exercise being played.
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

# --- Free fight choices
var picks: Array[int] = [0, 6]
var outfits := {}                 ## Roster index -> customised Build dictionary.
var place := 3
var format := 0
var difficulty := 0
var gore := 2

# --- Colosseum
var in_colosseum := false
var arena_foe := {}               ## The man in front of him (see Gladiators.foe).
var blades: BladeRules
var drops: SkyDrops
var _marks: Image                 ## The blood he carries from one man to the next.

# --- Current fight
var in_career := false
var bout := {}                    ## The career fight being fought (see Career.bouts).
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
var foe_temper: StringName = &"neutro"
var foe_name := ""
var quirk: Quirk                  ## The habit of the man in the arena.
var foe_words := ""               ## What he said when they were face to face.
var _said := {}                   ## Moments of this fight he has already commented on.
var _corner_choice := -1
var task := {}                    ## What the trainer asked for this fight.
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
	ceremonies = ceremonies and persist
	if persist:
		_load()
		story.load_saved()
		for c in careers:
			c.load_saved()
			if c.moved:                    # He has just been given a story: he starts from what he is worth.
				c.moved = false
				c.edge = maxf(c.edge, _form())
				c.save()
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
	match_node.brain.performed.connect(func(_which: StringName) -> void: chat("mid", 0.75))
	match_node.brain.mime.stamped.connect(_on_stamped)
	_make_blades()
	quirk = Quirk.new(self)
	rules.damaged.connect(func(victim: int, amount: float, _h: HitEvent, _c: bool) -> void: quirk.on_damage(victim, amount))
	drops = SkyDrops.new()
	drops.process_mode = Node.PROCESS_MODE_PAUSABLE
	match_node.add_child(drops)
	drops.bind(rules, blades)
	_listen_drops()
	air = AirFx.new()
	air.process_mode = Node.PROCESS_MODE_PAUSABLE
	match_node.add_child(air)
	air.fighters = [match_node.player, match_node.opponent]
	sound = SoundKit.new()
	add_child(sound)
	_build_interface()
	_listen_falls()
	match_node.fighters_changed.connect(_listen_falls)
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
	rules.shoved.connect(_on_shoved)
	match_node.router.refused.connect(func() -> void:
		if page == Page.FIGHT and hud.tip == "":
			hud.tip = "Qui solo pugni: i calci sono vietati"
			await _pause_for(1.8)
			hud.tip = "")
	rules.slammed.connect(_on_slammed)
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
	gym = Gym.new()
	gym.flow = self
	gym.process_mode = Node.PROCESS_MODE_PAUSABLE
	gym.hud = GymHud.new()
	gym.hud.leave = open_career
	gym.hud.visible = false
	layer.add_child(gym.hud)
	add_child(gym)
	gym.finished.connect(_on_trained)
	menu = MenuScreen.new()
	menu.flow = self
	layer.add_child(menu)
	var notice := RotateNotice.new()
	layer.add_child(notice)
	notice.entered.connect(match_node.router.release_all)
	match_node.router.touch.blocked_rects = [func() -> Rect2: return _pause.get_global_rect().grow(10)]
	get_viewport().size_changed.connect(_layout)
	Platform.safe_changed.connect(_layout)
	Platform.safe_changed.connect(func() -> void:
		if page == Page.TITLE:
			menu.show_title())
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
	foe_temper = Roster.FIGHTERS[picks[1]].temper
	match_node.set_fighters(_profile(picks[0]), _profile(picks[1]), _build(picks[0]), _build(picks[1]))


## beside: who stands next to him in the menus, "" = nobody.
func _stage_career(foe := {}, beside := "") -> void:
	_leave_colosseum()
	_companion = beside
	var mine := career.profile()
	if foe.is_empty() and beside == "":
		match_node.set_fighters(mine, _profile(picks[1]), career.build(), _build(picks[1]))
	elif foe.is_empty():
		match_node.set_fighters(mine, People.profile(beside), career.build(), People.build(beside))
	else:
		foe_temper = foe.temper
		match_node.set_fighters(mine, Roster.profile(foe, foe.stats), career.build(), Build.from_dict(foe.look))


var _companion := ""


## What he has shown so far in the arena, 0..0.9: whoever is that good does not start from zero.
func _form() -> float:
	return clampf(story.best / 145.0, 0.0, 0.9)


func pick_fighter(index: int) -> void:
	picks[1 if page == Page.FOE else 0] = index
	_stage_free()
	_open_selection(page)


# --- Pages -----------------------------------------------------------------------------------

func _enter(next: Page) -> void:
	page = next
	_run += 1
	gym.stop()
	_busy = true
	get_tree().paused = false
	_set_time(1.0)
	rules.active = false
	var hands: bool = next == Page.TRAIN and Career.TRAININGS[training].id in [&"bag", &"mitts"]
	var fighting := next == Page.FIGHT
	match_node.router.release_all()
	match_node.router.set_kicking(false)
	match_node.router.enabled = fighting or hands
	match_node.brain.mode = OpponentBrain.Mode.PASSIVE
	match_node.brain.calm()
	demo.fighter = null
	hud.visible = fighting
	touch_hud.visible = (fighting or hands) and Platform.show_touch_controls
	_pause.visible = fighting
	_message.wipe()
	match_node.player.visible = next != Page.FOE
	match_node.opponent.visible = (not next in [Page.PLAYER, Page.OUTFIT, Page.COLOSSEUM, Page.WEIGHT] and (next != Page.CAREER or _companion != "")) and (next != Page.TRAIN or Career.TRAININGS[training].id == &"mitts")
	for who in 2:
		if rules.fighter(who).visual:
			rules.fighter(who).visual.turn = 0.0
			rules.fighter(who).visual.shift = Vector3.ZERO
	match_node.camera.drama = 0.0
	match_node.camera.side_shift = {Page.TITLE: 0.85, Page.SETUP: 1.5}.get(next, 0.0)
	if fighting or next == Page.TRAIN:
		menu.clear()
	if fighting:
		sound.mood((&"giant" if Gladiators.is_giant(story.run.depth) or story.run.depth >= 50 and randf() < 0.3 else &"arena") if in_colosseum else &"boxing")
	elif next != Page.RESULT:
		sound.mood(&"menu")      # After a fight the band finishes what it was playing.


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
		Page.WEIGHT: _open_selection(Page.PLAYER)
		_: show_title()


func go_next() -> void:
	match page:
		Page.PLAYER:
			if _new_career:
				open_weight()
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


## The last question before the first day: how big. It can be changed at any time.
var weight_pick := 1

func open_weight() -> void:
	weight_pick = Roster.FIGHTERS[picks[0]].weight if page != Page.WEIGHT else weight_pick
	_show_weight()


func pick_weight(which: int) -> void:
	weight_pick = which
	_show_weight()


## The body he will have if he works for it.
func _show_weight() -> void:
	var look := _build(picks[0]).to_dict()
	var full := [10, 10, 11, 10]
	Physique.shape(look, weight_pick, full)
	var e: Dictionary = Roster.FIGHTERS[picks[0]].duplicate()
	e.kg = Physique.kilos(weight_pick, full)
	if not look.dressed:
		look.top = 0
	match_node.set_fighters(Roster.profile(e, full), match_node.opponent_profile, Build.from_dict(look), match_node.opponent_build)
	_enter(Page.WEIGHT)
	match_node.reset()
	_present(0)
	_stand_easy()
	menu.show_weight(weight_pick)


func begin_career() -> void:
	var taken := []
	for c in careers:
		if c.active and c != career:
			taken.append(c.origin)
	career.start(picks[0], _build(picks[0]), weight_pick, taken, _form())
	_new_career = false
	hub_tab = 0
	open_career()


func open_career() -> void:
	if not career.active:
		open_careers()
		return
	in_career = true
	var told := career.scene()
	if not told.is_empty():
		show_scene(told)
		return
	var beside := {0: career.coach, 1: career.manager, 3: career.coach}.get(hub_tab, "") as String
	_open_hub(beside)


const CAREER_TABS: Array[String] = ["Palestra", "Storia", "Classifica", "Angolo", "Look", "Trofei"]
const LOOK_TAB := 4


func _open_hub(beside: String) -> void:
	_stage_career({}, beside)
	var home: StringName = Circuits.PLACES[career.here()].arena if career.here() != "" else &"ring"
	if home == &"cage" or home == &"stage":
		home = &"ring"               # Between two nights everybody goes back to the same old gym.
	if match_node.arena_id != home:
		match_node.set_arena(home)
	_enter(Page.CAREER)
	blood.clear()
	match_node.reset()
	_present(0, Vector2(0.98, 3.9), 0.75, 0.0)
	_place_companion()
	_stand_easy()
	_show_off = 1.0
	menu.show_career()


## A step behind and a little to the side, arms down, looking at the same thing.
func _place_companion() -> void:
	if _companion == "" or match_node.opponent.visual == null:
		return
	var v := match_node.opponent.visual
	v.shift = Vector3(-1.35 * 0.5 - 0.02, 0.0, -0.95)
	v.turn = 1.05
	match_node.player.visual.shift = Vector3(-0.20, 0.0, 0.0)
	match_node.opponent.intent.arm_active = [true, true]
	match_node.opponent.intent.arm_offset = [Vector2(0.24, -0.62), Vector2(0.24, -0.62)]


## Somebody has something to say.
func show_scene(s: Dictionary, reply := {}) -> void:
	var says: Dictionary = reply if not reply.is_empty() else s
	var who: String = says.get("who", "")
	_stage_career({}, who)
	var where: StringName = Circuits.PLACES[says.place].arena
	if match_node.arena_id != where:
		match_node.set_arena(where)
	_enter(Page.SCENE)
	blood.clear()
	match_node.reset()
	match_node.player.visible = who == ""
	match_node.opponent.visible = who != ""
	_present(0 if who == "" else 1, Vector2(1.22, 2.9), 0.85, 760.0)
	match_node.camera.snap()
	match_node.camera.snap()
	if who == "":
		_stand_easy()
	else:
		match_node.opponent.intent.arm_active = [true, true]
		match_node.opponent.intent.arm_offset = [Vector2(0.24, -0.62), Vector2(0.24, -0.62)]
	menu.show_scene(says, who, not reply.is_empty())


func answer(which: int) -> void:
	var reply := career.answer(which)
	if reply.is_empty():
		open_career()
	else:
		sound.play(&"bell", 0.35)
		show_scene({}, reply)


## The envelopes on the table.
func open_offers() -> void:
	_stage_career({}, career.manager)
	_enter(Page.CAREER)
	match_node.reset()
	match_node.player.visible = false
	match_node.opponent.visible = career.manager != ""
	_present(1, Vector2(1.10, 3.3), 0.75, 1010.0)
	match_node.opponent.intent.arm_active = [true, true]
	match_node.opponent.intent.arm_offset = [Vector2(0.24, -0.62), Vector2(0.24, -0.62)]
	menu.show_offers("")


func sign_offer(i: int) -> void:
	career.sign_deal(i)
	sound.play(&"bell", 0.7)
	open_career()


func haggle(i: int) -> void:
	var name: String = Circuits.PLACES[career.proposals()[i].league].name
	var how := career.haggle(i)
	sound.play(&"cheer" if how > 0 else &"tick", 0.5)
	menu.show_offers({1: "%s ha ceduto. La cifra è salita." % name, 0: "%s non si muove di un euro." % name, -1: "%s si è alzata dal tavolo." % name}[how])


func career_weight(which: int) -> void:
	career.set_weight(which)
	open_career()


func hire_coach(id: String) -> void:
	if career.hire(id):
		sound.play(&"bell", 0.5)
	open_career()


func pick_manager(id: String) -> void:
	if career.pick_manager(id):
		sound.play(&"bell", 0.5)
	open_career()


func buy_session() -> void:
	if career.buy_session():
		sound.play(&"bell", 0.4)
	menu.show_career()


func erase_career() -> void:
	career.erase()
	open_careers()


## Rooms of the gym and of the barracks.
func open_hub_tab(which: int) -> void:
	if page == Page.COLOSSEUM:
		hub_tab = which
		# Beside the choices he stands closer and to the right.
		_present(0, Vector2(1.06, 3.35) if which == 1 else Vector2(0.98, 3.9), 0.85, MenuScreen.PANEL if which == 1 else 0.0)
		menu.show_colosseum()
	elif which == LOOK_TAB:
		open_outfit()
	else:
		hub_tab = which
		open_career()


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
		match_node.set_fighters(c.profile(), match_node.opponent_profile, c.build(), match_node.opponent_build)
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
func _shoot(f: Fighter, size := Vector2i(330, 470), from := Vector3.INF, to := Vector3.ZERO, wide := 26.0) -> Texture2D:
	var room := SubViewport.new()
	room.size = size
	room.msaa_3d = Viewport.MSAA_2X
	match_node.add_child(room)
	var cam := Camera3D.new()
	room.add_child(cam)
	cam.fov = wide
	var at := f.rig.pos[Seg.PELVIS]
	var eye := Vector3(at.x + 1.35, 1.52, 2.35)
	if from.is_finite():
		cam.look_at_from_position(from, to)
	else:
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
	if career.points <= 0 or career.stats[which] >= Career.TOP_STAT:
		return
	training = which
	_stage_career({}, career.coach)
	match_node.set_arena(&"ring")
	_enter(Page.TRAIN)
	blood.clear()
	match_node.reset()
	match_node.camera.shot = FightCamera.Shot.GYM if which >= 2 else FightCamera.Shot.FIGHT
	match_node.camera.snap()
	gym.begin(Career.TRAININGS[which].id, career.done[which])


## For whoever is in a hurry: it counts, but little.
func train_quickly(which: int) -> void:
	if career.train(which, 0):
		sound.play(&"body", 0.8)
		match_node.redress(0, career.build())
		_apply_turn()
		menu.show_career()


func _on_trained(score: int, grade: int) -> void:
	var run := _run
	var before: int = career.stats[training]
	var shape := career.physique_name()
	var record: bool = score > career.best[training]
	career.best[training] = maxi(score, career.best[training])
	career.train(training, grade)
	sound.play(&"bell", 0.6)
	await _pause_for(0.9)
	if run != _run:
		return
	_stage_career()
	_enter(Page.RESULT)
	match_node.reset()
	match_node.opponent.visible = false
	_portrait(0)
	menu.show_trained(training, score, grade, record, before, career, shape)


## Shirt off, shirt on: the quickest way to see where the work went.
func toggle_shirt() -> void:
	if career.build().dressed:
		return
	if career.outfit.get("top", 0) == 0:
		career.outfit["top"] = maxi(int(career.outfit.get("shirt", 1)), 1)
	else:
		career.outfit["shirt"] = career.outfit.top
		career.outfit["top"] = 0
	career.save()
	match_node.redress(0, career.build())
	_apply_turn()
	menu.show_career()


func career_fight(which: int) -> void:
	var able := career.bouts()
	if which >= able.size():
		return
	in_career = true
	bout = able[which]
	_stage_career(bout.foe)
	match_node.set_arena(bout.arena)
	task = career.task(bout)
	_begin(0, bout.level, {name = Circuits.PLACES[bout.place].name, rounds = bout.rounds, time = bout.time})
	match_node.brain.remember(career.grudge(foe_name))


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
	blades.crushed.connect(func(hit: HitEvent, victim: int, quality: float) -> void:
		blood.on_hit(hit, clampf(0.55 + quality * 0.5, 0.0, 1.0), victim, 60.0, 2.0)
		air.impact(hit.point, hit.cut.normalized(), 1.0, 1.0)
		sound.play(&"heavy", 1.3, 0.72)
		sound.play(&"clank", 0.35, 0.5)
		hit.defender.wall.send(hit.attacker.facing_basis().x.x, lerpf(2.6, 5.2, clampf(quality, 0.0, 1.0)) * clampf(95.0 / hit.defender.profile.total_mass, 0.5, 1.1))
		match_node.camera.shake(0.05)
		match_node.camera.push_in(hit.point, 0.9)
		_slow(0.15, 0.32))
	blades.impaled.connect(func(hit: HitEvent, victim: int, quality: float) -> void:
		blood.impale(hit, victim, quality)
		air.mist(hit.point, hit.cut)
		sound.play(&"slash", 1.2, 0.7)
		sound.play(&"belly", 0.9, 0.8)
		sound.play(&"grunt", 0.9, 0.8)
		_shout(0.9)
		match_node.arena.cheer(1.0)
		match_node.camera.push_in(hit.point, 1.0)
		_slow(0.12, 0.75))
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
	_shout(1.0)
	match_node.arena.cheer(1.0)
	match_node.camera.push_in(hit.point, 1.0)
	_slow(0.14, 1.0)


## What the crowd throws, and what becomes of it.
func _listen_drops() -> void:
	drops.thrown.connect(func(shout: String) -> void:
		say(shout, 0.8, Style.GOLD, 56.0)
		sound.play(&"cheer", 0.55)
		match_node.arena.cheer(0.6))
	drops.landed.connect(func(at: Vector3) -> void:
		air.dust(at, 1.0)
		sound.play(&"clank" if drops.item.id != "sasso" else &"fall", 0.6))
	drops.taken.connect(func(who: int, _id: String) -> void:
		sound.play(&"clash", 0.5)
		match_node.brain.tempt(NAN)
		match_node.camera.push_in(rules.fighter(who).rig.pos[Seg.HAND_R], 0.5)
		_slow(0.30, 0.25))
	drops.broken.connect(func(who: int, id: String) -> void:
		var at := rules.fighter(who).rig.pos[Seg.HAND_R]
		sound.play(&"block" if id in ["sasso", "mazza"] else &"clash", 0.9, 0.8)
		air.dust(at, 0.8)
		if id != "sasso":
			air.sparks(at, Vector3.UP, 0.8))
	rules.stoned.connect(func(_who: int, hit: HitEvent) -> void:
		sound.play(&"heavy", 1.0, 0.85)
		air.mist(hit.point, hit.normal)
		_slow(0.16, 0.22))
	rules.damaged.connect(func(victim: int, amount: float, _hit: HitEvent, _counter: bool) -> void:
		if in_colosseum and victim == 1 and rules.active:
			rules.health[0] = minf(rules.health[0] + amount * 0.12 * story.gift_count("sangue"), 100.0)
		if in_colosseum:
			if victim == 0 and amount > 4.0:
				_wronged = 2.0
			_might())


## How hard he hits now: wine, and what is left of him.
func _might() -> void:
	var next: Array = story.run.get("next", [])
	var dying := rules.health[0] < 35.0
	rules.damage_scale[0] = (1.22 if "vino" in next else 1.0) * (1.30 if "scommessa" in next else 1.0) * (1.0 + 0.20 * story.gift_count("furore") if dying else 1.0) \
		* (1.0 + 0.15 * story.gift_count("grazia") if rules.health[1] < 22.0 else 1.0) * (1.0 + 0.20 * story.gift_count("vendetta") if _wronged > 0.0 else 1.0)
	rules.guarded[0] = (0.84 if "fasce" in next else 1.0) * (1.15 if "scommessa" in next else 1.0) * (1.0 - 0.14 * story.gift_count("cicatrice") if dying else 1.0)


var _wronged := 0.0               ## Seconds left to pay him back.


## He should be dead. The gods, or his stubbornness, say no.
func not_yet() -> bool:
	if not in_colosseum or not story.not_yet():
		return false
	rules.health[0] = 28.0
	match_node.player.shock = 0.0
	match_node.opponent.wall.send(match_node.player.facing_basis().x.x, 3.4)
	say("NON ANCORA", 1.3, Style.GOLD, 130.0)
	_shout(1.0)
	match_node.arena.cheer(1.0)
	_slow(0.2, 0.8)
	return true


func _stage_colosseum() -> void:
	arena_foe = story.foe()
	var hero := story.hero()
	if match_node.arena_id != &"colosseum":
		match_node.set_arena(&"colosseum")
	match_node.set_fighters(Gladiators.profile(hero), Gladiators.profile(arena_foe), Gladiators.build(hero), Gladiators.build(arena_foe))
	in_colosseum = true
	in_career = false
	(match_node.arena as ColosseumArena).honour(Gladiators.rank_at(story.best), hero.name, Gladiators.profile(hero), Gladiators.build(hero))
	foe_temper = arena_foe.temper
	rules.blades = blades
	rules.mortal = true
	blades.reset()
	blood.savage = true
	blood.set_sand(true)
	drops.clear()


func _leave_colosseum() -> void:
	drops.clear()
	if not in_colosseum:
		return
	in_colosseum = false
	quirk.end()
	_marks = null
	rules.blades = null
	rules.mortal = false
	blood.savage = false
	blood.set_sand(false)
	hud.badge = "KO"
	match_node.set_arena(Arena.IDS[place])


func open_colosseum() -> void:
	if page != Page.COLOSSEUM:
		hub_tab = 0
	_marks = null
	_stage_colosseum()
	_enter(Page.COLOSSEUM)
	blood.clear()
	match_node.reset()
	_present(0, Vector2(0.98, 3.9), 0.85, 0.0)
	_stand_easy()
	if not _ceremony(open_colosseum):
		menu.show_colosseum()


## A new name: everybody stands up, and he sees himself with what he has won. False when there
## is nothing to celebrate.
func _ceremony(after: Callable) -> bool:
	var now := Gladiators.rank_at(story.best)
	if now <= story.crowned:
		return false
	var gains := []
	for i in range(story.crowned + 1, now + 1):
		if Gladiators.RANKS[i].gain != "":
			gains.append(Gladiators.RANKS[i].gain)
	story.crowned = now
	story.save()
	var hero := story.hero()
	(match_node.arena as ColosseumArena).honour(now, hero.name, Gladiators.profile(hero), Gladiators.build(hero))
	match_node.reset()
	match_node.redress(0, Gladiators.build(hero))
	match_node.opponent.visible = false
	_present(0, Vector2(0.98, 3.9), 0.85, 700.0)
	_stand_easy()
	_shout(1.0)
	match_node.arena.cheer(1.0)
	if now >= 6:
		_chant_later()
	menu.show_ceremony(Gladiators.RANKS[now], gains, after)
	return true


# --- The card for his friends -----------------------------------------------------------------

var card: Image

func open_card() -> void:
	var run := _run
	menu.show_card(null)
	_stand_easy()
	await _pause_for(0.35)
	if run != _run:
		return
	var f := match_node.player
	var at := f.rig.pos[Seg.PELVIS]
	var turned := f.visual.turn
	f.visual.turn = -0.62
	await _pause_for(0.45)              # The cloak needs a moment to come round.
	if run != _run:
		return
	var photo: Texture2D = await _shoot(f, HeroCard.SIZE, Vector3(at.x + 0.10, 1.30, 3.05), Vector3(at.x + 0.10, 1.05, at.z), 34.0)
	f.visual.turn = turned
	var room := SubViewport.new()
	room.size = HeroCard.SIZE
	room.disable_3d = true
	add_child(room)
	room.add_child(HeroCard.new(photo, story))
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	card = room.get_texture().get_image()
	room.queue_free()
	if run == _run and page == Page.COLOSSEUM:
		menu.show_card(ImageTexture.create_from_image(card))


func send_card() -> void:
	HeroCard.send(card, "Ho battuto %d uomini nel Colosseo. Mi chiamano %s. Tu quanti ne batti?" % [story.best, story.rank().name])


## Hands down, so that his face can be seen.
func _stand_easy() -> void:
	match_node.player.intent.arm_active = [true, true]
	match_node.player.intent.arm_offset = [Vector2(-0.24, -0.62), Vector2(-0.24, -0.62)]


## Where this life begins: from the first man, or from a door already opened.
func start_from(depth: int) -> void:
	story.begin(depth)
	story.save()
	open_colosseum()


var _spoils := []

## A gift from the gods, then the next man.
func take_gift(id: String) -> void:
	story.take(id)
	sound.play(&"bell", 0.5)
	if page == Page.RESULT:
		if story.owed() > 0:
			menu.show_spoils(_spoils[0], _spoils[1], story, _spoils[2])      # A giant is worth two.
		else:
			colosseum_fight()
	else:
		open_colosseum()


## Hair, beard, skin, trunks. What he is worth in a fight is only earned in there.
func restyle_hero(key: String, value: int) -> void:
	if key == "pride":
		story.pride = value
	else:
		story.look = Build.sanitize(story.look.merged({key: value}, true))
	story.save()
	match_node.redress(0, Gladiators.build(story.hero()))
	_stand_easy()
	_apply_turn()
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
	_begin(2, arena_foe.level)


# --- Fight ------------------------------------------------------------------------------------------

func start_free_fight() -> void:
	in_career = false
	task = {}
	_save()
	_stage_free()
	_begin(format, LEVELS[difficulty].level)


var _format := {}                 ## Rounds and time of this fight.
var _scared := false              ## The man in front of him knows who he is.

func _begin(which: int, level: int, format_ := {}) -> void:
	_format = FORMATS[which] if format_.is_empty() else format_
	_enter(Page.FIGHT)
	if in_colosseum and _marks:
		blood.next_man()
		match_node.player.visual.marks.copy_from(_marks)
		match_node.player.visual.mark_dirty()
	else:
		blood.clear()
	rules.reset_stats()
	round_number = 0
	scores = [0, 0]
	_heat = 0.0
	match_node.brain.level = level
	_said = {}
	_corner_rest = -1.0
	_quiet = randf_range(3.0, 6.0)
	foe_name = match_node.opponent_profile.display_name
	foe_words = Voices.line(arena_foe.id, "hello") if in_colosseum else Temper.line(foe_temper, "hello")
	rules.toll = ARENA_TOLL if in_colosseum else (DARK_TOLL if in_career and bout.time <= 0.0 else TOLL)
	rules.level_field()
	var fists: bool = in_career and not in_colosseum and bout.boxing
	match_node.router.fists_only = fists
	touch_hud.fists_only = fists
	var skill := match_node.brain.skill()
	rules.damage_scale = [1.0, lerpf(0.66, 1.42, skill)]
	if in_colosseum:
		match_node.brain.become(foe_temper)
		match_node.brain.greed = arena_foe.greed
		match_node.brain.wits = arena_foe.wits
		match_node.brain.moves = arena_foe.get("moves", [])
		match_node.brain.tempt(NAN)
		# The first men are as green as he is; the last ones forgive nothing.
		rules.damage_scale[1] = lerpf(0.56, 1.22, skill) + 0.14 * arena_foe.wits
		# Beyond the fortieth they have heard how he fights: harder to break, heavier hands.
		var fame := maxf(story.run.depth - 40.0, 0.0)
		rules.damage_scale[1] *= 1.0 + minf(fame * 0.004, 0.30)
		rules.guarded[1] = 1.0 / (1.0 + minf(fame * 0.006, 0.45))
		match_node.brain.manners = Mime.OF.get(arena_foe.id, [])
		_wronged = 0.0
		drops.clear()
		drops.plan(story.run.depth, "favore" in story.run.get("next", []))
		rules.health[0] = story.run.health
		_might()
		match_node.brain.strong = arena_foe.get("strong", -1)
		quirk.begin(arena_foe.get("quirk", &""))
		story.arm(rules, match_node.brain, drops)
		# Some of them have heard the stories, and for a moment they wish they were elsewhere.
		_scared = Gladiators.rank_at(story.best) >= 6 and not arena_foe.has("quirk") and not Gladiators.is_giant(story.run.depth) and randf() < 0.34
		if _scared:
			foe_words = Voices.fear()
		for part: Array in [["soft", 1.35], ["hard", 0.30 if arena_foe.get("very_hard", false) else 0.62]]:
			if arena_foe.has(part[0]):
				rules.softness[1][arena_foe[part[0]]] = part[1]
	else:
		match_node.brain.become(foe_temper)
		var who := Temper.of(foe_temper)
		# Beginners react, professionals think.
		match_node.brain.wits = clampf((skill - 0.55) * 0.45, 0.0, 0.18)
		match_node.brain.moves = [who.song] if who.song.size() else []
		if in_career:
			_arm_career(skill)
		for part: Array in [[who.soft, 1.35], [who.hard, 0.80]]:
			if part[0] != "":
				rules.softness[1][part[0]] = part[1]
				if part[0] == "head":
					rules.softness[1]["chin"] = part[1]
	hud.names = [match_node.player_profile.display_name, match_node.opponent_profile.display_name]
	hud.endless = _format.time <= 0.0
	match_node.camera.shot = FightCamera.Shot.WIDE
	match_node.camera.snap()
	match_node.camera.shot = FightCamera.Shot.FIGHT
	_open_fight()


## The leagues are full of people who think, and who have heard of him.
func _arm_career(skill: float) -> void:
	var known := maxf(career.edge, 0.0)
	match_node.brain.boxer = bout.boxing
	match_node.brain.wits = clampf(0.10 + 0.55 * smoothstep(0.60, 0.97, skill) * float(career.licensed()) + 0.80 * known + (0.15 if bout.kind in ["boss", "title", "final", "rival"] else 0.0), 0.0, 1.0)
	rules.damage_scale[1] *= 1.0 + (0.22 if career.edge > 0.0 else 0.55) * career.edge
	if bout.time <= 0.0:
		rules.most_downs = DARK_DOWNS
	rules.guarded[1] *= 1.0 - 0.7 * minf(career.edge, 0.0)
	rules.guarded[1] /= 1.0 + 0.50 * known + (0.10 if bout.kind in ["boss", "title", "final"] else 0.0)
	career.arm(rules)
	if bout.foe.get("hello", "") != "":
		foe_words = bout.foe.hello


## He is introduced once, before the first bell.
func _open_fight() -> void:
	var run := _run
	if ceremonies:
		await _present_foe()
		if run != _run:
			return
	_next_round()


func _next_round() -> void:
	var run := _run
	var f := _format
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
	if in_career and round_number == 1:
		rules.health[0] -= career.bruises()
	if in_colosseum:
		rules.health[0] = story.run.health
		quirk.on_start()
		rules.health[1] -= story.dread()
	clock = f.time
	hud.clock = clock
	hud.round_text = "ROUND %d/%d" % [round_number, f.rounds] if not hud.endless else ("UOMO %d" % (story.run.depth + 1) if in_colosseum else "ULTIMO SANGUE")
	say("SOPRAVVIVI!" if in_colosseum else ("ROUND %d" % round_number if not hud.endless else "FINO ALLA FINE"), 1.0)
	await _pause_for(1.3)
	if run != _run:
		return
	sound.play(&"clash" if in_colosseum else &"bell", 0.8)
	_busy = false
	rules.active = true
	match_node.router.enabled = true
	match_node.brain.calm()
	match_node.brain.mode = OpponentBrain.Mode.SKILLED
	if in_colosseum:
		if _scared:
			match_node.brain.still = 1.4
		if Gladiators.rank_at(story.best) >= 6:
			sound.play(&"chant", 0.5)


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
	if who == 1:
		_speak("risen")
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
			_last_blood(winner)
			say("MORTO" if winner == 0 else "SEI MORTO", 2.3, Style.GOLD if winner == 0 else Style.RED.lightened(0.12), 170.0)
		else:
			say("KO", 2.3, Style.RED.lightened(0.12), 330.0)
	else:
		sound.play(&"bell", 0.8)
		say("FINE ROUND", 1.2)
	if by_ko:
		# One clean blow, or a man he should not have beaten: they lose their minds.
		_shout(clampf(0.75 + _final / 40.0, 0.75, 1.1) if winner == 0 else 0.6)
		if in_colosseum and winner == 0 and Gladiators.rank_at(story.best) >= 6:
			_chant_later()
	else:
		sound.play(&"cheer", 0.6)
	match_node.arena.cheer(1.0)
	if by_ko and winner == 1:
		match_node.brain.show_off()       # His moment.
	await _pause_for(3.4 if by_ko else 2.4)
	if run != _run:
		return
	if by_ko:
		_finish(winner == 0, true)
	elif round_number >= _format.rounds:
		_finish(scores[0] >= scores[1], false)
	else:
		if ceremonies and not in_colosseum:
			await _corner()
			if run != _run:
				return
		_next_round()


func _finish(won: bool, by_ko: bool) -> void:
	result_won = won
	var how := "KO al round %d" % round_number if by_ko else "Decisione dei giudici: %d a %d" % [scores[0], scores[1]]
	if _format.time <= 0.0:
		how = "Non si è più rialzato" if won else "Non ti sei più rialzato"
	var detail := ""
	var buttons := []
	if in_colosseum:
		_after_arena(won)
		return
	if in_career:
		var paid := _close_career(won, by_ko)
		detail = "\n".join(paid.notes)
		_enter(Page.RESULT)
		_portrait(0 if won else 1)
		match_node.opponent.visible = true
		menu.show_purse(won, how, detail, paid, Temper.line(foe_temper, "lost" if won else "won"))
		return
	else:
		if not won:
			detail = _advice()
		buttons = [menu._button("Rivincita", start_free_fight, true, 30), menu._button("Cambia", open_free), menu._button("Menu", show_title)]
	_enter(Page.RESULT)
	_portrait(0 if won else 1)
	match_node.opponent.visible = true
	menu.show_result(won, how, detail, rules, buttons, Temper.line(foe_temper, "lost" if won else "won"))


## The books of a career fight, once and for all.
func _close_career(won: bool, by_ko: bool) -> Dictionary:
	var all := maxf(rules.dealt[0], 0.01)
	var did := won and Career.task_done(task.get("id", ""), rules, round_number)
	var paid := career.close(bout, won, {left = rules.health[0], rounds = round_number, ko = by_ko, perfects = rules.perfects[0], kicks = rules.blows[0][4] / all, body = rules.blows[0][3] / all, downs = rules.downs[0], with = rules.best_blow(0), bonus = did})
	paid.task = "" if not won or not task.has("text") else "%s: %s." % [task.text, "fatto, un allenamento in più" if did else "non riuscito"]
	return paid


## A blade still inside him stays there.
func _last_blood(winner: int) -> void:
	var g := rules.fighter(winner).gear
	if g and g.inside == rules.fighter(1 - winner):
		g.leave_in()


## One man less, or the end of this life.
func _after_arena(won: bool) -> void:
	var foe := arena_foe
	var beaten := 0
	var before := story.best
	var prize := {}
	if won:
		_marks = match_node.player.visual.marks.duplicate() if match_node.player.visual else null
		prize = story.won(rules.health[0], _limbs)
	else:
		_marks = null
		beaten = story.died()
	_enter(Page.RESULT)
	_portrait(0 if won else 1)
	match_node.opponent.visible = true
	if won:
		var words := Voices.line(foe.id, "lost")
		_spoils = [foe, prize, words]
		if not _ceremony(func() -> void:
				_portrait(0)
				menu.show_spoils(foe, prize, story, words)):
			menu.show_spoils(foe, prize, story, words)
	else:
		menu.show_death(foe, beaten, before, story, Voices.line(foe.id, "won"))


# --- The man in front of you ------------------------------------------------------------------------

## Face to face before the bell: who he is, how he fights, what he has to say.
func _present_foe() -> void:
	var run := _run
	match_node.reset()
	hud.visible = false
	touch_hud.visible = false
	_pause.visible = false
	match_node.player.visible = false
	_present(1, Vector2(1.30, 2.75), 0.95, 640.0)
	match_node.camera.snap()
	match_node.camera.snap()          # Twice: the shift depends on the distance just taken.
	var words := foe_words
	if in_career:
		var past := career.history(foe_name)
		if career.grudge(foe_name) >= 0:
			words = Temper.REMATCH[(past[0] + past[1]) % Temper.REMATCH.size()] % _blow_name(career.grudge(foe_name))
		elif past[1] > 0:
			words = Temper.REVENGE[past[1] % Temper.REVENGE.size()]
	foe_words = words
	_corner_choice = -1
	if in_colosseum:
		menu.show_versus("%s" % foe_name, {name = "%d   %s" % [story.run.depth + 1, arena_foe.title], text = arena_foe.text, weak = arena_foe.weak}, foe_words, "")
	else:
		var about := Temper.of(foe_temper).duplicate()
		if in_career:
			about.name = "%s   %d kg, %d cm" % [bout.foe.nick if bout.foe.nick != "" else about.name, bout.foe.kg, roundi(bout.foe.tall * 178.0)]
			if bout.foe.get("bio", "") != "":
				about.text = bout.foe.bio
		menu.show_versus(foe_name, about, words, task.get("text", "") if in_career else "")
	match_node.brain.show_off(match_node.brain.manners[0] if match_node.brain.manners.size() else &"")
	await _until_chosen(7.0)
	if run != _run:
		return
	match_node.brain.mime.stop()
	_back_to_ring()


func _back_to_ring() -> void:
	menu.clear()
	hud.visible = true
	touch_hud.visible = Platform.show_touch_controls
	_pause.visible = true
	for who in 2:
		rules.fighter(who).visible = true
		if rules.fighter(who).visual:
			rules.fighter(who).visual.turn = 0.0
	match_node.camera.side_shift = 0.0
	match_node.camera.shot = FightCamera.Shot.FIGHT
	match_node.camera.snap()


static func _blow_name(kind: int) -> String:
	return ["quel diretto", "quel colpo caricato", "quel montante", "quel colpo al corpo", "quel calcio"][clampi(kind, 0, 4)]


func choose(index: int) -> void:
	_corner_choice = index


func _until_chosen(seconds: float) -> void:
	var run := _run
	var left := seconds
	while left > 0.0 and _corner_choice < 0 and run == _run:
		await _pause_for(0.05)
		left -= 0.05


## A minute on the stool, squeezed into a few seconds: one thing only.
var _corner_rest := -1.0          ## Time to answer after a dodge, as it was at the first bell.

func _corner() -> void:
	var run := _run
	_corner_choice = -1
	hud.visible = false
	touch_hud.visible = false
	_pause.visible = false
	match_node.reset()
	match_node.opponent.visible = false
	_present(0, Vector2(1.18, 3.0), 0.8, 640.0)
	match_node.camera.snap()
	match_node.camera.snap()          # Twice: the shift depends on the distance just taken.
	menu.show_corner(round_number, scores, rules, Temper.of(foe_temper), _corner_advice())
	await _until_chosen(14.0)
	if run != _run:
		return
	rules.breath = [1.0, 1.0]
	if _corner_rest < 0.0:
		_corner_rest = rules.counter_time
	rules.counter_time = _corner_rest
	match _corner_choice:
		1: rules.health[0] = minf(rules.health[0] + 12.0, 100.0)
		2: rules.counter_time = _corner_rest + 0.6
		_: rules.breath[0] = 1.35
	# The other corner works too.
	if rules.health[1] < 60.0:
		rules.health[1] = minf(rules.health[1] + 10.0, 100.0)
	else:
		rules.breath[1] = 1.25
	_back_to_ring()


## What the trainer has really seen in this fight.
func _corner_advice() -> String:
	var who := Temper.of(foe_temper)
	var mine: Array = rules.blows[0]
	var all := maxf(rules.dealt[0], 0.01)
	if rules.thrown[0] > 12 and rules.landed[0] < rules.thrown[0] * 0.35:
		return "Colpisci l'aria. Aspetta che attacchi lui, poi rispondi."
	if mine.max() / all > 0.62 and float(who.learns) >= 0.4:
		return "Ti sta imparando: hai usato quasi solo %s. Cambia." % Temper.HABITS[rules.best_blow(0)]
	if who.soft != "" and (mine[3] if who.soft == "body" else (mine[4] if who.soft == "legs" else mine[2])) / all < 0.2:
		return Temper.CORNER[who.soft]
	if in_career and randf() < 0.45:
		var lines: Array = People.COACHES[career.coach].corner
		return lines[randi() % lines.size()]
	if rules.perfects[0] == 0:
		return "Non stai schivando. Guarda la spalla che si carica e togliti."
	return who.weak


## Thoughts out loud, once each.
func _comment() -> void:
	if page != Page.FIGHT:
		return
	if rules.health[1] < 50.0 and rules.health[1] > 0.0:
		_speak("hurt")
	elif rules.health[0] < 50.0 and rules.health[0] > 0.0:
		_speak("ahead")


var _quiet := 4.0                 ## Seconds before he opens his mouth again.
var _air := 0.0                   ## Seconds since the last thing he said.
const BREATH := 3.6               ## Time to read one line before the next.


## Small talk. sure: how likely, it depends on what has just happened.
func chat(moment: String, sure := 1.0) -> void:
	if page != Page.FIGHT or _busy or not rules.active or _air < BREATH or randf() > sure or rules.health[1] <= 0.0:
		return
	if quirk.id == &"sleeper" and match_node.brain.still > 0.0:
		return
	var words := Banter.line(arena_foe.id if in_colosseum else foe_temper, moment)
	if words == "":
		return
	hud.speak(words)
	_air = 0.0
	_quiet = randf_range(6.0, 10.5)


## Every now and then he has something to say, and it depends on how things are going.
func _small_talk(dt: float) -> void:
	_air += dt
	_quiet -= dt
	if rules.health[1] < 16.0 and not _said.has("brink"):
		if _air > 1.5:
			_said["brink"] = true
			_air = BREATH
			chat("brink")
		return
	if _quiet > 0.0:
		return
	var gap := absf(match_node.player.rig.com.x - match_node.opponent.rig.com.x)
	if rules.health[0] < 26.0 and randf() < 0.45:
		chat("low")
	elif gap > 2.0 and randf() < 0.7:
		chat("far")
	else:
		chat("mid")


func _speak(moment: String) -> void:
	if _said.has(moment):
		return
	_said[moment] = true
	_air = 0.0
	_quiet = randf_range(5.0, 9.0)
	hud.speak(Voices.line(arena_foe.id, moment) if in_colosseum else Temper.line(foe_temper, moment))


## Something only he would say, whenever he feels like it.
func speak_now(moment: String) -> void:
	var words := Voices.line(arena_foe.id, moment)
	if words != "" and page == Page.FIGHT:
		_air = 0.0
		hud.speak(words)


## He lies there, the crowd believes it, and then he gets up again.
func play_dead() -> void:
	var run := _run
	sound.play(&"cheer", 0.6)
	match_node.arena.cheer(1.0)
	say("MORTO", 1.1, Style.GOLD, 150.0)
	_slow(0.3, 0.5)
	await _pause_for(2.1)
	if run != _run or page != Page.FIGHT:
		return
	var man := match_node.opponent
	man.knocked_out = false
	man.shock = 0.0
	rules.health[1] = 32.0
	speak_now("quirk")


## Advice chosen from what actually happened.
func _advice() -> String:
	if rules.perfects[0] == 0:
		return "Guarda la spalla che si carica: schiva in quel momento e per un secondo colpisci molto più forte."
	if rules.landed[0] < rules.landed[1]:
		return "Colpisci subito dopo che ha mancato: in quell'istante è scoperto."
	return "Occhio al fiato: senza, i tuoi pugni non fanno più male."


## Who he is, for whoever wants to read it again: { name, title, words, text, weak, more }.
func foe_card() -> Dictionary:
	if in_colosseum:
		return {name = foe_name, title = arena_foe.title, words = foe_words, text = arena_foe.text, weak = arena_foe.weak,
			more = "Uomo %d, %d kg, %d cm" % [story.run.depth + 1, arena_foe.kg, roundi(arena_foe.tall * 178.0)]}
	var who := Temper.of(foe_temper)
	if in_career and bout.foe.get("bio", "") != "":
		return {name = foe_name, title = bout.foe.nick, words = foe_words, text = bout.foe.bio, weak = who.weak, more = "%s, %d kg. Ti chiedono: %s" % [who.name, bout.foe.kg, (task.text as String).to_lower()]}
	return {name = foe_name, title = who.name, words = foe_words, text = who.text, weak = who.weak,
		more = "Il maestro chiede: %s" % (task.text as String).to_lower() if in_career and task.has("text") else "%d kg" % roundi(match_node.opponent_profile.total_mass)}


func toggle_pause() -> void:
	if page != Page.FIGHT:
		return
	var on := not get_tree().paused
	match_node.router.release_all()
	get_tree().paused = on
	_pause.visible = not on
	hud.visible = not on
	touch_hud.visible = not on and Platform.show_touch_controls
	_message.visible = not on
	if on:
		menu.show_pause()
	else:
		menu.clear()


func give_up() -> void:
	get_tree().paused = false
	_message.visible = true
	if in_colosseum:
		open_colosseum()
	elif in_career:
		_close_career(false, false)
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
			match_node.brain.hurt = 1.0 - rules.health[1] / 100.0
			_show_way_out(dt)
			quirk.tick(dt)
			_small_talk(dt)
			if in_colosseum and _wronged > 0.0:
				_wronged -= dt
				if _wronged <= 0.0:
					_might()
			if in_colosseum:
				match_node.brain.tempt(drops.prize())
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
	elif page in [Page.PLAYER, Page.FOE]:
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


## Brief slow-down in real seconds; the latest request wins. Time does not snap back: it
## picks up speed again, so that a blow is stopped, then released.
func _slow(scale: float, seconds: float) -> void:
	_set_time(scale)
	var token := _slow_token
	await get_tree().create_timer(seconds, true, false, true).timeout
	for i in 4:
		if token != _slow_token:
			return
		Engine.time_scale = lerpf(scale, 1.0, [0.25, 0.5, 0.75, 1.0][i])
		if i < 3:
			await get_tree().create_timer(0.022, true, false, true).timeout


## A good one has landed. The picture stops on it, longer the better it was; the flesh gives,
## the man goes with it, and the eye goes with him.
var _savoured: Array[float] = [-9.0, -9.0]

func _savour(hit: HitEvent, power: float, weight: float) -> void:
	var limb := RagdollRig.limb_of(hit.striker)
	var man := hit.defender
	var head := hit.target in [Seg.HEAD, Seg.NECK]
	var force := clampf(0.42 * power + 0.72 * weight, 0.0, 1.0) * clampf(sqrt(hit.attacker.profile.total_mass / man.profile.total_mass), 0.55, 1.2)
	var way := hit.cut.normalized() if hit.cut.length() > 0.5 else hit.normal
	var dip := hit.attacker.arms.dip(limb) if limb < 2 else 0.0
	var side := 1.0 if limb % 2 == 0 else -1.0
	var target := hit.target
	if target == Seg.CHEST and hit.point.y < man.rig.pos[target].y - 0.03:
		target = Seg.ABDOMEN
	if man.visual:
		man.visual.dent(target, hit.point, way, clampf(0.35 + force, 0.0, 1.1))
	man.flinch(target, way, force, dip, side)
	if force < 0.34 or page != Page.FIGHT or not rules.active:
		return
	air.burst(hit.point, way, force, head)
	match_node.camera.kick(way, lerpf(0.012, 0.055, force) * (1.0 if head else 0.8))
	_slow(lerpf(0.10, 0.03, force), lerpf(0.030, 0.115, smoothstep(0.34, 1.0, force)))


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
		match_node.camera.shake(0.006 + power * 0.016)
		if head and speed > 5.5:
			match_node.arena.cheer(power * 0.5)
	# In the time of the fight, not of the clock: a stopped fist is still the same blow.
	if hit.target < Seg.UPPER_ARM_L and match_node.tracker._time - _savoured[who] > 0.20:
		_savoured[who] = match_node.tracker._time
		_savour(hit, power, weight)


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
	amount /= rules.toll
	_final = amount
	if amount > 5.5 and _hit:
		match_node.camera.push_in(_hit.point, amount / 13.0)
		if page == Page.FIGHT and rules.health[victim] > 0.0:
			_slow(0.30, clampf(amount * 0.016, 0.09, 0.20))
	if amount > 7.0 and page == Page.FIGHT and rules.health[victim] > 0.0 and Time.get_ticks_msec() / 1000.0 - _last_shout > 2.5:
		_last_shout = Time.get_ticks_msec() / 1000.0
		_shouted = 0.3
		sound.play(&"ooh", clampf(amount / 22.0, 0.35, 0.7))
	if amount > 4.0:
		sound.play(&"grunt", clampf(amount / 16.0, 0.25, 0.6), 1.05 if victim == 0 else 0.90)
	if victim == 0 and amount > 0.0 and _hit:
		match_node.brain.on_landed()
	if victim == 1:
		match_node.brain.on_was_hit(_hit != null and _hit.target >= Seg.THIGH_L)
	_comment()
	if amount > 6.0 and rules.health[victim] > 0.0:
		if victim == 1:
			chat("ouch", 0.65)
		else:
			chat("stood" if rules.health[0] < 30.0 and randf() < 0.5 else "hit", 0.60)
	if amount > 0.0:
		hud.flash(victim)


func _on_perfect_dodge(who: int) -> void:
	if who == 0:
		_slow(0.35, 0.28)
	else:
		chat("miss", 0.5)


## The floor is heard when he gets there, not when he starts falling.
func _on_landed(speed: float, f: Fighter) -> void:
	if page != Page.FIGHT:
		return
	air.dust(f.rig.com, 1.0)
	sound.play(&"fall", clampf(speed * 0.30, 0.45, 1.0))
	match_node.camera.shake(clampf(speed * 0.012, 0.015, 0.045))


var _trapped := 0.0
var _taught := 0                  ## Times the way out of a corner has been shown.

## Fists on a chest, on an anvil that is not there, on the sand.
func _on_stamped(force: float) -> void:
	if not page in [Page.FIGHT, Page.TITLE] or match_node.opponent == null:
		return
	var man := match_node.opponent
	if force >= 0.9:
		air.dust(man.rig.pos[Seg.HAND_L], 1.0)
		sound.play(&"fall", 0.55, 0.8)
		match_node.camera.shake(0.020)
	elif force <= 0.0:
		sound.play(&"grunt", 0.65, 0.62)
	else:
		sound.play(&"block", force * 0.55, 0.85)


## With his back to the wall somebody tells him how to get out. A few times, then he knows.
func _show_way_out(dt: float) -> void:
	var me := match_node.player
	var close := absf(match_node.opponent.rig.com.x - me.rig.com.x) < 1.6
	_trapped = _trapped + dt if me.wall.cornered() and close and me.state == Fighter.State.STABLE else 0.0
	if _trapped > 0.7 and hud.tip == "" and _taught < 6:
		_taught += 1
		hud.tip = "Scorri verso di lui: gli passi sotto" if Platform.show_touch_controls else "%s verso di lui: gli passi sotto" % DesktopInput.label_of(&"dodge")
	elif _trapped == 0.0:
		hud.tip = ""


## Against the wall, the car, the fence, the ropes.
func _on_slammed(who: int, amount: float, speed: float, side: float, soft: bool) -> void:
	if not page in [Page.FIGHT, Page.TITLE]:
		return
	var f := rules.fighter(who)
	var power := clampf((speed - 1.2) / 1.7, 0.0, 1.0)
	var at := Vector3(side * Arena.limit, f.rig.pos[Seg.CHEST].y, f.rig.pos[Seg.CHEST].z)
	var arena := match_node.arena
	var quiet := 0.3 if page == Page.TITLE else 1.0
	var how := arena.thump(side)
	if arena is AlleyArena and not arena.alarmed.is_connected(_on_alarm):
		arena.alarmed.connect(_on_alarm)
	arena.struck(side, power, at)
	sound.play(how[0], quiet * float(how[1]) * lerpf(0.5, 1.0, power), how[2])
	match_node.camera.shake(lerpf(0.012, 0.045, power) * (0.5 if soft else 1.0))
	if soft:
		return
	sound.play(&"body", quiet * lerpf(0.4, 0.9, power), 0.75)
	air.dust(Vector3(at.x - side * 0.1, 0, at.z), 0.4 + 0.5 * power)
	blood.on_wall(who, side, power)
	if amount > 0.0:
		hud.flash(who)
	if power > 0.45 and page == Page.FIGHT:
		sound.play(&"grunt", 0.7, 0.95)
		_slow(0.25, 0.16)


func _on_shoved(who: int) -> void:
	if page != Page.FIGHT:
		return
	sound.play(&"grunt", 0.8, 0.95 if who == 1 else 1.05)
	sound.play(&"body", 0.6, 0.8)
	match_node.camera.shake(0.02)
	if who == 1:
		match_node.brain.on_stood()


func _on_alarm() -> void:
	sound.play(&"alarm", 0.10 if page == Page.TITLE else 0.30)


func _listen_falls() -> void:
	for f: Fighter in [match_node.player, match_node.opponent]:
		f.landed.connect(_on_landed.bind(f))


func _on_knocked_down(who: int) -> void:
	_shout(0.55 if who == 1 else 0.38)
	match_node.arena.cheer(0.8)


## The stand rises: a roar over the clapping, louder the finer the blow.
func _shout(much: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_shout < 1.2 and much <= _shouted:
		return
	_last_shout = now
	_shouted = much
	sound.play(&"roar", much * 1.15, lerpf(0.94, 1.06, much))
	sound.play(&"cheer", much * 0.55)


func _chant_later() -> void:
	var run := _run
	await _pause_for(1.7)
	if run == _run:
		sound.play(&"chant", 0.6)


var _last_shout := -9.0
var _shouted := 0.0
var _final := 0.0                 ## What the last blow was worth.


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
