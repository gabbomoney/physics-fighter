class_name TouchInput
extends Node
## Multitouch input. Each finger is tracked by its index from touch-down to
## touch-up, so walking, guarding and moving both arms work at the same time.

enum Role { NONE, STICK, ARM_L, ARM_R, GUARD, DODGE }

const STICK_RADIUS := 105.0
const BUTTON_RADIUS := 64.0
const GRAB_SLACK := 1.25        ## Buttons accept touches a bit outside their circle.

var stick := Vector2.ZERO       ## -1..1, y up.
var stick_origin := Vector2.ZERO
var arms: Array[ArmDrag] = [ArmDrag.new(), ArmDrag.new()]
var guard := false
var dodge := false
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
		Role.ARM_L: Vector2(r.end.x - 460.0, r.end.y - 125.0),
		Role.ARM_R: Vector2(r.end.x - 295.0, r.end.y - 125.0),
		Role.GUARD: Vector2(r.end.x - 95.0, r.end.y - 125.0),
		Role.DODGE: Vector2(r.end.x - 95.0, r.end.y - 285.0),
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
	fingers[index] = {"role": role, "start": at, "pos": at}
	match role:
		Role.STICK:
			stick_origin = at
			stick = Vector2.ZERO
		Role.ARM_L: arms[0].press()
		Role.ARM_R: arms[1].press()
		Role.GUARD: guard = true
		Role.DODGE: dodge = true


func _role_at(at: Vector2) -> Role:
	var best := Role.NONE
	var best_distance := BUTTON_RADIUS * GRAB_SLACK
	for role: Role in [Role.ARM_L, Role.ARM_R, Role.GUARD, Role.DODGE]:
		var d: float = at.distance_to(centers[role])
		if d < best_distance and not _is_taken(role):
			best = role
			best_distance = d
	if best != Role.NONE:
		return best
	var view := get_viewport().get_visible_rect().size
	if at.x < view.x * 0.42 and at.y > view.y * 0.25 and not _is_taken(Role.STICK):
		return Role.STICK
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
		Role.GUARD: guard = false
		Role.DODGE: dodge = false
	fingers.erase(index)


func release_all() -> void:
	for index: int in fingers.keys():
		_release(index)


func _notification(what: int) -> void:
	# A phone call or app switch never delivers the touch-up events.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		release_all()
