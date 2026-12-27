class_name Gladiators
extends RefCounted
## Who comes out of the gate. Bare hands, one man after the other, each a different problem:
## a bull, a dwarf, a tower, a cat. Nobody repeats before the others have had their turn,
## and every fifth is a giant. Everybody here is invented.

const HERO := {name = "Druso", tall = 1.01, kg = 82,
	look = {skin = 1, hair = 1, beard = 1, fat = 0.04, jaw = 0.5, brow = 0.5, bottom = 0, bottom_color = 1, bottom_accent = -2, hands = 2, barefoot = true}}

## Most men beaten in one go -> what they call you. gain: what everybody can see from then on;
## look: the same thing on the body (see Build and Honours). Every rank keeps the older ones.
const RANKS: Array[Dictionary] = [
	{at = 0, name = "Schiavo", text = "Non hai niente, nemmeno il tuo nome.", gain = "", look = {}},
	{at = 2, name = "Carne", text = "Due sono caduti prima di te. Nessuno se lo aspettava.", gain = "La prima cicatrice", look = {scars = 1}},
	{at = 5, name = "Sopravvissuto", text = "Hai abbattuto il primo gigante. La folla ha chiesto chi sei.", gain = "Le cicatrici del gigante", look = {scars = 2}},
	{at = 8, name = "Belva", text = "I nuovi pregano di non trovare te.", gain = "Il braccio tatuato", look = {tattoo = 1}},
	{at = 12, name = "Campione", text = "Scrivono il tuo nome sui muri di Roma.", gain = "Il tuo nome sui drappi dell'arena", look = {}},
	{at = 16, name = "Uomo libero", text = "Ti hanno tolto le catene. Torni sulla sabbia per scelta tua.", gain = "La fascia rossa degli uomini liberi", look = {sash = 2}},
	{at = 20, name = "Leggenda", text = "Raccontano di te ai bambini, per farli dormire o per tenerli svegli.", gain = "La corona d'alloro, e un coro col tuo nome", look = {crown = 1}},
	{at = 30, name = "Flagello", text = "Quando il cancello si apre, qualcuno dall'altra parte piange.", gain = "Il mantello rosso, i tatuaggi sul petto", look = {cloak = 1, tattoo = 2, scars = 3}},
	{at = 50, name = "Immortale", text = "Cinquanta uomini. Lo scultore ha lavorato tutta la notte.", gain = "La tua statua nell'arena, e l'alloro d'oro", look = {crown = 2}},
	{at = 75, name = "Semidio", text = "L'imperatore si alza in piedi quando entri. Non lo fa per nessuno.", gain = "Il mantello di porpora degli imperatori", look = {cloak = 2}},
	{at = 100, name = "Dio della sabbia", text = "Cento uomini. Al mercato vendono piccole statue con la tua faccia.", gain = "I tatuaggi d'oro", look = {ink = 1}},
	{at = 150, name = "Eterno", text = "Roma cadrà. Il tuo nome no.", gain = "La corona del sole e il mantello bianco", look = {crown = 3, cloak = 3}}]


## Everything a rank and the ones before it have put on him.
static func honours(rank: int) -> Dictionary:
	var look := {}
	for i in rank + 1:
		look.merge(RANKS[i].look, true)
	return look


