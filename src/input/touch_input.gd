class_name TouchInput
extends Node
## Multitouch input. Each finger is tracked by its index from touch-down to
## touch-up, so walking, guarding and moving both arms work at the same time.
##   bottom left          fixed stick: walk, down = crouch
##   bottom right         SX / DX: hold and drag = free arm
##   top right            swipe = dodge that way, hold = guard

enum Role { NONE, STICK, ARM_L, ARM_R, FREE, SWITCH }

signal switch_pressed

const STICK_RADIUS := 105.0
const SWITCH_RADIUS := 60.0
const BUTTON_RADIUS := 82.0
const SWIPE_DISTANCE := 34.0    ## Canvas pixels that turn a movement into a swipe.
const SWIPE_WINDOW := 0.14      ## The distance must be covered within this time (s).
const DODGE_MIN := 0.34         ## A dodge lasts at least this long...
const DODGE_MAX := 0.75         ## ...and up to this if the finger stays down.
const GUARD_DELAY := 0.09
const STICK_REACH := 1.6        ## The stick accepts touches a bit outside its circle.
const STICKY_MS := 700          ## How long the arm used last keeps...
const STICKY_GROUND := 80.0     ## ...this much of the other button's side (canvas pixels).

var stick := Vector2.ZERO       ## -1..1, y up.
var stick_origin := Vector2.ZERO
var arms: Array[ArmDrag] = [ArmDrag.new(), ArmDrag.new()]
var guard := false
var kicks := true                 ## Off: the switch is neither shown nor pressed.
var kicking := false              ## SX and DX drive the legs instead of the arms.
var dodge := Vector2.ZERO        ## Unit direction while dodging, y up.
var _dodge_time := 0.0
var _dodge_finger := -1
var _last_arm := Role.NONE
var _last_arm_time := -10000
var _ghost_check := 0.0
var centers := {}               ## Role -> canvas position of its button.
var fingers := {}               ## touch index -> { role, start, pos }
var blocked_rects: Array[Callable] = []   ## Callables returning Rect2 to ignore (UI).


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().size_changed.connect(update_layout)
	update_layout()


## The arms need room on every side: forward to the right, back over the other button,
## and down without reaching the edge, where phones have gestures of their own.
func update_layout() -> void:
	var r := Platform.safe_rect()
	centers = {
		Role.STICK: Vector2(r.position.x + 180.0, r.end.y - 180.0),
		Role.SWITCH: Vector2(r.position.x + 180.0, r.end.y - 372.0),
		Role.ARM_L: Vector2(r.end.x - 510.0, r.end.y - 190.0),
		Role.ARM_R: Vector2(r.end.x - 240.0, r.end.y - 215.0),
	}
	stick_origin = centers[Role.STICK]


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)


func _press(index: int, at: Vector2) -> void:
	if get_tree().paused:
		return
	for rect: Callable in blocked_rects:
		if (rect.call() as Rect2).has_point(at):
			return
	if fingers.has(index):
		_release(index)
	var role := _role_at(at)
	if role == Role.NONE:
		return
	if role == Role.SWITCH:
		switch_pressed.emit()
		return
	_free_role(role)
	fingers[index] = {"role": role, "start": at, "pos": at, "time": 0.0, "trail": [], "armed": true}
	match role:
		Role.STICK:
			_steer(at)
		Role.ARM_L: arms[0].press()
		Role.ARM_R: arms[1].press()


## The screen is divided into zones that never overlap: the fixed stick bottom left, the
## two arms bottom right (every touch there is a punch), dodge and guard above them.
func _role_at(at: Vector2) -> Role:
	var view := get_viewport().get_visible_rect().size
	# Above the stick, a tap away for the left thumb. The two areas do not touch.
	if kicks and at.distance_to(centers[Role.SWITCH]) < SWITCH_RADIUS * 1.25:
		return Role.SWITCH
	if at.distance_to(centers[Role.STICK]) < STICK_RADIUS * STICK_REACH and at.y > centers[Role.STICK].y - STICK_RADIUS * 1.12:
		return Role.STICK
	if at.x < view.x * 0.42:
		return Role.NONE
	if at.y < arms_top():
		return Role.FREE
	# The thumb that wound up a punch lifts off near the other button: the arm used last
	# keeps some of its neighbour's ground for a moment.
	var border: float = (centers[Role.ARM_L].x + centers[Role.ARM_R].x) * 0.5
	if Time.get_ticks_msec() - _last_arm_time < STICKY_MS:
		border += STICKY_GROUND if _last_arm == Role.ARM_L else -STICKY_GROUND
	return Role.ARM_L if at.x < border else Role.ARM_R


