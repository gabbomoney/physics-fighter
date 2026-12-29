class_name People
extends RefCounted
## Whoever stands beside the fighter: six trainers, five managers, and those who turn up
## with an envelope or a threat. All of them are seen, not only read.

## perk: what he brings to every fight, a little more the longer they work together.
const COACHES := {
	"don": {name = "Don Carmine", role = "Allenatore", cost = 0, perk = "Fiato", text = "Il fiato ti torna più in fretta.", bio = "Cinquant'anni di spugna e secchio. Parla poco, tossisce tanto, ha sempre ragione.",
		corner = ["Respira col naso, ti ho detto.", "Piano piano si arriva. Forte forte si cade.", "Quello è stanco. Tu fai finta di no."], tall = 0.95, kg = 80,
		look = {skin = 0, hair = 5, hair_color = 4, beard = 3, muscle = 0.35, fat = 0.70, nose = 0.9, top = 5, top_color = 11, top_accent = 1, bottom = 1, bottom_color = 6, hat = 4, barefoot = false, shoes = 8, hands = 2, dressed = true}},
	"zurda": {name = "Esperanza Rojas", role = "Allenatrice", cost = 2500, perk = "Fegato", text = "Montanti e colpi al corpo fanno più male.", bio = "Ha imparato a menare i colpi al fegato da sua nonna. Sua nonna combatteva ancora.",
		corner = ["¡Al hígado! Sempre al fegato!", "La testa si muove. La pancia no.", "Più in basso. Più cattivo."], tall = 0.93, kg = 62,
		look = {skin = 2, hair = 8, hair_color = 0, muscle = 0.40, fat = 0.10, neck = -0.8, jaw = -0.9, brow = -0.6, nose = -0.6, top = 3, top_color = 9, bottom = 1, bottom_color = 0, studs = true, barefoot = false, shoes = 9, hands = 3, glove_color = 8, dressed = true}},
	"zima": {name = "Viktor Zima", role = "Allenatore", cost = 6000, perk = "Corazza", text = "I colpi che prendi fanno meno male.", bio = "Ti prende a bastonate con affetto. Dopo un mese le bastonate non le senti più.",
		corner = ["Dolore è solo notizia.", "Tu ancora in piedi? Allora bene.", "Mento giù. Come se piove."], tall = 1.06, kg = 104,
		look = {skin = 5, hair = 0, hair_color = 4, beard = 2, muscle = 0.80, fat = 0.35, neck = 0.8, jaw = 0.9, brow = 0.9, top = 3, top_color = 6, bottom = 1, bottom_color = 0, hat = 2, barefoot = false, shoes = 0, hands = 2, dressed = true}},
	"kenji": {name = "Maestro Mori", role = "Allenatore", cost = 9000, perk = "Vuoto", text = "Schivate leggere e più tempo per rispondere.", bio = "Non l'ha mai colpito nessuno. Nemmeno per sbaglio, nemmeno in autobus.",
		corner = ["Non essere dove arriva il pugno.", "Il colpo migliore è quello che lui manca.", "Aspetta. Aspetta. Adesso."], tall = 0.94, kg = 60,
		look = {skin = 1, hair = 3, hair_color = 4, beard = 4, muscle = 0.35, fat = 0.0, neck = -0.4, brow = 0.3, top = 4, top_color = 0, top_accent = 8, bottom = 2, bottom_color = 0, barefoot = true, hands = 2, dressed = true}},
	"mabel": {name = "Mabel Stone", role = "Allenatrice", cost = 14000, perk = "Ritmo", text = "Le serie fanno sempre più male.", bio = "Suonava la batteria nei club di Chicago. Per lei un incontro è solo un assolo con più sangue.",
		corner = ["Uno, due, e il terzo lo porti a casa.", "Non lasciare mai un colpo da solo.", "Senti il tempo? Sta rallentando. Prendilo."], tall = 0.98, kg = 78,
		look = {skin = 4, hair = 4, hair_color = 0, muscle = 0.35, fat = 0.35, neck = -0.5, jaw = -0.7, brow = -0.4, nose = -0.4, top = 5, top_color = 7, top_accent = 5, bottom = 1, bottom_color = 7, studs = true, chain = true, barefoot = false, shoes = 8, hands = 2, dressed = true}},
	"ada": {name = "Nonna Ada", role = "All'angolo", cost = 20000, perk = "Brodo", text = "Tra i round recuperi, e incassi meglio.", bio = "Ha cresciuto quattro pugili e un idraulico. Il borsone del brodo pesa più del bilanciere.",
		corner = ["Sei sciupato. Mangia questo.", "Quello lì ha la faccia di uno che non saluta. Dagliele.", "Copriti la gola e colpisci."], tall = 0.86, kg = 64,
		look = {skin = 0, hair = 4, hair_color = 4, muscle = 0.15, fat = 0.75, neck = -0.2, jaw = -0.6, brow = -0.5, nose = 0.5, glasses = true, top = 4, top_color = 7, top_accent = 1, bottom = 2, bottom_color = 6, chain = true, barefoot = false, shoes = 0, hands = 2, dressed = true}}}

