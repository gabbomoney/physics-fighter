class_name Roster
extends RefCounted
## Original fighters of the game, plus generated contenders for the career ladder.

const CLASSES: Array[String] = ["Leggeri", "Medi", "Massimi"]
const CLASS_KG: Array[int] = [70, 84, 110]
const STAT_NAMES: Array[String] = ["Potenza", "Velocità", "Fiato", "Resistenza"]

## name, nickname, class, stats [power, speed, wind, toughness] 1..10, height scale, mass, look.
const FIGHTERS: Array[Dictionary] = [
	{name = "Nico Zolfo", temper = &"furia", nick = "Miccia Corta", weight = 0, stats = [5, 9, 7, 4], tall = 1.00, kg = 68,
		look = {skin = 0, hair = 4, hair_color = 3, beard = 1, muscle = 0.55, fat = 0.02, nose = 0.6, jaw = -0.5, tattoo = 1, bottom_color = 5, hands = 1, glove_color = 0}},
	{name = "Yuma Sette", temper = &"attendista", nick = "Il Sarto", weight = 0, stats = [6, 7, 8, 5], tall = 0.96, kg = 69,
		look = {skin = 1, hair = 1, hair_color = 0, beard = 0, muscle = 0.70, fat = 0.0, nose = -0.5, jaw = 0.1, bottom_color = 1, hands = 1, glove_color = 2}},
	{name = "Kofi Tempesta", temper = &"picchiatore", nick = "Doppio Tuono", weight = 0, stats = [7, 8, 5, 5], tall = 1.02, kg = 70,
		look = {skin = 4, hair = 0, hair_color = 0, beard = 0, muscle = 0.85, fat = 0.0, nose = 0.3, jaw = 0.4, tattoo = 0, bottom_color = 2, hands = 1, glove_color = 1}},
	{name = "Santo Ruggine", temper = &"martello", nick = "Mani di Officina", weight = 1, stats = [7, 5, 6, 8], tall = 1.00, kg = 83,
		look = {skin = 1, hair = 2, hair_color = 1, beard = 2, muscle = 0.75, fat = 0.20, nose = 0.4, jaw = 0.6, brow = 0.8, tattoo = 2, bottom_color = 0, hands = 2}},
	{name = "Dario Vetro", temper = &"cecchino", nick = "L'Elegante", weight = 1, stats = [6, 8, 7, 5], tall = 1.03, kg = 81,
		look = {skin = 0, hair = 3, hair_color = 5, beard = 1, muscle = 0.65, fat = 0.05, jaw = 0.2, bottom_color = 3, hands = 0, glove_color = 3}},
	{name = "Malik Onda", temper = &"maestro", nick = "Marea", weight = 1, stats = [8, 6, 8, 6], tall = 1.04, kg = 84,
		look = {skin = 3, hair = 4, hair_color = 0, beard = 4, muscle = 0.90, fat = 0.05, nose = 0.2, jaw = 0.3, tattoo = 1, bottom_color = 4, hands = 1, glove_color = 5}},
	{name = "Bruno Cenere", temper = &"fortezza", nick = "Il Notaio", weight = 2, stats = [9, 4, 5, 9], tall = 1.03, kg = 106,
		look = {skin = 0, hair = 3, hair_color = 4, beard = 3, muscle = 0.70, fat = 0.45, nose = 0.5, jaw = 0.8, brow = 0.6, bottom = 1, bottom_color = 6, top = 1, top_color = 1, hands = 2, barefoot = false}},
	{name = "Ivan Quercia", temper = &"picchiatore", nick = "Il Muro", weight = 2, stats = [8, 3, 7, 10], tall = 1.07, kg = 112,
		look = {skin = 0, hair = 5, hair_color = 1, beard = 2, muscle = 0.95, fat = 0.35, jaw = 1.0, brow = 1.0, bottom_color = 2, hands = 1, glove_color = 0}},
	{name = "Tano Mazza", temper = &"furia", nick = "Grandine", weight = 2, stats = [10, 5, 4, 7], tall = 1.02, kg = 104,
		look = {skin = 2, hair = 0, hair_color = 0, beard = 1, muscle = 1.0, fat = 0.10, nose = 0.7, jaw = 0.7, tattoo = 2, bottom_color = 7, hands = 1, glove_color = 2}},
	# The author and his friends.
	{name = "Flavio C.", temper = &"attendista", nick = "Colpo Secco", weight = 1, stats = [7, 7, 6, 6], tall = 1.01, kg = 79,
		look = {skin = 0, hair = 7, hair_color = 1, muscle = 0.45, fat = 0.10, nose = -0.2, jaw = 0.1, brow = 0.2, studs = true, dressed = true,
			top = 5, top_color = 9, top_accent = 11, bottom = 1, bottom_color = 11, bottom_accent = 9, hands = 1, glove_color = 0, barefoot = false, shoes = 0}},
	{name = "Maser B.", temper = &"fortezza", nick = "Il Muro", weight = 1, stats = [8, 5, 6, 7], tall = 1.02, kg = 83,
		look = {skin = 1, hair = 6, hair_color = 1, muscle = 0.55, fat = 0.15, nose = 0.1, jaw = 0.2, dressed = true,
			top = 4, top_color = 0, top_accent = 8, bottom = 2, bottom_color = 1, bottom_accent = -2, hands = 2, barefoot = false, shoes = 0}},
	{name = "Gabriele D.", temper = &"furbo", nick = "Sei Sette", weight = 1, stats = [6, 8, 7, 5], tall = 1.00, kg = 78,
		look = {skin = 1, hair = 6, hair_color = 7, muscle = 0.50, fat = 0.05, nose = 0.0, jaw = -0.1, glasses = true, chain = true, dressed = false,
			top = 6, top_color = 0, top_accent = 8, bottom = 0, bottom_color = 8, bottom_accent = -2, hands = 1, glove_color = 0, barefoot = false, shoes = 6}},
	{name = "Mattia T.", temper = &"fantasma", nick = "Fuorigioco", weight = 1, stats = [6, 7, 8, 5], tall = 1.03, kg = 78,
		look = {skin = 0, hair = 7, hair_color = 6, muscle = 0.45, fat = 0.05, nose = 0.1, jaw = 0.0, brow = 0.3, dressed = true,
			top = 2, top_color = 10, top_accent = 11, bottom = 0, bottom_color = 11, bottom_accent = -2, socks = 11, hands = 2, barefoot = false, shoes = 9}},
	{name = "Caio Marea", temper = &"fantasma", nick = "Ginga", weight = 0, stats = [6, 8, 8, 4], tall = 1.03, kg = 69,
		look = {skin = 2, hair = 8, hair_color = 0, muscle = 0.80, fat = 0.0, nose = 0.1, jaw = 0.3, brow = 0.3,
			top = 1, top_color = 3, bottom = 2, bottom_color = 1, bottom_accent = -2, sash = 5, hands = 2, barefoot = true}},
	{name = "Anan Saetta", temper = &"calciatore", nick = "Otto Armi", weight = 0, stats = [8, 7, 6, 5], tall = 0.99, kg = 70,
		look = {skin = 3, hair = 1, hair_color = 0, muscle = 0.88, fat = 0.0, nose = -0.2, jaw = 0.2, brow = 0.5,
			bottom = 0, bottom_color = 2, bottom_accent = -2, sash = 3, hands = 3, glove_color = 8, barefoot = true}},
	{name = "Rino Spillo", temper = &"cecchino", nick = "Un Metro di Braccia", weight = 0, stats = [5, 8, 7, 4], tall = 1.08, kg = 66,
		look = {skin = 0, hair = 7, hair_color = 1, beard = 0, muscle = 0.22, fat = 0.0, neck = -0.9, jaw = -0.4, nose = 0.9, bottom_color = 4, hands = 0, glove_color = 4, barefoot = false, shoes = 1}},
	{name = "Teo Grillo", temper = &"danzatore", nick = "Mai Fermo", weight = 0, stats = [6, 9, 8, 4], tall = 0.95, kg = 63,
		look = {skin = 2, hair = 4, hair_color = 0, beard = 0, muscle = 0.65, fat = 0.0, upper = -0.7, nose = -0.4, bottom = 2, bottom_color = 6, sash = 9, hands = 3, glove_color = 1}},
	{name = "Nando Tappo", temper = &"martello", nick = "Baricentro Basso", weight = 0, stats = [7, 6, 8, 8], tall = 0.90, kg = 70,
		look = {skin = 1, hair = 5, hair_color = 1, beard = 3, muscle = 0.95, fat = 0.35, neck = 1.0, upper = 0.4, jaw = 0.6, top = 1, top_color = 2, bottom_color = 0, hands = 0, glove_color = 2}},
	{name = "Orso Branca", temper = &"soldato", nick = "Il Sergente", weight = 1, stats = [7, 6, 8, 8], tall = 1.03, kg = 84,
		look = {skin = 0, hair = 0, hair_color = 5, beard = 1, muscle = 0.88, fat = 0.05, upper = 0.2, jaw = 0.8, brow = 0.7, tattoo = 1, bottom_color = 4, hands = 1, glove_color = 0, barefoot = false, shoes = 0}},
	{name = "Peppe Botte", temper = &"fortezza", nick = "La Trattoria", weight = 2, stats = [9, 3, 4, 11], tall = 0.99, kg = 132,
		look = {skin = 1, hair = 5, hair_color = 0, beard = 2, muscle = 0.6, fat = 1.4, neck = 0.6, nose = 0.5, bottom_color = 2, hands = 0, glove_color = 5}},
	{name = "Attila Morsa", temper = &"picchiatore", nick = "Le Braccia", weight = 2, stats = [11, 5, 5, 8], tall = 1.00, kg = 108,
		look = {skin = 3, hair = 2, hair_color = 0, beard = 2, muscle = 1.25, fat = 0.10, upper = 1.0, neck = 1.0, jaw = 0.9, brow = 0.9, tattoo = 2, bottom_color = 0, hands = 2}},
	{name = "Gustavo Torre", temper = &"calciatore", nick = "Due Metri e Dieci", weight = 2, stats = [8, 6, 6, 7], tall = 1.17, kg = 112,
		look = {skin = 0, hair = 3, hair_color = 5, beard = 0, muscle = 0.55, fat = 0.05, upper = -0.5, neck = -0.5, bottom_color = 3, bottom = 1, hands = 1, glove_color = 3}},
	{name = "Leone Sacco", temper = &"furia", nick = "Terremoto", weight = 2, stats = [9, 7, 4, 7], tall = 1.02, kg = 118,
		look = {skin = 4, hair = 4, hair_color = 0, beard = 2, muscle = 0.9, fat = 0.75, neck = 0.8, jaw = 0.5, brow = 0.6, bottom_color = 5, hands = 1, glove_color = 5}},
	{name = "Dante Statua", temper = &"maestro", nick = "Il Marmo", weight = 2, stats = [8, 7, 7, 9], tall = 1.07, kg = 109,
		look = {skin = 2, hair = 1, hair_color = 0, beard = 4, muscle = 1.35, fat = 0.0, tone = 1.0, neck = 0.4, jaw = 0.7, brow = 0.4, bottom_color = 8, hands = 0, glove_color = 8, barefoot = false, shoes = 8}},
]

