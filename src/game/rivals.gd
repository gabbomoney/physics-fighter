class_name Rivals
extends RefCounted
## The people a career runs into. Those of the street, of the straw and of the cold are made
## by hand, one by one; the leagues fill their ladders with men of their own country, each
## built on a different kind of body.

## where: strada, messico, russia, a league, or "rivale" (one for each story, see Saga).
## boss: who has to be beaten to leave that place. extra: levels above what the place asks.
const PEOPLE: Array[Dictionary] = [
	# --- The street
	{id = "mollica", where = "strada", name = "Ivo Mollica", nick = "Il Fornaio", temper = &"martello", stats = [6, 3, 5, 7], tall = 0.95, kg = 101, bio = "Impasta duecento chili a notte. Tu sei il duecentouno.", hello = "Fai presto, che ho il pane in forno.",
		look = {skin = 0, hair = 5, hair_color = 1, beard = 3, muscle = 0.55, fat = 1.10, neck = 0.6, nose = 0.7, top = 1, top_color = 8, bottom = 1, bottom_color = 6, hands = 2}},
	{id = "scheggia", where = "strada", name = "Nino Scheggia", nick = "Due Euro", temper = &"zanzara", stats = [3, 9, 8, 3], tall = 0.97, kg = 57, bio = "Vende accendini e scappa dai conti. Non si è mai fermato in vita sua.", hello = "Ti faccio lo sconto se cadi subito.",
		look = {skin = 2, hair = 4, hair_color = 0, muscle = 0.12, fat = 0.0, neck = -0.8, jaw = -0.8, nose = 0.4, top = 1, top_color = 10, bottom = 2, bottom_color = 11, hands = 2, barefoot = false, shoes = 8}},
	{id = "vanni", where = "strada", name = "Zio Vanni", nick = "Novantadue Incontri", temper = &"volpe", stats = [5, 5, 4, 6], tall = 0.98, kg = 74, bio = "Sessantun anni, naso rotto sette volte. Dicono che non sia mai andato giù, solo a dormire.", hello = "Ai miei tempi si salutava. Buonasera.",
		look = {skin = 0, hair = 3, hair_color = 4, beard = 3, muscle = 0.45, fat = 0.30, nose = 1.0, jaw = 0.3, brow = 0.8, top = 1, top_color = 1, bottom = 1, bottom_color = 0, hands = 3, glove_color = 1, barefoot = false, shoes = 0, scars = 1}},
	{id = "cemento", where = "strada", name = "Ruggero Cemento", nick = "Primo Livello", temper = &"bombardiere", stats = [9, 3, 4, 7], tall = 1.02, kg = 94, bio = "Muratore. Carica il destro come una betoniera e lo scarica una volta sola.", hello = "Io butto giù muri. Tu sei più magro.",
		look = {skin = 1, hair = 1, hair_color = 0, beard = 1, muscle = 0.85, fat = 0.35, upper = 0.9, neck = 0.6, jaw = 0.7, arm_r = 0.45, bottom = 1, bottom_color = 3, hands = 2, barefoot = false, shoes = 5}},
	{id = "vespa", where = "strada", name = "Toni Vespa", nick = "Marmitta Bucata", temper = &"gallo", stats = [6, 8, 4, 4], tall = 1.00, kg = 68, bio = "Tre secondi di fuoco e poi fumo. Il problema sono i tre secondi.", hello = "Tieniti la testa, parto!",
		look = {skin = 0, hair = 2, hair_color = 3, muscle = 0.45, fat = 0.0, nose = -0.3, jaw = -0.2, tattoo = 2, studs = true, bottom = 1, bottom_color = 2, hands = 3, glove_color = 0, barefoot = false, shoes = 0}},
	{id = "samir", where = "strada", name = "Samir Duepassi", nick = "La Fermata", temper = &"danzatore", stats = [5, 8, 7, 4], tall = 1.04, kg = 72, bio = "Balla alla fermata della metro. Chi si avvicina troppo diventa parte dello spettacolo.", hello = "Senti la musica? No? Peggio per te.",
		look = {skin = 3, hair = 8, hair_color = 0, muscle = 0.50, fat = 0.0, upper = -0.4, bottom = 2, bottom_color = 7, sash = 5, hands = 2}},
	{id = "berto", where = "strada", name = "Berto Portone", nick = "Il Buttafuori", temper = &"fortezza", stats = [7, 2, 5, 9], tall = 1.10, kg = 124, bio = "Tiene la porta del Bar Lupo da quindici anni. Nessuno è mai passato gratis.", hello = "Non sei in lista.",
		look = {skin = 4, hair = 5, beard = 4, muscle = 0.95, fat = 0.55, neck = 0.9, jaw = 0.6, brow = 0.7, top = 1, top_color = 0, bottom = 1, bottom_color = 0, hands = 0, glove_color = 0, barefoot = false, shoes = 0}},
	{id = "kekko", where = "strada", name = "Kekko Filo", nick = "L'Antenna", temper = &"cecchino", stats = [4, 7, 6, 3], tall = 1.13, kg = 73, bio = "Due metri di gomiti. Da lontano ti raggiunge, da vicino non sa dove metterli.", hello = "Resta lì. Ti prendo da qui.",
		look = {skin = 0, hair = 7, hair_color = 5, muscle = 0.10, fat = 0.0, neck = -1.0, jaw = -0.5, nose = 1.0, upper = -0.5, bottom_color = 4, hands = 1, glove_color = 5, barefoot = false, shoes = 9}},
	{id = "lupo", where = "strada", boss = true, extra = 3, name = "Bruno Lupo", nick = "Il Padrone del Bar", temper = &"picchiatore", stats = [9, 5, 6, 8], tall = 1.05, kg = 116, bio = "Il vicolo è suo. Il bar è suo. Anche i soldi che hai vinto fin qui, secondo lui.", hello = "Nel mio vicolo si paga l'affitto.",
		look = {skin = 1, hair = 0, hair_color = 0, beard = 2, muscle = 1.10, fat = 0.40, neck = 0.9, jaw = 0.9, brow = 1.0, tattoo = 2, marks = 3, scars = 2, bottom = 1, bottom_color = 0, hands = 3, glove_color = 0, barefoot = false, shoes = 0}},
	# --- Mexico
	{id = "chuy", where = "messico", name = "Chuy Navaja", nick = "Gallo Rojo", temper = &"gallo", stats = [7, 10, 5, 4], tall = 0.93, kg = 59, bio = "Alleva galli da combattimento. Ha imparato tutto da loro.", hello = "¡Órale! Canto io per primo.",
		look = {skin = 2, hair = 2, hair_color = 3, muscle = 0.60, fat = 0.0, nose = 0.6, neck = -0.2, tattoo = 1, bottom_color = 10, bottom_accent = 5, hands = 3, glove_color = 10}},
	{id = "hueso", where = "messico", name = "Máscara de Hueso", nick = "Il Teschio", temper = &"luchador", stats = [7, 7, 6, 7], tall = 1.03, kg = 92, bio = "Nessuno gli ha mai visto la faccia. Nemmeno sua madre, dice lui.", hello = "Sotto la maschera c'è un'altra maschera.",
		look = {skin = 2, hair = 5, muscle = 1.05, fat = 0.15, upper = 0.4, mask = 2, mask_color = 1, mask_trim = 0, bottom = 1, bottom_color = 0, bottom_accent = 1, hands = 2, barefoot = false, shoes = 1}},
	{id = "quemado", where = "messico", name = "Toro Quemado", nick = "Collo di Bue", temper = &"orso", stats = [9, 3, 5, 9], tall = 1.02, kg = 134, bio = "Solleva vitelli per scaldarsi. Un incendio gli ha bruciato la stalla, lui è rimasto dentro a finire la cena.", hello = "Mi hanno marchiato più a fondo di così.",
		look = {skin = 3, hair = 0, beard = 3, muscle = 1.20, fat = 0.65, neck = 1.0, upper = 0.6, jaw = 1.0, brow = 1.0, scars = 3, bottom = 1, bottom_color = 6, hands = 2}},
	{id = "chilo", where = "messico", name = "Don Chilo", nick = "Il Maestro della Polvere", temper = &"volpe", stats = [6, 5, 5, 7], tall = 0.92, kg = 66, bio = "Ha allenato metà del Palenque e steso l'altra metà. Si muove di dieci centimetri, bastano.", hello = "Piano, hijo. La polvere ha memoria.",
		look = {skin = 2, hair = 3, hair_color = 4, beard = 3, muscle = 0.40, fat = 0.15, nose = 0.8, brow = 0.6, top = 1, top_color = 1, bottom = 2, bottom_color = 1, sash = 2, hands = 3, glove_color = 1}},
	{id = "relampago", where = "messico", name = "Relámpago Azul", nick = "L'Acrobata", temper = &"luchador", stats = [6, 9, 7, 4], tall = 0.99, kg = 70, bio = "Volava in un circo. Poi il circo è fallito e lui ha continuato a volare.", hello = "Guardate tutti! Guardate ME!",
		look = {skin = 1, hair = 5, muscle = 0.70, fat = 0.0, upper = -0.3, mask = 1, mask_color = 3, mask_trim = 5, bottom = 1, bottom_color = 3, bottom_accent = 5, hands = 3, glove_color = 5, barefoot = false, shoes = 5}},
	{id = "ladrillo", where = "messico", name = "Pancho Ladrillo", nick = "Mattone", temper = &"bombardiere", stats = [10, 3, 4, 8], tall = 0.96, kg = 103, bio = "Ha un pugno solo. Finora ne è bastato uno.", hello = "Uno, dos... no, solo uno.",
		look = {skin = 3, hair = 1, hair_color = 0, beard = 1, muscle = 0.95, fat = 0.50, neck = 0.8, arm_l = -0.1, arm_r = 0.8, jaw = 0.8, bottom_color = 4, hands = 1, glove_color = 0}},
	{id = "guero", where = "messico", name = "Güero Sal", nick = "Gambe di Sale", temper = &"calciatore", stats = [7, 7, 7, 5], tall = 1.12, kg = 84, bio = "Biondo, lungo, scottato. Prende a calci tutto quello che il sole gli ha lasciato.", hello = "Occhio alle ginocchia, compadre.",
		look = {skin = 0, hair = 6, hair_color = 5, beard = 4, muscle = 0.45, fat = 0.0, upper = -0.9, neck = -0.4, bottom_color = 5, sash = 4, hands = 2}},
	{id = "gordo", where = "messico", name = "Gordo Feliz", nick = "Doppia Porzione", temper = &"fortezza", stats = [8, 2, 3, 11], tall = 1.00, kg = 158, bio = "Ride quando lo colpisci. Ride quando ti colpisce. È quello che fa paura.", hello = "Jajaja! Vieni qui, piccolino!",
		look = {skin = 2, hair = 1, hair_color = 0, beard = 4, muscle = 0.55, fat = 1.50, neck = 0.7, bottom_color = 2, sash = 5, hands = 0, glove_color = 10}},
	{id = "rayo", where = "messico", name = "Hermano Rayo", nick = "Il Convertito", temper = &"furia", stats = [8, 7, 4, 6], tall = 1.04, kg = 81, bio = "Prega prima, prega dopo. In mezzo no.", hello = "Che il Cielo ti riceva comodo.",
		look = {skin = 3, hair = 8, hair_color = 0, beard = 4, muscle = 0.85, fat = 0.05, tattoo = 2, marks = 3, chain = true, bottom = 2, bottom_color = 1, hands = 3, glove_color = 8}},
	{id = "patron", where = "messico", boss = true, extra = 4, name = "El Patrón", nick = "La Paglia è Sua", temper = &"maestro", stats = [9, 8, 7, 9], tall = 1.06, kg = 107, bio = "Ha costruito la gabbia con le sue mani e non ha mai perso lì dentro. Chi vince contro di lui può andarsene con i soldi. Chi perde resta a spazzare.", hello = "Benvenuto a casa mia. Pulisciti i piedi.",
		look = {skin = 2, hair = 5, muscle = 1.20, fat = 0.15, upper = 0.5, neck = 0.6, mask = 3, mask_color = 0, mask_trim = 5, scars = 3, bottom = 1, bottom_color = 0, bottom_accent = 5, hands = 1, glove_color = 5, barefoot = false, shoes = 5}},
	# --- Russia
	{id = "gvozd", where = "russia", name = "Vadim Gvozd", nick = "Il Chiodo", temper = &"zanzara", stats = [5, 9, 8, 5], tall = 1.00, kg = 66, bio = "Marinaio in congedo forzato. Punge finché non smetti di sentire freddo.", hello = "Una puntura. Non fa male. All'inizio.",
		look = {skin = 5, hair = 0, hair_color = 5, muscle = 0.50, fat = 0.0, neck = -0.3, nose = 0.5, top = 1, top_color = 8, top_accent = 11, bottom = 1, bottom_color = 11, hands = 3, glove_color = 6, barefoot = false, shoes = 0}},
	{id = "medved", where = "russia", name = "Boris Medved", nick = "L'Orso di Arcangelo", temper = &"orso", stats = [10, 3, 5, 11], tall = 1.17, kg = 168, bio = "Lo hanno trovato nel bosco, dicono. Dicono anche che l'orso abbia chiesto scusa.", hello = "Abbraccio. Piccolo abbraccio.",
		look = {skin = 5, hair = 4, hair_color = 1, beard = 2, muscle = 1.25, fat = 0.85, neck = 1.0, upper = 0.4, jaw = 0.8, brow = 1.0, bottom = 1, bottom_color = 4, hands = 2, barefoot = false, shoes = 0}},
	{id = "stal", where = "russia", name = "Oleg Stal", nick = "Acciaio Numero Sei", temper = &"macchina", stats = [8, 6, 10, 8], tall = 1.05, kg = 99, bio = "Turno di dodici ore in fonderia, poi viene qui a rilassarsi.", hello = "Inizio turno.",
		look = {skin = 0, hair = 0, hair_color = 1, muscle = 1.15, fat = 0.0, tone = 0.9, jaw = 1.0, brow = 0.9, neck = 0.6, marks = 1, bottom_color = 6, hands = 2, barefoot = false, shoes = 6}},
	{id = "kapitan", where = "russia", name = "Jurij Kapitan", nick = "Il Capitano", temper = &"lottatore", stats = [8, 6, 7, 8], tall = 1.00, kg = 88, bio = "Ha comandato un rompighiaccio. Rompe ancora, con meno burocrazia.", hello = "Ghiaccio sottile, ragazzo.",
		look = {skin = 0, hair = 3, hair_color = 4, beard = 2, muscle = 0.90, fat = 0.30, neck = 0.7, jaw = 0.5, top = 1, top_color = 8, top_accent = 3, bottom = 1, bottom_color = 0, hands = 1, glove_color = 0, barefoot = false, shoes = 0}},
	{id = "sneg", where = "russia", name = "Arkadij Sneg", nick = "Neve", temper = &"cecchino", stats = [6, 8, 8, 5], tall = 1.13, kg = 89, bio = "Bianco come il muro, freddo come il pavimento. Non lo senti arrivare, lo senti passare.", hello = "...",
		look = {skin = 5, hair = 3, hair_color = 4, muscle = 0.60, fat = 0.0, neck = -0.3, jaw = -0.3, brow = 0.4, bottom_color = 8, bottom_accent = 3, hands = 1, glove_color = 8}},
	{id = "ded", where = "russia", name = "Nikolaj Ded", nick = "Il Nonno", temper = &"volpe", stats = [8, 4, 6, 9], tall = 1.01, kg = 98, bio = "Settant'anni. Fa il bagno nel fiume a gennaio e spacca la legna senza ascia.", hello = "Copriti, che prendi freddo.",
		look = {skin = 0, hair = 5, beard = 2, hair_color = 4, muscle = 0.95, fat = 0.30, neck = 0.8, nose = 0.7, brow = 1.0, scars = 2, marks = 1, bottom = 1, bottom_color = 6, hands = 2, barefoot = true}},
	{id = "utjug", where = "russia", name = "Griša Utjug", nick = "Ferro da Stiro", temper = &"martello", stats = [9, 3, 6, 10], tall = 1.04, kg = 148, bio = "Ti viene addosso e ti stira. Piega dopo piega, partendo dalla pancia.", hello = "Tu, camicia. Io, ferro.",
		look = {skin = 1, hair = 0, hair_color = 0, beard = 1, muscle = 0.80, fat = 1.15, neck = 1.0, jaw = 0.4, chain = true, marks = 3, bottom = 1, bottom_color = 3, bottom_accent = 8, hands = 2, barefoot = false, shoes = 8}},
	{id = "volk", where = "russia", name = "Ruslan Volk", nick = "Lupo Grigio", temper = &"furia", stats = [8, 8, 5, 6], tall = 1.02, kg = 80, bio = "Ogni cicatrice ha un nome. Sta cercando dove scrivere il tuo.", hello = "Il branco stasera sono io.",
		look = {skin = 1, hair = 2, hair_color = 4, beard = 2, muscle = 0.95, fat = 0.0, neck = 0.3, brow = 1.0, tattoo = 2, marks = 1, scars = 3, bottom_color = 6, hands = 3, glove_color = 0}},
	{id = "kolja", where = "russia", name = "Kolja Dva Metra", nick = "Due Metri e Venti", temper = &"picchiatore", stats = [10, 4, 5, 8], tall = 1.23, kg = 159, bio = "Cambia le lampadine del porto senza scala. Quando cade, il porto chiude per mezz'ora.", hello = "Parla più su.",
		look = {skin = 0, hair = 1, hair_color = 5, muscle = 0.95, fat = 0.30, neck = 0.3, jaw = 1.0, brow = 0.6, head = 0.12, bottom = 1, bottom_color = 11, hands = 1, glove_color = 10, barefoot = false, shoes = 0}},
	{id = "zar", where = "russia", boss = true, extra = 4, name = "Ivan Zar Morozov", nick = "Lo Zar del Deposito", temper = &"orso", stats = [11, 6, 8, 10], tall = 1.15, kg = 149, bio = "Decide lui quando si accendono i fuochi e quando si spengono. Quarantuno uomini hanno provato a prendergli il posto. Il porto è pieno di gente che zoppica.", hello = "Il trentanovesimo piangeva. Tu?",
		look = {skin = 5, hair = 0, hair_color = 4, beard = 2, muscle = 1.40, fat = 0.15, neck = 1.0, upper = 0.6, jaw = 1.0, brow = 1.0, marks = 2, scars = 3, bottom = 1, bottom_color = 0, bottom_accent = 10, hands = 3, glove_color = 0, barefoot = false, shoes = 0}},
	# --- Champions: three for each league, light, middle, heavy
	{id = "rasoir", where = "europa", weight = 0, name = "Émile Rasoir", nick = "Le Fil", temper = &"attendista", stats = [7, 11, 9, 6], tall = 1.02, kg = 69, bio = "Ha chiuso undici incontri senza un livido. Si pettina tra un round e l'altro.", hello = "Dopo di lei, monsieur.",
		look = {skin = 0, hair = 3, hair_color = 1, beard = 3, muscle = 0.55, fat = 0.0, tone = 1.0, bottom_color = 11, bottom_accent = 8, hands = 0, glove_color = 3, barefoot = false, shoes = 8}},
	{id = "wolff", where = "europa", weight = 1, name = "Kaspar Wolff", nick = "Der Ingenieur", temper = &"maestro", stats = [9, 8, 9, 8], tall = 1.05, kg = 84, bio = "Disegna l'incontro la sera prima. Finora non ha mai dovuto cancellare.", hello = "Al terzo round cade a sinistra. Lei, intendo.",
		look = {skin = 0, hair = 1, hair_color = 5, muscle = 0.95, fat = 0.0, tone = 1.0, jaw = 0.7, brow = 0.4, bottom_color = 0, bottom_accent = 5, hands = 0, glove_color = 0, barefoot = false, shoes = 0}},
	{id = "ashby", where = "europa", weight = 2, name = "Lord Ashby", nick = "Il Conte", temper = &"soldato", stats = [10, 6, 8, 10], tall = 1.10, kg = 113, bio = "Titolo vero, castello finto, sinistro autentico.", hello = "Spero abbiate cenato.",
		look = {skin = 0, hair = 6, hair_color = 3, beard = 2, muscle = 1.15, fat = 0.25, neck = 0.6, jaw = 0.6, bottom_color = 4, bottom_accent = 1, hands = 0, glove_color = 2, barefoot = false, shoes = 1}},
	{id = "espina", where = "azteca", weight = 0, name = "Chava Espina", nick = "La Spina", temper = &"martello", stats = [8, 9, 11, 8], tall = 0.95, kg = 68, bio = "Dieci figli, dieci titoli. Ogni volta che torna a casa ne vuole un altro.", hello = "Al fegato, hermano. Sempre al fegato.",
		look = {skin = 2, hair = 1, hair_color = 0, beard = 3, muscle = 0.75, fat = 0.0, tone = 0.9, tattoo = 1, bottom_color = 4, bottom_accent = 10, hands = 0, glove_color = 10, barefoot = false, shoes = 4}},
	{id = "obregon", where = "azteca", weight = 1, name = "Rey Obregón", nick = "Il Re Senza Corona", temper = &"furia", stats = [10, 8, 7, 8], tall = 1.01, kg = 83, bio = "Quarantamila persone cantano il suo nome. Lui combatte per non sentire cosa cantano di altro.", hello = "Senti che bel rumore fanno? È per me.",
		look = {skin = 3, hair = 6, hair_color = 0, beard = 4, muscle = 1.0, fat = 0.05, tattoo = 2, marks = 3, chain = true, bottom_color = 5, bottom_accent = 0, hands = 0, glove_color = 5, barefoot = false, shoes = 5}},
	{id = "tlaloc", where = "azteca", weight = 2, name = "Tláloc Vargas", nick = "Temporale", temper = &"bombardiere", stats = [12, 5, 6, 9], tall = 1.04, kg = 118, bio = "Quando carica il destro in arena si sente il tuono. È l'impianto audio, ma funziona.", hello = "Porti l'ombrello?",
		look = {skin = 3, hair = 8, hair_color = 0, muscle = 1.20, fat = 0.45, neck = 0.9, upper = 0.7, arm_r = 0.4, marks = 2, bottom_color = 3, bottom_accent = 5, hands = 0, glove_color = 3, barefoot = false, shoes = 3}},
	{id = "tsubame", where = "sol", weight = 0, name = "Ren Tsubame", nick = "La Rondine", temper = &"danzatore", stats = [8, 11, 10, 5], tall = 0.96, kg = 61, bio = "Combatte senza peso con chiunque. Ha battuto uomini tre volte più larghi restando in aria.", hello = "Con permesso.",
		look = {skin = 1, hair = 7, hair_color = 0, muscle = 0.60, fat = 0.0, tone = 1.0, upper = -0.4, bottom = 2, bottom_color = 8, sash = 10, hands = 3, glove_color = 8}},
	{id = "arashi", where = "sol", weight = 1, name = "Kenji Arashi", nick = "La Tempesta Calma", temper = &"attendista", stats = [9, 10, 9, 7], tall = 1.00, kg = 80, bio = "Ha fatto un inchino a tutti quelli che ha steso. Ha mal di schiena.", hello = "Onorato. Mi scuso in anticipo.",
		look = {skin = 1, hair = 3, hair_color = 0, beard = 4, muscle = 0.95, fat = 0.0, tone = 1.0, marks = 2, bottom_color = 0, bottom_accent = 10, hands = 1, glove_color = 10}},
	{id = "yama", where = "sol", weight = 2, name = "Daisuke Yama", nick = "La Montagna", temper = &"orso", stats = [11, 4, 6, 12], tall = 1.09, kg = 176, bio = "Ex lottatore di sumo. Mangia per quattro, spinge per nove.", hello = "Fuori dal cerchio, prego.",
		look = {skin = 1, hair = 3, hair_color = 0, muscle = 1.10, fat = 1.40, neck = 1.0, bottom_color = 11, sash = 10, hands = 2}},
	{id = "kinzal", where = "bogatyr", weight = 0, name = "Timur Kinzhal", nick = "Il Pugnale", temper = &"lottatore", stats = [9, 9, 9, 8], tall = 0.97, kg = 70, bio = "Scende dalle montagne solo per difendere la cintura. Poi risale, a piedi.", hello = "Sono qui. Fai in fretta.",
		look = {skin = 1, hair = 1, hair_color = 0, beard = 2, muscle = 0.90, fat = 0.0, neck = 0.6, brow = 0.8, bottom_color = 2, bottom_accent = 1, hands = 1, glove_color = 0}},
	{id = "bezdna", where = "bogatyr", weight = 1, name = "Anton Bezdna", nick = "L'Abisso", temper = &"macchina", stats = [10, 8, 12, 9], tall = 1.03, kg = 84, bio = "Non ha mai cambiato espressione. Il medico dice che sta bene, ma lo dice da lontano.", hello = "Dodici. Undici. Dieci.",
		look = {skin = 5, hair = 0, hair_color = 5, muscle = 1.10, fat = 0.0, tone = 1.0, jaw = 0.9, brow = 0.7, marks = 1, bottom_color = 0, bottom_accent = 6, hands = 1, glove_color = 6}},
	{id = "skala", where = "bogatyr", weight = 2, name = "Dobrynja Skala", nick = "La Roccia", temper = &"orso", stats = [12, 5, 8, 12], tall = 1.19, kg = 164, bio = "Tira i camion con i denti alla fiera del paese. Il paese ha smesso di vendere camion.", hello = "Io fermo. Tu rimbalzi.",
		look = {skin = 0, hair = 1, hair_color = 3, beard = 2, muscle = 1.45, fat = 0.40, neck = 1.0, upper = 0.5, jaw = 1.0, brow = 1.0, marks = 3, bottom_color = 10, bottom_accent = 5, hands = 1, glove_color = 0}},
	{id = "tyrell", where = "acl", weight = 0, name = "Tyrell Boone", nick = "Lightspeed", temper = &"fantasma", stats = [8, 12, 10, 6], tall = 1.03, kg = 70, bio = "Tre milioni di persone lo guardano allenarsi. Nessuno ha ancora capito come fa.", hello = "Sorridi, siamo in diretta.",
		look = {skin = 4, hair = 8, hair_color = 0, muscle = 0.75, fat = 0.0, tone = 1.0, tattoo = 2, studs = true, bottom_color = 8, bottom_accent = 5, hands = 1, glove_color = 8}},
	{id = "raines", where = "acl", weight = 1, name = "Cody Raines", nick = "Highway", temper = &"soldato", stats = [10, 9, 10, 9], tall = 1.04, kg = 84, bio = "Cresciuto in un camper, campione da nove anni. Il camper è ancora parcheggiato fuori.", hello = "Bella strada hai fatto. Finisce qui.",
		look = {skin = 0, hair = 6, hair_color = 7, beard = 2, muscle = 1.05, fat = 0.0, tone = 1.0, jaw = 0.8, marks = 3, tattoo = 1, bottom_color = 3, bottom_accent = 10, hands = 1, glove_color = 0}},
	{id = "monroe", where = "acl", weight = 2, name = "Big Daddy Monroe", nick = "Il Treno di Detroit", temper = &"picchiatore", stats = [12, 7, 7, 10], tall = 1.13, kg = 139, bio = "Entra nella gabbia per ultimo, esce per primo. In mezzo passano in media quarantadue secondi.", hello = "Tutti a bordo.",
		look = {skin = 4, hair = 5, beard = 2, muscle = 1.40, fat = 0.35, neck = 1.0, upper = 0.7, jaw = 0.8, brow = 0.8, chain = true, bottom_color = 2, bottom_accent = 5, hands = 1, glove_color = 5}},
	# --- One enemy for each story
	{id = "falco", where = "rivale", name = "Renzo Falco", nick = "Figlio di Papà", temper = &"attendista", stats = [7, 8, 7, 6], tall = 1.03, kg = 80, bio = "Palestra privata, tre allenatori, un autista. E purtroppo è bravo davvero.", hello = "Chi ha fatto entrare questo?",
		look = {skin = 0, hair = 3, hair_color = 5, muscle = 0.90, fat = 0.0, tone = 1.0, jaw = 0.3, nose = -0.4, bottom_color = 8, bottom_accent = 5, hands = 1, glove_color = 8, barefoot = false, shoes = 8}},
	{id = "cuervo", where = "rivale", name = "Santiago Cuervo", nick = "Il Corvo", temper = &"fantasma", stats = [7, 9, 7, 6], tall = 1.02, kg = 77, bio = "Dormiva nella stessa stalla. Una notte è sparito con i soldi di tutti e due.", hello = "Ti sono mancato, fratello?",
		look = {skin = 2, hair = 5, muscle = 0.80, fat = 0.0, tone = 0.9, mask = 3, mask_color = 0, mask_trim = 6, bottom = 1, bottom_color = 0, sash = 6, hands = 3, glove_color = 0, barefoot = true}},
	{id = "zub", where = "rivale", name = "Miron Zub", nick = "Dente d'Acciaio", temper = &"lottatore", stats = [8, 6, 8, 8], tall = 1.06, kg = 98, bio = "Capo turno al molo. Ti ha venduto lui il biglietto per la Russia. Di sola andata.", hello = "Il tuo contratto non è finito.",
		look = {skin = 5, hair = 2, hair_color = 0, beard = 1, muscle = 1.05, fat = 0.10, neck = 0.7, jaw = 0.9, brow = 0.8, marks = 2, scars = 2, bottom = 1, bottom_color = 6, hands = 3, glove_color = 0, barefoot = false, shoes = 0}},
	{id = "corona", where = "rivale", name = "Achille Corona", nick = "Il Compratore", temper = &"maestro", stats = [7, 7, 8, 7], tall = 1.04, kg = 86, bio = "Compra palestre e le trasforma in parcheggi. Combatte per hobby, e non ha mai perso niente in vita sua.", hello = "Quanto vuoi per restare a terra?",
		look = {skin = 1, hair = 3, hair_color = 0, beard = 4, muscle = 1.0, fat = 0.0, tone = 1.0, chain = true, bottom_color = 0, bottom_accent = 5, hands = 0, glove_color = 5, barefoot = false, shoes = 0}},
	{id = "kane", where = "rivale", name = "Victor Kane", nick = "L'Ultimo Pugno", temper = &"bombardiere", stats = [10, 5, 6, 9], tall = 1.07, kg = 103, bio = "Ventidue anni fa ha chiuso la carriera di tuo padre con un destro. Non ha mai chiesto scusa.", hello = "Hai i suoi occhi. Li aveva chiusi, l'ultima volta.",
		look = {skin = 3, hair = 0, hair_color = 4, beard = 1, muscle = 1.15, fat = 0.20, neck = 0.8, jaw = 0.9, brow = 0.8, scars = 2, bottom_color = 2, bottom_accent = 0, hands = 0, glove_color = 0, barefoot = false, shoes = 0}},
	{id = "cicatrice", where = "rivale", name = "Dante Cicatrice", nick = "Quello che Ti Cerca", temper = &"furia", stats = [8, 8, 5, 7], tall = 1.02, kg = 84, bio = "Ti insegue da un confine all'altro. Dice che gli devi una rivincita e una giacca.", hello = "Bel nascondiglio. C'è pure il pubblico.",
		look = {skin = 2, hair = 0, hair_color = 0, beard = 4, muscle = 0.95, fat = 0.05, neck = 0.4, jaw = 0.6, brow = 1.0, scars = 3, tattoo = 1, bottom = 1, bottom_color = 2, hands = 2, barefoot = false, shoes = 0}},
]

