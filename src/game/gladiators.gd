class_name Gladiators
extends RefCounted
## The story of the arena, one fight after the other. Everybody in it is invented.

const HERO := {name = "Druso", tall = 1.01, kg = 80,
	look = {skin = 1, hair = 1, beard = 1, fat = 0.04, jaw = 0.5, brow = 0.5, bottom = 0, bottom_color = 1, bottom_accent = -2, hands = 2, barefoot = true}}

## Fights won -> what they call you.
const RANKS: Array[Dictionary] = [
	{at = 0, name = "Schiavo", text = "Non hai niente, nemmeno il tuo nome."},
	{at = 2, name = "Tirone", text = "Dormi in una caserma e impari a non morire."},
	{at = 4, name = "Gladiatore", text = "Il pubblico comincia a riconoscerti."},
	{at = 6, name = "Veterano", text = "I nuovi ti guardano allenarti in silenzio."},
	{at = 8, name = "Campione", text = "Scrivono il tuo nome sui muri di Roma."},
	{at = 10, name = "Uomo libero", text = "Ti hanno tolto le catene. Torni nell'arena per scelta tua."},
	{at = 12, name = "Leggenda", text = "Non c'è più nessuno da battere."}]

const CHAPTERS: Array[Dictionary] = [
	{title = "La fossa", story = "Ti hanno venduto al mercato. Dietro la caserma c'è una buca, e due spade di legno.",
		name = "Brenno", nick = "il Gallo", text = "Schiavo come te. Picchia largo: para e rispondi.", level = 0, stats = [4, 3, 4, 4], tall = 1.03, kg = 86,
		kit = {arma = "rudis"}, crest = Color("3f5a2c"), reward = ["gladio_vecchio"],
		look = {skin = 0, hair = 6, hair_color = 3, beard = 3, muscle = 0.55, fat = 0.25, jaw = 0.4, brow = 0.7, bottom_color = 4}},
	{title = "Ferro vero", story = "Il padrone ha scommesso contro di te. Fallo pentire.",
		name = "Ostio", nick = "il Fornaio", text = "Grosso e lento. Gli manca presto il fiato.", level = 1, stats = [5, 3, 2, 6], tall = 1.00, kg = 94,
		kit = {arma = "gladio_vecchio"}, crest = Color("8a6a3a"), reward = ["parma", "fasce"],
		look = {skin = 1, hair = 5, hair_color = 1, beard = 2, muscle = 0.6, fat = 0.65, jaw = 0.6, brow = 0.3, bottom_color = 6}},
	{title = "La caserma", story = "Adesso hai un letto e un maestro. Il primo esame è contro un pastore che spacca la legna.",
		name = "Ursio", nick = "il Pastore", text = "Ha un'ascia: lo scudo regge, tu sposta il corpo.", level = 2, stats = [6, 3, 5, 5], tall = 1.02, kg = 88,
		kit = {arma = "ascia", braccio = "manica_cuoio"}, crest = Color("5a3a22"), reward = ["manica_cuoio"],
		look = {skin = 1, hair = 6, hair_color = 1, beard = 2, muscle = 0.75, fat = 0.15, jaw = 0.5, brow = 0.8, bottom_color = 7}},
	{title = "Il Trace", story = "Ha imparato a combattere prima che a parlare.",
		name = "Tarasio", nick = "il Trace", text = "Niente scudo, ma è veloce. Tieni alto il tuo.", level = 4, stats = [5, 7, 6, 4], tall = 0.98, kg = 74,
		kit = {arma = "sica", elmo = "elmo_cuoio", gambe = "fasce"}, crest = Color("22406e"), reward = ["sica", "elmo_cuoio"],
		look = {skin = 2, hair = 0, beard = 0, muscle = 0.8, fat = 0.02, jaw = 0.1, brow = 0.4, bottom_color = 3}},
	{title = "La prima folla", story = "Diecimila persone. Senti i loro piedi battere sopra la tua testa.",
		name = "Gemino", nick = "il Secondo", text = "Suo fratello è morto qui. Resta dietro lo scudo e aspetta.", level = 4, stats = [5, 4, 5, 5], tall = 1.01, kg = 82,
		kit = {arma = "gladio", scudo = "clipeo"}, crest = Color("6b2f2f"), reward = ["gladio", "clipeo"],
		look = {skin = 1, hair = 1, hair_color = 0, beard = 1, muscle = 0.75, fat = 0.08, jaw = 0.3, brow = 0.5, bottom_color = 2}},
	{title = "Bronzo", story = "Ti offrono di perdere per denaro. Hai risposto di no.",
		name = "Vibio", nick = "il Sannita", text = "Elmo solido, gambe scoperte. Colpisci basso.", level = 6, stats = [6, 4, 6, 6], tall = 1.02, kg = 87,
		kit = {arma = "gladio", scudo = "clipeo", elmo = "elmo", braccio = "manica_cuoio"}, crest = Color("a8791e"), reward = ["elmo", "corazza_cuoio"],
		look = {skin = 0, hair = 1, hair_color = 1, beard = 3, muscle = 0.85, fat = 0.12, jaw = 0.6, brow = 0.6, bottom_color = 5}},
	{title = "Il Mirmillone", story = "Nella tua caserma nessuno vuole allenarsi con lui.",
		name = "Cassio", nick = "il Mirmillone", text = "Armatura completa. Rompi un pezzo, poi insisti lì.", level = 9, stats = [7, 5, 7, 7], tall = 1.03, kg = 92,
		kit = {arma = "gladio", scudo = "clipeo", elmo = "elmo", braccio = "manica", gambe = "schinieri"}, crest = Color("5b2c55"), reward = ["manica", "schinieri"],
		look = {skin = 1, hair = 1, beard = 2, muscle = 1.0, fat = 0.12, jaw = 0.7, brow = 0.8, bottom_color = 7}},
	{title = "Dal nord", story = "È arrivato in una gabbia. Ha chiesto lui di combattere con te.",
		name = "Ingo", nick = "il Germano", text = "La sua ascia rompe l'armatura in due colpi.", level = 11, stats = [9, 5, 6, 7], tall = 1.07, kg = 102,
		kit = {arma = "ascia", scudo = "parma", elmo = "elmo_cuoio", corazza = "corazza_cuoio", gambe = "fasce"}, crest = Color("3a3a3a"), reward = ["ascia"],
		look = {skin = 0, hair = 8, hair_color = 5, beard = 2, muscle = 1.0, fat = 0.18, jaw = 0.9, brow = 1.0, bottom_color = 6}},
	{title = "Il muro", story = "Nessuno gli ha mai visto la faccia da vicino.",
		name = "Sabino", nick = "la Porta", text = "Scudo enorme. Aspetta che attacchi: solo allora si apre.", level = 12, stats = [7, 4, 7, 7], tall = 1.02, kg = 95,
		kit = {arma = "gladio", scudo = "scutum", elmo = "elmo", braccio = "manica", gambe = "schinieri"}, crest = Color("22406e"), reward = ["scutum", "corazza"],
		look = {skin = 2, hair = 0, beard = 1, muscle = 0.95, fat = 0.15, jaw = 0.7, brow = 0.7, bottom_color = 3}},
	{title = "Le catene", story = "Se vinci oggi sei libero. Lo sa anche lui, e anche lui vuole uscire.",
		name = "Elio", nick = "il Fratello", text = "Vi siete allenati insieme per anni. Conosce i tuoi colpi.", level = 15, stats = [7, 8, 8, 7], tall = 1.01, kg = 84,
		kit = {arma = "spatha", scudo = "parma", elmo = "elmo", braccio = "manica", gambe = "schinieri"}, crest = Color("e4e0d6"), reward = ["spatha"],
		look = {skin = 1, hair = 3, hair_color = 1, beard = 1, muscle = 0.95, fat = 0.03, jaw = 0.3, brow = 0.3, bottom_color = 1}},
	{title = "Per scelta", story = "Potevi andartene. Invece hai chiesto di lui.",
		name = "Mauro", nick = "la Tempesta", text = "Trentuno vittorie. Non arretra mai: fallo stancare.", level = 18, stats = [8, 8, 7, 8], tall = 1.05, kg = 93,
		kit = {arma = "spatha", scudo = "clipeo", elmo = "elmo", corazza = "corazza_cuoio", braccio = "manica_ferro", gambe = "schinieri"}, crest = Color("8e1b1f"), reward = ["manica_ferro", "schinieri_ferro"],
		look = {skin = 4, hair = 0, beard = 4, muscle = 1.0, fat = 0.04, jaw = 0.6, brow = 0.8, bottom_color = 2}},
	{title = "L'Invitto", story = "Cinquantamila persone in silenzio. Quaranta vittorie contro la tua storia.",
		name = "Severo", nick = "l'Invitto", text = "Legge i colpi ripetuti. Non fare mai due volte la stessa cosa.", level = 24, stats = [9, 8, 9, 9], tall = 1.06, kg = 97,
		kit = {arma = "spatha", scudo = "scutum", elmo = "elmo_oro", corazza = "corazza", braccio = "manica_ferro", gambe = "schinieri_ferro"}, crest = Color("17120f"), reward = ["elmo_oro"],
		look = {skin = 2, hair = 0, beard = 4, muscle = 1.0, fat = 0.05, jaw = 0.8, brow = 1.0, bottom_color = 0}}]


static func profile(e: Dictionary) -> BodyProfile:
	return Roster.profile(e, e.stats)


static func build(e: Dictionary) -> Build:
	var look: Dictionary = (e.look as Dictionary).duplicate()
	look.merge({bottom = 0, bottom_accent = -2, hands = 2, barefoot = true})
	return Build.from_dict(look)


## Which rank belongs to this many wins.
static func rank_at(step: int) -> int:
	var r := 0
	for i in RANKS.size():
		if step >= RANKS[i].at:
			r = i
	return r