const FIRST: Array[String] = ["Aldo", "Brando", "Cesare", "Davor", "Elia", "Fausto", "Goran", "Hamid", "Ivo", "Jacopo", "Karim", "Lapo",
	"Milo", "Nestor", "Omar", "Primo", "Rocco", "Samir", "Tiago", "Ugo", "Vasco", "Walid", "Zeno", "Bartolo", "Ciro", "Duilio"]
const LAST: Array[String] = ["Argano", "Bufera", "Catrame", "Dente", "Falce", "Ghiaia", "Incudine", "Lastra", "Morsa", "Notte", "Ortica",
	"Pece", "Rasoio", "Selce", "Tenaglia", "Uncino", "Vipera", "Zavorra", "Brace", "Corvo", "Maglio", "Spina", "Trave", "Fosso"]


static func build(index: int) -> Build:
	return Build.from_dict(FIGHTERS[index].look)


static func of_class(weight: int) -> Array[int]:
	var out: Array[int] = []
	for i in FIGHTERS.size():
		if FIGHTERS[i].weight == weight:
			out.append(i)
	return out


## Physical profile from the four stats (1..10, trained values can go above).
static func profile(entry: Dictionary, stats: Array) -> BodyProfile:
	var p := BodyProfile.new()
	p.display_name = entry.name
	p.scale = entry.tall
	p.total_mass = entry.kg
	p.power = 0.74 + 0.052 * stats[0]
	p.quickness = 0.78 + 0.046 * stats[1]
	p.wind = 0.60 + 0.075 * stats[2]
	p.toughness = 0.70 + 0.060 * stats[3]
	return p


