class_name WallSense
extends RefCounted
## What a man has behind him. Hard blows send him backwards; a wall stops him with a thump,
## ropes give and throw him back. With his back against it he has one clean way out:
## under the other man's arms, dodging towards him, and then it is the other who is trapped.

signal crashed(speed: float, side: float, soft: bool)   ## side: -1 left wall, +1 right wall.
signal escaped

const Seg := BodyProfile.Seg
const TORSO: Array[int] = [Seg.PELVIS, Seg.ABDOMEN, Seg.CHEST]
const NEAR := 0.80                 ## Less room than this behind the hips: cornered (m).
const PASS_SPEED := 3.9
const PASS_FROM := 1.75            ## Even a tall man, at his distance, can be slipped (m).
const PASS_LANE := -0.46           ## He goes round on the far side, never in front of the camera.
const SPRING := 1500.0             ## Ropes, for each part of the torso (N/m).

var fighter: Fighter
var sent := 0.0                    ## Speed left from the blow that threw him (m/s, world x).
var passing := 0.0                 ## Seconds since he started slipping past, 0 = he is not.
var pinned := 0.0                  ## Seconds spent with his back to the wall.
var _parting := 0.0               ## He is past, but the two bodies are still one inside the other (s).
var _way := 1.0
var _speed: Array[float] = [0.0, 0.0]     ## Recent speed toward the left and the right wall.
var _again := 0.0
var _riding := 0.0                 ## Speed he brought into the ropes, until they throw him back.


func _init(f: Fighter) -> void:
	fighter = f


func reset() -> void:
	sent = 0.0
	pinned = 0.0
	_speed = [0.0, 0.0]
	_again = 0.0
	_riding = 0.0
	_parting = 0.0
	passing = 0.0
	fighter.rig.set_ghost(false)
	if fighter.opponent:              # Always both, or one would push and the other not.
		fighter.opponent.rig.set_ghost(false)


## Free ground behind his hips (m).
func room() -> float:
	return Arena.limit + fighter.rig.pos[Seg.PELVIS].x * fighter.facing_basis().x.x


## How far the torso is bent backwards by the throw (rad).
func reel() -> float:
	var back := -sent * fighter.facing_basis().x.x
	return clampf(back * 0.12, 0.0, 0.42) if room() < 1.1 else clampf(back * 0.06, 0.0, 0.2)


func cornered() -> bool:
	return room() < NEAR


## Thrown by a blow. The strongest one counts, they do not add up.
func send(way: float, speed: float) -> void:
	if passing <= 0.0 and speed > absf(sent):
		sent = signf(way) * speed


## Speed to add to the walk.
func update(dt: float, controlled: bool) -> float:
	var rig := fighter.rig
	_again = maxf(_again - dt, 0.0)
	sent *= exp(-dt * 3.7)
	if absf(sent) < 0.15 or not controlled:
		sent = 0.0 if absf(sent) < 0.15 else sent
	if fighter.state == Fighter.State.FALLING and absf(sent) > 0.5 and rig.com.y > 0.45 * fighter.profile.scale:
		# His legs are gone, the blow is not: he flies until something stops him.
		var missing := sent * 0.85 - rig.com_vel.x
		if missing * signf(sent) > 0.0:
			for seg in TORSO:
				rig.bodies[seg].apply_central_force(Vector3(clampf(missing * 11.0, -34.0, 34.0) * rig.total_mass / 3.0, 0, 0))
	if _parting > 0.0:
		_part(dt)
	pinned = pinned + dt if controlled and cornered() else 0.0
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		_speed[k] = maxf(_speed[k] - dt * 22.0, rig.com_vel.x * side)
		var reach := -INF
		for seg in TORSO:
			reach = maxf(reach, rig.pos[seg].x * side)
		reach += 0.125 * fighter.profile.scale
		if not Arena.soft:               # The back of the head often gets there first.
			reach = maxf(reach, rig.pos[Seg.HEAD].x * side + 0.05 * fighter.profile.scale)
		if Arena.soft:
			_lean_on_ropes(side)
		if reach < Arena.limit - 0.11 or _again > 0.0 or _speed[k] < 1.3 and _riding * float(sent * side > 0.0) <= 0.0:
			continue
		if sent * side > 0.4 or fighter.state >= Fighter.State.FALLING:
			var speed := maxf(_speed[k], _riding)
			if Arena.soft and controlled:
				# They stretch first. When he stops, they give everything back.
				_riding = speed
				sent = side * maxf(sent * side, 1.2)
				if rig.com_vel.x * side > 0.35 and reach < Arena.limit + 0.34:
					continue
				sent = -side * clampf(speed * 1.5, 2.4, 4.2)
				_riding = 0.0
			else:
				sent = side * 0.9
			_again = 0.7
			crashed.emit(speed, side, Arena.soft)
	return _pass(dt) if passing > 0.0 else sent