func arms_top() -> float:
	return minf(centers[Role.ARM_L].y, centers[Role.ARM_R].y) - BUTTON_RADIUS * 1.4


## A control answers to its newest finger. If the phone never told us that the old one was
## lifted, it must not keep the control busy, nor push the new touch onto another one.
func _free_role(role: Role) -> void:
	for i: int in fingers.keys():
		if fingers[i].role == role:
			_release(i)


## The event's own "relative" is not used: in browsers, with several fingers down, it is
## measured from where ANOTHER finger was, and arms would jump while walking.
func _drag(index: int, at: Vector2) -> void:
	if not fingers.has(index):
		return
	var relative: Vector2 = at - fingers[index].pos
	fingers[index].pos = at
	match fingers[index].role:
		Role.STICK:
			_steer(at)
		Role.ARM_L: arms[0].drag(relative)
		Role.ARM_R: arms[1].drag(relative)
		Role.FREE: _detect_swipe(index)


## The base never moves: direction is always measured from its centre.
func _steer(at: Vector2) -> void:
	var d := ((at - stick_origin) / (STICK_RADIUS * 0.85)).limit_length(1.0)
	stick = Vector2(_stick_axis(d.x, 0.18), _stick_axis(-d.y, 0.40))


## Fires as soon as the finger has moved enough, without waiting for it to lift.
func _detect_swipe(index: int) -> void:
	var f: Dictionary = fingers[index]
	var now := Time.get_ticks_msec() / 1000.0
	var trail: Array = f.trail
	if trail.is_empty():
		trail.append([now, f.start])
	trail.append([now, f.pos])
	while trail.size() > 2 and now - trail[0][0] > SWIPE_WINDOW:
		trail.pop_front()
	var move: Vector2 = f.pos - trail[0][1]
	if f.armed and move.length() > SWIPE_DISTANCE:
		dodge = _swipe_direction(Vector2(move.x, -move.y))
		_dodge_time = 0.0
		_dodge_finger = index
		f.armed = false
		guard = false
	elif not f.armed and move.length() < SWIPE_DISTANCE * 0.35 and dodge == Vector2.ZERO:
		f.armed = true     # The finger rested: the next swipe can chain.


## Thumbs draw arcs, so nearly straight swipes snap to the closest axis.
static func _swipe_direction(v: Vector2) -> Vector2:
	if absf(v.x) > absf(v.y) * 2.2:
		return Vector2(signf(v.x), 0.0)
	if absf(v.y) > absf(v.x) * 2.2:
		return Vector2(0.0, signf(v.y))
	return v.normalized()


## In a browser the page counts the fingers really on the glass (see export_presets.cfg).
func _drop_ghosts(dt: float) -> void:
	_ghost_check += dt
	if fingers.is_empty() or _ghost_check < 0.25 or not OS.has_feature("web"):
		return
	_ghost_check = 0.0
	if JavaScriptBridge.eval("window.PF_FINGERS === 0"):
		release_all()


func _physics_process(dt: float) -> void:
	_drop_ghosts(dt)
	if dodge != Vector2.ZERO:
		_dodge_time += dt
		var held := fingers.has(_dodge_finger)
		if _dodge_time > (DODGE_MAX if held else DODGE_MIN):
			dodge = Vector2.ZERO
	for i: int in fingers:
		var f: Dictionary = fingers[i]
		if f.role != Role.FREE:
			continue
		f.time += dt
		if dodge == Vector2.ZERO:
			guard = f.time > GUARD_DELAY
			var trail: Array = f.trail
			if not f.armed and (trail.is_empty() or Time.get_ticks_msec() / 1000.0 - trail[-1][0] > 0.05):
				f.armed = true
				f.trail = [[Time.get_ticks_msec() / 1000.0, f.pos]]


static func _stick_axis(v: float, dead: float) -> float:
	return signf(v) * clampf((absf(v) - dead) / (1.0 - dead), 0.0, 1.0)


func _release(index: int) -> void:
	if not fingers.has(index):
		return
	match fingers[index].role:
		Role.STICK:
			stick = Vector2.ZERO
		Role.ARM_L, Role.ARM_R:
			arms[0 if fingers[index].role == Role.ARM_L else 1].release()
			_last_arm = fingers[index].role
			_last_arm_time = Time.get_ticks_msec()
		Role.FREE: guard = false
	fingers.erase(index)


func release_all() -> void:
	for index: int in fingers.keys():
		_release(index)
	dodge = Vector2.ZERO


func _notification(what: int) -> void:
	# A phone call or app switch never delivers the touch-up events.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		release_all()