## Kinds of body for the ladders: [tall, kg over the class, muscle, fat, upper, neck, arms and head, strong quality].
const BODIES := {
	"spilungone": [1.12, 0.98, 0.18, 0.0, -0.5, -0.9, 0.0, 1], "tappo": [0.90, 1.02, 0.95, 0.30, 0.5, 0.9, 0.0, 3], "toro": [1.00, 1.08, 1.25, 0.20, 0.8, 1.0, 0.0, 0],
	"botte": [0.97, 1.18, 0.55, 1.15, 0.0, 0.7, 0.0, 3], "statua": [1.02, 1.00, 1.15, 0.0, 0.3, 0.2, 0.0, 0], "gambe": [1.05, 0.98, 0.70, 0.0, -1.0, -0.3, 0.0, 1],
	"nervi": [0.98, 0.92, 0.35, 0.0, 0.0, -0.5, 0.0, 2], "armadio": [1.09, 1.12, 1.05, 0.35, 0.6, 0.7, 0.0, 3], "braccio": [1.00, 1.02, 0.80, 0.10, 0.4, 0.3, 0.7, 0],
	"testone": [0.95, 1.00, 0.70, 0.35, 0.2, 1.0, -0.5, 3], "vecchio": [0.99, 1.00, 0.45, 0.45, 0.2, 0.4, 0.0, 2], "atleta": [1.03, 1.00, 0.85, 0.0, 0.0, 0.0, 0.0, 2]}

