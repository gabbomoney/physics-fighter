class_name SkyDrops
extends Node3D
## Very rarely somebody up there throws something into the sand. It lies between the two
## men, and it belongs to whoever bends down first without being hit. It does not last:
## stones crumble, blades snap, and a man who falls loses what he was holding.

const Seg := BodyProfile.Seg
## id -> how often, blows it lasts, article for the shout.
const THINGS := {
	"sasso": {uses = 3, shout = "UN SASSO!"},
	"gladio": {uses = 3, shout = "UN GLADIO!"},
	"sica": {uses = 3, shout = "UNA SICA!"},
	"mazza": {uses = 3, shout = "UNA MAZZA!"},
	"ascia": {uses = 2, shout = "UN'ASCIA!"}}
const BLADES: Array[String] = ["gladio", "sica", "mazza", "ascia"]
const WEAPON_CHANCE := 0.05        ## Fights where a weapon falls: one in twenty...
const STONE_CHANCE := 0.20         ## ...and one in five for a stone. Never more than one thing.
const FROM := 3                    ## The first men are beaten with what one has.
const REACH := 0.43                ## Hips this close to it: near enough to bend down (m).
const BEND := 0.42                 ## Seconds needed down there.
const HELD := 14.0                 ## Nothing is held longer than this (s).
const LANE := 0.24                 ## It lies a little in front of the men, in full view.

signal thrown(shout: String)
signal landed(at: Vector3)
signal taken(who: int, id: String)
signal broken(who: int, id: String)

var rules: FightRules
var favour := 0                    ## The crowd's love: more often, and nearer to the player.
var firm := 0                      ## In the player's hand things last longer.
var item := {}                     ## { id, uses, node, v, lying, turn }
var holding: Array[Dictionary] = [{}, {}]
var _next := INF                   ## Seconds to the only thing that will fall, if any.
var _coming := ""
var _bend: Array[float] = [0.0, 0.0]
var _late: Array[float] = [0.0, 0.0]      ## Seconds before he can try again.
var _ring: MeshInstance3D
var _shade: MeshInstance3D
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_physics_priority = 25
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rng.randomize()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.20
	torus.outer_radius = 0.232
	torus.rings = 40
	torus.ring_segments = 6
	_ring = MeshKit.add(self, torus, _flat(Color(1.0, 0.78, 0.26, 0.9)))
	_ring.scale = Vector3(1, 0.15, 1)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var dark := _flat(Color(0.05, 0.02, 0.01, 0.75))
	dark.albedo_texture = StageArena._soft_disc()
	_shade = MeshKit.add(self, plane, dark)
	for n: MeshInstance3D in [_ring, _shade]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false


static func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	return m


## Connects to one fight system, once.
func bind(r: FightRules, blades: BladeRules) -> void:
	rules = r
	rules.stoned.connect(func(who: int, _hit: HitEvent) -> void: _wear_out(who))
	blades.opened.connect(func(_hit: HitEvent, victim: int, _q: float) -> void: _wear_out(1 - victim))
	blades.crushed.connect(func(_hit: HitEvent, victim: int, _q: float) -> void: _wear_out(1 - victim))
	rules.damaged.connect(func(victim: int, amount: float, _hit: HitEvent, _c: bool) -> void:
		if amount > 0.5:
			_let_be(victim, 0.30))
	rules.knocked_down.connect(lose)


## Empty hands, clean sand.
func clear() -> void:
	_forget_item()
	for who in 2:
		holding[who] = {}
		_let_be(who, 0.0)
	_next = INF
	_coming = ""


## Decided before the fight begins: most of the time, nothing at all.
func plan(depth: int, sure := false) -> void:
	var r := _rng.randf()
	if sure:
		_coming = BLADES[_rng.randi() % BLADES.size()] if _rng.randf() < 0.4 else "sasso"
		_next = _rng.randf_range(6.0, 14.0)
		return
	var weapon := WEAPON_CHANCE + 0.02 * favour if depth >= FROM else 0.0
	if r < weapon:
		_coming = BLADES[_rng.randi() % BLADES.size()]
	elif r < weapon + STONE_CHANCE + 0.06 * favour:
		_coming = "sasso"
	else:
		return
	_next = _rng.randf_range(12.0, 26.0)


func _forget_item() -> void:
	if item.has("node"):
		(item.node as Node3D).queue_free()
	item = {}
	_ring.visible = false
	_shade.visible = false


func throw(id: String, at := NAN) -> void:
	_forget_item()
	var a := rules.fighter(0).rig.com.x
	var b := rules.fighter(1).rig.com.x
	if is_nan(at):
		at = (a + b) * 0.5 + _rng.randf_range(-0.40, 0.40) + signf(a - b) * 0.12 * favour
	_put(id, THINGS[id].uses, Vector3(clampf(at, -3.4, 3.4), 7.0, LANE), Vector3(0, -2.0, 0))
	thrown.emit(THINGS[id].shout)


func _put(id: String, uses: int, at: Vector3, v: Vector3) -> void:
	var node := Gear.picture(id)
	add_child(node)
	node.position = at
	item = {id = id, uses = uses, node = node, v = v, lying = false, spin = Vector3(_rng.randf_range(-6, 6), _rng.randf_range(-3, 3), _rng.randf_range(-9, 9)), yaw = _rng.randf_range(-0.5, 0.5)}
	_shade.visible = true


