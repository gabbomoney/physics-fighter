class_name ArmDrag
extends RefCounted
## Relative drag of one arm, shared by touch and mouse. The press point is only an
## anchor: displacement is accumulated, so the pointer can wander anywhere. When the
## pointer overshoots the arm's range the anchor follows it, so reversing direction
## responds immediately instead of crossing a dead distance.

var active := false
var pulse := false              ## Set by a press until read once: no tap is ever lost.
var offset := Vector2.ZERO


func press() -> void:
	active = true
	pulse = true
	offset = Vector2.ZERO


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
	offset += Vector2(metres.x, -metres.y)


## Gives back the part of the gesture the arm could not follow.
func trim(excess: Vector2) -> void:
	if active:
		offset -= excess
