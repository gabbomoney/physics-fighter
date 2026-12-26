class_name FighterIntent
extends RefCounted
## What a controller (touch, keyboard/mouse, AI, network...) wants a fighter to do.
## This is the only thing input layers and gameplay share.

## x: walk (screen right = +1). y: +1 lean in, -1 crouch.
var move := Vector2.ZERO
var guard := false
## Dodge direction, screen axes: x = sway/dash, y -1 = duck, y +1 = slip off the line.
var dodge := Vector2.ZERO
## Index 0 = left arm, 1 = right arm.
var arm_active: Array[bool] = [false, false]
## Hand displacement from its neutral position, in metres, screen axes (x right, y up).
var arm_offset: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
## The same for the legs: pressing lifts the knee, the offset carries the foot.
var leg_active: Array[bool] = [false, false]
var leg_offset: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]


func clear() -> void:
	move = Vector2.ZERO
	guard = false
	dodge = Vector2.ZERO
	arm_active = [false, false]
	arm_offset = [Vector2.ZERO, Vector2.ZERO]
	leg_active = [false, false]
	leg_offset = [Vector2.ZERO, Vector2.ZERO]
