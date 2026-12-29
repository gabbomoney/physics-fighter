class_name Temper
extends RefCounted
## What makes an opponent somebody: how he moves, what he loves to throw, what he does
## when he is hurt, where he can be broken, and what he says. The brain reads the numbers,
## so everything written here about a man is true in the ring.

const JAB := 0
const CROSS := 1
const HOOK := 2
const UPPERCUT := 3
const BODY := 4
const PUSH := 5
const LOW_KICK := 6
const MID_KICK := 7
const HIGH_KICK := 8

## Kinds of blow the player can be known for.
const HABITS: Array[String] = ["i diretti", "i colpi caricati", "il montante", "i colpi al corpo", "i calci"]

## wait: pause between his attacks. near: metres added to his favourite distance.
## love: how often each blow is chosen, in the order above. combo: extra blows in a series.
## dodge: share of answers that are dodges and not a guard. ways: back, down, aside.
## read: bonus to seeing blows. counter: how often a dodge is followed by an answer.
## open: how long he stays exposed after attacking. cover: how much he lives behind his gloves.
## feint: how often the first blow is a lie. heart: +1 grows wild when hurt, -1 grows careful.
## learns: how fast he reads habits. drift: how much he moves in and out.
## soft / hard: where blows hurt him more or less (head, chin = uppercuts, body, legs).
const KINDS := {
	&"neutro": {name = "Completo", text = "Sa fare un po' di tutto.", weak = "",
		wait = 1.0, near = 0.0, love = [26, 20, 12, 9, 12, 7, 7, 5, 2], combo = 0.0, dodge = 0.40, ways = [1, 2, 1], read = 0.0,
		counter = 0.5, open = 1.0, cover = 0.15, feint = 0.25, heart = 0.0, learns = 0.4, drift = 1.0, soft = "", hard = "", song = []},
	&"picchiatore": {name = "Picchiatore", text = "Avanza sempre e carica tutto. Un suo gancio vale una serata.", weak = "Quando sbaglia resta scoperto a lungo. Schivalo e puniscilo.",
		wait = 0.80, near = -0.10, love = [6, 24, 34, 16, 14, 2, 4, 0, 0], combo = 0.4, dodge = 0.28, ways = [0, 2, 1], read = -0.04,
		counter = 0.35, open = 1.75, cover = 0.10, feint = 0.05, heart = 0.8, learns = 0.1, drift = 0.6, soft = "", hard = "head", song = [BODY, HOOK]},
	&"attendista": {name = "Contrattaccante", text = "Aspetta il tuo errore. Schiva e risponde nello stesso istante.", weak = "Il corpo: non lo copre mai, e lì soffre.",
		wait = 1.75, near = 0.08, love = [18, 40, 14, 14, 10, 4, 0, 0, 0], combo = 0.3, dodge = 0.80, ways = [2, 1, 3], read = 0.13,
		counter = 0.95, open = 0.75, cover = 0.10, feint = 0.10, heart = -0.3, learns = 0.6, drift = 0.8, soft = "body", hard = "", song = [CROSS, HOOK]},
	&"fantasma": {name = "Fantasma", text = "Non sta mai dove colpisci. Punge e sparisce.", weak = "Le gambe: fermagliele con i calci bassi e non balla più.",
		wait = 0.95, near = 0.12, love = [52, 18, 6, 4, 10, 6, 4, 0, 0], combo = 0.1, dodge = 0.92, ways = [2, 3, 3], read = 0.15,
		counter = 0.45, open = 0.55, cover = 0.0, feint = 0.35, heart = -0.5, learns = 0.4, drift = 2.0, soft = "legs", hard = "", song = [JAB, JAB]},
	&"martello": {name = "Martello", text = "Ti sta addosso e lavora il corpo finché non respiri più.", weak = "Entra a testa bassa: il montante lo ferma.",
		wait = 0.50, near = -0.12, love = [16, 10, 20, 12, 40, 0, 2, 0, 0], combo = 1.6, dodge = 0.50, ways = [0, 4, 1], read = 0.0,
		counter = 0.60, open = 1.10, cover = 0.25, feint = 0.05, heart = 0.3, learns = 0.2, drift = 0.5, soft = "chin", hard = "body", song = [BODY, BODY, HOOK]},
	&"cecchino": {name = "Cecchino", text = "Ti tiene lontano col diretto e aspetta quello buono.", weak = "Da vicino si perde. Entra sotto e resta lì.",
		wait = 0.85, near = 0.16, love = [40, 34, 2, 0, 6, 12, 2, 4, 0], combo = 0.6, dodge = 0.55, ways = [4, 1, 1], read = 0.06,
		counter = 0.55, open = 0.90, cover = 0.12, feint = 0.30, heart = -0.4, learns = 0.5, drift = 1.2, soft = "body", hard = "", song = [JAB, JAB, CROSS]},
	&"fortezza": {name = "Fortezza", text = "Una porta blindata. Si chiude, assorbe, e poi restituisce tutto.", weak = "Il corpo: la guardia è alta, sotto è casa tua.",
		wait = 1.25, near = -0.04, love = [14, 26, 18, 18, 18, 6, 0, 0, 0], combo = 0.8, dodge = 0.10, ways = [1, 1, 0], read = 0.18,
		counter = 0.80, open = 1.15, cover = 0.80, feint = 0.05, heart = 0.0, learns = 0.3, drift = 0.4, soft = "body", hard = "head", song = [UPPERCUT, CROSS]},
	&"calciatore": {name = "Gambe lunghe", text = "Combatte con le gambe: ti ferma da lontano e punta alla testa.", weak = "Con una gamba in aria non può scappare: entra in quel momento.",
		wait = 0.95, near = 0.20, love = [10, 8, 2, 2, 2, 22, 24, 18, 12], combo = 0.3, dodge = 0.55, ways = [3, 1, 1], read = 0.04,
		counter = 0.45, open = 1.30, cover = 0.10, feint = 0.20, heart = 0.0, learns = 0.3, drift = 1.2, soft = "head", hard = "legs", song = [LOW_KICK, HIGH_KICK]},
	&"furbo": {name = "Furbo", text = "Finge, ride, cambia ritmo. Il primo colpo non è mai quello vero.", weak = "Non abboccare: aspetta il secondo colpo e rispondi.",
		wait = 0.85, near = 0.04, love = [28, 14, 18, 18, 14, 4, 2, 2, 0], combo = 1.0, dodge = 0.70, ways = [1, 3, 2], read = 0.06,
		counter = 0.65, open = 1.20, cover = 0.0, feint = 0.75, heart = -0.1, learns = 0.7, drift = 1.6, soft = "head", hard = "", song = [JAB, UPPERCUT]},
	&"furia": {name = "Furia", text = "Più lo colpisci, più si accende. Il peggio arriva quando è quasi finito.", weak = "Parte piano e si svuota presto: fagli sprecare il fiato.",
		wait = 1.05, near = -0.06, love = [10, 24, 28, 18, 14, 2, 4, 0, 0], combo = 0.7, dodge = 0.35, ways = [0, 2, 1], read = -0.02,
		counter = 0.55, open = 1.30, cover = 0.05, feint = 0.05, heart = 1.6, learns = 0.1, drift = 0.8, soft = "", hard = "", song = [HOOK, HOOK, UPPERCUT]},
	&"danzatore": {name = "Danzatore", text = "Non sta mai fermo: gira, scende, e il calcio arriva da dove non guardi.", weak = "Tra un giro e l'altro ha i piedi incrociati. Entra lì.",
		wait = 0.80, near = 0.14, love = [14, 6, 6, 6, 4, 14, 20, 20, 16], combo = 0.8, dodge = 0.85, ways = [2, 4, 3], read = 0.10,
		counter = 0.70, open = 0.95, cover = 0.0, feint = 0.40, heart = 0.2, learns = 0.4, drift = 2.0, soft = "body", hard = "", song = [LOW_KICK, HIGH_KICK]},
	&"soldato": {name = "Soldato", text = "Guardia chiusa, colpi corti, sempre al suo posto.", weak = "Fa tutto secondo le regole: rompigli il ritmo, colpisci al corpo.",
		wait = 0.90, near = 0.0, love = [30, 22, 10, 6, 20, 8, 4, 0, 0], combo = 1.1, dodge = 0.40, ways = [2, 1, 1], read = 0.14,
		counter = 0.80, open = 0.70, cover = 0.50, feint = 0.10, heart = 0.0, learns = 0.5, drift = 0.7, soft = "body", hard = "head", song = [JAB, CROSS, BODY]},
	&"maestro": {name = "Professore", text = "Ti studia. Quello che ti riesce due volte, la terza non funziona.", weak = "Cambia sempre colpo: se non sa cosa arriva, è un uomo come gli altri.",
		wait = 0.95, near = 0.04, love = [28, 22, 12, 12, 16, 4, 4, 2, 0], combo = 1.0, dodge = 0.65, ways = [2, 2, 2], read = 0.05,
		counter = 0.80, open = 0.75, cover = 0.20, feint = 0.35, heart = -0.2, learns = 1.6, drift = 1.0, soft = "", hard = "", song = [JAB, BODY, CROSS]},
	&"orso": {name = "Orso", text = "Avanza piano e non si ferma. I colpi al corpo gli fanno il solletico.", weak = "Le gambe portano un armadio: calci bassi, e viene giù da solo.",
		wait = 1.05, near = -0.12, love = [4, 16, 34, 22, 18, 4, 0, 0, 0], combo = 0.2, dodge = 0.06, ways = [1, 1, 0], read = -0.06,
		counter = 0.35, open = 1.85, cover = 0.22, feint = 0.0, heart = 0.6, learns = 0.1, drift = 0.3, soft = "legs", hard = "body", song = [HOOK, UPPERCUT]},
	&"lottatore": {name = "Lottatore", text = "Accorcia, ti blocca il passo e colpisce da vicinissimo. Le gambe sono le tue, ma le usa lui.", weak = "Quando entra abbassa la testa: aspettalo col montante.",
		wait = 0.75, near = -0.14, love = [8, 10, 14, 24, 18, 6, 20, 0, 0], combo = 0.9, dodge = 0.45, ways = [0, 5, 1], read = 0.06,
		counter = 0.65, open = 1.05, cover = 0.30, feint = 0.15, heart = 0.3, learns = 0.4, drift = 0.6, soft = "chin", hard = "legs", song = [LOW_KICK, BODY, UPPERCUT]},
	&"luchador": {name = "Luchador", text = "Combatte per il pubblico: finte, giravolte, calci che arrivano dal soffitto.", weak = "Ogni numero finisce con un inchino. Colpiscilo mentre si inchina.",
		wait = 0.85, near = 0.12, love = [10, 8, 12, 8, 4, 16, 8, 16, 22], combo = 0.9, dodge = 0.80, ways = [2, 3, 3], read = 0.05,
		counter = 0.60, open = 1.60, cover = 0.0, feint = 0.60, heart = 0.4, learns = 0.3, drift = 2.0, soft = "body", hard = "", song = [PUSH, HIGH_KICK]},
	&"gallo": {name = "Gallo", text = "Esplode: cinque colpi in un secondo, poi scappa a riprendere fiato.", weak = "Lascialo sfogare, poi inseguilo: dopo la raffica non ha più niente.",
		wait = 1.55, near = 0.16, love = [30, 20, 24, 10, 14, 2, 0, 0, 0], combo = 2.8, dodge = 0.75, ways = [5, 1, 1], read = 0.04,
		counter = 0.50, open = 1.40, cover = 0.0, feint = 0.10, heart = 0.8, learns = 0.2, drift = 1.8, soft = "body", hard = "", song = [JAB, CROSS, HOOK, CROSS, HOOK]},
	&"bombardiere": {name = "Bombardiere", text = "Un colpo ogni tanto. Quando arriva, lo senti anche tra i denti.", weak = "Si vede da un chilometro: schiva sotto e rispondi, è tutto aperto.",
		wait = 1.60, near = 0.02, love = [4, 52, 24, 10, 10, 0, 0, 0, 0], combo = 0.0, dodge = 0.25, ways = [3, 1, 0], read = 0.02,
		counter = 0.75, open = 2.10, cover = 0.35, feint = 0.12, heart = 0.2, learns = 0.3, drift = 0.6, soft = "", hard = "head", song = [CROSS]},
	&"volpe": {name = "Vecchia volpe", text = "Si muove di un palmo e ti fa sbagliare di un metro. Ha già visto tutto quello che farai.", weak = "Ha i polmoni che ha: allunga l'incontro e lavora la pancia.",
		wait = 1.45, near = 0.02, love = [22, 24, 14, 18, 18, 2, 2, 0, 0], combo = 0.4, dodge = 0.88, ways = [1, 3, 4], read = 0.22,
		counter = 0.95, open = 0.65, cover = 0.18, feint = 0.45, heart = -0.2, learns = 1.2, drift = 0.4, soft = "body", hard = "", song = [JAB, UPPERCUT]},
	&"zanzara": {name = "Zanzara", text = "Punge, punge, punge. Nessun colpo fa male, tutti insieme sì.", weak = "È leggero: un colpo caricato vale dieci dei suoi. Prendine uno e restituiscilo.",
		wait = 0.40, near = 0.06, love = [50, 10, 4, 2, 24, 2, 10, 0, 0], combo = 1.4, dodge = 0.70, ways = [4, 2, 2], read = 0.06,
		counter = 0.30, open = 0.60, cover = 0.0, feint = 0.20, heart = -0.3, learns = 0.3, drift = 2.2, soft = "head", hard = "", song = [JAB, JAB, BODY]},
	&"macchina": {name = "Macchina", text = "Stesso ritmo al primo minuto e all'ultimo. Non si stanca, non si arrabbia, non si ferma.", weak = "Ripete sempre la stessa sequenza: imparala e infilati tra il secondo e il terzo colpo.",
		wait = 0.70, near = -0.02, love = [30, 28, 16, 6, 16, 4, 0, 0, 0], combo = 1.4, dodge = 0.30, ways = [2, 1, 0], read = 0.12,
		counter = 0.60, open = 0.85, cover = 0.45, feint = 0.0, heart = 0.0, learns = 0.2, drift = 0.3, soft = "head", hard = "body", song = [JAB, CROSS, BODY, HOOK]},
}
const POOL: Array[StringName] = [&"picchiatore", &"fantasma", &"fortezza", &"martello", &"cecchino", &"furbo", &"calciatore", &"attendista", &"furia", &"maestro", &"danzatore", &"soldato", &"lottatore", &"gallo", &"bombardiere", &"volpe", &"zanzara", &"macchina", &"orso", &"luchador"]

