class_name Mime
extends RefCounted
## Gestures: the bull lowers his head, the strong man shows his arms, the undertaker takes
## your measures. A gesture only says where hands, trunk and head would like to be; the body
## gets there with its own muscles, and stops at once when there is something more urgent.
##
## Hands are in the frame of the chest, from the pelvis: forward, up, right, in metres for a
## man of normal size. turn: how much he opens towards the public. nod: chin up (+).

signal stamped(force: float)          ## Something of him has just hit the ground, or himself.

## id -> seconds
const LONG := {
	&"bicipiti": 1.9, &"petto": 1.3, &"pancia": 1.6, &"toro": 1.3, &"vieni": 1.3, &"gola": 1.3, &"inchino": 1.6, &"croce": 1.6,
	&"preghiera": 1.7, &"sbadiglio": 2.0, &"schiena": 1.6, &"trema": 1.4, &"danza": 1.8, &"barcolla": 1.7, &"misura": 1.8, &"martella": 1.5,
	&"declama": 2.0, &"agguato": 1.4, &"toctoc": 1.2, &"attenti": 1.3, &"nono": 1.3, &"scrolla": 1.4, &"mantello": 1.6, &"lecca": 1.3,
	&"benda": 1.7, &"mani": 1.3, &"bacio": 1.7, &"finta": 1.5, &"scoppia": 1.3, &"incudine": 1.3, &"schiaccia": 1.6, &"ruggito": 1.5,
	&"conta": 1.4, &"specchio": 1.7, &"sonno": 1.6, &"indica": 1.3, &"dietro": 1.5, &"saltella": 1.5, &"spallucce": 1.2}

## Who does what. The first is his own: it is how he introduces himself.
const OF := {
	&"toro": [&"toro", &"incudine", &"ruggito"], &"ercole": [&"bicipiti", &"bacio", &"petto"], &"torre": [&"misura", &"nono", &"spallucce"],
	&"tasso": [&"agguato", &"mani", &"toro"], &"lince": [&"agguato", &"vieni", &"lecca"], &"botte": [&"pancia", &"vieni", &"spallucce"],
	&"ladro": [&"mani", &"finta", &"spallucce"], &"veterano": [&"schiena", &"gola", &"scrolla"], &"folle": [&"croce", &"ruggito", &"toctoc"],
	&"maestro": [&"nono", &"dietro", &"conta"], &"gorilla": [&"petto", &"schiaccia", &"ruggito"], &"cavallo": [&"toro", &"scrolla", &"saltella"],
	&"scheletro": [&"mantello", &"gola", &"scrolla"], &"macellaio": [&"martella", &"misura", &"gola"], &"pugile": [&"saltella", &"scrolla", &"vieni"],
	&"lottatore": [&"scrolla", &"agguato", &"croce"], &"ombra": [&"mantello", &"finta", &"agguato"], &"vecchio": [&"schiena", &"nono", &"sbadiglio"],
	&"cinghiale": [&"toro", &"incudine", &"ruggito"], &"danzatore": [&"danza", &"inchino", &"saltella"], &"soldato": [&"attenti", &"indica", &"conta"],
	&"fabbro": [&"martella", &"incudine", &"bicipiti"], &"braccio": [&"bacio", &"conta", &"vieni"], &"mancino": [&"finta", &"spallucce", &"vieni"],
	&"testone": [&"toctoc", &"toro", &"incudine"], &"mulo": [&"toro", &"nono", &"dietro"], &"ubriaco": [&"barcolla", &"lecca", &"croce"],
	&"buffone": [&"inchino", &"spallucce", &"danza", &"nono"], &"vigliacco": [&"trema", &"preghiera", &"nono"], &"gemello": [&"specchio", &"bicipiti", &"spallucce"],
	&"vampiro": [&"mantello", &"lecca", &"inchino"], &"miccia": [&"scoppia", &"scrolla", &"incudine"], &"monaco": [&"preghiera", &"dietro", &"nono"],
	&"dormiglione": [&"sbadiglio", &"sonno", &"schiena"], &"vetro": [&"trema", &"nono", &"dietro"], &"medico": [&"benda", &"conta", &"nono"],
	&"attore": [&"declama", &"inchino", &"croce"], &"poeta": [&"declama", &"mani", &"inchino"], &"becchino": [&"misura", &"gola", &"dietro"],
	&"nobile": [&"dietro", &"sbadiglio", &"spallucce"],
	&"gigante": [&"schiaccia", &"petto", &"ruggito"], &"bestia": [&"ruggito", &"petto", &"agguato"], &"colosso": [&"incudine", &"pancia", &"schiaccia"],
	&"invitto": [&"dietro", &"conta", &"vieni"], &"montagna": [&"pancia", &"lecca", &"schiaccia"], &"titano": [&"bicipiti", &"incudine", &"croce"],
	&"boia": [&"gola", &"conta", &"martella"], &"re": [&"croce", &"indica", &"dietro"], &"minotauro": [&"toro", &"ruggito", &"petto"], &"golem": [&"incudine", &"schiaccia", &"attenti"],
	# In the ring, by temper.
	&"neutro": [&"scrolla", &"vieni"], &"picchiatore": [&"incudine", &"vieni", &"petto"], &"attendista": [&"vieni", &"dietro", &"spallucce"], &"fantasma": [&"saltella", &"nono", &"danza"],
	&"martello": [&"scrolla", &"incudine", &"agguato"], &"cecchino": [&"indica", &"nono", &"saltella"], &"fortezza": [&"toctoc", &"croce", &"vieni"], &"calciatore": [&"saltella", &"scrolla", &"inchino"],
	&"furbo": [&"finta", &"spallucce", &"mani"], &"furia": [&"scoppia", &"ruggito", &"croce"],
	&"orso": [&"petto", &"ruggito", &"schiaccia"], &"luchador": [&"inchino", &"danza", &"declama"], &"gallo": [&"saltella", &"scoppia", &"croce"],
	&"bombardiere": [&"bacio", &"incudine", &"misura"], &"volpe": [&"nono", &"schiena", &"dietro"], &"zanzara": [&"saltella", &"finta", &"lecca"], &"macchina": [&"attenti", &"conta", &"indica"]}

