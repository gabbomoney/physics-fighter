class_name InputRouter
extends Node
## Merges every local input device into the player's FighterIntent, right before
## the fighters are simulated. Gameplay code never knows which device was used.

var player: Fighter
var enabled := true            ## Off during menus and between rounds.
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
	if not enabled:
		return
	intent.move = (desktop.move() + touch.stick).clamp(-Vector2.ONE, Vector2.ONE)
	intent.guard = Input.is_action_pressed(&"guard") or touch.guard
	intent.dodge = touch.dodge
	if Input.is_action_pressed(&"dodge"):
		# Dodge toward the held keys; with none, sway back from the opponent.
		var keys := desktop.move()
		intent.dodge = keys.normalized() if keys.length() > 0.1 else Vector2(-player.facing_basis().x.x, 0.0)
		intent.move = Vector2.ZERO
	for side in 2:
		var by_touch := touch.arms[side].active or touch.arms[side].pulse
		var source := touch.arms[side] if by_touch else desktop.arms[side]
		source.trim(player.arms.excess[side])
		player.arms.excess[side] = Vector2.ZERO
		intent.arm_active[side] = source.consume_active()
		if intent.arm_active[side]:
			intent.arm_offset[side] = source.offset


func release_all() -> void:
	touch.release_all()
	desktop.release_all()
