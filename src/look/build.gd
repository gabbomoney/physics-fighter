class_name Build
extends Resource
## Everything that defines how a fighter looks: body, face, clothes, hands.

const SKINS: Array[Color] = [Color("e8b796"), Color("d79e78"), Color("b97a52"), Color("a06a48"), Color("7d5138")]
const HAIR_COLORS: Array[Color] = [Color("17120f"), Color("3a2417"), Color("6e4526"), Color("a5442a"), Color("b9b4ab"), Color("b88d4c")]
const HAIRS: Array[StringName] = [&"rasato", &"corto", &"cresta", &"indietro", &"riccio", &"calvo"]
const BEARDS: Array[StringName] = [&"nessuna", &"ispida", &"piena", &"baffi", &"pizzetto"]
const TOPS: Array[StringName] = [&"nudo", &"canotta", &"maglietta", &"felpa"]
const TOP_NAMES: Array[String] = ["Petto nudo", "Canotta", "Maglietta", "Felpa"]
const BOTTOMS: Array[StringName] = [&"pantaloncini", &"pantaloni"]
const BOTTOM_NAMES: Array[String] = ["Pantaloncini", "Pantaloni"]
const HANDS: Array[StringName] = [&"guantoni", &"mma", &"nude"]
const HAND_NAMES: Array[String] = ["Guantoni", "Guantini MMA", "Mani nude"]
const CLOTH_COLORS: Array[Color] = [
	Color("1b1c20"), Color("e4e0d6"), Color("8e1b1f"), Color("1f3f74"), Color("31593f"), Color("c08a1e"), Color("55585f"), Color("5b2c55")]

@export var skin := 1
@export var hair := 1
@export var hair_color := 0
@export var beard := 0
@export var tattoo := 0             ## 0 none, 1 arm, 2 chest and arm.
@export_range(0, 1) var muscle := 0.5
@export_range(0, 1) var fat := 0.15
@export_range(-1, 1) var jaw := 0.0
@export_range(-1, 1) var nose := 0.0
@export_range(-1, 1) var brow := 0.0
@export var top := 0
@export var top_color := 0
@export var bottom := 0
@export var bottom_color := 2
@export var hands := 1
@export var glove_color := 0
@export var barefoot := true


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


const KEYS: Array[String] = ["skin", "hair", "hair_color", "beard", "tattoo", "muscle", "fat", "jaw", "nose", "brow",
	"top", "top_color", "bottom", "bottom_color", "hands", "glove_color", "barefoot"]