## tall, kg: ranges. add: power, speed, wind, toughness on top of what his turn gives him.
## temper: how he fights (see Temper). wits: how much he thinks while he does it (see
## OpponentBrain.wits). moves: his own series, by the numbers of OpponentBrain. greed: how much he runs for what falls from the sky.
const KINDS: Array[Dictionary] = [
	{id = &"toro", title = "Il Toro", text = "Centoventi chili che vengono avanti.", weak = "È lento e si scopre: schiva il colpo largo, poi entra.",
		temper = &"picchiatore", tall = [1.03, 1.06], kg = [114, 126], add = [3, -2, -1, 2], muscle = [1.0, 1.15], fat = [0.5, 0.65], greed = 0.2, wits = 0.15, moves = [[4, 2], [2, 2]]},
	{id = &"ercole", title = "L'Ercole", text = "Solo muscoli. Ogni suo pugno sposta.", weak = "Tutta quella carne beve fiato: fallo stancare.",
		temper = &"furia", tall = [1.02, 1.05], kg = [98, 106], add = [3, 0, -3, 1], muscle = [1.2, 1.3], fat = [0.0, 0.0], greed = 0.3, wits = 0.25, moves = [[1, 2, 3], [2, 1]]},
	{id = &"torre", title = "La Torre", text = "Altissimo. Ti colpisce da dove tu non arrivi.", weak = "Da vicino si perde. Entra e lavoragli la pancia.",
		temper = &"cecchino", tall = [1.11, 1.14], kg = [94, 102], add = [2, 1, 2, 1], muscle = [0.45, 0.6], fat = [0.0, 0.08], greed = 0.4, wits = 0.55, moves = [[0, 0, 1], [0, 1, 6], [5, 1]]},
	{id = &"tasso", title = "Il Tasso", text = "Basso e attaccato al terreno. Ti mangia le costole.", weak = "I colpi alti gli passano sopra: montante quando entra.",
		temper = &"martello", tall = [0.89, 0.91], kg = [72, 78], add = [1, 2, 3, 2], muscle = [0.8, 0.95], fat = [0.05, 0.15], greed = 0.5, wits = 0.55, moves = [[4, 4, 2], [4, 3], [4, 4, 3, 2]]},
	{id = &"lince", title = "La Lince", text = "Non sta mai ferma. Punge e sparisce.", weak = "È fatta di niente: basta prenderla una volta bene.",
		temper = &"fantasma", tall = [0.95, 0.98], kg = [62, 68], add = [1, 4, 3, 0], muscle = [0.55, 0.7], fat = [0.0, 0.0], greed = 0.8, wits = 0.75, moves = [[0, 0], [0, 1, 6], [0, 6]]},
	{id = &"botte", title = "La Botte", text = "Centotrenta chili di pancia. I colpi al corpo non li sente.", weak = "La testa: lì è un uomo come gli altri.",
		temper = &"fortezza", tall = [0.98, 1.01], kg = [124, 136], add = [2, -3, -2, 4], muscle = [0.6, 0.7], fat = [1.45, 1.6], greed = 0.1, wits = 0.2, moves = [[3, 1], [4, 2]], soft = "head", hard = "body"},
	{id = &"ladro", title = "Il Ladro", text = "Finge, scappa, e corre su tutto quello che cade.", weak = "Se cade un'arma arrivaci prima tu, o colpiscilo mentre si china.",
		temper = &"furbo", tall = [0.96, 0.99], kg = [70, 76], add = [1, 3, 2, 0], muscle = [0.45, 0.6], fat = [0.0, 0.1], greed = 1.0, wits = 0.7, moves = [[0, 3], [6, 2], [0, 4, 2]], quirk = &"thief"},
	{id = &"veterano", title = "Il Veterano", text = "Tanti anni, tante cicatrici. Aspetta il tuo errore.", weak = "Non copre il corpo, e lì ha male da anni.",
		temper = &"attendista", tall = [1.0, 1.03], kg = [84, 92], add = [2, 2, 0, 2], muscle = [0.7, 0.8], fat = [0.12, 0.2], greed = 0.5, wits = 0.85, moves = [[1, 2], [0, 1, 4], [1, 4, 3]], hair_color = 4, hair = 5, beard = 2},
	{id = &"folle", title = "Il Folle", text = "Ride quando sanguina. Più lo ferisci, peggio è.", weak = "Attacca senza guardia: rispondi sempre, non fermarti.",
		temper = &"furia", tall = [0.99, 1.03], kg = [76, 84], add = [2, 2, 1, -1], muscle = [0.7, 0.85], fat = [0.0, 0.05], greed = 0.6, wits = 0.4, moves = [[2, 2, 3], [1, 2, 1, 2], [4, 2, 3, 2]]},
	{id = &"maestro", title = "Il Maestro", text = "Studia ogni tuo colpo. Alla terza volta lo conosce.", weak = "Cambia sempre: diretto, montante, corpo.",
		temper = &"maestro", tall = [1.0, 1.02], kg = [80, 88], add = [2, 3, 3, 2], muscle = [0.8, 0.9], fat = [0.02, 0.08], greed = 0.6, wits = 1.0, moves = [[0, 1, 2], [0, 4, 3, 2], [6, 1, 2], [0, 0, 4, 1]]},
	{id = &"gorilla", title = "Il Gorilla", text = "Petto e braccia da scimmia, gambe corte. Se ti prende ti solleva.", weak = "Le gambe reggono male tutto quel peso: calci bassi.",
		temper = &"martello", tall = [0.97, 1.0], kg = [104, 112], add = [4, 0, 0, 2], muscle = [1.2, 1.3], fat = [0.12, 0.2], greed = 0.3, wits = 0.35, moves = [[2, 2, 3], [4, 2, 2]], upper = [0.9, 1.0], neck = 1.0, soft = "legs"},
	{id = &"cavallo", title = "Il Cavallo", text = "Tutto nelle gambe. Un suo calcio lo senti il giorno dopo.", weak = "Sopra è fragile: entra e cerca la testa.",
		temper = &"calciatore", tall = [1.02, 1.05], kg = [86, 92], add = [2, 1, 2, 0], muscle = [0.9, 1.0], fat = [0.0, 0.06], greed = 0.4, wits = 0.6, moves = [[6, 6, 7], [5, 7], [6, 1, 8]], limbs = [0.9, 0.9, 1.9, 1.9], upper = [-1.0, -0.9], soft = "head", hard = "legs"},
	{id = &"scheletro", title = "Lo Scheletro", text = "Pelle e ossa, lungo come una lancia. Non sente niente.", weak = "Pesa poco: un colpo caricato lo fa volare.",
		temper = &"cecchino", tall = [1.07, 1.10], kg = [62, 68], add = [1, 3, 4, 1], muscle = [0.1, 0.18], fat = [-0.42, -0.36], greed = 0.5, wits = 0.8, moves = [[0, 0, 1, 1], [0, 1, 4], [0, 0, 3]], upper = [-0.2, 0.0], neck = -1.0, hair = 5, skin = 5},
	{id = &"macellaio", title = "Il Macellaio", text = "Lavora la carne da trent'anni. La tua è uguale.", weak = "Tira sempre al corpo: tieni i gomiti bassi e rispondi in testa.",
		temper = &"martello", tall = [1.0, 1.03], kg = [116, 124], add = [4, 0, 1, 3], muscle = [0.95, 1.05], fat = [0.8, 0.95], greed = 0.6, wits = 0.5, moves = [[4, 4, 4], [4, 2, 4], [4, 3]], upper = [0.3, 0.5], beard = 3, soft = "head"},
	{id = &"pugile", title = "Il Pugile", text = "Sinistro, destro, gancio. Pulito, preciso, senza fretta.", weak = "Guarda solo le mani: usa i calci.",
		temper = &"maestro", tall = [1.0, 1.03], kg = [78, 84], add = [2, 4, 3, 1], muscle = [0.75, 0.85], fat = [0.02, 0.06], greed = 0.4, wits = 0.95, moves = [[0, 1, 2], [0, 0, 1, 2], [0, 4, 2, 1], [0, 1, 3, 2]], upper = [0.2, 0.4], soft = "legs"},
	{id = &"lottatore", title = "Il Lottatore", text = "Orecchie rotte e collo da toro. Ti sta addosso e non molla.", weak = "Cerca il contatto: fermalo da lontano, poi montante.",
		temper = &"fortezza", tall = [0.95, 0.98], kg = [98, 106], add = [2, 1, 3, 4], muscle = [1.05, 1.15], fat = [0.2, 0.3], greed = 0.2, wits = 0.6, moves = [[4, 3, 2], [3, 3], [2, 4, 3]], upper = [0.2, 0.4], neck = 1.0, hair = 0, soft = "chin", hard = "body"},
	{id = &"ombra", title = "L'Ombra", text = "Finge, sparisce, ricompare dal lato sbagliato.", weak = "Non inseguirla. Aspetta che venga lei e colpisci per ultimo.",
		temper = &"furbo", tall = [0.99, 1.01], kg = [70, 76], add = [1, 5, 3, 0], muscle = [0.6, 0.7], fat = [0.0, 0.0], greed = 0.7, wits = 0.95, moves = [[0, 3, 2], [6, 0, 1], [0, 0, 4, 2]], limbs = [1.0, 1.0, 1.3, 1.3], hair = 0, beard = 0, skin = 4},
	{id = &"vecchio", title = "Il Vecchio", text = "Settant'anni. Sa cosa farai prima che lo pensi tu.", weak = "Il fiato: tienilo in movimento e dopo un minuto è tuo.",
		temper = &"attendista", tall = [0.96, 0.99], kg = [66, 72], add = [1, 2, -3, 0], muscle = [0.35, 0.45], fat = [0.1, 0.2], greed = 0.3, wits = 1.0, moves = [[1, 2, 4], [0, 1], [3, 1, 2]], quirk = &"talker", hair = 5, hair_color = 4, beard = 2},
	{id = &"cinghiale", title = "Il Cinghiale", text = "Basso, largo e velocissimo. Carica a testa bassa.", weak = "Va sempre dritto: schiva indietro e puniscilo quando arriva lungo.",
		temper = &"furia", tall = [0.90, 0.93], kg = [100, 108], add = [3, 3, -1, 2], muscle = [0.95, 1.05], fat = [0.65, 0.8], greed = 0.5, wits = 0.45, moves = [[2, 4, 2], [4, 4, 3], [1, 2, 4]], neck = 1.0, beard = 2, soft = "chin"},
	{id = &"danzatore", title = "Il Danzatore", text = "Combatte come se ci fosse la musica. I calci arrivano da ovunque.", weak = "Quando gira ti dà la schiena: è lì che lo prendi.",
		temper = &"danzatore", tall = [1.0, 1.03], kg = [70, 76], add = [1, 4, 4, 0], muscle = [0.75, 0.85], fat = [0.0, 0.0], greed = 0.5, wits = 0.8, moves = [[6, 8], [7, 6, 0], [5, 8], [0, 7, 8]], limbs = [0.9, 0.9, 1.7, 1.7], upper = [-0.5, -0.3], hair = 8, sash = 1},
	{id = &"soldato", title = "Il Soldato", text = "Vent'anni di guerra. Guardia chiusa, colpi corti, nessun errore.", weak = "Rompigli il ritmo: colpiscilo al corpo, poi fallo aspettare.",
		temper = &"soldato", tall = [1.01, 1.04], kg = [86, 92], add = [2, 2, 3, 3], muscle = [0.85, 0.95], fat = [0.03, 0.08], greed = 0.8, wits = 0.85, moves = [[0, 1, 4], [5, 1, 2], [0, 4, 1, 2]], hair = 0, soft = "body", hard = "head"},
	{id = &"fabbro", title = "Il Fabbro", text = "Avambracci come incudini. Ne basta uno, e lo sa.", weak = "Si vede da lontano quando carica: disturbalo.",
		temper = &"picchiatore", tall = [1.01, 1.04], kg = [102, 110], add = [5, -1, 1, 2], muscle = [1.1, 1.2], fat = [0.2, 0.3], greed = 0.4, wits = 0.4, moves = [[1, 3], [2, 1], [4, 1, 3]], upper = [0.7, 0.9], beard = 2},
	{id = &"braccio", title = "Il Braccio", text = "Magro come un chiodo, ma il destro sembra di un altro uomo.", weak = "Guarda solo quella mano: quando la carica schiva, poi entra. Il resto non conta.",
		temper = &"picchiatore", tall = [1.0, 1.04], kg = [68, 74], add = [2, 2, 2, 0], muscle = [0.12, 0.2], fat = [-0.42, -0.36], greed = 0.4, wits = 0.65, moves = [[0, 1], [0, 0, 1], [1, 2]], arm_r = 1.9, strong = 1, limbs = [0.7, 2.1, 0.8, 0.8]},
	{id = &"mancino", title = "Il Mancino", text = "Tutto al contrario. E quel sinistro è grosso il doppio.", weak = "Il colpo buono arriva dal lato che non ti aspetti: schiva giù, non indietro.",
		temper = &"attendista", tall = [1.0, 1.03], kg = [76, 82], add = [2, 2, 1, 1], muscle = [0.45, 0.55], fat = [0.0, 0.05], greed = 0.4, wits = 0.85, moves = [[1, 2, 0], [0, 3], [2, 4]], arm_l = 1.5, strong = 0, limbs = [1.8, 0.9, 1.0, 1.0]},
	{id = &"testone", title = "Testa di Ferro", text = "Ci spacca le noci, con quella fronte. In testa non sente niente.", weak = "Lascia stare la faccia, ti rompi le mani: pancia e gambe.",
		temper = &"martello", tall = [0.96, 0.99], kg = [88, 94], add = [2, 1, 2, 4], muscle = [0.8, 0.9], fat = [0.15, 0.25], greed = 0.3, wits = 0.5, moves = [[4, 3], [4, 4, 2], [3, 2]], big_head = 1.0, neck = 1.0, hair = 0, soft = "body", hard = "head", very_hard = true},
	{id = &"mulo", title = "Il Mulo", text = "Due calci e sei dall'altra parte dell'arena.", weak = "Dopo il calcio resta su una gamba sola: è il momento di entrare.",
		temper = &"calciatore", tall = [0.97, 1.0], kg = [84, 90], add = [1, 2, 3, 2], muscle = [0.95, 1.05], fat = [0.1, 0.2], greed = 0.3, wits = 0.7, moves = [[5, 5], [6, 5], [7, 5], [6, 6, 8]], upper = [-0.9, -0.7], limbs = [0.9, 0.9, 1.9, 1.9], soft = "head", hard = "legs"},
	{id = &"ubriaco", title = "L'Ubriaco", text = "Barcolla, inciampa, cade. E intanto ti ha colpito due volte.", weak = "Non cercare un ritmo, non ce l'ha: colpisci appena è a tiro.",
		temper = &"furbo", tall = [1.0, 1.03], kg = [82, 90], add = [2, 1, -1, 4], muscle = [0.5, 0.6], fat = [0.8, 0.95], greed = 0.6, wits = 0.6, moves = [[2, 1], [3, 2, 0], [4, 1, 2]], quirk = &"drunk", beard = 1, hair = 4},
	{id = &"buffone", title = "Il Buffone", text = "Abbassa le mani, fa le facce, si offre. È una trappola.", weak = "Quando ti prende in giro non attaccare: aspetta che finisca e colpisci lì.",
		temper = &"fantasma", tall = [0.95, 0.98], kg = [66, 72], add = [1, 4, 3, 0], muscle = [0.5, 0.6], fat = [0.0, 0.1], greed = 0.7, wits = 0.9, moves = [[0, 3, 2], [2, 0, 1], [0, 4, 3]], quirk = &"mocker", hair = 2, hair_color = 3, bottom_color = 7},
	{id = &"vigliacco", title = "Il Vigliacco", text = "Scappa, trema, implora. E appena abbassi la guardia, colpisce.", weak = "Se si arrende non fidarti: resta coperto per due secondi, poi finiscilo.",
		temper = &"fantasma", tall = [0.98, 1.01], kg = [70, 78], add = [1, 3, 3, 0], muscle = [0.2, 0.3], fat = [0.45, 0.6], greed = 0.9, wits = 0.75, moves = [[1, 2, 3], [0, 6], [4, 2]], quirk = &"coward"},
	{id = &"gemello", title = "Il Gemello", text = "Ha la tua faccia, le tue mani e i tuoi colpi. Tua madre non vi distingue.", weak = "Fa quello che faresti tu: quindi fai altro.",
		temper = &"maestro", tall = [1.01, 1.01], kg = [82, 82], add = [2, 2, 2, 2], muscle = [0.9, 1.0], fat = [0.02, 0.04], greed = 0.6, wits = 0.95, moves = [[0, 1, 2], [1, 3], [0, 4, 1]], quirk = &"mirror"},
	{id = &"vampiro", title = "Il Vampiro", text = "Pallido, gentile. Ogni volta che ti ferisce, guarisce lui.", weak = "Ogni colpo che prendi vale doppio: guardia alta e niente scambi.",
		temper = &"cecchino", tall = [1.05, 1.08], kg = [74, 80], add = [1, 3, 3, 1], muscle = [0.45, 0.55], fat = [-0.3, -0.2], greed = 0.4, wits = 0.85, moves = [[0, 1, 1], [0, 3, 2], [1, 4]], quirk = &"vampire", skin = 5, hair = 3, hair_color = 0, beard = 0, neck = -0.5},
	{id = &"miccia", title = "La Miccia", text = "Più è vicino alla fine, più picchia forte. Alla fine esplode.", weak = "Non lasciarlo a metà: quando è ferito finiscilo in fretta.",
		temper = &"furia", tall = [0.99, 1.02], kg = [78, 84], add = [1, 3, 1, 1], muscle = [0.75, 0.85], fat = [0.0, 0.05], greed = 0.5, wits = 0.6, moves = [[2, 2, 3], [1, 2, 1, 3], [6, 2, 2]], quirk = &"fuse", hair = 2, hair_color = 3},
	{id = &"monaco", title = "Il Monaco", text = "Non attacca mai per primo. Non ne ha bisogno.", weak = "Fingi, fagli sprecare la risposta, e colpisci dopo.",
		temper = &"attendista", tall = [1.0, 1.03], kg = [76, 82], add = [3, 4, 4, 2], muscle = [0.7, 0.8], fat = [0.0, 0.03], greed = 0.0, wits = 1.0, moves = [[1, 2, 4], [3, 2, 1], [6, 1, 2]], quirk = &"monk", hair = 5, beard = 0},
	{id = &"dormiglione", title = "Il Dormiglione", text = "Sta dormendo in piedi. Non svegliarlo, se non sei pronto.", weak = "Il primo colpo te lo regala: caricalo tutto e mettilo bene.",
		temper = &"picchiatore", tall = [1.05, 1.08], kg = [112, 120], add = [4, 1, 2, 3], muscle = [0.9, 1.0], fat = [0.85, 1.0], greed = 0.1, wits = 0.7, moves = [[1, 2, 3], [2, 4, 2], [5, 1]], quirk = &"sleeper", beard = 2},
	{id = &"vetro", title = "L'Uomo di Vetro", text = "Un soffio e si rompe. Ma se ti prende lui, ti rompi tu.", weak = "Ha metà della vita: basta poco. Non farti prendere, mai.",
		temper = &"cecchino", tall = [1.03, 1.06], kg = [64, 70], add = [5, 5, 2, -3], muscle = [0.12, 0.2], fat = [-0.42, -0.36], greed = 0.4, wits = 0.95, moves = [[0, 1], [1, 2], [0, 0, 1]], quirk = &"glass", neck = -0.8, hair_color = 5},
	{id = &"medico", title = "Il Medico", text = "Si allontana, si fascia, torna come nuovo.", weak = "Non dargli spazio: se respira, guarisce. Stagli addosso.",
		temper = &"soldato", tall = [1.0, 1.03], kg = [76, 84], add = [1, 3, 3, 2], muscle = [0.35, 0.45], fat = [0.15, 0.25], greed = 0.4, wits = 0.9, moves = [[0, 1, 4], [0, 0, 1], [6, 1]], quirk = &"medic", beard = 4, hair = 3},
	{id = &"attore", title = "L'Attore", text = "Muore benissimo. L'ha fatto in tutti i teatri dell'impero.", weak = "Quando cade non festeggiare: si rialza sempre una volta.",
		temper = &"furbo", tall = [1.0, 1.03], kg = [76, 82], add = [2, 3, 2, 1], muscle = [0.6, 0.7], fat = [0.02, 0.08], greed = 0.6, wits = 0.85, moves = [[0, 2, 3], [4, 1, 2], [0, 0, 3]], quirk = &"actor", hair = 6, beard = 3},
	{id = &"poeta", title = "Il Poeta", text = "Ti dedica dei versi mentre ti spacca le costole.", weak = "Parla per distrarti: guarda le mani, non ascoltare.",
		temper = &"danzatore", tall = [1.0, 1.03], kg = [72, 78], add = [2, 3, 3, 1], muscle = [0.3, 0.4], fat = [-0.1, 0.0], greed = 0.5, wits = 0.9, moves = [[0, 1, 2], [6, 1, 3], [0, 4, 2, 1]], quirk = &"talker", hair = 6, beard = 4},
	{id = &"becchino", title = "Il Becchino", text = "Ti ha già preso le misure. Letteralmente.", weak = "È paziente ma lento: lavoragli le gambe con i calci bassi.",
		temper = &"fortezza", tall = [1.08, 1.11], kg = [92, 98], add = [4, 0, 3, 3], muscle = [0.6, 0.7], fat = [0.05, 0.12], greed = 0.2, wits = 0.75, moves = [[1, 4], [5, 1, 2], [3, 1]], quirk = &"talker", skin = 5, hair = 5, beard = 2, hair_color = 0, soft = "legs"},
	{id = &"nobile", title = "Il Nobile", text = "Combatte per noia. Non si è mai sporcato, finora.", weak = "Colpirlo lo offende, e offeso è un'altra persona: tieniti pronto.",
		temper = &"maestro", tall = [1.02, 1.05], kg = [80, 86], add = [2, 3, 1, 0], muscle = [0.65, 0.75], fat = [0.05, 0.1], greed = 0.2, wits = 0.7, moves = [[0, 0, 1], [0, 1, 2, 3], [1, 2, 4]], quirk = &"noble", hair = 3, hair_color = 5, beard = 0, bottom_color = 7}]

