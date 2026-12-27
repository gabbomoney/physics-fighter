class_name Match
extends Node3D
## Assembles arena, fighters, input, camera and combat. Holds no rules: the real game
## (GameFlow) and the developer playground both drive this same object.

signal fighters_changed

const SLOW_MOTION := 0.2

@export var player_profile: BodyProfile
@export var opponent_profile: BodyProfile
var player_build: Build               ## null = neutral mannequin.
var opponent_build: Build
@export var start_distance := 1.35
@export var arena_id: StringName = &""
@export var dev_ui := true          ## Playground buttons, shortcuts and tuning panel.

var player: Fighter
var opponent: Fighter
var brain: OpponentBrain
var router: InputRouter
var tracker: ImpactTracker
var camera: FightCamera
var overlay: DebugOverlay
var arena: Arena
var ui: GameUI
var _world: Node3D
var _blobs: Array[MeshInstance3D] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_world = Node3D.new()
	_world.name = "World"
	_world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_world)
	set_arena(arena_id)
	router = InputRouter.new()
	router.name = "InputRouter"
	_world.add_child(router)
	brain = OpponentBrain.new()
	brain.name = "OpponentBrain"
	_world.add_child(brain)
	tracker = ImpactTracker.new()
	tracker.name = "ImpactTracker"
	_world.add_child(tracker)
	camera = FightCamera.new()
	camera.name = "FightCamera"
	add_child(camera)
	if opponent_profile == null:
		opponent_profile = BodyProfile.new()
		opponent_profile.color = Color(0.70, 0.66, 0.60)
		opponent_profile.accent = Color(0.68, 0.38, 0.28)
	overlay = DebugOverlay.new()
	overlay.name = "DebugOverlay"
	overlay.tracker = tracker
	add_child(overlay)
	set_fighters(player_profile if player_profile else BodyProfile.new(), opponent_profile, player_build, opponent_build)
	if dev_ui:
		_build_ui()


func set_arena(id: StringName) -> void:
	if arena:
		arena.queue_free()
	arena_id = id
	arena = Arena.create(id)
	arena.name = "Arena"
	_world.add_child(arena)


func set_fighters(first: BodyProfile, second: BodyProfile, first_build: Build = null, second_build: Build = null) -> void:
	player_build = first_build
	opponent_build = second_build
	for old: Fighter in [player, opponent]:
		if old:
			_world.remove_child(old)
			old.queue_free()
	for blob in _blobs:
		blob.queue_free()
	_blobs.clear()
	player_profile = first
	opponent_profile = second
	player = _spawn("Player", first, 0, -start_distance * 0.5, first_build)
	opponent = _spawn("Opponent", second, 1, start_distance * 0.5, second_build)
	player.opponent = opponent
	opponent.opponent = player
	_untangle_feet()
	router.player = player
	brain.fighter = opponent
	tracker.fighters = [player, opponent]
	tracker.clear()
	camera.fighters = [player, opponent]
	overlay.fighters = [player, opponent]
	fighters_changed.emit()


## At punching range the stances overlap. Without a real "watch your feet" behaviour
## the fighters would constantly trip, so lower legs ignore the opponent's lower legs.
func _untangle_feet() -> void:
	var lower: Array[int] = [BodyProfile.Seg.SHIN_L, BodyProfile.Seg.FOOT_L, BodyProfile.Seg.SHIN_R, BodyProfile.Seg.FOOT_R]
	for mine in lower:
		for theirs in lower:
			player.rig.bodies[mine].add_collision_exception_with(opponent.rig.bodies[theirs])
			opponent.rig.bodies[theirs].add_collision_exception_with(player.rig.bodies[mine])


func _spawn(fighter_name: String, profile: BodyProfile, team: int, x: float, build: Build) -> Fighter:
	if build:
		profile.fat = build.fat
	var f := Fighter.new()
	f.name = fighter_name
	f.profile = profile
	f.team = team
	f.spawn_x = x
	_world.add_child(f)
	if build:
		BodyVisual.dress(f, build)
	else:
		MannequinVisual.dress(f)
	var blob := MeshInstance3D.new()
	blob.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var shade := PlaneMesh.new()
	shade.size = Vector2(1.15, 1.15)
	blob.mesh = shade
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = StageArena._soft_disc()
	m.albedo_color = Color(0.01, 0.01, 0.03, 0.62)
	blob.material_override = m
	_world.add_child(blob)
	f.lively = build != null
	_blobs.append(blob)
	return f


## Cheap contact shadow; the only one on phones.
func _process(_dt: float) -> void:
	var i := 0
	for f: Fighter in [player, opponent]:
		var p := f.rig.bodies[BodyProfile.Seg.PELVIS].get_global_transform_interpolated().origin
		_blobs[i].position = Vector3(p.x, 0.010 + i * 0.001, p.z)
		_blobs[i].scale = Vector3(1.0, 1.0, 0.62)
		i += 1


func _build_ui() -> void:
	ui = GameUI.new()
	ui.name = "UI"
	add_child(ui)
	ui.touch_hud.touch = router.touch
	var p := ui.panel
	p.overlay = overlay
	p.player = player
	p.opponent = opponent
	p.tracker = tracker
	p.touch = router.touch
	router.touch.blocked_rects = [ui.bar_rect, ui.panel_rect]
	ui.reset_requested.connect(reset)
	ui.pause_requested.connect(toggle_pause)
	ui.slow_motion_requested.connect(toggle_slow_motion)
	ui.opponent_mode_requested.connect(cycle_opponent)
	ui.portrait_entered.connect(router.release_all)


## Changes clothes or body without touching the fight.
func redress(who: int, build: Build) -> void:
	var f := player if who == 0 else opponent
	if f.visual:
		f.visual.queue_free()
		f.visual = null
	BodyVisual.dress(f, build)
	if who == 0:
		player_build = build
	else:
		opponent_build = build


func reset() -> void:
	router.release_all()
	player.reset()
	opponent.reset()
	tracker.clear()


func toggle_pause() -> void:
	var on := not get_tree().paused
	router.release_all()
	get_tree().paused = on
	if ui:
		ui.set_paused(on)


func toggle_slow_motion() -> void:
	var slow := Tuning.time_scale > 0.5
	Tuning.set_param(&"time_scale", SLOW_MOTION if slow else 1.0)
	ui.set_slow_motion(slow)


func cycle_opponent() -> void:
	brain.cycle_mode()
	ui.set_opponent_mode(OpponentBrain.MODE_NAMES[brain.mode])


func _unhandled_key_input(event: InputEvent) -> void:
	if not dev_ui or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_R: reset()
		KEY_ESCAPE: toggle_pause()
		KEY_T: toggle_slow_motion()
		KEY_O: cycle_opponent()
		KEY_F2: ui.toggle_touch_controls()
		KEY_F3: ui.toggle_panel()


func _notification(what: int) -> void:
	if dev_ui and what == NOTIFICATION_APPLICATION_PAUSED and is_inside_tree() and not get_tree().paused:
		toggle_pause()