## Same seed, same man: the ladder is stable between sessions.
static func contender(weight: int, rank: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (weight + 1) + 104729 * absi(rank + 3) + (611953 if rank < 0 else 0)
	var strength := 3.4 + (10 - rank) * 0.55 + weight * 0.7
	var stats := []
	for i in 4:
		stats.append(clampi(roundi(minf(strength, 10.5) + rng.randf_range(-1.8, 1.8)), 1, 11))
	var heavy := weight / 2.0
	var look := {skin = rng.randi() % 5, hair = rng.randi() % 6, hair_color = rng.randi() % 5, beard = rng.randi() % 5,
		muscle = clampf(0.25 + mini(10 - rank, 12) * 0.055 + rng.randf_range(-0.1, 0.15), 0.1, 1.0),
		fat = clampf(rng.randf_range(-0.1, 0.25) + heavy * 0.30, 0.0, 0.8), jaw = rng.randf_range(-1, 1), nose = rng.randf_range(-1, 1),
		brow = rng.randf_range(-0.6, 1), tattoo = rng.randi() % 3, bottom_color = rng.randi() % 8, hands = 1, glove_color = rng.randi() % 8}
	return {name = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[posmod(rank * 5 + weight * 7 + rng.randi() % 3, LAST.size())]], nick = "", weight = weight, temper = Temper.POOL[posmod(rank * 3 + weight * 4, Temper.POOL.size())],
		stats = stats, tall = rng.randf_range(0.97, 1.02) + heavy * 0.04, kg = CLASS_KG[weight] - rng.randi_range(0, 4), look = look}