## Every fifth man.
const GIANTS: Array[Dictionary] = [
	{id = &"gigante", title = "Il Gigante", text = "Lo tenevano sotto terra. Hanno dovuto alzare il cancello.", weak = "Non farti trovare fermo. Pancia, pancia, pancia.",
		temper = &"picchiatore", tall = [1.15, 1.15], kg = [140, 146], add = [4, -2, 1, 5], muscle = [1.25, 1.35], fat = [0.3, 0.4], greed = 0.2, wits = 0.35, moves = [[1, 2], [5, 1]], soft = "body"},
	{id = &"bestia", title = "La Bestia", text = "Enorme, e corre.", weak = "Dopo ogni assalto respira: è l'unico momento.",
		temper = &"furia", tall = [1.12, 1.12], kg = [122, 128], add = [3, 3, -1, 3], muscle = [1.3, 1.4], fat = [0.0, 0.05], greed = 0.7, wits = 0.7, moves = [[2, 2, 4, 3], [1, 2, 1], [6, 2, 3]]},
	{id = &"colosso", title = "Il Colosso", text = "Centosessanta chili. La sabbia trema quando cammina.", weak = "La testa è lontana, ma è l'unica cosa che sente.",
		temper = &"fortezza", tall = [1.14, 1.14], kg = [156, 162], add = [5, -3, 0, 7], muscle = [1.2, 1.3], fat = [1.1, 1.2], greed = 0.1, wits = 0.45, moves = [[4, 2], [3, 1, 2]], soft = "head", hard = "body"},
	{id = &"invitto", title = "L'Invitto", text = "Quaranta uomini, nessuna sconfitta. Fa tutto, e lo fa bene.", weak = "Nessuno l'ha mai trovato.",
		temper = &"maestro", tall = [1.08, 1.08], kg = [104, 108], add = [4, 4, 4, 4], muscle = [1.0, 1.0], fat = [0.02, 0.04], greed = 0.9, wits = 1.0, moves = [[0, 1, 2, 3], [6, 1, 4, 2], [0, 4, 3, 2], [1, 7]]},
	{id = &"montagna", title = "La Montagna", text = "Centottanta chili. Quando cade se ne accorge tutta Roma.", weak = "È senza fiato dopo ogni serie: colpiscilo in faccia lì.",
		temper = &"fortezza", tall = [1.13, 1.13], kg = [174, 182], add = [6, -2, 0, 8], muscle = [1.0, 1.1], fat = [1.35, 1.45], greed = 0.1, wits = 0.55, moves = [[4, 2, 3], [5, 1, 2]], neck = 1.0, soft = "head", hard = "body"},
	{id = &"titano", title = "Il Titano", text = "Scolpito nella pietra, e sa anche pensare.", weak = "Un attimo dopo la sua ultima mossa: solo lì.",
		temper = &"maestro", tall = [1.12, 1.12], kg = [126, 132], add = [5, 3, 3, 5], muscle = [1.45, 1.55], fat = [0.0, 0.03], greed = 0.5, wits = 0.9, moves = [[0, 1, 2, 3], [1, 4, 2], [5, 1, 2]], upper = [0.3, 0.4], neck = 0.6},
	{id = &"boia", title = "Il Boia", text = "Non parla mai. Conta i passi che ti restano.", weak = "È lento a girarsi: esci dall'angolo e colpisci.",
		temper = &"picchiatore", tall = [1.14, 1.14], kg = [134, 140], add = [7, 0, 1, 4], muscle = [1.25, 1.35], fat = [0.3, 0.4], greed = 0.4, wits = 0.75, moves = [[1, 2, 1], [6, 1, 3], [4, 2, 2, 3]], limbs = [1.0, 1.0, 1.3, 1.3], hair = 5, beard = 0, neck = 0.8, soft = "legs"},
	{id = &"re", title = "Il Re della sabbia", text = "Cento uomini. Ha smesso di contarli lui, non loro.", weak = "Se lo trovi, dillo agli altri.",
		temper = &"maestro", tall = [1.09, 1.09], kg = [108, 114], add = [6, 6, 6, 6], muscle = [1.25, 1.35], fat = [0.0, 0.04], greed = 0.9, wits = 1.0, moves = [[0, 1, 2, 3], [6, 1, 4, 2], [0, 4, 3, 2, 1], [5, 7, 1]], beard = 2, hair = 3},
	{id = &"minotauro", title = "Il Minotauro", text = "Collo, corna di capelli e nessuna pietà. Carica e non si ferma.", weak = "Fallo sbattere: spostati all'ultimo e il muro lavora per te.",
		temper = &"furia", tall = [1.13, 1.13], kg = [140, 148], add = [6, 2, 1, 5], muscle = [1.35, 1.45], fat = [0.15, 0.25], greed = 0.3, wits = 0.6, moves = [[5, 2, 2], [4, 2, 3], [5, 5, 1]], upper = [0.8, 0.9], neck = 1.0, hair = 2, beard = 2, big_head = 0.35, limbs = [1.0, 1.0, 1.4, 1.4]},
	{id = &"golem", title = "Il Golem", text = "Dicono che l'abbiano fatto col fango. Non sente, non parla, non arretra.", weak = "È il più lento di tutti: due colpi e via, due colpi e via.",
		temper = &"fortezza", tall = [1.16, 1.16], kg = [166, 174], add = [7, -4, 6, 9], muscle = [1.5, 1.6], fat = [0.45, 0.55], greed = 0.0, wits = 0.5, moves = [[1, 2], [4, 3], [5, 1]], quirk = &"monk", neck = 1.0, skin = 6, hair = 5, beard = 0, soft = "legs"}]

