class_name Build
extends Resource
## Everything that defines how a fighter looks: body, face, clothes, hands.

const SKINS: Array[Color] = [Color("e8b796"), Color("d79e78"), Color("b97a52"), Color("a06a48"), Color("7d5138"), Color("ded2c8"), Color("8d7a66")]
const SKINS_TO_CHOOSE := 5           ## The last two are not for everybody: a pale one, and mud.
const HAIR_COLORS: Array[Color] = [Color("17120f"), Color("3a2417"), Color("6e4526"), Color("a5442a"), Color("b9b4ab"), Color("b88d4c"), Color("4f3220"), Color("8c5b35")]
const HAIRS: Array[StringName] = [&"rasato", &"corto", &"cresta", &"indietro", &"riccio", &"calvo", &"mosso", &"frangia", &"trecce"]
const HAIR_NAMES: Array[String] = ["Rasati", "Corti", "Cresta", "Indietro", "Ricci", "Calvo", "Mossi", "Frangia", "Trecce"]
const BEARDS: Array[StringName] = [&"nessuna", &"ispida", &"piena", &"baffi", &"pizzetto"]
const BEARD_NAMES: Array[String] = ["No", "Ispida", "Piena", "Baffi", "Pizzetto"]
const TATTOO_NAMES: Array[String] = ["Nessuno", "Braccio", "Petto e braccia", "67"]
const TOPS: Array[StringName] = [&"nudo", &"canotta", &"maglietta", &"felpa", &"polo", &"tuta", &"fasce"]
const TOP_NAMES: Array[String] = ["Petto nudo", "Canotta", "Maglietta", "Felpa", "Polo", "Giacca tuta", "Maglia a fasce"]
const BOTTOMS: Array[StringName] = [&"pantaloncini", &"pantaloni", &"larghi"]
const BOTTOM_NAMES: Array[String] = ["Pantaloncini", "Pantaloni", "Larghi"]
const HANDS: Array[StringName] = [&"guantoni", &"mma", &"nude", &"fasce"]
const HAND_NAMES: Array[String] = ["Guantoni", "Guantini MMA", "Mani nude", "Fasce"]
const CLOTH_COLORS: Array[Color] = [
	Color("1b1c20"), Color("e4e0d6"), Color("8e1b1f"), Color("1f3f74"), Color("31593f"), Color("c08a1e"), Color("55585f"), Color("5b2c55"),
	Color("f3f3f0"), Color("a5153c"), Color("d2222b"), Color("1b2140")]

@export var skin := 1
@export var hair := 1
@export var hair_color := 0
@export var beard := 0
@export var tattoo := 0             ## 0 none, 1 arm, 2 chest and arm, 3 the number on the arm.
@export_range(0, 1) var muscle := 0.5
@export_range(0, 1) var fat := 0.15
@export_range(-1, 1) var tone := -1.0     ## 0..1 how carved the muscles are, -1 = as the body suggests.
@export_range(-1, 1) var jaw := 0.0
@export_range(-1, 1) var nose := 0.0
@export_range(-1, 1) var brow := 0.0
@export_range(-1, 1) var upper := 0.0    ## Where the muscle is: +1 chest and arms, -1 legs.
@export_range(-1, 1) var neck := 0.0     ## Bull or heron.
@export_range(-1, 2) var arm_l := 0.0    ## Extra muscle on one arm only...
@export_range(-1, 2) var arm_r := 0.0
@export_range(0, 1) var head := 0.0      ## ...or a head bigger than it should be.
@export var top := 0
@export var top_color := 0
@export var shirt := 1              ## What goes back on after a bare chest.
@export var bottom := 0
@export var bottom_color := 2
@export var hands := 1
@export var glove_color := 0
@export var barefoot := true
@export var shoes := 0
@export var top_accent := -1        ## Collar, yoke, bands. -1 = the garment's own.
@export var bottom_accent := -1     ## Side stripe. -1 = automatic, -2 = none.
@export var socks := -1             ## Cloth colour, -1 = none.
@export var sash := -1              ## Cloth round the waist with hanging ends, -1 = none.
@export var glasses := false
@export var crown := 0              ## Won in the arena, see Honours: 1 laurel, 2 gold laurel, 3 the sun.
@export var cloak := 0              ## 1 red, 2 purple and gold, 3 white and gold.
@export var scars := 0
@export var ink := 0                ## Tattoos: 0 black, 1 gold.
@export var chain := false
@export var studs := false
@export var dressed := false        ## Never shown bare-chested.
@export var mask := 0               ## Wrestler's mask: 1 flames, 2 skull, 3 bands. Not for sale.
@export var mask_color := 2
@export var mask_trim := 1
@export var hat := 0                ## 1 felt, 2 fur, 3 straw, 4 cap. Only outside the ring.
@export var marks := 0              ## More ink: 1 stars on the shoulders, 2 a whole back and belly, 3 bands on the arms.