## Where the computer should look, NAN when there is nothing to take.
func prize() -> float:
	return (item.node as Node3D).position.x if item.get("lying", false) else NAN


func _physics_process(dt: float) -> void:
	_t += dt
	if rules == null:
		return
	if item.has("node") and not item.lying:
		_fall(dt)
	if not rules.active:
		for who in 2:
			_let_be(who, 0.0)
		return
	if _coming != "":
		_next -= dt
		if _next <= 0.0 and rules.fighter(0).state < Fighter.State.FALLING and rules.fighter(1).state < Fighter.State.FALLING:
			throw(_coming)
			_coming = ""
	for who in 2:
		if holding[who].has("id"):
			holding[who].left -= dt
			if holding[who].left <= 0.0 and rules.fighter(who).gear and not rules.fighter(who).gear.inside:
				_break(who)
		_late[who] -= dt
		_reach_for(who, dt)


func _fall(dt: float) -> void:
	var node: Node3D = item.node
	item.v.y -= Tuning.gravity * dt
	node.position += item.v * dt
	node.rotation += item.spin * dt
	var far := clampf(node.position.y / 7.0, 0.0, 1.0)
	_shade.position = Vector3(node.position.x, 0.014, node.position.z)
	_shade.scale = Vector3.ONE * lerpf(0.55, 1.6, far)
	_shade.transparency = far * 0.75
	if node.position.y > 0.045:
		return
	if item.v.y < -2.5:
		landed.emit(node.position)
		item.v = Vector3(item.v.x * 0.3, -item.v.y * 0.16, 0.0)
		item.spin *= 0.3
		node.position.y = 0.05
		return
	# At rest, flat on the sand, its middle where it fell.
	item.lying = true
	var flat := Basis(Vector3.UP, item.yaw) * Basis(Vector3.BACK, PI * 0.5)
	var half := 0.0 if item.id == "sasso" else float(Armoury.ITEMS[item.id].reach) * 0.5
	node.basis = flat
	node.position.y = 0.035
	node.position += flat.y * half
	_ring.position = Vector3(node.position.x - flat.y.x * half, 0.02, node.position.z - flat.y.z * half)
	_ring.visible = true
	item.at = _ring.position


## Standing over it with quiet hands is enough: he bends down by himself.
func _reach_for(who: int, dt: float) -> void:
	var f := rules.fighter(who)
	var other := rules.fighter(1 - who)
	var busy := f.gear != null or f.state != Fighter.State.STABLE or f.arms.thrust[0] > 0.2 or f.arms.thrust[1] > 0.2 or f._dodge.length() > 0.3
	if not item.get("lying", false) or busy or _late[who] > 0.0 or absf(f.rig.com.x - item.at.x) > REACH:
		if _bend[who] > 0.0:
			_let_be(who, _late[who])
		return
	_bend[who] += dt
	f.squat = 0.30 * smoothstep(0.0, BEND * 0.8, _bend[who])
	f.grab = item.at + Vector3.UP * 0.06
	if _bend[who] < BEND:
		return
	var got := {id = item.id, uses = item.uses + (firm if who == 0 else 0), left = HELD + (5.0 * firm if who == 0 else 0.0)}
	_forget_item()
	_let_be(who, 0.0)
	_let_be(1 - who, 0.0)
	holding[who] = got
	Gear.arm(f, {arma = got.id})
	other.grab = Vector3.INF
	taken.emit(who, got.id)


func _let_be(who: int, seconds: float) -> void:
	_bend[who] = 0.0
	_late[who] = maxf(_late[who], seconds)
	if rules:
		rules.fighter(who).squat = 0.0
		rules.fighter(who).grab = Vector3.INF


func _wear_out(who: int) -> void:
	if not holding[who].has("id"):
		return
	holding[who].uses -= 1
	if holding[who].uses <= 0:
		holding[who].left = minf(holding[who].left, 0.25)      # Let the blow finish first.


func _break(who: int) -> void:
	var id: String = holding[who].id
	holding[who] = {}
	var f := rules.fighter(who)
	if f.gear == null:
		return
	broken.emit(who, id)
	f.gear.strip()


## He is going down: whatever he had flies out of his hand and is anybody's again.
func lose(who: int) -> void:
	if not holding[who].has("id"):
		return
	var f := rules.fighter(who)
	var had := holding[who]
	holding[who] = {}
	if f.gear == null:
		return
	var from := f.rig.pos[Seg.HAND_R]
	var away := -f.facing_basis().x.x
	f.gear.strip()
	if had.uses > 0 and item.is_empty():
		_put(had.id, had.uses, Vector3(clampf(from.x, -3.4, 3.4), maxf(from.y, 0.3), LANE), Vector3(away * -0.7, 2.6, 0.0))


func _process(_dt: float) -> void:
	if _ring.visible:
		var beat := 0.5 + 0.5 * sin(_t * 6.0)
		_ring.scale = Vector3(1.0 + 0.12 * beat, 0.15, 1.0 + 0.12 * beat)
		_ring.transparency = 0.15 + 0.35 * beat