const NAMES: Array[String] = ["Brenno", "Ostio", "Ursio", "Tarasio", "Gemino", "Vibio", "Cassio", "Ingo", "Sabino", "Elio", "Mauro", "Severo",
	"Atta", "Balbo", "Corvo", "Dace", "Egnazio", "Fulvo", "Gallo", "Irzio", "Labeo", "Mirone", "Nerva", "Orco", "Pirro", "Quinto", "Rufo", "Silo", "Tullo", "Varo", "Zeno", "Burro", "Crasto", "Dromo", "Fero", "Galba", "Lupo", "Murena", "Nasica", "Scauro",
	"Aquilio", "Barea", "Cinna", "Dorso", "Ebuzio", "Flacco", "Glauco", "Ilario", "Kroto", "Lurco", "Milone", "Norbano", "Otone", "Pansa", "Regolo", "Strabo", "Tigrane", "Ulpio", "Vopisco", "Zoilo"]

## What can be asked of the gods between one man and the next.
## most: how many of the same can add up. next: it only lasts for the next man. heal: it is
## offered when he needs it, and then always. What each one does is in Story.arm.
const GIFTS := {
	"medico": {name = "Il medico dell'arena", text = "Stavi morendo: torni quasi come nuovo", heal = true},
	"ristoro": {name = "Acqua e bende", text = "Riprendi quasi metà della vita", heal = true},
	"pugni": {name = "Nocche di pietra", text = "Potenza +1", stat = 0},
	"gambe": {name = "Mani svelte", text = "Velocità +1", stat = 1},
	"polmoni": {name = "Polmoni di ferro", text = "Fiato +1", stat = 2},
	"pelle": {name = "Pelle dura", text = "Resistenza +1", stat = 3},
	"folla": {name = "La folla ti ama", text = "Ti lanciano qualcosa un po' più spesso", most = 2},
	"sangue": {name = "Sete di sangue", text = "Quando fai sanguinare, un po' di vita torna a te", most = 3},
	"occhio": {name = "Occhio di falco", text = "Dopo una schivata hai più tempo per colpire", most = 3},
	"furore": {name = "Furore", text = "Quando stai per morire colpisci più forte", most = 2},
	"radici": {name = "Radici", text = "I suoi colpi ti spostano meno", most = 2},
	"carne": {name = "Carne buona", text = "Tra un uomo e l'altro guarisci di più", most = 3},
	"ancora": {name = "Non ancora", text = "Una volta sola: invece di morire resti in piedi", most = 1},
	"diretto": {name = "Pugno pulito", text = "I diretti veloci fanno più male", most = 3},
	"catapulta": {name = "Braccio di catapulta", text = "I colpi caricati fanno più male", most = 3},
	"montante": {name = "Montante d'oro", text = "Il montante fa più male", most = 3},
	"fegato": {name = "Cercafegato", text = "I pugni al corpo fanno più male", most = 3},
	"mulo": {name = "Calcio di mulo", text = "I calci fanno più male", most = 3},
	"serie": {name = "Mano calda", text = "Ogni colpo di una serie pesa più di quello prima", most = 2},
	"grazia": {name = "Colpo di grazia", text = "Chi è quasi finito, lo finisci prima", most = 2},
	"vendetta": {name = "Vendetta", text = "Dopo un brutto colpo, per due secondi picchi più forte", most = 2},
	"mento": {name = "Mento di granito", text = "I pugni in testa ti fanno meno male", most = 3},
	"costato": {name = "Costato di ferro", text = "I colpi al corpo ti fanno meno male", most = 3},
	"stinchi": {name = "Stinchi duri", text = "I calci alle gambe quasi non li senti", most = 2},
	"cicatrice": {name = "Vecchia cicatrice", text = "Quando stai per morire incassi meglio", most = 2},
	"passo": {name = "Piede leggero", text = "Schivare costa meno fiato", most = 2},
	"braccia": {name = "Braccia instancabili", text = "Pugni e calci costano meno fiato", most = 3},
	"muro": {name = "Amico del muro", text = "Contro il muro lui si fa più male, tu meno", most = 2},
	"presa": {name = "Mano ferma", text = "Armi e sassi durano di più, se li hai tu", most = 2},
	"nome": {name = "Un nome che pesa", text = "Entrano già spaventati, con un po' meno vita", most = 3},
	"vino": {name = "Vino forte", text = "Solo contro il prossimo: colpi più pesanti", next = true},
	"favore": {name = "Favore del popolo", text = "Solo contro il prossimo: ti lanciano di sicuro qualcosa", next = true},
	"fasce": {name = "Fasce strette", text = "Solo contro il prossimo: ogni colpo ti fa meno male", next = true},
	"sabbia": {name = "Sabbia negli occhi", text = "Solo contro il prossimo: comincia mezzo accecato", next = true},
	"anfora": {name = "Un'anfora per lui", text = "Solo contro il prossimo: arriva ubriaco", next = true},
	"notte": {name = "Una notte intera", text = "Solo contro il prossimo: il fiato torna molto prima", next = true},
	"scommessa": {name = "Scommessa", text = "Solo contro il prossimo: più male a lui, un po' anche a te", next = true}}
