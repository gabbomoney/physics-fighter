class_name ArmDrag
extends RefCounted
## One arm on one finger (or the mouse). The hand sits where the finger sits, measured
## from the point of the press: left of it = pulled back, right = forward, up = high.
## Only when the finger wanders further than LEASH does the origin trail behind it, as a
## floating stick does; direction always stays true and `pull` is what the HUD draws.

const LEASH := 290.0            ## Canvas pixels; a bit more than the arm needs.

var active := false
var pulse := false              ## Set by a press until read once: no tap is ever lost.
var pull := Vector2.ZERO        ## Finger from the origin, canvas pixels (y down).
var offset: Vector2:            ## The same in metres of hand travel (y up).
	get:
		var metres := Platform.canvas_to_hand_metres(pull)
		return Vector2(metres.x, -metres.y)


func press() -> void:
	active = true
	pulse = true
	pull = Vector2.ZERO


func release() -> void:
	active = false


func consume_active() -> bool:
	var result := active or pulse
	pulse = false
	return result


func drag(canvas_delta: Vector2) -> void:
	if active:
		pull = (pull + canvas_delta).limit_length(LEASH)
