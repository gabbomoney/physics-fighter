class_name Physique
extends RefCounted
## Three men can train the same way and look nothing alike. The weight class decides what
## the work builds: the light one is only ever drawn finer, the middle one becomes a
## statue, the heavy one fills up and stays full.

const NAMES: Array[Array] = [
	["Ragazzino", "Asciutto", "Tirato", "Definito", "Lama"],
	["Ragazzo di strada", "In forma", "Atleta", "Scolpito", "Statua greca"],
	["Ragazzone", "Robusto", "Colonna", "Carro armato", "Titano"]]
const TEXTS: Array[String] = [
	"Sempre magro, ogni muscolo disegnato. Mani veloci, fiato lungo, colpi leggeri.",
	"Il fisico perfetto, da statua greca. Fa tutto bene e non regala niente.",
	"Muscoli e massa, pieno come una porta. Lento, ma quando arriva si sente."]
## Untrained and fully trained: muscle, fat, tone, upper, neck, kilos.
const RAW: Array[Array] = [[0.02, 0.10, 0.10, -0.25, -0.55, 63.0], [0.14, 0.44, 0.0, 0.0, 0.0, 77.0], [0.50, 0.98, 0.0, 0.15, 0.35, 101.0]]
const DONE: Array[Array] = [[0.40, 0.0, 1.0, -0.10, -0.35, 67.0], [1.0, 0.0, 1.0, 0.30, 0.15, 83.0], [1.42, 0.44, 0.40, 0.35, 0.90, 113.0]]
## Power, speed, breath, toughness: what the body itself brings to a fight.
const GIFTS: Array[Array] = [[0.90, 1.12, 1.15, 0.90], [1.0, 1.0, 1.0, 1.0], [1.13, 0.89, 0.86, 1.14]]


## Writes the body into a look. stats: the four qualities, 1..12.
static func shape(outfit: Dictionary, weight: int, stats: Array) -> void:
	var g := func(i: int) -> float: return clampf((stats[i] - 2.0) / 9.0, 0.0, 1.0)
	var built := clampf(0.45 * g.call(0) + 0.55 * g.call(3), 0.0, 1.0)
	var lean := pow(clampf(0.70 * g.call(2) + 0.30 * g.call(1), 0.0, 1.0), 0.75)
	var drawn := clampf(0.55 * g.call(2) + 0.30 * g.call(3) + 0.15 * g.call(0), 0.0, 1.0)
	var way := [built, lean, drawn, built, built]
	var keys := ["muscle", "fat", "tone", "upper", "neck"]
	for i in 5:
		outfit[keys[i]] = lerpf(RAW[weight][i], DONE[weight][i], way[i])


static func kilos(weight: int, stats: Array) -> int:
	return roundi(lerpf(RAW[weight][5], DONE[weight][5], clampf((stats[0] + stats[3] - 4.0) / 18.0, 0.0, 1.0)))


## 0..1 from the first day to the best this body can be.
static func progress(outfit: Dictionary, weight: int) -> float:
	var sum := 0.0
	var share := [0.40, 0.25, 0.35]
	for i in 3:
		var from: float = RAW[weight][i]
		var to: float = DONE[weight][i]
		sum += share[i] * clampf((float(outfit.get(["muscle", "fat", "tone"][i], from)) - from) / (to - from), 0.0, 1.0)
	return sum


static func rate(outfit: Dictionary, weight: int) -> String:
	return NAMES[weight][clampi(int(progress(outfit, weight) * 5.6), 0, 4)]


static func body_fat(outfit: Dictionary) -> int:
	return roundi(lerpf(6.0, 31.0, clampf(float(outfit.get("fat", 0.4)) / 1.0, 0.0, 1.0)))


static func gift(p: BodyProfile, weight: int) -> void:
	p.power *= GIFTS[weight][0]
	p.quickness *= GIFTS[weight][1]
	p.wind *= GIFTS[weight][2]
	p.toughness *= GIFTS[weight][3]
