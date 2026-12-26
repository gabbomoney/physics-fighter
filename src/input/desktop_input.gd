class_name DesktopInput
extends Node
## Keyboard and mouse. Hold the button of an arm and move the mouse to drive it. Every
## action can be bound to a key or to a mouse button.

## Keys are physical positions; mouse buttons are stored as negative numbers.
const DEFAULTS := {
	&"arm_left": -MOUSE_BUTTON_LEFT, &"arm_right": -MOUSE_BUTTON_RIGHT,
	&"move_left": KEY_A, &"move_right": KEY_D, &"lean_in": KEY_W, &"crouch": KEY_S,
	&"guard": KEY_SHIFT, &"dodge": KEY_SPACE, &"switch": KEY_E,
}
const LABELS := {
	&"arm_left": "Braccio sinistro", &"arm_right": "Braccio destro", &"move_left": "Indietro", &"move_right": "Avanti",
	&"lean_in": "Piegati avanti", &"crouch": "Abbassati", &"guard": "Guardia", &"dodge": "Schivata", &"switch": "Pugni / calci",
}

const ARM_ACTIONS: Array[StringName] = [&"arm_left", &"arm_right"]

static var bindings := DEFAULTS.duplicate()
signal switch_pressed

var _touched := -10000                ## Last time a finger was seen (ms).
var arms: Array[ArmDrag] = [ArmDrag.new(), ArmDrag.new()]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	apply()


static func apply() -> void:
	for action: StringName in DEFAULTS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var code: int = bindings.get(action, DEFAULTS[action])
		if code < 0:
			var button := InputEventMouseButton.new()
			button.button_index = -code as MouseButton
			InputMap.action_add_event(action, button)
		else:
			var key := InputEventKey.new()
			key.physical_keycode = code as Key
			InputMap.action_add_event(action, key)


## Two actions never share a key: the old owner gets the one being replaced.
static func bind(action: StringName, code: int) -> void:
	for other: StringName in bindings:
		if other != action and bindings[other] == code:
			bindings[other] = bindings[action]
	bindings[action] = code
	apply()


static func code_of(event: InputEvent) -> int:
	if event is InputEventKey:
		return event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	return -event.button_index if event is InputEventMouseButton else 0


static func label_of(action: StringName) -> String:
	var code: int = bindings[action]
	if code < 0:
		return {1: "Mouse sinistro", 2: "Mouse destro", 3: "Rotellina"}.get(-code, "Mouse %d" % -code)
	return {KEY_SPACE: "Spazio", KEY_SHIFT: "Maiusc", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_META: "Cmd", KEY_ENTER: "Invio",
		KEY_LEFT: "Freccia sx", KEY_RIGHT: "Freccia dx", KEY_UP: "Freccia su", KEY_DOWN: "Freccia giù", KEY_TAB: "Tab"}.get(code, OS.get_keycode_string(code))


func move() -> Vector2:
	return Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"crouch", &"lean_in"))


## Some browsers repeat a touch as a mouse click, which would throw the left arm.
func _echo_of_touch(event: InputEvent) -> bool:
	return event is InputEventMouse and Time.get_ticks_msec() - _touched < 1500


func _unhandled_input(event: InputEvent) -> void:
	# Touches also arrive as emulated mouse events for the UI: not for gameplay.
	if event.device == InputEvent.DEVICE_ID_EMULATION or get_tree().paused or event.is_echo() or _echo_of_touch(event):
		return
	if event.is_action_pressed(&"switch", false):
		switch_pressed.emit()
		return
	for side in 2:
		if event.is_action_pressed(ARM_ACTIONS[side], false):
			arms[side].press()
			# Browsers put a banner over the page when the pointer is captured: only hide it.
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if OS.has_feature("web") else Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_touched = Time.get_ticks_msec()
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	for side in 2:
		if arms[side].active and event.is_action_released(ARM_ACTIONS[side]):
			arms[side].release()
			if not arms[0].active and not arms[1].active:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseMotion:
		for arm in arms:
			arm.drag(event.relative)


func release_all() -> void:
	arms[0].release()
	arms[1].release()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree():
		release_all()
