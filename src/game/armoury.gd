class_name Armoury
extends RefCounted
## Everything a gladiator can win and wear. Numbers are what the physics and the rules
## really use, so every choice costs something: iron protects and tires, a long blade
## reaches and is slow, wood breaks bones but never cuts anything off.

const SLOTS: Array[String] = ["arma", "scudo", "elmo", "corazza", "braccio", "gambe"]
const SLOT_NAMES := {"arma": "Arma", "scudo": "Scudo", "elmo": "Elmo", "corazza": "Corazza", "braccio": "Braccio", "gambe": "Gambe"}

## Weapons: reach from the fist (m), kg, spin (kg m2), edge = damage, crush = against armour.
## Armour: hp it takes before it breaks. All: kg.
const ITEMS := {
	"rudis": {slot = "arma", name = "Spada di legno", text = "Fa male ma non taglia.", reach = 0.62, kg = 0.7, spin = 0.016, edge = 0.50, crush = 0.6, cuts = false, look = "legno"},
	"gladio_vecchio": {slot = "arma", name = "Gladio arrugginito", text = "Una lama vera, col filo consumato.", reach = 0.68, kg = 0.9, spin = 0.021, edge = 0.80, crush = 0.8, cuts = true, look = "ruggine"},
	"gladio": {slot = "arma", name = "Gladio", text = "Equilibrato: taglio e punta.", reach = 0.70, kg = 0.9, spin = 0.022, edge = 1.0, crush = 1.0, cuts = true, look = "gladio"},
	"sica": {slot = "arma", name = "Sica ricurva", text = "Corta e leggera: ferite profonde, poca forza sulle armature.", reach = 0.60, kg = 0.6, spin = 0.013, edge = 1.18, crush = 0.6, cuts = true, look = "sica"},
	"ascia": {slot = "arma", name = "Ascia", text = "Spacca le armature. Lenta, conta solo la testa.", reach = 0.64, kg = 1.6, spin = 0.042, edge = 1.20, crush = 1.9, cuts = true, look = "ascia"},
	"spatha": {slot = "arma", name = "Spatha", text = "La lama lunga: arrivi prima tu, ma pesa.", reach = 0.86, kg = 1.2, spin = 0.036, edge = 1.06, crush = 1.05, cuts = true, look = "spatha"},
	"sasso": {slot = "arma", name = "Sasso", text = "Sta in un pugno. Basta.", reach = 0.10, kg = 0.9, spin = 0.004, edge = 0.0, crush = 0.0, cuts = false, look = "sasso", blunt = true},
	"mazza": {slot = "arma", name = "Mazza chiodata", text = "Non taglia: sfonda.", reach = 0.58, kg = 1.7, spin = 0.040, edge = 1.05, crush = 1.6, cuts = false, look = "mazza"},
	"parma": {slot = "scudo", name = "Parma", text = "Piccolo e svelto: devi metterlo tu davanti alla lama.", radius = 0.21, kg = 0.8, spin = 0.012},
	"clipeo": {slot = "scudo", name = "Clipeo", text = "Rotondo, copre il petto.", radius = 0.30, kg = 1.4, spin = 0.030},
	"scutum": {slot = "scudo", name = "Scutum", text = "Un muro: copre quasi tutto e stanca il braccio.", radius = 0.36, kg = 2.4, spin = 0.055},
	"elmo_cuoio": {slot = "elmo", name = "Calotta di cuoio", text = "Meglio di niente.", hp = 45.0, kg = 0.5, metal = "cuoio"},
	"elmo": {slot = "elmo", name = "Elmo di bronzo", text = "Cresta, tesa e paraguance.", hp = 95.0, kg = 1.6, metal = "bronzo"},
	"elmo_oro": {slot = "elmo", name = "Elmo dell'Invitto", text = "Era suo. Adesso è tuo.", hp = 140.0, kg = 1.8, metal = "oro"},
	"corazza_cuoio": {slot = "corazza", name = "Corsetto di cuoio", text = "Ferma i tagli leggeri sul petto.", hp = 60.0, kg = 1.8, metal = "cuoio"},
	"corazza": {slot = "corazza", name = "Pettorale di bronzo", text = "Il petto è al sicuro. Il fiato meno.", hp = 130.0, kg = 4.0, metal = "bronzo"},
	"manica_cuoio": {slot = "braccio", name = "Manica di cuoio", text = "Protegge il braccio della spada.", hp = 40.0, kg = 0.6, metal = "cuoio"},
	"manica": {slot = "braccio", name = "Manica di bronzo", text = "Piastre dal polso alla spalla.", hp = 70.0, kg = 1.3, metal = "bronzo"},
	"manica_ferro": {slot = "braccio", name = "Manica di ferro", text = "Quel braccio non te lo toglie nessuno.", hp = 115.0, kg = 1.9, metal = "ferro"},
	"fasce": {slot = "gambe", name = "Fasce di cuoio", text = "Leggere, attutiscono.", hp = 32.0, kg = 0.5, metal = "cuoio"},
	"schinieri": {slot = "gambe", name = "Schinieri di bronzo", text = "Dal ginocchio alla caviglia.", hp = 60.0, kg = 1.5, metal = "bronzo"},
	"schinieri_ferro": {slot = "gambe", name = "Schinieri di ferro", text = "Pesanti, quasi eterni.", hp = 100.0, kg = 2.3, metal = "ferro"},
}


static func weight(kit: Dictionary) -> float:
	var kg := 0.0
	for slot in SLOTS:
		if ITEMS.has(kit.get(slot, "")):
			kg += ITEMS[kit[slot]].kg
	return kg


## 0..1 for the bars in the menus.
static func defence(kit: Dictionary) -> float:
	var sum := 0.0
	for slot in SLOTS:
		if ITEMS.has(kit.get(slot, "")):
			var it: Dictionary = ITEMS[kit[slot]]
			sum += it.get("hp", 0.0) + it.get("radius", 0.0) * 300.0
	return clampf(sum / 590.0, 0.0, 1.0)


static func attack(kit: Dictionary) -> float:
	var it: Dictionary = ITEMS[kit.get("arma", "rudis")]
	return clampf(it.edge * 0.45 + it.crush * 0.14 + (it.reach - 0.5) * 0.6, 0.0, 1.0)