## cut: what stays in his pocket, in hundredths. tongue: how often a bluff works. weight: on the purses.
const MANAGERS := {
	"sal": {name = "Sal Marchetti", role = "Manager", cut = 25, tongue = 0.62, weight = 1.15, fame = 0, short = "Vestito buono, macchina in prestito. Sa parlare.", bio = "Vestito buono, macchina in prestito. Venderebbe ghiaccio in Russia, e una volta l'ha fatto.",
		say = ["Fidati. No, dico sul serio stavolta.", "Io parlo, tu picchi. È una società perfetta."], tall = 0.98, kg = 88,
		look = {skin = 1, hair = 3, hair_color = 0, beard = 3, muscle = 0.30, fat = 0.55, nose = 0.6, top = 5, top_color = 0, top_accent = 2, bottom = 1, bottom_color = 0, hat = 1, chain = true, barefoot = false, shoes = 8, hands = 2, dressed = true}},
	"ines": {name = "Inés Vidal", role = "Manager", cut = 12, tongue = 0.50, weight = 1.0, fame = 0, short = "Riconosce chi vince da come cammina. Onesta.", bio = "Faceva la veterinaria per i galli del Palenque. Riconosce chi vince da come cammina.",
		say = ["Leggo sempre anche il retro dei contratti.", "Se puzza di fregatura, è una fregatura."], tall = 0.97, kg = 63,
		look = {skin = 2, hair = 6, hair_color = 1, muscle = 0.20, fat = 0.10, neck = -0.9, jaw = -0.9, brow = -0.7, nose = -0.5, top = 4, top_color = 1, top_accent = 4, bottom = 1, bottom_color = 6, hat = 3, studs = true, barefoot = false, shoes = 5, hands = 2, dressed = true}},
	"mila": {name = "Mila Orlova", role = "Manager", cut = 18, tongue = 0.68, weight = 1.08, fame = 0, short = "Ex lottatrice, ex gruista. Nessuno le dice di no.", bio = "Ex lottatrice, ex gruista, ex moglie di tre organizzatori. Loro rispondono ancora al telefono, per paura.",
		say = ["Ho chiesto con gentilezza. Hanno detto sì prima della seconda volta.", "Firma. Poi mangi."], tall = 1.07, kg = 92,
		look = {skin = 5, hair = 8, hair_color = 5, muscle = 0.75, fat = 0.20, neck = -0.2, jaw = -0.4, brow = -0.3, nose = -0.3, top = 3, top_color = 10, bottom = 1, bottom_color = 0, hat = 2, studs = true, barefoot = false, shoes = 0, hands = 2, dressed = true}},
	"dora": {name = "Dora Conti", role = "Manager", cut = 8, tongue = 0.40, weight = 0.95, fame = 0, short = "Teneva i conti della palestra. Ora tiene te.", bio = "Teneva i conti della palestra. Quando i conti sono finiti ha cominciato a tenere te.",
		say = ["Ho rifatto i calcoli. Ci devono ancora undici euro.", "Lo zero in fondo c'è. Ho controllato due volte."], tall = 0.96, kg = 60,
		look = {skin = 0, hair = 7, hair_color = 2, muscle = 0.15, fat = 0.15, neck = -0.9, jaw = -0.9, brow = -0.6, nose = -0.3, glasses = true, top = 4, top_color = 3, top_accent = 8, bottom = 1, bottom_color = 11, barefoot = false, shoes = 0, hands = 2, dressed = true}},
	"boone": {name = "Mr. Boone", role = "Manager", cut = 35, tongue = 0.85, weight = 1.45, fame = 60, short = "Due telefoni, tre avvocati, borse enormi.", bio = "Due telefoni, tre avvocati, nessun amico. Le borse che porta hanno uno zero in più, e quello zero lo conta lui.",
		say = ["Kid, tu sei un marchio. I marchi non sanguinano, brillano.", "Ho già firmato per te. Scherzo. Quasi."], tall = 1.04, kg = 98,
		look = {skin = 4, hair = 0, hair_color = 0, beard = 4, muscle = 0.50, fat = 0.45, jaw = 0.4, top = 5, top_color = 8, top_accent = 5, bottom = 1, bottom_color = 8, glasses = true, chain = true, hat = 1, barefoot = false, shoes = 8, hands = 2, dressed = true}}}