## First names, last names, skins and nicknames of a place.
const LANDS := {
	"europa": [["Lars", "Milan", "Piotr", "Andreas", "Hugo", "Stavros", "Declan", "Matteo", "Joris", "Radu", "Finn", "Goran"], ["Holt", "Vrba", "Kowal", "Brandt", "Lacroix", "Pavlou", "Byrne", "Serra", "De Wit", "Munte", "Eriks", "Tadić"], [0, 0, 0, 1, 1, 3, 4], ["Il Ragioniere", "Nebbia", "Porto Vecchio", "Il Silenzioso", "Corrente", "Campana", "Vetrata", "Tram", "Il Bibliotecario", "Doganiere"]],
	"azteca": [["Memo", "Lalo", "Beto", "Nacho", "Quique", "Tavo", "Rulo", "Chente", "Paco", "Güicho", "Neto", "Toño"], ["Barrera", "Luna", "Cruz", "Salcedo", "Ibarra", "Peña", "Zamora", "Olmos", "Rentería", "Durán", "Lozano", "Mejía"], [1, 2, 2, 3, 3], ["Polvorín", "Machete", "El Zurdo", "Mediodía", "Chile Seco", "La Mula", "Trompeta", "Cactus", "Medianoche", "El Cartero"]],
	"sol": [["Hiro", "Takeshi", "Sho", "Riku", "Naoki", "Bunta", "Goro", "Isamu", "Jiro", "Makoto", "Tetsu", "Yuto"], ["Kuroda", "Hayashi", "Oni", "Matsuda", "Kaneko", "Ishii", "Fujita", "Tanuki", "Sakai", "Mizuno", "Kaji", "Noda"], [0, 1, 1, 1], ["Carta di Riso", "Tamburo", "Ultimo Treno", "Neon", "Il Cuoco", "Bambù", "Zero", "Lanterna", "Terremoto", "Il Postino"]],
	"bogatyr": [["Fjodor", "Maksim", "Gleb", "Stepan", "Ilja", "Taras", "Roman", "Denis", "Zahar", "Artjom", "Lev", "Pavel"], ["Kuznec", "Morozko", "Topor", "Baranov", "Žukov", "Ledov", "Sokol", "Kamen", "Burja", "Rog", "Dubov", "Tajga"], [0, 0, 5, 5, 1], ["Trattore", "Taiga", "Il Sergente", "Samovar", "Ghisa", "Cinque Inverni", "Il Fabbro", "Slitta", "Barile", "Sottozero"]],
	"acl": [["Jax", "Dwayne", "Colt", "Marcus", "Bo", "Trey", "Austin", "Leon", "Rusty", "Andre", "Wyatt", "Deshawn"], ["Holloway", "Cross", "Maddox", "Tate", "Stone", "Vega", "Briggs", "Cole", "Harlan", "Knox", "Reyes", "Duke"], [0, 0, 1, 3, 4, 4], ["Prime Time", "Hurricane", "Il Pompiere", "Route", "Sundown", "Jackpot", "Bulldozer", "Il Predicatore", "Thunder", "Cash"]]}