func _lean_on_ropes(side: float) -> void:
	var rig := fighter.rig
	for seg in TORSO:
		var depth := rig.pos[seg].x * side + 0.115 * fighter.profile.scale - Arena.limit
		if depth <= 0.0 or rig.pos[seg].y < 0.30 or rig.pos[seg].y > 1.60:
			continue
		rig.bodies[seg].apply_central_force(Vector3(-side * (SPRING * depth + 90.0 * maxf(rig.vel[seg].x * side, 0.0)), 0, 0))
		Arena.press(side, depth, rig.pos[seg].z)


# --- The way out ----------------------------------------------------------------------

func can_escape() -> bool:
	var foe := fighter.opponent
	return passing <= 0.0 and foe != null and cornered() and fighter.legs.side < 0 and fighter.shock < 0.6 \
		and foe.state < Fighter.State.FALLING and foe.wall.passing <= 0.0 \
		and absf(foe.rig.com.x - fighter.rig.com.x) < PASS_FROM


func escape() -> void:
	passing = 0.0001
	sent = 0.0
	_way = fighter.facing_basis().x.x
	fighter.rig.set_ghost(true)
	fighter.opponent.rig.set_ghost(true)
	escaped.emit()


func _pass(dt: float) -> float:
	passing += dt
	var beyond := (fighter.rig.com.x - fighter.opponent.rig.com.x) * _way
	if beyond > _clear() or passing > 1.15 or fighter.opponent.state >= Fighter.State.FALLING:
		var through := beyond > 0.5
		_stop_passing()
		if through:                   # A push with the shoulder on the way out.
			fighter.opponent.wall.send(-_way, 2.6)
		return 0.0
	return _way * PASS_SPEED


func _stop_passing() -> void:
	passing = 0.0
	_parting = 0.7


## Distance at which these two really are one beside the other: a giant takes more room.
func _clear() -> float:
	var room := 0.66
	for f: Fighter in [fighter, fighter.opponent]:
		room += 0.35 * maxf(f.profile.scale - 1.0, 0.0) + 0.10 * f.profile.fat
	return room


## Solid again only when nothing of the one is left inside the other. Two bodies that find
## themselves in the same place are thrown apart, and the bigger one off his line.
func _part(dt: float) -> void:
	_parting -= dt
	var foe := fighter.opponent
	if foe and passing <= 0.0 and foe.wall.passing <= 0.0:
		if absf(foe.rig.pos[Seg.PELVIS].x - fighter.rig.pos[Seg.PELVIS].x) < _clear() - 0.06 and _parting > 0.0:
			return
		foe.rig.set_ghost(false)
	_parting = 0.0
	fighter.rig.set_ghost(false)


func lane() -> float:
	return PASS_LANE * smoothstep(0.0, 0.10, passing) if passing > 0.0 else 0.0


## Nobody pushes anybody while one of the two is slipping past.
func apart() -> bool:
	return passing > 0.0 or fighter.opponent != null and fighter.opponent.wall.passing > 0.0