const CHOICES := 4
const DYING := 50.0                ## Life with which a man needs a surgeon...
const HURT := 80.0                 ## ...and with which he needs water.
const TOP_STAT := 14


static func is_giant(depth: int) -> bool:
	return depth % 5 == 4


## The man who waits after `depth` victories. Same run, same man.
static func foe(depth: int, run_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, depth, "chi"])
	var kind := _kind(depth, run_seed)
	var grown := 3.0 + depth * 0.52
	var stats := []
	for i in 4:
		stats.append(clampi(roundi(minf(grown, 9.0) + kind.add[i] * lerpf(0.75, 1.0, minf(depth / 6.0, 1.0)) + rng.randf_range(-0.6, 0.6)), 1, 14))
	var look := {skin = rng.randi() % Build.SKINS_TO_CHOOSE, hair = [0, 0, 1, 1, 2, 3, 4, 5, 6, 8][rng.randi() % 10], hair_color = [0, 0, 1, 1, 2, 3, 5, 6][rng.randi() % 8], beard = rng.randi() % 5,
		muscle = rng.randf_range(kind.muscle[0], kind.muscle[1]), fat = rng.randf_range(kind.fat[0], kind.fat[1]),
		jaw = rng.randf_range(-0.2, 1.0), nose = rng.randf_range(-0.8, 1.0), brow = rng.randf_range(0.0, 1.0), bottom_color = [0, 2, 3, 4, 5, 6, 7, 9, 11][rng.randi() % 9]}
	look.upper = rng.randf_range(kind.upper[0], kind.upper[1]) if kind.has("upper") else rng.randf_range(-0.25, 0.25)
	look.neck = kind.get("neck", rng.randf_range(-0.3, 0.3))
	look.arm_l = kind.get("arm_l", 0.0)
	look.arm_r = kind.get("arm_r", 0.0)
	look.head = kind.get("big_head", 0.0)
	for key in ["hair", "hair_color", "beard", "skin", "sash", "bottom_color"]:
		if kind.has(key):
			look[key] = kind[key]
	var who: Dictionary = kind.duplicate(true)
	who.merge({name = NAMES[(posmod(run_seed, 97) + depth * 7) % NAMES.size()], stats = stats, look = look, level = roundi(1.0 + depth * 2.6 + kind.wits * minf(depth, 4.0)),
		wits = clampf(kind.wits * lerpf(0.35, 1.0, minf(depth / 3.0, 1.0)) + 0.10 + depth * 0.02, 0.0, 1.0),
		tall = rng.randf_range(kind.tall[0], kind.tall[1]), kg = roundi(rng.randf_range(kind.kg[0], kind.kg[1]))}, true)
	return who


