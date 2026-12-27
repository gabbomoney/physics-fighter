class_name Gladiators
extends RefCounted
## Who comes out of the gate. Bare hands, one man after the other, each a different problem:
## a bull, a dwarf, a tower, a cat. Nobody repeats before the others have had their turn,
## and every fifth is a giant. Everybody here is invented.

const HERO := {name = "Druso", tall = 1.01, kg = 82,
	look = {skin = 1, hair = 1, beard = 1, fat = 0.04, jaw = 0.5, brow = 0.5, bottom = 0, bottom_color = 1, bottom_accent = -2, hands = 2, barefoot = true}}

## Most men beaten in one go -> what they call you.
const RANKS: Array[Dictionary] = [
	{at = 0, name = "Schiavo", text = "Non hai niente, nemmeno il tuo nome."},
	{at = 2, name = "Carne", text = "Due sono caduti prima di te. Nessuno se lo aspettava."},
	{at = 5, name = "Sopravvissuto", text = "Hai abbattuto il primo gigante. La folla ha chiesto chi sei."},
	{at = 8, name = "Belva", text = "I nuovi pregano di non trovare te."},
	{at = 12, name = "Campione", text = "Scrivono il tuo nome sui muri di Roma."},
	{at = 16, name = "Uomo libero", text = "Ti hanno tolto le catene. Torni sulla sabbia per scelta tua."},
	{at = 20, name = "Leggenda", text = "Raccontano di te ai bambini, per farli dormire o per tenerli svegli."}]

## tall, kg: ranges. add: power, speed, wind, toughness on top of what his turn gives him.
## temper: how he fights (see Temper). wits: how much he thinks while he does it (see
## OpponentBrain.wits). moves: his own series, by the numbers of OpponentBrain. greed: how much he runs for what falls from the sky.
const KINDS: Array[Dictionary] = [
	{id = &"toro", title = "Il Toro", text = "Centoventi chili che vengono avanti.", weak = "È lento e si scopre: schiva il colpo largo, poi entra.", cry = "Vieni qui, piccolo.",
		temper = &"picchiatore", tall = [1.03, 1.06], kg = [114, 126], add = [3, -2, -1, 2], muscle = [1.0, 1.15], fat = [0.5, 0.65], greed = 0.2, wits = 0.15, moves = [[4, 2], [2, 2]]},
	{id = &"ercole", title = "L'Ercole", text = "Solo muscoli. Ogni suo pugno sposta.", weak = "Tutta quella carne beve fiato: fallo stancare.", cry = "Guardami bene. È l'ultima cosa che vedi.",
		temper = &"furia", tall = [1.02, 1.05], kg = [98, 106], add = [3, 0, -3, 1], muscle = [1.2, 1.3], fat = [0.0, 0.0], greed = 0.3, wits = 0.25, moves = [[1, 2, 3], [2, 1]]},
	{id = &"torre", title = "La Torre", text = "Altissimo. Ti colpisce da dove tu non arrivi.", weak = "Da vicino si perde. Entra e lavoragli la pancia.", cry = "Da quassù sembri già a terra.",
		temper = &"cecchino", tall = [1.11, 1.14], kg = [94, 102], add = [2, 1, 2, 1], muscle = [0.45, 0.6], fat = [0.0, 0.08], greed = 0.4, wits = 0.55, moves = [[0, 0, 1], [0, 1, 6], [5, 1]]},
	{id = &"tasso", title = "Il Tasso", text = "Basso e attaccato al terreno. Ti mangia le costole.", weak = "I colpi alti gli passano sopra: montante quando entra.", cry = "Più sei alto, più fai rumore.",
		temper = &"martello", tall = [0.89, 0.91], kg = [72, 78], add = [1, 2, 3, 2], muscle = [0.8, 0.95], fat = [0.05, 0.15], greed = 0.5, wits = 0.55, moves = [[4, 4, 2], [4, 3], [4, 4, 3, 2]]},
	{id = &"lince", title = "La Lince", text = "Non sta mai ferma. Punge e sparisce.", weak = "È fatta di niente: basta prenderla una volta bene.", cry = "Prova.",
		temper = &"fantasma", tall = [0.95, 0.98], kg = [62, 68], add = [1, 4, 3, 0], muscle = [0.55, 0.7], fat = [0.0, 0.0], greed = 0.8, wits = 0.75, moves = [[0, 0], [0, 1, 6], [0, 6]]},
	{id = &"botte", title = "La Botte", text = "Centotrenta chili di pancia. I colpi al corpo non li sente.", weak = "La testa: lì è un uomo come gli altri.", cry = "Colpisci pure. Io aspetto.",
		temper = &"fortezza", tall = [0.98, 1.01], kg = [124, 136], add = [2, -3, -2, 4], muscle = [0.6, 0.7], fat = [1.45, 1.6], greed = 0.1, wits = 0.2, moves = [[3, 1], [4, 2]], soft = "head", hard = "body"},
	{id = &"ladro", title = "Il Ladro", text = "Finge, scappa, e corre su tutto quello che cade.", weak = "Se cade un'arma arrivaci prima tu, o colpiscilo mentre si china.", cry = "Non guardare me. Guarda in alto.",
		temper = &"furbo", tall = [0.96, 0.99], kg = [70, 76], add = [1, 3, 2, 0], muscle = [0.45, 0.6], fat = [0.0, 0.1], greed = 1.0, wits = 0.7, moves = [[0, 3], [6, 2], [0, 4, 2]]},
	{id = &"veterano", title = "Il Veterano", text = "Tanti anni, tante cicatrici. Aspetta il tuo errore.", weak = "Non copre il corpo, e lì ha male da anni.", cry = "Ho seppellito gente migliore di te.",
		temper = &"attendista", tall = [1.0, 1.03], kg = [84, 92], add = [2, 2, 0, 2], muscle = [0.7, 0.8], fat = [0.12, 0.2], greed = 0.5, wits = 0.85, moves = [[1, 2], [0, 1, 4], [1, 4, 3]], hair_color = 4, hair = 5, beard = 2},
	{id = &"folle", title = "Il Folle", text = "Ride quando sanguina. Più lo ferisci, peggio è.", weak = "Attacca senza guardia: rispondi sempre, non fermarti.", cry = "Ancora! ANCORA!",
		temper = &"furia", tall = [0.99, 1.03], kg = [76, 84], add = [2, 2, 1, -1], muscle = [0.7, 0.85], fat = [0.0, 0.05], greed = 0.6, wits = 0.4, moves = [[2, 2, 3], [1, 2, 1, 2], [4, 2, 3, 2]]},
	{id = &"maestro", title = "Il Maestro", text = "Studia ogni tuo colpo. Alla terza volta lo conosce.", weak = "Cambia sempre: diretto, montante, corpo.", cry = "Mostrami cosa hai imparato.",
		temper = &"maestro", tall = [1.0, 1.02], kg = [80, 88], add = [2, 3, 3, 2], muscle = [0.8, 0.9], fat = [0.02, 0.08], greed = 0.6, wits = 1.0, moves = [[0, 1, 2], [0, 4, 3, 2], [6, 1, 2], [0, 0, 4, 1]]}]

