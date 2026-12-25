class_name Match
extends Node3D
## Physics playground: assembles arena, fighters, input, camera, combat and UI.
## Holds no gameplay rules, so other modes can reuse the same pieces.

const SLOW_MOTION := 0.2

@export var player_profile: BodyProfile
@export var opponent_profile: BodyProfile
@export var start_distance := 1.35

var player: Fighter
var opponent: Fighter
var brain: OpponentBrain
var router: InputRouter
var tracker: ImpactTracker
var camera: FightCamera
var overlay: DebugOverlay
var ui: GameUI


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var world := Node3D.new()
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	world.add_child(Arena.new())
	if opponent_profile == null:
		opponent_profile = BodyProfile.new()
		opponent_profile.color = Color(0.70, 0.66, 0.60)
		opponent_profile.accent = Color(0.68, 0.38, 0.28)
	player = _spawn(world, "Player", player_profile if player_profile else BodyProfile.new(), 0, -start_distance * 0.5)
	opponent = _spawn(world, "Opponent", opponent_profile, 1, start_distance * 0.5)
	player.opponent = opponent
	opponent.opponent = player
	_untangle_feet()

	router = InputRouter.new()
	router.name = "InputRouter"
	router.player = player
	world.add_child(router)
	brain = OpponentBrain.new()
	brain.name = "OpponentBrain"
	brain.fighter = opponent
	world.add_child(brain)
	tracker = ImpactTracker.new()
	tracker.name = "ImpactTracker"
	tracker.fighters = [player, opponent]
	world.add_child(tracker)
	camera = FightCamera.new()
	camera.name = "FightCamera"
	camera.fighters = [player, opponent]
	add_child(camera)
	overlay = DebugOverlay.new()
	overlay.name = "DebugOverlay"
	overlay.fighters = [player, opponent]
	overlay.tracker = tracker
	add_child(overlay)
	_build_ui()


## At punching range the stances overlap. Without a real "watch your feet" behaviour
## the fighters would constantly trip, so lower legs ignore the opponent's lower legs.
func _untangle_feet() -> void:
	var lower: Array[int] = [BodyProfile.Seg.SHIN_L, BodyProfile.Seg.FOOT_L, BodyProfile.Seg.SHIN_R, BodyProfile.Seg.FOOT_R]
	for mine in lower:
		for theirs in lower:
			player.rig.bodies[mine].add_collision_exception_with(opponent.rig.bodies[theirs])
			opponent.rig.bodies[theirs].add_collision_exception_with(player.rig.bodies[mine])


func _spawn(parent: Node, fighter_name: String, profile: BodyProfile, team: int, x: float) -> Fighter:
	var f := Fighter.new()
	f.name = fighter_name
	f.profile = profile
	f.team = team
	f.spawn_x = x
	parent.add_child(f)
	MannequinVisual.dress(f)
	return f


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


func reset() -> void:
	router.release_all()
	player.reset()
	opponent.reset()
	tracker.clear()


func toggle_pause() -> void:
	var on := not get_tree().paused
	router.release_all()
	get_tree().paused = on
	ui.set_paused(on)


func toggle_slow_motion() -> void:
	var slow := Tuning.time_scale > 0.5
	Tuning.set_param(&"time_scale", SLOW_MOTION if slow else 1.0)
	ui.set_slow_motion(slow)


func cycle_opponent() -> void:
	brain.cycle_mode()
	ui.set_opponent_mode(OpponentBrain.MODE_NAMES[brain.mode])


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_R: reset()
		KEY_ESCAPE: toggle_pause()
		KEY_T: toggle_slow_motion()
		KEY_O: cycle_opponent()
		KEY_F2: ui.toggle_touch_controls()
		KEY_F3: ui.toggle_panel()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_inside_tree() and not get_tree().paused:
		toggle_pause()
