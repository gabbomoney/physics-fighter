class_name TouchInput
extends Node
## Multitouch input. Each finger is tracked by its index from touch-down to
## touch-up, so walking, guarding and moving both arms work at the same time.
##   left side            floating stick: walk, down = crouch
##   SX / DX buttons      tap = straight punch, hold and drag = free arm
##   rest of right side   swipe = dodge that way, hold = guard

enum Role { NONE, STICK, ARM_L, ARM_R, FREE }

const STICK_RADIUS := 105.0
const BUTTON_RADIUS := 82.0
const SWIPE_DISTANCE := 34.0    ## Canvas pixels that turn a movement into a swipe.
const SWIPE_WINDOW := 0.14      ## The distance must be covered within this time (s).
const DODGE_MIN := 0.34         ## A dodge lasts at least this long...
const DODGE_MAX := 0.75         ## ...and up to this if the finger stays down.
const GUARD_DELAY := 0.09
const GRAB_SLACK := 1.25        ## Buttons accept touches a bit outside their circle.

var stick := Vector2.ZERO       ## -1..1, y up.
var stick_origin := Vector2.ZERO
var arms: Array[ArmDrag] = [ArmDrag.new(), ArmDrag.new()]
var guard := false
var dodge := Vector2.ZERO        ## Unit direction while dodging, y up.
var _dodge_time := 0.0
var _dodge_finger := -1
var centers := {}               ## Role -> canvas position of its button.
var fingers := {}               ## touch index -> { role, start, pos }
var blocked_rects: Array[Callable] = []   ## Callables returning Rect2 to ignore (UI).


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().size_changed.connect(update_layout)
	update_layout()


## Arm buttons sit well inside the right half: dragging toward the opponent needs
## room on their right.
func update_layout() -> void:
	var r := Platform.safe_rect()
	centers = {
		Role.STICK: Vector2(r.position.x + 170.0, r.end.y - 165.0),
		Role.ARM_L: Vector2(r.end.x - 375.0, r.end.y - 120.0),
		Role.ARM_R: Vector2(r.end.x - 185.0, r.end.y - 150.0),
	}
	stick_origin = centers[Role.STICK]


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position, event.relative)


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
	fingers[index] = {"role": role, "start": at, "pos": at, "time": 0.0, "trail": [], "armed": true}
	match role:
		Role.STICK:
			stick_origin = at
			stick = Vector2.ZERO
		Role.ARM_L: arms[0].press()
		Role.ARM_R: arms[1].press()


func _role_at(at: Vector2) -> Role:
	var best := Role.NONE
	var best_distance := BUTTON_RADIUS * GRAB_SLACK
	for role: Role in [Role.ARM_L, Role.ARM_R]:
		var d: float = at.distance_to(centers[role])
		if d < best_distance and not _is_taken(role):
			best = role
			best_distance = d
	if best != Role.NONE:
		return best
	var view := get_viewport().get_visible_rect().size
	if at.x < view.x * 0.42 and at.y > view.y * 0.25 and not _is_taken(Role.STICK):
		return Role.STICK
	if at.x > view.x * 0.42 and not _is_taken(Role.FREE):
		return Role.FREE
	return Role.NONE


func _is_taken(role: Role) -> bool:
	for i: int in fingers:
		if fingers[i].role == role:
			return true
	return false


func _drag(index: int, at: Vector2, relative: Vector2) -> void:
	if not fingers.has(index):
		return
	fingers[index].pos = at
	match fingers[index].role:
		Role.STICK:
			var d := (at - stick_origin) / STICK_RADIUS
			if d.length() > 1.0:
				# The base trails the thumb so direction changes stay instant.
				stick_origin = at - d.normalized() * STICK_RADIUS
				d = d.normalized()
			stick = Vector2(_stick_axis(d.x, 0.15), _stick_axis(-d.y, 0.35))
		Role.ARM_L: arms[0].drag(relative)
		Role.ARM_R: arms[1].drag(relative)
		Role.FREE: _detect_swipe(index)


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


func _physics_process(dt: float) -> void:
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
			stick_origin = centers[Role.STICK]
		Role.ARM_L: arms[0].release()
		Role.ARM_R: arms[1].release()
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
