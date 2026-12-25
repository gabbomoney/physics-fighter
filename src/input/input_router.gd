class_name InputRouter
extends Node
## Merges every local input device into the player's FighterIntent, right before
## the fighters are simulated. Gameplay code never knows which device was used.

var player: Fighter
var touch: TouchInput
var desktop: DesktopInput


func _ready() -> void:
	process_physics_priority = -10
	touch = TouchInput.new()
	touch.name = "TouchInput"
	add_child(touch)
	desktop = DesktopInput.new()
	desktop.name = "DesktopInput"
	add_child(desktop)


func _physics_process(_dt: float) -> void:
	if player == null:
		return
	var intent := player.intent
	intent.move = (desktop.move() + touch.stick).clamp(-Vector2.ONE, Vector2.ONE)
	intent.guard = Input.is_action_pressed(&"guard") or touch.guard
	intent.dodge = Input.is_action_pressed(&"dodge") or touch.dodge
	for side in 2:
		var source := touch.arms[side] if touch.arms[side].active else desktop.arms[side]
		intent.arm_active[side] = source.active
		if source.active:
			intent.arm_offset[side] = source.offset


func release_all() -> void:
	touch.release_all()
	desktop.release_all()