static func _kind(depth: int, run_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	if is_giant(depth):
		return GIANTS[depth / 5 % GIANTS.size()]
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


## Would one more of this still be worth something?
static func useful(id: String, gifts: Array, stats: Array) -> bool:
	var it: Dictionary = GIFTS[id]
	if it.has("stat"):
		return stats.is_empty() or int(stats[it.stat]) + gifts.count(id) < TOP_STAT
	return gifts.count(id) < int(it.get("most", 999))


## Four different gifts to choose from after a victory, none of them wasted. Whoever is
## dying always finds first the one that saves him; whoever is only hurt, water.
static func offers(depth: int, run_seed: int, health: float, gifts := [], stats := []) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, depth, "doni"])
	var lasting := GIFTS.keys().filter(func(id: String) -> bool: return useful(id, gifts, stats) and not GIFTS[id].has("heal") and not GIFTS[id].has("next"))
	var brief := GIFTS.keys().filter(func(id: String) -> bool: return GIFTS[id].has("next"))
	var out := []
	if health < DYING:
		out.append("medico")
	elif health < HURT:
		out.append("ristoro")
	# One that burns quickly, the others for life, as long as there are any left to want.
	if rng.randf() < 0.55:
		out.append(brief.pop_at(rng.randi() % brief.size()))
	while out.size() < CHOICES:
		var from: Array = lasting if lasting.size() else brief
		out.append(from.pop_at(rng.randi() % from.size()))
	return out


static func profile(e: Dictionary) -> BodyProfile:
	var p := Roster.profile(e, e.stats)
	if e.has("limbs"):
		for i in 4:
			p.limbs[i] = e.limbs[i]
	return p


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