var fighter: Fighter
var id: StringName = &""
var t := 0.0
var weight := 0.0
var _beat := -1
# What the gesture asks for in this instant.
var _l := Vector3.ZERO
var _r := Vector3.ZERO
var _lean := 0.0
var _turn := 0.0
var _twist := 0.0
var _sink := 0.0
var _nod := 0.0
var _look := 0.0


func play(which: StringName) -> void:
	if not LONG.has(which):
		return
	id = which
	t = 0.0
	_beat = -1


func playing() -> bool:
	return id != &""


## Hands back where they belong, now.
func stop() -> void:
	id = &""


func reset() -> void:
	id = &""
	weight = 0.0
	if fighter:
		_apply()


func tick(dt: float) -> void:
	if fighter == null or id == &"" and weight == 0.0:
		return
	if id != &"":
		t += dt
		if t >= float(LONG[id]) or fighter.state >= Fighter.State.FALLING or fighter.gear != null:
			id = &""
	weight = move_toward(weight, 1.0 if id != &"" else 0.0, dt / (0.16 if id != &"" else 0.12))
	if id != &"":
		_shape(id, t, float(LONG[id]))
	_apply()


func _apply() -> void:
	var f := fighter
	var k := smoothstep(0.0, 1.0, weight)
	var open := 1.0 if f.facing_basis().x.x < 0.0 else -1.0       # Towards the camera.
	var yaw := open * 0.75 * _turn + _twist
	f.act = k
	f.act_yaw = yaw
	f.act_lean = _lean
	f.act_sink = _sink
	f.act_nod = _nod
	f.act_look = _look
	var turned := Basis(Vector3.BACK, -_lean * 0.85) * Basis(Vector3.UP, yaw)      # The hands belong to the chest.
	f.arms.pose = [turned * _l, turned * _r]
	f.arms.pose_weight = k


