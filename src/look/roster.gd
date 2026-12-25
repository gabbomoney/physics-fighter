class_name Roster
extends RefCounted
## Selectable fighters. Add one = one entry here plus a look in CharacterLook.

const NAMES: Array[String] = ["Nico Zolfo", "Bruno Cenere"]
const TITLES: Array[String] = ["L'inventore insonne", "Il calcolatore"]
const BIOS: Array[String] = [
	"Mani velocissime, zero pazienza. Si stanca poco ma incassa male.",
	"Ogni pugno è una sentenza. Lento, pesante, quasi impossibile da spostare."]
## Potenza, velocità, resistenza, fiato: 1..5 for the selection screen.
const STATS: Array = [[3, 5, 2, 5], [5, 2, 5, 3]]
const STAT_NAMES: Array[String] = ["Potenza", "Velocità", "Resistenza", "Fiato"]


static func profile(index: int) -> BodyProfile:
	var p := BodyProfile.new()
	p.display_name = NAMES[index]
	match index:
		0:
			p.look = &"nico"
			p.scale = 1.02
			p.total_mass = 72.0
			p.power = 0.92
			p.quickness = 1.18
			p.toughness = 0.88
			p.wind = 1.2
		1:
			p.look = &"bruno"
			p.scale = 1.0
			p.total_mass = 88.0
			p.power = 1.16
			p.quickness = 0.90
			p.toughness = 1.14
			p.wind = 0.9
	return p
