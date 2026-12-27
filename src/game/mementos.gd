class_name Mementos
extends RefCounted
## What the player keeps of every kind of man he has put down, once is enough.

const THINGS := {
	&"toro": "L'anello che portava al naso", &"ercole": "Un bracciale che ti sta largo due volte", &"torre": "Un sandalo lungo come il tuo avambraccio", &"tasso": "Una manciata di terra della sua tana",
	&"lince": "Un ciuffo di pelo. L'unica cosa che sei riuscito a prendere", &"botte": "Il tappo", &"ladro": "La tua collana. Te l'aveva presa lui", &"veterano": "L'elenco delle sue cicatrici, con le date",
	&"folle": "Un melone con disegnata la tua faccia", &"maestro": "La lezione numero tre, mai fatta", &"gorilla": "Uh", &"cavallo": "Un ferro. Porta fortuna, a te", &"scheletro": "Un ossicino. Speri che sia di pollo",
	&"macellaio": "Il grembiule", &"pugile": "Le fasce delle sue mani", &"lottatore": "Una presa che adesso conosci anche tu", &"ombra": "Niente. C'era, sei sicuro che c'era", &"vecchio": "Il bastone che faceva finta di usare",
	&"cinghiale": "Una zanna", &"danzatore": "Una cavigliera che suona ancora", &"soldato": "La sua piastrina di piombo", &"fabbro": "Un chiodo piegato a mano. A mano nuda", &"braccio": "Un guanto. Uno solo, enorme",
	&"mancino": "Un guanto sinistro", &"testone": "Una pietra rotta con la fronte", &"mulo": "Una carota", &"ubriaco": "Mezzo bicchiere", &"buffone": "Il campanello del suo cappello", &"vigliacco": "Una lettera di scuse, già pronta",
	&"gemello": "Uno specchio", &"vampiro": "Un canino", &"miccia": "Un pezzo di corda bruciata", &"monaco": "Un sassolino levigato", &"dormiglione": "Il cuscino", &"vetro": "Una scheggia. Attento alle dita",
	&"medico": "Le bende buone", &"attore": "La maschera con cui moriva", &"poeta": "L'ultimo verso, senza rima", &"becchino": "La pala", &"nobile": "L'anello di famiglia",
	&"gigante": "Un dente grande come il tuo pollice", &"bestia": "La catena con cui la tenevano", &"colosso": "Un'unghia del piede. Non chiedere", &"invitto": "La targa: mai sconfitto", &"montagna": "Un sasso della cima",
	&"titano": "La cintura. Ti ci puoi avvolgere", &"boia": "Il cappuccio", &"re": "Una corona di sabbia, durata un minuto", &"minotauro": "Un corno", &"golem": "Un pezzo di lui"}


## Every kind there is, common men first and giants last.
static func all() -> Array:
	return Gladiators.KINDS + Gladiators.GIANTS


static func found(s: Story) -> int:
	return all().filter(func(k: Dictionary) -> bool: return s.beaten.has(String(k.id))).size()
