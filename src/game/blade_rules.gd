class_name BladeRules
extends RefCounted
## What an edge does, worked out from the speed the physics gave it.
##
## A slow or flat blade scratches. Armour takes the blow in its place until it breaks.
## Wounds add up where they are; a limb is lost only when the place is already cut deep and
## a loaded, clean slash arrives there. Nothing is ever cut off at the first touch.

const Seg := BodyProfile.Seg
const DEEP := 1.70               ## Depth that must be reached before a limb can go...
const CLEAN := 0.75              ## ...and the least quality of the last cut.

const MOST := 17.0               ## Health one blow can take, whoever is holding it.
const WORN := 55.0               ## A fresh man never loses a limb.

var rules: FightRules
var blood: BloodSystem
var depth: Array[Dictionary] = [{}, {}]        ## Segment -> how deep it is open.
var bleeding: Array[float] = [0.0, 0.0]        ## Health lost per second.
var _pause: Array[float] = [0.0, 0.0]          ## One swing, one cut.
var _drop: Array[float] = [0.0, 0.0]

signal parried(hit: HitEvent, by_shield: bool)
signal armour_struck(hit: HitEvent, broke: bool)
signal opened(hit: HitEvent, victim: int, quality: float)
signal crushed(hit: HitEvent, victim: int, quality: float)       ## Something heavy without an edge.
signal impaled(hit: HitEvent, victim: int, quality: float)
signal severed(victim: int, side: int, hit: HitEvent)


func _init(r: FightRules, b: BloodSystem) -> void:
	rules = r
	blood = b


func reset() -> void:
	depth = [{}, {}]
	bleeding = [0.0, 0.0]
	_pause = [0.0, 0.0]


func tick(dt: float) -> void:
	for who in 2:
		_pause[who] = maxf(_pause[who] - dt, 0.0)
		var held := rules.fighter(who).gear
		if held and held.inside == rules.fighter(1 - who):
			# As long as it stays in there, life runs out around it.
			blood.well(1 - who, held.inside_seg, rules.fighter(who).rig.pos[Seg.HAND_R], dt)
			rules.hurt(1 - who, 2.0 * dt)
			if not rules.active:
				return
		if bleeding[who] > 0.0:
			bleeding[who] = maxf(bleeding[who] - dt * 0.05, 0.0)
			_drop[who] -= dt * minf(bleeding[who], 5.0)
			if _drop[who] < 0.0:
				_drop[who] = 0.45
				blood.drip(who, _deepest(who), bleeding[who])
			rules.hurt(who, minf(bleeding[who], 4.0) * dt)


## Returns false when this was not the edge and ordinary rules should judge it.
func judge(hit: HitEvent, attacker: int, victim: int) -> bool:
	if hit.shield or hit.clash:
		if hit.approach_speed > 2.0:
			rules.stamina[victim] = maxf(rules.stamina[victim] - hit.approach_speed * 0.012, 0.0)
			rules.stamina[attacker] = maxf(rules.stamina[attacker] - 0.05, 0.0)
			_pause[attacker] = 0.16
			parried.emit(hit, hit.shield)
		return true
	if not hit.blade:
		return false
	if _pause[attacker] > 0.0 and not hit.stab:
		return true
	var man := hit.attacker
	if man.gear == null or not man.gear.bladed():
		return true                    # It broke, or he lost it, while the blow was landing.
	var axis := man.gear.blade_axis()
	var along := absf(hit.cut.dot(axis))
	var across := (hit.cut - axis * hit.cut.dot(axis)).length()
	var tip := man.gear.along_blade(hit.point)
	var stab := hit.stab or tip > 0.80 and along > across * 0.9
	var speed := along * 1.15 if stab else across * lerpf(0.70, 1.0, tip)
	if man.gear.weapon.look == "ascia" or man.gear.weapon.look == "mazza":
		speed = across * lerpf(0.30, 1.10, tip)        # Only the head of an axe counts.
		stab = false
	var quality: float = man.gear.weapon.edge * clampf((speed - 2.6) / 7.5, 0.0, 1.2) * lerpf(0.62, 1.08, man.arms.load[1]) * lerpf(0.6, 1.0, man.arms.vigor) \
		* clampf(man.profile.power / hit.defender.profile.toughness, 0.7, 1.15)      # Steel does the work: a giant adds little.
	if hit.stab:
		quality = clampf(quality + 0.35, 0.0, 1.3)
	elif not man.gear.pointed() and man.arms.effort[1] > 0.5 and man.arms.offset[1].x > 0.0:
		quality = maxf(quality, lerpf(0.42, 0.85, man.arms.load[1]))      # Weight does the rest.
	if quality < 0.05:
		return true
	_pause[attacker] = 0.80                      # The way back of the same swing is not another one.
	var zone := 1.0
	match hit.target:
		Seg.HEAD: zone = 1.55
		Seg.NECK: zone = 1.75
		Seg.CHEST, Seg.ABDOMEN: zone = 1.45 if hit.stab else (1.10 if stab else 0.95)
		Seg.PELVIS: zone = 0.85
		Seg.THIGH_L, Seg.THIGH_R: zone = 0.75
		_: zone = 0.55
	var gear := hit.defender.gear
	if gear and gear.covers(hit.target):
		var broke := gear.batter(hit.target, quality * 62.0 * man.gear.weapon.crush, hit.cut)
		rules.wound(attacker, victim, quality * 4.0 * zone, hit)
		hit.defender.receive_shock(hit.target, 7.0 * quality)
		armour_struck.emit(hit, broke)
		return true
	depth[victim][hit.target] = depth[victim].get(hit.target, 0.0) + quality
	bleeding[victim] += quality * (0.5 if hit.stab else 0.3)
	hit.defender.receive_shock(hit.target, 13.0 * quality)
	if not man.gear.pointed():
		man.gear.rebound()
	if not man.gear.weapon.cuts:
		# It does not cut, it breaks: breath gone, legs gone, and he flies.
		bleeding[victim] *= 0.5
		rules.stamina[victim] = maxf(rules.stamina[victim] - 0.35 * quality, 0.0)
		hit.defender.receive_shock(hit.target, 16.0 * quality)
		crushed.emit(hit, victim, quality)
	else:
		opened.emit(hit, victim, quality)
	if hit.stab:
		impaled.emit(hit, victim, quality)
	var side := -1
	if hit.target in [Seg.UPPER_ARM_L, Seg.FOREARM_L]:
		side = 0
	elif hit.target in [Seg.UPPER_ARM_R, Seg.FOREARM_R]:
		side = 1
	if side >= 0 and not stab and man.gear.weapon.cuts and blood.level == 2 and quality > CLEAN and rules.health[victim] < WORN and depth[victim][hit.target] > DEEP and not hit.defender.rig.severed[side]:
		severed.emit(victim, side, hit)
		bleeding[victim] += 1.2
		rules.wound(attacker, victim, MOST, hit)
		return true
	rules.wound(attacker, victim, minf(quality * 11.0 * zone, MOST), hit)
	return true


func _deepest(who: int) -> int:
	var best := Seg.CHEST
	var most := 0.0
	for seg: int in depth[who]:
		if depth[who][seg] > most and not rules.fighter(who).rig.is_lost(seg):
			most = depth[who][seg]
			best = seg
	return best