func _tap(beat: int, force: float) -> void:
	if beat > _beat:
		_beat = beat
		stamped.emit(force)


## Where everything is at this moment of the gesture.
func _shape(which: StringName, s: float, long: float) -> void:
	var u := s / long
	var bell := sin(PI * clampf(u, 0.0, 1.0))
	_l = Vector3(0.24, 0.50, -0.14)
	_r = Vector3(0.20, 0.50, 0.16)
	_lean = 0.0
	_turn = 0.3
	_twist = 0.0
	_sink = 0.0
	_nod = 0.0
	_look = 0.0
	match which:
		&"bicipiti":
			var pump := 0.5 - 0.5 * cos(s * 8.0)
			_l = Vector3(0.02, 0.80 - 0.05 * pump, -0.43 + 0.09 * pump)
			_r = Vector3(0.02, 0.80 - 0.05 * pump, 0.43 - 0.09 * pump)
			_lean = -0.10
			_turn = 1.0
			_nod = 0.12
			_look = 0.5 * signf(sin(s * 4.0)) * smoothstep(0.5, 0.8, s)
		&"petto":
			var b := sin(s * 17.0)
			_l = Vector3(0.15 + 0.17 * maxf(b, 0.0), 0.36, -0.08)
			_r = Vector3(0.15 + 0.17 * maxf(-b, 0.0), 0.36, 0.08)
			_lean = -0.16
			_turn = 0.6
			_nod = 0.30
			_tap(int(s * 17.0 / PI), 0.25)
		&"pancia":
			var b := sin(s * 11.0)
			_l = Vector3(0.14 + 0.11 * maxf(b, 0.0), 0.17, -0.10)
			_r = Vector3(0.14 + 0.11 * maxf(-b, 0.0), 0.17, 0.10)
			_lean = -0.20
			_turn = 0.5
			_nod = 0.10
			_tap(int(s * 11.0 / PI), 0.2)
		&"toro":
			var push := sin(s * 9.5)
			_l = Vector3(0.05 - 0.06 * push, 0.06, -0.33)
			_r = Vector3(0.05 + 0.06 * push, 0.06, 0.33)
			_lean = 0.52 + 0.08 * push
			_sink = 0.13
			_nod = -0.18
			_look = 0.28 * sin(s * 7.0)
			_twist = 0.10 * push
		&"vieni":
			var curl := 0.5 - 0.5 * cos(s * 11.5)
			_l = Vector3(0.50 - 0.13 * curl, 0.42 + 0.13 * curl, -0.05)
			_r = Vector3(0.05, 0.02, 0.26)
			_lean = -0.06
			_nod = 0.14
		&"gola":
			var k := smoothstep(0.38, 0.72, s)
			_r = Vector3(0.15, 0.52, lerpf(-0.19, 0.24, k))
			_l = Vector3(0.03, 0.00, -0.25)
			_turn = 0.8
			_nod = 0.24
			_look = 0.3 - 0.5 * k
		&"inchino":
			_lean = 0.78 * bell
			_r = Vector3(0.20, 0.20, -0.04).lerp(Vector3(0.10, 0.45, 0.45), smoothstep(0.7, 1.0, u))
			_l = Vector3(-0.18, 0.50, -0.46)
			_turn = 0.45
			_nod = -0.30 * bell
		&"croce":
			_l = Vector3(0.08, 0.54 + 0.03 * sin(s * 7.0), -0.58)
			_r = Vector3(0.08, 0.54 + 0.03 * sin(s * 7.0 + 1.0), 0.58)
			_lean = -0.22
			_turn = 1.0
			_nod = 0.42
			_twist = 0.18 * sin(s * 3.6)
		&"preghiera":
			_l = Vector3(0.24, 0.42, -0.035)
			_r = Vector3(0.24, 0.42, 0.035)
			_lean = 0.34 * smoothstep(0.35, 0.55, u) * smoothstep(1.0, 0.8, u)
			_nod = -0.32 * bell
			_turn = 0.45
		&"sbadiglio":
			var k := smoothstep(1.05, 1.35, s)
			_l = Vector3(-0.04, 0.98, -0.26).lerp(Vector3(0.04, 0.02, -0.25), k)
			_r = Vector3(-0.04, 0.98, 0.26).lerp(Vector3(0.19, 0.64, 0.02), k)
			_lean = -0.22 * (1.0 - k) + 0.05 * k
			_nod = lerpf(0.42, 0.20, k)
			_turn = 0.6
		&"schiena":
			_l = Vector3(-0.20, 0.13, -0.10)
			_r = Vector3(0.36, 0.40 + 0.09 * sin(s * 9.0), 0.14)
			_lean = 0.36
			_sink = 0.05
			_nod = -0.05
			_look = 0.12 * sin(s * 5.0)
		&"trema":
			var n := 0.018 * sin(s * 62.0)
			_l = Vector3(0.24 + n, 0.64 - n, -0.07)
			_r = Vector3(0.21 - n, 0.66 + n, 0.07)
			_lean = -0.24
			_sink = 0.12
			_look = 6.0 * n
			_nod = -0.10
		&"danza":
			_l = Vector3(0.24 + 0.12 * cos(s * 6.5), 0.48 + 0.16 * sin(s * 6.5), -0.22)
			_r = Vector3(0.24 - 0.12 * cos(s * 6.5), 0.48 - 0.16 * sin(s * 6.5), 0.22)
			_twist = 0.42 * sin(s * 6.5)
			_sink = 0.05 * (1.0 + sin(s * 13.0))
			_look = -0.3 * sin(s * 6.5)
		&"barcolla":
			_lean = 0.24 * sin(s * 3.9)
			_twist = 0.38 * sin(s * 2.9 + 0.8)
			_sink = 0.05 + 0.04 * sin(s * 5.0)
			_l = Vector3(0.12, 0.30 + 0.10 * sin(s * 4.0), -0.46)
			_r = Vector3(0.10, 0.10, 0.36).lerp(Vector3(0.17, 0.63, 0.0), smoothstep(0.3, 0.45, u) * smoothstep(0.85, 0.7, u))
			_nod = 0.22 * sin(s * 3.1)
			_look = 0.35 * sin(s * 2.3)
		&"misura":
			var k := smoothstep(0.85, 1.05, s)
			_l = Vector3(0.34, 0.86, -0.02).lerp(Vector3(0.36, 0.36, -0.25), k)
			_r = Vector3(0.34, 0.06, 0.04).lerp(Vector3(0.36, 0.36, 0.25), k)
			_nod = lerpf(0.10, -0.12, k)
			_look = 0.15 * sin(s * 6.0)
		&"martella":
			var b := absf(sin(s * 7.0))
			_l = Vector3(0.29, 0.28, -0.03)
			_r = Vector3(0.27 - 0.10 * b, 0.33 + 0.34 * b, 0.05)
			_turn = 0.5
			_lean = 0.10
			_nod = -0.10
			_tap(int(s * 7.0 / PI), 0.35)
		&"declama":
			_l = Vector3(0.15, 0.36, -0.01)
			_r = Vector3(0.24 - 0.10 * u, 0.44 + 0.20 * bell, 0.20 + 0.32 * u)
			_turn = 0.8
			_lean = -0.10
			_nod = 0.34 * bell
		&"agguato":
			_l = Vector3(0.34 + 0.05 * sin(s * 6.0), 0.24, -0.26)
			_r = Vector3(0.30 - 0.05 * sin(s * 6.0), 0.20, 0.28)
			_sink = 0.21
			_lean = 0.36
			_twist = 0.22 * sin(s * 4.2)
			_nod = 0.16
		&"toctoc":
			var b := absf(sin(s * 9.5))
			_r = Vector3(0.17 + 0.09 * b, 0.77 + 0.03 * b, 0.05)
			_l = Vector3(0.04, 0.02, -0.26)
			_turn = 0.6
			_nod = -0.12 * (1.0 - b)
			_tap(int(s * 9.5 / PI), 0.2)
		&"attenti":
			_r = Vector3(0.15, 0.39, -0.05)
			_l = Vector3(0.0, -0.05, -0.24)
			_turn = 0.5
			_lean = -0.10
			_sink = -0.02
			_nod = 0.14
			if s > 0.2:
				_tap(0, 0.3)
		&"nono":
			var b := sin(s * 9.0)
			_r = Vector3(0.32, 0.64, 0.12 + 0.12 * b)
			_l = Vector3(0.02, 0.02, -0.25)
			_look = 0.34 * b
			_turn = 0.4
			_nod = 0.06
		&"scrolla":
			_l = Vector3(0.07, 0.04 + 0.05 * sin(s * 24.0), -0.29)
			_r = Vector3(0.07, 0.04 - 0.05 * sin(s * 24.0), 0.29)
			_look = 0.55 * sin(s * 4.6)
			_nod = 0.28 * cos(s * 4.6)
			_sink = 0.02 + 0.02 * sin(s * 12.0)
		&"mantello":
			var k := smoothstep(0.62, 0.80, u)
			_l = Vector3(0.23, 0.62, 0.08).lerp(Vector3(0.05, 0.60, -0.55), k)
			_r = Vector3(-0.20, 0.30, 0.36)
			_lean = 0.22 - 0.34 * k
			_nod = -0.10 + 0.34 * k
			_turn = 0.6
		&"lecca":
			_r = Vector3(0.17, 0.62, lerpf(-0.05, 0.09, smoothstep(0.3, 0.8, u)))
			_l = Vector3(0.05, 0.05, -0.27)
			_nod = 0.18 * bell
			_look = -0.25 * u
			_turn = 0.6
		&"benda":
			_l = Vector3(0.28, 0.36, 0.02)
			_r = Vector3(0.24 + 0.09 * cos(s * 12.0), 0.36 + 0.09 * sin(s * 12.0), 0.06)
			_nod = -0.26
			_turn = 0.4
		&"mani":
			var b := sin(s * 19.0)
			_l = Vector3(0.25 + 0.05 * b, 0.32, -0.035)
			_r = Vector3(0.25 - 0.05 * b, 0.32, 0.035)
			_lean = 0.22
			_sink = 0.06
			_look = 0.42 * sin(s * 4.5)
		&"bacio":
			_r = Vector3(0.06, 0.77, 0.36 - 0.05 * sin(s * 7.0))
			_l = Vector3(0.20, 0.50, 0.12)
			_turn = 1.0
			_look = -0.75
			_nod = -0.08 + 0.10 * sin(s * 7.0)
		&"finta":
			var k := smoothstep(0.42, 0.55, u)
			_r = Vector3(0.42, 0.56 + 0.05 * sin(s * 16.0), 0.10).lerp(Vector3(-0.16, 0.14, 0.22), k)
			_l = Vector3(-0.14, 0.12, -0.22).lerp(Vector3(0.42, 0.58 + 0.05 * sin(s * 16.0), -0.06), k)
			_twist = lerpf(0.25, -0.25, k)
			_nod = 0.08
		&"scoppia":
			var n := 0.020 * sin(s * 70.0) * (0.4 + u)
			_l = Vector3(0.16 + n, 0.06 + 0.42 * u, -0.27)
			_r = Vector3(0.16 - n, 0.06 + 0.42 * u, 0.27)
			_sink = 0.13 * (1.0 - u)
			_lean = 0.25 - 0.45 * u
			_nod = -0.25 + 0.60 * u
			_look = 5.0 * n
			_turn = 0.6
		&"incudine":
			var b := absf(cos(s * 6.0))
			_l = Vector3(0.27, 0.36, -0.045 - 0.26 * b)
			_r = Vector3(0.27, 0.36, 0.045 + 0.26 * b)
			_turn = 0.5
			_lean = 0.04
			_nod = 0.05
			_tap(int(s * 6.0 / PI + 0.5) - 1, 0.45)
		&"schiaccia":
			var k := smoothstep(0.78, 0.92, s)
			_l = Vector3(-0.02, 0.98, -0.14).lerp(Vector3(0.34, 0.04, -0.09), k)
			_r = Vector3(-0.02, 0.98, 0.14).lerp(Vector3(0.34, 0.04, 0.09), k)
			_lean = lerpf(-0.24, 0.50, k)
			_sink = 0.18 * k
			_nod = lerpf(0.30, 0.05, k)
			if s > 0.92:
				_tap(0, 1.0)
		&"ruggito":
			var k := smoothstep(0.25, 0.42, u)
			_l = Vector3(0.22, 0.20, -0.20).lerp(Vector3(-0.12, 0.20, -0.48), k)
			_r = Vector3(0.22, 0.20, 0.20).lerp(Vector3(-0.12, 0.20, 0.48), k)
			_lean = lerpf(0.42, -0.24, k)
			_sink = 0.12 - 0.08 * k
			_nod = lerpf(-0.25, 0.48, k)
			_look = 0.16 * sin(s * 21.0) * k
			_turn = 0.4
			if s > 0.45:
				_tap(0, 0.0)
		&"conta":
			var b := 0.5 - 0.5 * cos(s * 13.0)
			_r = Vector3(0.36 + 0.05 * b, 0.66 - 0.12 * b, 0.10)
			_l = Vector3(0.03, 0.02, -0.25)
			_nod = -0.10 * b + 0.05
		&"specchio":
			var foe := fighter.opponent
			if foe:
				var other := foe.facing_basis().transposed()
				var hands := []
				for side in 2:
					hands.append(other * (foe.rig.pos[BodyProfile.Seg.HAND_L + side * 3] - foe.rig.pos[BodyProfile.Seg.PELVIS]) / foe.profile.scale)
				_l = hands[0]
				_r = hands[1]
			_turn = 0.0
			_look = 0.25 * sin(s * 5.0)
		&"sonno":
			_l = Vector3(0.05, -0.02, -0.24)
			_r = Vector3(0.05, -0.02, 0.24)
			_nod = -0.55 * smoothstep(0.1, 0.7, u) + 0.75 * smoothstep(0.84, 0.92, u)
			_lean = 0.20 * smoothstep(0.1, 0.7, u) - 0.22 * smoothstep(0.84, 0.92, u)
			_sink = 0.05
		&"indica":
			_l = Vector3(0.62, 0.52, 0.02)
			_r = Vector3(0.0, 0.10, 0.28)
			_turn = 0.0
			_twist = -0.35
			_nod = 0.10
		&"dietro":
			_l = Vector3(-0.19, 0.12, -0.05)
			_r = Vector3(-0.19, 0.09, 0.05)
			_lean = -0.10
			_nod = 0.22
			_turn = 0.6
			_sink = -0.02
			_look = 0.25 * sin(s * 2.6)
		&"saltella":
			var hop := absf(sin(s * 11.0))
			_l = Vector3(0.32 + 0.16 * maxf(sin(s * 15.0), 0.0), 0.58, -0.09)
			_r = Vector3(0.22 + 0.10 * maxf(-sin(s * 15.0), 0.0), 0.60, 0.12)
			_sink = 0.07 * hop
			_twist = 0.12 * sin(s * 11.0)
			_turn = 0.0
			_look = 0.18 * sin(s * 5.5)
		&"spallucce":
			_l = Vector3(0.20, 0.36 + 0.07 * bell, -0.42)
			_r = Vector3(0.20, 0.36 + 0.07 * bell, 0.42)
			_turn = 0.7
			_lean = -0.08
			_look = 0.35 * bell
			_nod = 0.06