## Every fifth man.
const GIANTS: Array[Dictionary] = [
	{id = &"gigante", title = "Il Gigante", text = "Lo tenevano sotto terra. Hanno dovuto alzare il cancello.", weak = "Non farti trovare fermo. Pancia, pancia, pancia.", cry = "...",
		temper = &"picchiatore", tall = [1.15, 1.15], kg = [140, 146], add = [4, -2, 1, 5], muscle = [1.25, 1.35], fat = [0.3, 0.4], greed = 0.2, wits = 0.35, moves = [[1, 2], [5, 1]], soft = "body"},
	{id = &"bestia", title = "La Bestia", text = "Enorme, e corre.", weak = "Dopo ogni assalto respira: è l'unico momento.", cry = "Rrraaah!",
		temper = &"furia", tall = [1.12, 1.12], kg = [122, 128], add = [3, 3, -1, 3], muscle = [1.3, 1.4], fat = [0.0, 0.05], greed = 0.7, wits = 0.7, moves = [[2, 2, 4, 3], [1, 2, 1], [6, 2, 3]]},
	{id = &"colosso", title = "Il Colosso", text = "Centosessanta chili. La sabbia trema quando cammina.", weak = "La testa è lontana, ma è l'unica cosa che sente.", cry = "Torna a casa.",
		temper = &"fortezza", tall = [1.14, 1.14], kg = [156, 162], add = [5, -3, 0, 7], muscle = [1.2, 1.3], fat = [1.1, 1.2], greed = 0.1, wits = 0.45, moves = [[4, 2], [3, 1, 2]], soft = "head", hard = "body"},
	{id = &"invitto", title = "L'Invitto", text = "Quaranta uomini, nessuna sconfitta. Fa tutto, e lo fa bene.", weak = "Nessuno l'ha mai trovato.", cry = "Quarantuno.",
		temper = &"maestro", tall = [1.08, 1.08], kg = [104, 108], add = [4, 4, 4, 4], muscle = [1.0, 1.0], fat = [0.02, 0.04], greed = 0.9, wits = 1.0, moves = [[0, 1, 2, 3], [6, 1, 4, 2], [0, 4, 3, 2], [1, 7]]}]