const OTHERS := {
	"busta": {name = "Il Signor Grigi", role = "Affari", tall = 1.02, kg = 82, look = {skin = 0, hair = 3, hair_color = 4, muscle = 0.35, fat = 0.10, neck = -0.3, brow = 0.7, top = 5, top_color = 6, top_accent = 0, bottom = 1, bottom_color = 6, hat = 1, glasses = true, barefoot = false, shoes = 0, hands = 2, dressed = true}},
	"tito": {name = "Tito", role = "Ha dodici anni", tall = 0.82, kg = 50, look = {skin = 2, hair = 4, hair_color = 0, muscle = 0.0, fat = 0.0, neck = -1.0, jaw = -1.0, brow = -0.8, nose = -0.7, top = 2, top_color = 10, bottom = 2, bottom_color = 3, hat = 4, barefoot = false, shoes = 8, hands = 2, dressed = true}},
	"medico": {name = "La Dottoressa Sani", role = "Medico", tall = 0.98, kg = 62, look = {skin = 3, hair = 3, hair_color = 0, muscle = 0.15, fat = 0.05, neck = -0.9, jaw = -0.9, brow = -0.6, nose = -0.4, top = 4, top_color = 8, top_accent = 3, bottom = 1, bottom_color = 8, glasses = true, studs = true, barefoot = false, shoes = 8, hands = 2, dressed = true}},
	"voce": {name = "Gino Diretta", role = "Telecronista", tall = 0.96, kg = 86, look = {skin = 0, hair = 6, hair_color = 3, beard = 3, muscle = 0.20, fat = 0.65, top = 4, top_color = 10, top_accent = 5, bottom = 1, bottom_color = 0, barefoot = false, shoes = 0, hands = 2, dressed = true}}}


## Anybody by name: helpers, strangers, opponents.
static func find(id: String) -> Dictionary:
	for list: Dictionary in [COACHES, MANAGERS, OTHERS]:
		if list.has(id):
			return list[id]
	return Rivals.find(id)


static func profile(id: String) -> BodyProfile:
	var p := find(id)
	return Roster.profile({name = p.name, tall = p.tall, kg = p.kg}, p.get("stats", [4, 4, 4, 4]))


static func build(id: String) -> Build:
	return Build.from_dict(find(id).look)
