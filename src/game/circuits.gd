class_name Circuits
extends RefCounted
## Where people fight for money: three places without a licence and five leagues with one.
## Each has its own rules, and each falls in love with a different kind of fighter.

const PLACES := {
	"strada": {name = "La strada", city = "Dietro il Bar Lupo", arena = &"alley", rounds = 1, time = 0.0, fights = 4, level = 3.0, purse = 80, rules = "Nessun arbitro, nessun tempo. Uno resta in piedi.", text = "Mattoni, un'auto parcheggiata male e venti persone col telefono in mano."},
	"messico": {name = "Il Palenque", city = "Sonora, Messico", arena = &"palenque", rounds = 1, time = 0.0, fights = 5, level = 8.0, purse = 450, rules = "Una gabbia, la paglia, nessuna bilancia. Uno resta in piedi.", text = "Di giorno galli, di notte uomini. Le scommesse si fanno in contanti e si pagano comunque."},
	"russia": {name = "Il Deposito 13", city = "Murmansk, Russia", arena = &"depot", rounds = 1, time = 0.0, fights = 5, level = 9.0, purse = 520, rules = "Container, fuoco nei bidoni, nessuna bilancia. Uno resta in piedi.", text = "Quattro del mattino, meno diciotto. Chi perde torna a casa a piedi."},
	"europa": {name = "Guantoni d'Europa", short = "GDE", city = "Londra", arena = &"ring", rounds = 3, time = 75.0, level = 9.0, purse = 3000, needs = 0, boxing = true, loves = "pulito", rules = "Tre round, solo pugni. I calci qui non esistono.", text = "La più antica. Smoking in prima fila, tradizione dappertutto."},
	"azteca": {name = "Cinturón Azteca", short = "CA", city = "Città del Messico", arena = &"ring", rounds = 4, time = 60.0, level = 10.0, purse = 3600, needs = 0, boxing = true, loves = "corpo", rules = "Quattro round corti, solo pugni.", text = "Quarantamila persone che cantano. Qui si lavora al fegato."},
	"sol": {name = "Gran Premio Sol Levante", short = "SOL", city = "Tokyo", arena = &"stage", rounds = 2, time = 120.0, level = 11.0, purse = 5200, needs = 30, loves = "calci", rules = "Due round lunghi, vale tutto, nessuna categoria: può capitarti chiunque.", text = "Un faro, silenzio assoluto, poi un boato. Il peso dell'avversario lo scopri salendo."},
	"bogatyr": {name = "Lega Bogatyr", short = "LB", city = "Mosca", arena = &"cage", rounds = 3, time = 90.0, level = 12.5, purse = 6000, needs = 30, loves = "cuore", rules = "Tre round in gabbia, vale tutto.", text = "Vogliono vedere chi si rialza. Più volte cadi e torni su, più ti applaudono."},
	"acl": {name = "American Cage League", short = "ACL", city = "Las Vegas", arena = &"cage", rounds = 3, time = 90.0, level = 14.0, purse = 11000, needs = 50, loves = "ko", rules = "Tre round in gabbia, vale tutto. Il titolo si combatte su cinque.", text = "La più grande di tutte. Luci, soldi, e un unico modo per farsi ricordare: il KO."}}
const LEAGUES: Array[String] = ["europa", "azteca", "sol", "bogatyr", "acl"]
const TRAITS := {"ko": "i tuoi KO", "pulito": "le tue schivate", "calci": "i tuoi calci", "corpo": "i tuoi colpi al corpo", "cuore": "il tuo cuore"}

## What is written small. pay: multiplies the purse.
const CLAUSES := {
	"": {name = "Nessuna clausola", text = "Vinci o perdi, la borsa è quella.", pay = 1.0},
	"ko": {name = "Premio KO", text = "Se finisce prima del tempo, metà borsa in più.", pay = 0.95},
	"fretta": {name = "Contro il tempo", text = "Paga doppia se vinci nei primi due round, metà se vai ai punti.", pay = 0.9},
	"tutto": {name = "Tutto o niente", text = "Se perdi non prendi un soldo.", pay = 1.7},
	"titolo": {name = "Strada spianata", text = "L'ultimo incontro del contratto è per la cintura, ovunque tu sia in classifica.", pay = 0.85},
	"giganti": {name = "Senza bilancia", text = "Ti mettono davanti gente più grossa di te. Pagano di conseguenza.", pay = 1.5}}

const FAME: Array[Array] = [[0, "Sconosciuto"], [8, "Nome di quartiere"], [20, "Voce che gira"], [40, "Promessa"], [65, "Stella"], [100, "Leggenda vivente"], [160, "Immortale"]]


static func fame_name(fame: int) -> String:
	var out := ""
	for step in FAME:
		if fame >= step[0]:
			out = step[1]
	return out


static func is_league(id: String) -> bool:
	return id in LEAGUES


static func money(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(-3)
	return ("-" if n < 0 else "") + s + out + " €"
