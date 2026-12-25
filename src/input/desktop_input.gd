class_name DesktopInput
extends Node
## Keyboard and mouse. Hold a mouse button and move the mouse to drive that arm;
## the pointer is captured meanwhile so the gesture never hits the screen edge.

const ACTIONS := {
	&"move_left": KEY_A, &"move_right": KEY_D, &"lean_in": KEY_W, &"crouch": KEY_S,
	&"guard": KEY_SHIFT, &"dodge": KEY_SPACE,
}

var arms: Array[ArmDrag] = [ArmDrag.new(), ArmDrag.new()]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action: StringName in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var key := InputEventKey.new()
			key.physical_keycode = ACTIONS[action]
			InputMap.action_add_event(action, key)


func move() -> Vector2:
	return Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"crouch", &"lean_in"))


func _unhandled_input(event: InputEvent) -> void:
	# Touches also arrive as emulated mouse events for the UI: not for gameplay.
	if event.device == InputEvent.DEVICE_ID_EMULATION or get_tree().paused:
		return
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if event.pressed:
			arms[0 if event.button_index == MOUSE_BUTTON_LEFT else 1].press()
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			arms[0].release()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			arms[1].release()
		if not arms[0].active and not arms[1].active:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion:
		for arm in arms:
			arm.drag(event.relative)


func release_all() -> void:
	arms[0].release()
	arms[1].release()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree():
		release_all()