## Tops this person can wear, as indices into TOPS.
func wardrobe() -> Array[int]:
	var out: Array[int] = []
	for i in range(1 if dressed else 0, TOPS.size()):
		out.append(i)
	return out


func carved() -> float:
	return tone if tone >= 0.0 else clampf(muscle * (1.0 - 1.4 * fat), 0.0, 1.0)


func long_sleeves() -> bool:
	return TOPS[top] in [&"felpa", &"tuta"]


func short_sleeves() -> bool:
	return TOPS[top] in [&"maglietta", &"polo", &"fasce"]


func copy() -> Build:
	return duplicate() as Build


func to_dict() -> Dictionary:
	var d := {}
	for key: String in KEYS:
		d[key] = get(key)
	return d


static func from_dict(d: Dictionary) -> Build:
	var b := Build.new()
	for key: String in KEYS:
		if d.has(key):
			b.set(key, d[key])
	return b


const KEYS: Array[String] = ["skin", "hair", "hair_color", "beard", "tattoo", "muscle", "fat", "tone", "jaw", "nose", "brow", "upper", "neck", "arm_l", "arm_r", "head",
	"top", "top_color", "bottom", "bottom_color", "hands", "glove_color", "barefoot",
	"shoes", "top_accent", "bottom_accent", "socks", "sash", "glasses", "chain", "studs", "dressed", "shirt", "crown", "cloak", "scars", "ink", "mask", "mask_color", "mask_trim", "hat", "marks"]
const EARNED: Array[String] = ["crown", "cloak", "scars", "ink", "mask", "mask_color", "mask_trim", "hat", "marks"]      ## Never taken from a code.


## Only known keys, only values that exist: saves and codes come from outside.
static func sanitize(d: Dictionary) -> Dictionary:
	var cloth := CLOTH_COLORS.size() - 1
	var top := {"skin": SKINS.size() - 1, "hair": HAIRS.size() - 1, "hair_color": HAIR_COLORS.size() - 1, "beard": BEARDS.size() - 1,
		"tattoo": TATTOO_NAMES.size() - 1, "top": TOPS.size() - 1, "shirt": TOPS.size() - 1, "bottom": BOTTOMS.size() - 1, "hands": HANDS.size() - 1,
		"top_color": cloth, "bottom_color": cloth, "glove_color": cloth, "shoes": cloth, "top_accent": cloth, "bottom_accent": cloth, "socks": cloth, "sash": cloth}
	var low := {"top_accent": -1, "bottom_accent": -2, "socks": -1, "sash": -1}
	var out := {}
	var plain := Build.new()
	for key: String in KEYS:
		if key in EARNED and d.has(key):
			out[key] = plain.get(key)
			continue
		if not d.has(key) or not (d[key] is int or d[key] is float or d[key] is bool):
			continue
		if top.has(key):
			out[key] = clampi(int(d[key]), low.get(key, 0), top[key])
		elif key in ["muscle", "fat"]:
			out[key] = clampf(float(d[key]), 0.0, 1.0)
		elif key in ["tone", "jaw", "nose", "brow", "upper", "neck", "arm_l", "arm_r", "head"]:
			out[key] = clampf(float(d[key]), -1.0, 1.0)
		else:
			out[key] = bool(d[key])
	return out