static func find(id: String) -> Dictionary:
	for p in PEOPLE:
		if p.id == id:
			return entry(p)
	return {}


static func of(where: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in PEOPLE:
		if p.where == where:
			out.append(entry(p))
	return out


## Class by weight for whoever does not have one: down there nobody owns scales.
static func entry(p: Dictionary) -> Dictionary:
	var e := p.duplicate(true)
	if not e.has("weight"):
		e.weight = 0 if e.kg <= 74 else (1 if e.kg <= 92 else 2)
	return e


static func everybody() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in PEOPLE:
		out.append(entry(p))
	return out


## Number `at` (1..10) of a league, always the same man in the same season. 0 = the champion.
static func ranked(league: String, weight: int, at: int, season := 0) -> Dictionary:
	if at == 0:
		for p in PEOPLE:
			if p.where == league and p.get("weight", -1) == weight:
				return entry(p)
	var land: Array = LANDS[league]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d %d" % [league, weight, season])
	var shift := rng.randi_range(0, 11)
	var second := rng.randi_range(0, 11)
	var kinds: Array = BODIES.keys()
	var kind: String = kinds[posmod(at * 5 + shift, kinds.size())]
	var tempers := Temper.POOL
	var temper: StringName = tempers[posmod(at * 7 + second * 3 + weight * 2, tempers.size())]
	rng.seed = hash("%s %d %d %d" % [league, weight, season, at])
	# In the Grand Prix anybody may meet anybody.
	var size: int = weight if league != "sol" else [0, 1, 2, 2, 1][rng.randi() % 5]
	var body: Array = BODIES[kind]
	var strength := 4.6 + (10 - mini(at, 10)) * 0.52 + weight * 0.4 + season * 0.5
	var stats := []
	for i in 4:
		stats.append(clampi(roundi(minf(strength, 10.5) + rng.randf_range(-1.6, 1.6) + (2.0 if i == body[7] else -0.4)), 1, 12))
	var heavy := size / 2.0
	var old := kind == "vecchio"
	var look := {skin = land[2][rng.randi() % land[2].size()], hair = [0, 1, 2, 3, 4, 5, 6, 7, 8][rng.randi() % 9], hair_color = 4 if old else [0, 0, 1, 2, 3, 5, 7][rng.randi() % 7],
		beard = 3 if old else rng.randi() % 5, muscle = clampf(body[2] + rng.randf_range(-0.1, 0.1) + heavy * 0.12, 0.05, 1.4), fat = clampf(body[3] + heavy * 0.18 * rng.randf(), 0.0, 1.4),
		upper = body[4], neck = body[5], jaw = rng.randf_range(-1, 1), nose = rng.randf_range(-1, 1), brow = rng.randf_range(-0.5, 1),
		tattoo = [0, 0, 1, 2][rng.randi() % 4], marks = [0, 0, 0, 1, 2, 3][rng.randi() % 6] if league != "sol" else [0, 0, 2][rng.randi() % 3], scars = [0, 0, 1, 2][rng.randi() % 4],
		bottom = 0 if league in ["europa", "azteca"] else [0, 0, 1, 2][rng.randi() % 4], bottom_color = rng.randi() % 12, bottom_accent = [-1, -1, 1, 5, 8, 10][rng.randi() % 6],
		hands = 0 if league in ["europa", "azteca"] else 1, glove_color = [0, 2, 3, 8, 10, 5][rng.randi() % 6]}
	if float(body[6]) > 0.0:
		look["arm_r" if rng.randf() < 0.6 else "arm_l"] = body[6]
	elif float(body[6]) < 0.0:
		look["head"] = -float(body[6])
	if league in ["europa", "azteca"] or rng.randf() < 0.3:
		look.merge({barefoot = false, shoes = [0, 8, 2, 3, 5][rng.randi() % 5]})
	if league == "azteca" and at in [3, 6, 9]:
		look.merge({hair = 5, beard = 0, mask = 1 + at / 3 % 3, mask_color = [10, 4, 7][at / 3 - 1], mask_trim = [5, 1, 8][at / 3 - 1]}, true)
	if league == "sol" and rng.randf() < 0.4:
		look.merge({sash = [0, 2, 3, 10][rng.randi() % 4], hands = 3})
	var kilos := roundi(Roster.CLASS_KG[size] * float(body[1]) - rng.randi_range(0, 3))
	if size < 2:                       # The scales do not lie.
		kilos = clampi(kilos, Roster.CLASS_KG[size] - 9, Roster.CLASS_KG[size])
	return {id = "%s%d%d%d" % [league, weight, season, at], where = league, name = "%s %s" % [land[0][posmod(at * 5 + shift, 12)], land[1][posmod(at * 7 + second, 12)]], nick = land[3][posmod(at * 3 + second, 10)],
		weight = size, temper = temper, stats = stats, tall = clampf(body[0] + rng.randf_range(-0.02, 0.02) + heavy * 0.03, 0.88, 1.20), kg = kilos, look = look, bio = "", hello = ""}
