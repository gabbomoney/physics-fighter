class_name Gladiators
extends RefCounted
## The men of the arena: all invented, each with his own armour and way of fighting.

const HERO := {name = "Druso", stats = [6, 6, 6, 6], tall = 1.01, kg = 82,
	kit = {crest = Color("9c211c"), helmet = true, shield = true, sleeve = true, greaves = true},
	look = {skin = 1, hair = 1, beard = 1, muscle = 0.9, fat = 0.06, jaw = 0.5, brow = 0.5, bottom = 0, bottom_color = 1, bottom_accent = -2, hands = 2, barefoot = true}}

const FOES: Array[Dictionary] = [
	{name = "Brenno", nick = "il Gallo", text = "Testa e gambe scoperte. Picchia largo: para e rispondi.", level = 1,
		stats = [5, 4, 5, 5], tall = 1.03, kg = 88,
		kit = {crest = Color("3f5a2c"), helmet = false, shield = true, sleeve = false, greaves = false},
		look = {skin = 0, hair = 6, hair_color = 3, beard = 3, muscle = 0.8, fat = 0.2, jaw = 0.4, brow = 0.7, bottom = 0, bottom_color = 4, bottom_accent = -2, hands = 2, barefoot = true}},
	{name = "Tarasio", nick = "il Trace", text = "Niente scudo, ma è veloce. Tieni alto il tuo.", level = 5,
		stats = [5, 8, 7, 5], tall = 0.98, kg = 74,
		kit = {crest = Color("22406e"), helmet = true, shield = false, sleeve = true, greaves = true},
		look = {skin = 2, hair = 0, beard = 0, muscle = 0.85, fat = 0.02, jaw = 0.1, brow = 0.4, bottom = 0, bottom_color = 3, bottom_accent = -2, hands = 2, barefoot = true}},
	{name = "Cassio", nick = "il Mirmillone", text = "Armatura completa. Rompi un pezzo, poi insisti lì.", level = 9,
		stats = [7, 6, 7, 7], tall = 1.03, kg = 92,
		kit = {crest = Color("5b2c55"), helmet = true, shield = true, sleeve = true, greaves = true},
		look = {skin = 1, hair = 1, beard = 2, muscle = 1.0, fat = 0.12, jaw = 0.7, brow = 0.8, bottom = 0, bottom_color = 7, bottom_accent = -2, hands = 2, barefoot = true}},
	{name = "Nerone", nick = "l'Invitto", text = "Quaranta vittorie. Legge i colpi ripetuti.", level = 18,
		stats = [8, 8, 8, 8], tall = 1.05, kg = 95,
		kit = {crest = Color("17120f"), helmet = true, shield = true, sleeve = true, greaves = true},
		look = {skin = 4, hair = 0, beard = 4, muscle = 1.0, fat = 0.05, jaw = 0.8, brow = 1.0, bottom = 0, bottom_color = 0, bottom_accent = -2, hands = 2, barefoot = true}}]


static func profile(e: Dictionary) -> BodyProfile:
	return Roster.profile(e, e.stats)


static func build(e: Dictionary) -> Build:
	return Build.from_dict(e.look)