const NAMES: Array[String] = ["Brenno", "Ostio", "Ursio", "Tarasio", "Gemino", "Vibio", "Cassio", "Ingo", "Sabino", "Elio", "Mauro", "Severo",
	"Atta", "Balbo", "Corvo", "Dace", "Egnazio", "Fulvo", "Gallo", "Irzio", "Labeo", "Mirone", "Nerva", "Orco", "Pirro", "Quinto", "Rufo", "Silo", "Tullo", "Varo", "Zeno", "Burro", "Crasto", "Dromo", "Fero", "Galba", "Lupo", "Murena", "Nasica", "Scauro"]

## What can be asked of the gods between one man and the next.
const GIFTS := {
	"ristoro": {name = "Acqua e bende", text = "Riprendi quasi metà della vita"},
	"pugni": {name = "Nocche di pietra", text = "Potenza +1", stat = 0},
	"gambe": {name = "Mani svelte", text = "Velocità +1", stat = 1},
	"polmoni": {name = "Polmoni di ferro", text = "Fiato +1", stat = 2},
	"pelle": {name = "Pelle dura", text = "Resistenza +1", stat = 3},
	"folla": {name = "La folla ti ama", text = "Un po' più spesso ti lanciano qualcosa, e più vicino"},
	"sangue": {name = "Sete di sangue", text = "Quando fai sanguinare, un po' di vita torna a te"},
	"occhio": {name = "Occhio di falco", text = "Dopo una schivata hai più tempo per colpire"}}


static func is_giant(depth: int) -> bool:
	return depth % 5 == 4


## The man who waits after `depth` victories. Same run, same man.
static func foe(depth: int, run_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, depth, "chi"])
	var kind := _kind(depth, run_seed)
	var grown := 2.9 + depth * 0.46
	var stats := []
	for i in 4:
		stats.append(clampi(roundi(minf(grown, 9.0) + kind.add[i] * lerpf(0.75, 1.0, minf(depth / 6.0, 1.0)) + rng.randf_range(-0.6, 0.6)), 1, 14))
	var look := {skin = rng.randi() % Build.SKINS.size(), hair = [0, 0, 1, 1, 2, 3, 4, 5, 6, 8][rng.randi() % 10], hair_color = [0, 0, 1, 1, 2, 3, 5, 6][rng.randi() % 8], beard = rng.randi() % 5,
		muscle = rng.randf_range(kind.muscle[0], kind.muscle[1]), fat = rng.randf_range(kind.fat[0], kind.fat[1]),
		jaw = rng.randf_range(-0.2, 1.0), nose = rng.randf_range(-0.8, 1.0), brow = rng.randf_range(0.0, 1.0), bottom_color = [0, 2, 3, 4, 5, 6, 7, 9, 11][rng.randi() % 9]}
	for key in ["hair", "hair_color", "beard"]:
		if kind.has(key):
			look[key] = kind[key]
	var who: Dictionary = kind.duplicate(true)
	who.merge({name = NAMES[(posmod(run_seed, 97) + depth * 7) % NAMES.size()], stats = stats, look = look, level = roundi(depth * 2.2 + kind.wits * minf(depth, 3.0)),
		wits = clampf(kind.wits * lerpf(0.25, 1.0, minf(depth / 4.0, 1.0)) + depth * 0.012, 0.0, 1.0),
		tall = rng.randf_range(kind.tall[0], kind.tall[1]), kg = roundi(rng.randf_range(kind.kg[0], kind.kg[1]))}, true)
	return who


static func _kind(depth: int, run_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	if is_giant(depth):
		return GIANTS[mini(depth / 5, GIANTS.size() - 1)] if depth < 20 else GIANTS[depth / 5 % GIANTS.size()]
	# A fresh shuffle of all the kinds each time they have all been out.
	var turn := depth - depth / 5
	rng.seed = hash([run_seed, turn / KINDS.size(), "ordine"])
	var bag := range(KINDS.size())
	for i in range(bag.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var t: int = bag[i]
		bag[i] = bag[k]
		bag[k] = t
	return KINDS[bag[turn % KINDS.size()]]


## Three different gifts to choose from after a victory.
static func offers(depth: int, run_seed: int, health: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, depth, "doni"])
	var all := GIFTS.keys()
	var out := []
	if health < 55.0:
		out.append("ristoro")          # Never leave a dying man without water.
	while out.size() < 3:
		var id: String = all[rng.randi() % all.size()]
		if not id in out:
			out.append(id)
	return out


static func profile(e: Dictionary) -> BodyProfile:
	return Roster.profile(e, e.stats)


static func build(e: Dictionary) -> Build:
	var look: Dictionary = (e.look as Dictionary).duplicate()
	look.merge({bottom = 0, bottom_accent = -2, hands = 2, barefoot = true})
	return Build.from_dict(look)


## Which rank belongs to this many men beaten in one go.
static func rank_at(best: int) -> int:
	var r := 0
	for i in RANKS.size():
		if best >= RANKS[i].at:
			r = i
	return r
