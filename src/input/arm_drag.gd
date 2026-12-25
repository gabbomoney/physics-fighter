class_name ArmDrag
extends RefCounted
## Relative drag of one arm, shared by touch and mouse. The press point is only an
## anchor: displacement is accumulated, so the pointer can wander anywhere. When the
## pointer overshoots the arm's range the anchor follows it, so reversing direction
## responds immediately instead of crossing a dead distance.

const RANGE := Rect2(-0.46, -0.62, 0.92, 1.14)   ## Metres around neutral (x right, y up).

var active := false
var pulse := false              ## Set by a press until read once: no tap is ever lost.
var offset := Vector2.ZERO
var _travel := 0.0


func press() -> void:
	active = true
	pulse = true
	offset = Vector2.ZERO
	_travel = 0.0


func release() -> void:
	active = false


func consume_active() -> bool:
	var result := active or pulse
	pulse = false
	return result


## delta: pointer motion in canvas pixels (y down, as delivered by events).
func drag(canvas_delta: Vector2) -> void:
	if not active:
		return
	var metres := Platform.canvas_to_hand_metres(canvas_delta)
	metres.y = -metres.y
	if _travel < Tuning.arm_deadzone:
		_travel += metres.length()
		if _travel < Tuning.arm_deadzone:
			return
	offset = (offset + metres).clamp(RANGE.position, RANGE.end)