## hello, hurt (he is losing), ahead (you are), risen (back from the count), won, lost.
const WORDS := {
	&"danzatore": {hello = ["Senti la musica?", "Prova a seguirmi."], hurt = ["Hai rotto il ritmo.", "Un passo falso. Uno."], ahead = ["Uno, due, e giro.", "Stai guardando i piedi sbagliati."],
		risen = ["Il pavimento fa parte del ballo."], won = ["Peccato, era una bella canzone."], lost = ["Mi hai tolto il tempo."]},
	&"soldato": {hello = ["Pronto. Tu?", "Niente di personale."], hurt = ["Ricevuto.", "Resisto."], ahead = ["Posizione presa.", "Ti stai scoprendo a sinistra."],
		risen = ["Ancora in servizio."], won = ["Missione finita."], lost = ["Mi arrendo. Bel lavoro."]},
	&"neutro": {hello = ["Vediamo cosa sai fare."], hurt = ["Non male."], ahead = ["Tutto qui?"], risen = ["Ancora."], won = ["Bella serata."], lost = ["Oggi eri meglio tu."]},
	&"picchiatore": {hello = ["Me ne basta uno.", "Dicono che schivi. Io dico che cadi."], hurt = ["Più forte! Non sento niente.", "Bravo. Adesso tocca a me."], ahead = ["Stai già traballando.", "Il prossimo lo carico davvero."],
		risen = ["Era solo il pavimento."], won = ["Te l'avevo detto: uno."], lost = ["Non lo trovavo... non lo trovavo mai."]},
	&"attendista": {hello = ["Prego. Comincia tu.", "Io non ho fretta."], hurt = ["Hai aspettato. Impari.", "Questo non me l'aspettavo."], ahead = ["Hai colpito l'aria e io te.", "Continua così, ti prego."],
		risen = ["Un errore mio. Uno solo."], won = ["Hai fatto tutto da solo."], lost = ["Per una volta l'errore l'ho fatto io."]},
	&"fantasma": {hello = ["Prova a prendermi.", "Sono già da un'altra parte."], hurt = ["Ahi. Fortuna.", "Mi hai trovato. Succede."], ahead = ["Di qua. No, di là.", "Sei stanco di colpire il vento?"],
		risen = ["Volevo vedere com'era da qui."], won = ["Mi hai mai toccato?"], lost = ["Le gambe... non mi seguivano più."]},
	&"martello": {hello = ["Ti tolgo il fiato, poi il resto.", "Io non faccio un passo indietro."], hurt = ["Io sono ancora qui.", "Bene. Resta vicino."], ahead = ["Senti come respiri?", "Le costole parlano, vero?"],
		risen = ["Non ho finito il lavoro."], won = ["Domani ti farà male ridere."], lost = ["Entravo e trovavo sempre quel pugno."]},
	&"cecchino": {hello = ["Lì dove sei è perfetto. Non muoverti.", "Tra me e te ci sono due passi. Sono miei."], hurt = ["Troppo vicino. Troppo.", "Stai imbrogliando le distanze."], ahead = ["Uno, due. Di nuovo.", "Ti vedo arrivare da casa."],
		risen = ["Rimetto a fuoco."], won = ["Non sei mai entrato."], lost = ["Mi sei stato addosso tutta la sera."]},
	&"fortezza": {hello = ["Bussa pure.", "Ho tutta la notte."], hurt = ["Qualcosa è passato.", "Bravo. Sotto, sì."], ahead = ["Ti sei già stancato?", "La porta è sempre chiusa."],
		risen = ["I muri non cadono. Si siedono."], won = ["Ti sei battuto da solo contro un muro."], lost = ["Hai trovato la finestra."]},
	&"calciatore": {hello = ["Occhio alla testa. E alle gambe.", "I pugni li lascio a te."], hurt = ["Non farmi appoggiare male.", "Resta lontano, dai."], ahead = ["Zoppichi già?", "Quello alto arriva quando non guardi."],
		risen = ["Le gambe ci sono ancora."], won = ["Guardavi le mani."], lost = ["Sei entrato proprio mentre alzavo il piede."]},
	&"furbo": {hello = ["Ti si è slacciata una scarpa.", "Facciamo che ti lascio vincere. Forse."], hurt = ["Ehi, quella era vera!", "Va bene, va bene. Adesso sul serio."], ahead = ["Ci sei cascato. Di nuovo.", "Destra. Scherzavo."],
		risen = ["Ci hai creduto, eh?"], won = ["Scarpa slacciata. Funziona sempre."], lost = ["Il furbo eri tu."]},
	&"furia": {hello = ["Fammi arrabbiare.", "Colpiscimi. Dai, colpiscimi!"], hurt = ["SÌ! Così!", "Adesso cominciamo davvero."], ahead = ["Non ti fermare proprio ora!", "Ancora! Ancora!"],
		risen = ["Adesso sono arrabbiato."], won = ["Dovevi finirmi prima."], lost = ["Non avevo più niente dentro."]},
	&"maestro": {hello = ["Fammi vedere tutto. Ho una buona memoria.", "La prima ripresa è tua. Io prendo appunti."], hurt = ["Interessante. Rifallo.", "Questa non l'avevo ancora vista."], ahead = ["Sempre lo stesso colpo.", "Hai tre idee. Le conosco tutte."],
		risen = ["Pagina nuova."], won = ["Ripassa la lezione."], lost = ["Mi hai insegnato qualcosa. Grazie."]},
	&"orso": {hello = ["Vieni. Non mordo. Quasi."], hurt = ["Prurito.", "Hai bussato?"], ahead = ["Tu cadere presto.", "Ancora in piedi? Bravo piccolo."], risen = ["Era sonno."], won = ["Finito letargo."], lost = ["Tu... cacciatore."]},
	&"lottatore": {hello = ["Più vicino. Ancora. Ecco."], hurt = ["Bene. Adesso ti tengo.", "Buon colpo. Corto, ma buono."], ahead = ["Non hai spazio, eh?", "Qui dentro comando io."], risen = ["Il tappeto lo conosco bene."], won = ["Ti sei lasciato chiudere."], lost = ["Non sono riuscito ad avvicinarmi."]},
	&"luchador": {hello = ["Applausi, prego!"], hurt = ["Questo non era nel copione!", "Il pubblico ha fatto oooh. Bene."], ahead = ["E adesso... il gran finale!", "Vi è piaciuto? Bis!"], risen = ["Secondo atto!"], won = ["Sipario."], lost = ["Che finale... che finale..."]},
	&"gallo": {hello = ["Cinque secondi. Contali."], hurt = ["Chicchirichì un corno!", "Un attimo, respiro!"], ahead = ["Non li hai visti tutti, vero?", "Ne ho altri cinque!"], risen = ["È già mattina?"], won = ["Il pollaio è mio."], lost = ["Ho... finito... l'aria."]},
	&"bombardiere": {hello = ["Ne tiro pochi. Scegli bene dove stare."], hurt = ["Sto ancora caricando.", "Bello. Il mio è più grosso."], ahead = ["Hai sentito? Era quello piccolo.", "Un altro e andiamo a casa."], risen = ["Ho ancora una cartuccia."], won = ["Bersaglio."], lost = ["Tutti a vuoto. Tutti."]},
	&"volpe": {hello = ["Fai con calma. Io ho tempo, ne ho già usato tanto."], hurt = ["Ah. Questo l'avevo dimenticato.", "Le ginocchia. Non dirlo a nessuno."], ahead = ["Un palmo. Bastava un palmo.", "Lo facevano già nel settanta."], risen = ["Mi ero seduto."], won = ["Torna tra vent'anni."], lost = ["Era ora che qualcuno ci arrivasse."]},
	&"zanzara": {hello = ["Bzz."], hurt = ["Ahia! Non vale!", "Mi hai quasi preso!"], ahead = ["Quindici. Sedici. Diciassette.", "Ti gratti già?"], risen = ["Sono ancora in giro."], won = ["Morte per mille punture."], lost = ["Schiacciata..."]},
	&"macchina": {hello = ["Sequenza avviata."], hurt = ["Danno registrato.", "Continuo."], ahead = ["Come previsto.", "Ritmo costante."], risen = ["Riavvio."], won = ["Fine turno."], lost = ["Errore... errore..."]},
}
## When they have met before. %s = the blow that beat him.
const REMATCH: Array[String] = ["Stavolta %s non mi frega.", "Ho sognato %s per settimane. Adesso so cosa fare.", "Mi sono allenato solo contro %s."]
const REVENGE: Array[String] = ["Di nuovo tu? L'altra volta ti ho visto da sopra.", "Ti sei rialzato, allora. Bravo."]
const CORNER := {"body": "Sotto è scoperto: lavoragli il corpo.", "chin": "Entra a testa bassa: il montante, sotto il mento.", "head": "Alla testa non regge: cercagli il viso.", "legs": "Calci bassi: senza gambe non scappa più."}


static func of(id: Variant) -> Dictionary:
	return KINDS.get(StringName(str(id)), KINDS[&"neutro"])


static func line(id: Variant, moment: String) -> String:
	var said: Array = WORDS.get(StringName(str(id)), WORDS[&"neutro"])[moment]
	return said[randi() % said.size()]


## Straights, loaded, uppercut, body, kick.
static func habit(limb: int, dip: float, load: float, low: bool) -> int:
	if limb >= 2:
		return 4
	if dip > 0.4:
		return 2
	if low:
		return 3
	return 1 if load > 0.4 else 0
