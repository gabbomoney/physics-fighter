class_name Saga
extends RefCounted
## The stories. Everybody ends up under the same lights, nobody gets there by the same road:
## each origin has its own places, its own people and its own enemy, met three times.
##
## A scene: who speaks (see People, "" = nobody, "tu" = the fighter), where, what is said and,
## when it matters, choices: [what you say, what it does, what happens next].
## Effects: money, fame, points, xp [quality, hundredths], coach, manager, next {…} for the
## next fight only (health, breath, power, foe, purse), grudge (the enemy grows).

const ORIGINS := {
	"marciapiede": {title = "Il marciapiede", route = ["strada", "messico", "leghe"], coach = "don", manager = "sal", rival = "falco",
		tale = "Scoperto per strada da un uomo con la macchina in prestito.",
		intro = [
			{who = "", place = "strada", say = "Venerdì notte, dietro il Bar Lupo. {nome} porta fuori la spazzatura per otto euro l'ora. Qualcuno, nel vicolo, sta contando soldi veri."},
			{who = "don", place = "strada", say = "Tu. Quello col sacco. Ti ho visto spostare un frigorifero da solo, ieri. Io mi chiamo Carmine e una volta sapevo riconoscerli. Sai chiudere il pugno o te lo devo spiegare?",
				choices = [["Lo so chiudere", {xp = [0, 60]}, "Bene. Il pollice sta fuori. Cominciamo da qui."], ["Quanto pagano?", {money = 60}, "Ah. Uno sveglio. Tieni, offro io la prima cena."]]}],
		found = [
			{who = "sal", place = "strada", say = "Fermo lì! Marchetti, Sal Marchetti. Passavo per un caffè e ho visto Lupo volare sopra il cassonetto. Tu sai quanto vale uno che fa volare Lupo? No? Perfetto, allora ci mettiamo d'accordo subito.",
				choices = [["Parla", {fame = 3}, "Messico. Una gabbia, un po' di paglia. Sembra peggio di com'è. No, è uguale a come sembra."], ["Prima chiedi a Carmine", {xp = [3, 60]}, "Il vecchio dice che ho la faccia da ladro. Il vecchio ha occhio. Il volo è martedì."]]}],
		arrive = {"messico": [{who = "sal", place = "messico", say = "Ecco il Palenque. Il gallo in gabbia si chiama Fernando, non toccarlo, vale più di noi due. Cinque incontri, poi El Patrón. Se vinci anche con lui, cominciano a chiamarci quelli con l'insegna luminosa."}],
			"leghe": [{who = "sal", place = "messico", say = "Il telefono! Senti come suona! Sono loro, le leghe, quelle vere, con la bilancia e l'ambulanza. Mettiti una camicia, {nome}. Anzi no, vieni così."}]},
		meet = ["Renzo Falco scende da una macchina che costa come il vicolo. «Mi hanno detto che qui c'è uno forte. Dov'è? Ah. Sei tu.»", "Falco è arrivato fin qui con il fotografo personale. «Mi serve una foto con della paglia vera. Tu mettiti dove cadi di solito.»", "Renzo Falco, campione d'Italia, d'Europa e della sua famiglia. Stavolta è venuto senza autista. «Niente scherzi. Voglio sapere se sono bravo davvero.»"],
		end = "Falco resta seduto sul tappeto e ride, per la prima volta senza cattiveria. «Era così che si faceva.» Carmine non dice niente. Si è girato verso il muro. Tossisce, dice lui."},
	"paglia": {title = "Nato nella paglia", route = ["messico", "russia", "leghe"], coach = "zurda", manager = "ines", rival = "cuervo",
		tale = "Dormiva in una stalla in Messico. L'hanno scommesso prima ancora di chiamarlo per nome.",
		intro = [
			{who = "", place = "messico", say = "Sonora. L'autobus è ripartito, lo zaino pure. {nome} lavora in una stalla in cambio di un letto di paglia. La domenica la stalla diventa un'altra cosa."},
			{who = "zurda", place = "messico", say = "Stanotte è scappato uno dei loro e tu sei rimasto a spazzare. O entri in quella gabbia o finiscono la serata con me, e io ho già fatto due incontri. Allora?",
				choices = [["Entro io", {fame = 2}, "Bravo e scemo. Le due cose vanno insieme. Tieni alti i gomiti."], ["Insegnami qualcosa, prima", {xp = [1, 60]}, "Una cosa sola: quando respira lui, colpisci tu. Il resto lo impari dentro."]]}],
		found = [
			{who = "ines", place = "messico", say = "Io curo gli animali che combattono qui. Ne ho visti a centinaia e so quali tornano su. Tu torni su. Non ti prometto niente, ti faccio solo leggere tutto prima di firmare.",
				choices = [["Fidiamoci", {points = 1}, "Comincia da questo: due settimane di allenamento vero, pagate."], ["Perché lo fai?", {xp = [2, 60]}, "Perché i galli non possono dire di no. Tu sì."]]}],
		arrive = {"russia": [{who = "ines", place = "russia", say = "Lo so, volevi l'Europa. Ma nessuna lega ti prende senza un nome, e i nomi oggi si fanno qui. Tieni la sciarpa. Se non mi piace come vanno le cose, ce ne andiamo. Ho già il taxi che aspetta."}],
			"leghe": [{who = "ines", place = "russia", say = "Mi hanno scritto da tre paesi. Ho letto tutto, anche le note a piè di pagina. Una è una truffa. Le altre le guardiamo insieme."}]},
		meet = ["Un uomo con la maschera nera si siede sulla balla accanto alla tua. Quella voce la conosci: divideva la paglia con te, e una notte è sparito con i risparmi di tutti e due. «Il biglietto era per uno solo, hermano.»", "«Sei arrivato fin qui a piedi?» Santiago Cuervo conta banconote che non sono sue. «Facciamo così: se vinci te li ridò. Se vinci.»", "Cuervo ha tolto le piume dalla giacca. Sul tavolo c'è una busta con il tuo nome, i vecchi risparmi, fino all'ultima moneta. «Così siamo pari. Adesso vediamo chi è il fratello maggiore.»"],
		end = "Cuervo si sfila la maschera davanti a tutti. Sotto c'è il ragazzo della stalla, più vecchio e più stanco. Esperanza gli lancia un asciugamano. «Domani si comincia alle sei. Tutti e due.»"},
	"gelo": {title = "Il freddo di Murmansk", route = ["russia", "messico", "leghe"], coach = "zima", manager = "mila", rival = "zub",
		tale = "Un contratto falso, un porto ghiacciato, e un solo modo per pagarsi il ritorno.",
		intro = [
			{who = "", place = "russia", say = "Murmansk, molo 13. Il lavoro promesso non esiste, il passaporto è «in ufficio» e l'ufficio è chiuso. Dal deposito in fondo viene luce, e gente che urla."},
			{who = "zima", place = "russia", say = "Italiano. Hai fame e hai spalle. Lì dentro danno soldi per una cosa, qui fuori danno polmonite per niente. Io ti insegno a non morire. Tu mi porti la legna. Affare?",
				choices = [["Affare", {xp = [3, 60]}, "Prima lezione: il freddo picchia più forte di tutti loro. Hai già vinto lui."], ["Rivoglio il passaporto", {money = 90}, "Tutti lo rivogliono. Io ho questi. Compra guanti."]]}],
		found = [
			{who = "mila", place = "russia", say = "Quello Zar mi doveva quattromila rubli e una gru. Tu lo hai messo a sedere. Mi piaci. Io sono Mila. Ho recuperato il tuo passaporto: ho chiesto due volte. Alla seconda hanno pianto.",
				choices = [["Grazie. Portami via di qui", {fame = 3}, "Via, sì. Al caldo. Ho un amico in Messico. Amico è una parola grossa."], ["Cosa vuoi in cambio?", {xp = [0, 60]}, "Diciotto per cento e che tu non dica mai «facciamo a metà». Porta sfortuna."]]}],
		arrive = {"messico": [{who = "mila", place = "messico", say = "Trentotto gradi. Io mi sciolgo, tu ti alleni. Qui non ti conosce nessuno: è il momento migliore per far male a qualcuno. Il gordo che ride, lascialo per ultimo."}],
			"leghe": [{who = "mila", place = "messico", say = "Ho chiamato le leghe. Tre hanno risposto subito, due dopo che ho detto il mio cognome. Vieni, scegliamo chi rovinare."}]},
		meet = ["Miron Zub, quello che ti ha venduto il biglietto. Sorride e gli si vede il dente d'acciaio. «Il contratto dice cinque anni di molo. Tu sei qui da tre settimane.»", "Zub è sbarcato con due valigie e nessun bagaglio. «Dal molo non si licenzia nessuno. Vengo io a riprendere chi scappa.»", "Il deposito ha chiuso, il molo l'hanno venduto. A Miron Zub restano il dente e la rabbia. «Senza di te sarei ancora il capo di qualcosa.»"],
		end = "Mila raccoglie da terra un dente d'acciaio e te lo mette in mano. «Portafortuna. Costa come un'automobile.» Viktor accende il fuoco nel bidone, l'ultimo. Stavolta è una festa."},
	"palestra": {title = "La palestra in vendita", route = ["strada", "russia", "leghe"], coach = "don", manager = "dora", rival = "corona",
		tale = "Quarantamila euro entro l'inverno, o la palestra diventa un parcheggio.",
		intro = [
			{who = "dora", place = "europa", say = "Ho finito i conti, {nome}. Affitto, luce, il tetto che piove sul sacco. Quarantamila euro entro l'inverno. In cassa abbiamo undici euro e un bottone.",
				choices = [["Li trovo io", {fame = 2}, "Sapevo che l'avresti detto. Ho già stampato un foglio. In alto c'è scritto «follia»."], ["Il bottone di chi è?", {points = 1}, "...Hai ragione. Se ridiamo ancora, non è finita. Vai ad allenarti."]]},
			{who = "don", place = "strada", say = "Qua dietro si combatte per soldi. Non te l'ho mai detto perché speravo di non doverlo fare. Uno alla volta, senza fare l'eroe. E mi raccomando la gola, che c'è umido."}],
		found = [
			{who = "dora", place = "strada", say = "Duemila e quattrocento. Bravo. Mancano trentasettemila e seicento. A questo ritmo salviamo la palestra tra nove anni. Ho trovato un posto che paga cinque volte tanto. È lontano. Ed è... molto freddo.",
				choices = [["Fai i biglietti", {money = 300}, "Già fatti. Terza classe. Ho rubato i panini al bar."], ["Vieni anche tu?", {xp = [2, 60]}, "Certo che vengo. Chi li conta, i soldi, tu?"]]}],
		arrive = {"russia": [{who = "dora", place = "russia", say = "Meno diciotto. Ho calcolato che battere i denti brucia novanta calorie l'ora. Cinque incontri e lo Zar, poi torniamo a casa con metà del tetto."}],
			"leghe": [{who = "dora", place = "europa", say = "La palestra è salva fino a marzo! Ma guarda qui: ci hanno scritto le leghe. Leghe vere! Con la carta intestata! {nome}, con una di queste ce la compriamo, la palestra. E anche il parcheggio."}]},
		meet = ["Achille Corona si presenta con le planimetrie sotto il braccio. «Dove adesso c'è il sacco, io metto le strisce blu. Però prima vorrei divertirmi un po'.»", "«Non è niente di personale, è un investimento.» Corona ha seguito la vostra palestra fino in Russia. Lui la chiama passione, Dora la chiama persecuzione.", "Corona ha comprato la lega, l'arena, i popcorn. Gli manca una cosa sola. «Venticinque anni di vittorie e non so ancora se qualcuno mi abbia mai colpito sul serio. Tu fallo.»"],
		end = "Corona firma l'atto lì sul tappeto, con il sangue dal naso che fa da timbro. La palestra è vostra. Dora ricontrolla la cifra tre volte, poi appoggia la calcolatrice e ti abbraccia."},
	"cognome": {title = "Il cognome", route = ["strada", "leghe"], coach = "don", manager = "sal", rival = "kane",
		tale = "Tutti conoscono suo padre. Tutti ricordano come è finito.",
		intro = [
			{who = "voce", place = "strada", say = "Un momento, un momento! Quello lì è il figlio! Ventidue anni fa ho urlato il nome di suo padre in diretta, la notte del destro di Kane. Dicono che il ragazzo non abbia mai voluto salire su un ring. E allora che ci fa qui?",
				choices = [["Faccio due passi", {xp = [1, 60]}, "Due passi, dice! Signori, camminava così anche suo padre!"], ["Finisco una cosa", {fame = 4}, "Avete sentito? Io ho la pelle d'oca e il microfono spento!"]]},
			{who = "don", place = "strada", say = "All'angolo di tuo padre c'ero io. L'asciugamano l'ho tirato tardi. Se vuoi farlo sul serio si parte dal vicolo, come lui. E stavolta l'asciugamano lo tengo in mano dal primo round."}],
		found = [
			{who = "sal", place = "strada", say = "Con quel cognome si salta la fila, ragazzo! Niente gabbie, niente paglia: direttamente i guantoni buoni. Il rovescio della medaglia? Che si aspettano tutti tuo padre. E tuo padre, con rispetto, era un mostro.",
				choices = [["Io non sono lui", {xp = [3, 60]}, "Ecco. Questa la mettiamo sui manifesti."], ["Meglio così", {fame = 5}, "La faccia tosta è la sua, comunque."]]}],
		arrive = {"leghe": [{who = "sal", place = "europa", say = "Ti ricevono tutti, e tutti ti guardano le mani. Scegli da che parte cominciare. E, {nome}, Victor Kane combatte ancora. Non l'ha detto nessuno, lo sto dicendo io."}]},
		meet = ["Victor Kane è venuto a vederti in un vicolo. A cinquant'anni sembra ancora scolpito male. «Fammi vedere se il mento è di famiglia.»", "«L'altra volta ho tenuto il freno.» Kane si toglie l'orologio, lo appoggia sulla corda. «Tuo padre me lo chiese, di non fermarmi. Non te l'ha mai raccontato?»", "Stesso palazzetto, stessa notte di novembre, ventidue anni dopo. Kane ti aspetta al centro. «Io quel destro lo sogno ancora. Uno dei due, stanotte, smette.»"],
		end = "Kane, in ginocchio, ti tiene il polso. «Mi aveva detto: se mai mio figlio ci arriva, perdi bene.» All'angolo, Don Carmine ha ancora l'asciugamano in mano. Non gli è servito."},
	"valigia": {title = "Una valigia sola", route = ["messico", "strada", "leghe"], coach = "zurda", manager = "ines", rival = "cicatrice",
		tale = "Un pugno alla persona sbagliata, e due continenti da attraversare.",
		intro = [
			{who = "", place = "messico", say = "Una rissa, un pugno solo, l'uomo sbagliato. {nome} ha una valigia, una giacca non sua e qualcuno alle spalle. In fondo alla strada bianca c'è una luce, e della paglia."},
			{who = "ines", place = "messico", say = "Quella mano è rotta da due giorni e tu ci porti la valigia. Siediti. Chi ti cerca non verrà qui: qui ti guardano tutti, e nessuno ha visto niente. Però devi guadagnarti la sedia.",
				choices = [["Quanto costa la sedia?", {money = 80}, "Cinque vittorie. Il resto te lo tieni."], ["Passerà, la mano", {xp = [3, 60]}, "Questo lo dicono anche i galli."]]}],
		found = [
			{who = "zurda", place = "messico", say = "El Patrón spazza la sua gabbia da solo, stasera. Ti seguo, io qui ho finito. Però a una condizione: smettila di guardarti alle spalle. Si combatte male con la testa girata.",
				choices = [["Torno a casa mia", {fame = 3}, "Casa tua. Un vicolo, immagino. Ho visto di peggio, ci sono nata."], ["Insegnami quel montante", {xp = [0, 80]}, "Parte dal tallone. No. Dal tallone, ho detto."]]}],
		arrive = {"strada": [{who = "ines", place = "strada", say = "Quindi questo è il posto da dove sei scappato. Lupo dice che il vicolo si è ricordato di te. E c'è uno con la faccia tagliata che chiede in giro."}],
			"leghe": [{who = "ines", place = "strada", say = "Buone notizie e notizie strane. Le leghe ti vogliono. E l'uomo che ti insegue ha chiesto di iscriversi anche lui."}]},
		meet = ["Eccolo, l'uomo sbagliato. Dante Cicatrice, un taglio nuovo in faccia, forma del tuo anello. «Quella è la mia giacca.»", "«Tre treni, una nave e un mulo.» Dante si siede per riprendere fiato. «Ti ammazzo. Un minuto e ti ammazzo.»", "Dante Cicatrice stasera indossa una giacca uguale alla tua. Se l'è fatta rifare. «Ormai ti conosco meglio di mia moglie. Finiamola, così poi non so più cosa fare.»"],
		end = "Ti sfili la giacca e gliela posi sulle spalle. Dante la guarda, controlla la fodera. «C'è ancora il biglietto del treno.» Inés dice che adesso di valigie ne servono due."}}

## Who gets which story. The author and his friends never share one.
const OF := {"Gabriele D.": "marciapiede", "Flavio C.": "paglia", "Maser B.": "gelo", "Mattia T.": "palestra"}

## Things that happen between one fight and the next. where: "", "sotto" (before the leagues), a
## place, or "leghe". after: fights already fought. again: may come back.
const EVENTS: Array[Dictionary] = [
	{id = "busta", where = "sotto", after = 2, who = "busta", say = "Mi chiamo Grigi. Il prossimo incontro è già scritto: lei cade al momento giusto e in questa busta ce ne sono dieci volte tanti. Nessuno lo saprà mai. Tranne me, si capisce.",
		choices = [["Riprenda la busta", {fame = 6, next = {foe = 1.12, purse = 1.6}}, "Peccato. Il suo avversario ha appena ricevuto un incoraggiamento. Buona fortuna."], ["Quanto c'è dentro?", {money = 1500, fame = -8, grudge = 1}, "Saggio. La sua gente comincerà a guardarla in modo strano. Ci si abitua."], ["Lo butti fuori, {coach}", {next = {power = 1.1}, points = 1}, "Il signor Grigi scende le scale molto in fretta, e non per scelta."]]},
	{id = "tito", where = "", after = 3, who = "tito", say = "Scusa. Tu sei {nome}? A scuola dicono che perdi sempre e io ho detto che non è vero e mi hanno dato uno spintone. Mi insegni una cosa sola?",
		choices = [["A stare in equilibrio", {xp = [3, 80], fame = 3}, "Piedi larghi. Così? Guarda! Non cado!"], ["A non menare", {xp = [2, 80], fame = 4}, "...Ma tu lo fai per lavoro. Vabbè. Ci provo."], ["Vieni a vedermi, ti riservo un posto", {fame = 6, next = {health = 6}}, "In PRIMA FILA? Lo dico a tutti. LO DICO A TUTTI!"]]},
	{id = "tito2", where = "leghe", after = 10, needs = "tito", who = "tito", say = "Ti ricordi di me? Ho vinto il torneo della scuola! Di scacchi. Però stavo in piedi con i piedi larghi, come hai detto tu.",
		choices = [["Fammi vedere la medaglia", {fame = 5, next = {health = 10}}, "Tienila tu per stasera. Però me la ridai!"], ["Scacchi? Insegnami", {xp = [1, 100]}, "Prima regola: devi sapere cosa fa l'altro prima che lo faccia. Ah, la sapevi?"]]},
	{id = "nocche", where = "", after = 2, again = true, who = "medico", say = "Questa mano è gonfia. Posso fasciarla bene, e perde un po' di forza. O posso fare finta di non averla vista, e la perde dopo, tutta insieme.",
		choices = [["La fasci", {next = {power = 0.94, health = 10}}, "Bravo. Le mani servono anche per tagliare la bistecca."], ["Finga pure", {next = {power = 1.08, health = -10}}, "Io però il foglio lo firmo a matita."], ["Rinviamo di una settimana", {money = -200, points = 1}, "La prima cosa sensata che sento in questo posto."]]},
	{id = "sparring", where = "", after = 1, again = true, who = "coach", say = "C'è uno che si offre come sparring. Forte, un po' troppo forte. Potrebbe insegnarti qualcosa. O romperti qualcosa.",
		choices = [["Fallo entrare", {xp = [0, 90], next = {health = -8}}, "Avete visto? Adesso il gancio lo porti anche tu così."], ["Solo tecnica, niente colpi", {xp = [1, 70]}, "Noioso e utile. Come le verdure."], ["Oggi si corre", {xp = [2, 70]}, "E allora corri. Io ti seguo in bicicletta."]]},
	{id = "giornale", where = "", after = 4, who = "voce", say = "Due parole per la radio! Il prossimo avversario ha detto che le ricordi suo cugino, quello che si è addormentato in lavatrice. Che gli rispondiamo?",
		choices = [["«Porti anche il cugino»", {fame = 7, next = {foe = 1.08, purse = 1.3}}, "HAHA! Questa va in apertura! Lui sta già spaccando qualcosa, lo sento da qui."], ["«Rispondo sul tappeto»", {fame = 4}, "Breve. Efficace. Mi hai rovinato mezz'ora di trasmissione."], ["Niente, silenzio", {next = {breath = 1.12}}, "Il silenzio alla radio, capisci bene, è un problema mio."]]},
	{id = "scommessa", where = "sotto", after = 3, again = true, who = "manager", say = "Uno in fondo è pronto a raddoppiare la borsa se accetti di partire con un occhio già nero. Dice che rende la cosa più interessante.",
		choices = [["Che mi colpisca", {next = {health = -18, purse = 2.0}}, "Dieci secondi di silenzio. Poi un rumore di frutta. Ora vale il doppio."], ["Digli di no", {fame = 2}, "Detto. Ha perso interesse e il cappello."]]},
	{id = "paura", where = "sotto", after = 2, who = "coach", say = "Stanotte non hai dormito. Lo vedo da come ti allacci le scarpe. Sai qual è la differenza tra chi ha paura e chi no? Il secondo dura meno.",
		choices = [["Ho paura di perdere", {xp = [3, 80]}, "Allora siamo in due. Uno per parte, reggiamo meglio."], ["Ho paura di vincere", {xp = [1, 80]}, "Questa è più rara. E più costosa. Tieni alta la guardia, anche fuori di qui."], ["Non ho paura", {next = {power = 1.06, breath = 0.92}}, "Bugiardo. Ma lo dici bene."]]},
	{id = "festa", where = "", after = 5, again = true, who = "manager", say = "Stasera ci invitano. Gente che conta, tartine, fotografi. Domani però hai la sveglia alle cinque.",
		choices = [["Andiamo un'ora", {fame = 5, next = {breath = 0.92}}, "Un'ora, hai detto. Sono le quattro del mattino."], ["Vacci tu per me", {fame = 2, points = 1}, "Ho mangiato per due. Ho stretto mani per otto."], ["Vado solo a mangiare", {next = {health = 6}}, "Ventidue tartine. Hanno spento le luci per farti uscire."]]},
	{id = "lettera", where = "", after = 6, who = "", say = "Una lettera senza mittente. Dentro c'è la foto del tuo primo incontro. Dietro, in stampatello: «Io c'ero. Non mollare adesso.»",
		choices = [["Attaccala allo specchio", {xp = [3, 100]}, "Da oggi, ogni mattina, ti guardi com'eri."], ["Portala nel borsone", {next = {health = 8, power = 1.05}}, "Pesa due grammi. Li senti tutti."]]},
	{id = "neve", where = "russia", after = 1, who = "coach", say = "C'è un buco nel ghiaccio, lì in fondo. Quelli di qui ci entrano prima di combattere. Dicono che dopo non senti più niente. In tutti i sensi.",
		choices = [["Dentro", {xp = [3, 100], next = {health = -6}}, "Tre secondi. Nove, per orgoglio. Le tue urla si sono sentite fino al molo sei."], ["Solo i piedi", {xp = [2, 60]}, "I vecchi ridono. Uno ti offre il tè. È il tè più buono della tua vita."]]},
	{id = "gallo", where = "messico", after = 1, who = "", say = "Fernando, il gallo, è scappato dalla gabbia e gira per la paglia come se fosse suo il posto. Tutti guardano te, come se toccasse a te.",
		choices = [["Prendilo", {xp = [1, 100]}, "Undici minuti. Ti ha fintato due volte a sinistra. È il miglior allenamento sui riflessi che tu abbia mai fatto."], ["Lascialo andare", {fame = 5}, "Il cancello cigola, un canto lontano. Domani metà paese ti offre da bere, l'altra metà ti cerca."], ["Scommetti su di lui", {money = 350}, "Nessuno ha mai capito come, ma ha vinto."]]},
	{id = "tequila", where = "messico", after = 2, who = "manager", say = "Il dottore del Palenque dice che per quella costola ha solo due rimedi: tre settimane di riposo, o quella bottiglia lì.",
		choices = [["La bottiglia", {next = {health = 10, breath = 0.88}}, "Non senti la costola. Non senti neanche le gambe."], ["Stringo la fascia", {xp = [3, 70], next = {health = -5}}, "Respiri a metà. L'altra metà la metti nei pugni."]]},
	{id = "carbone", where = "russia", after = 2, again = true, who = "", say = "Al molo cercano due braccia per scaricare carbone fino all'alba. Pagano subito. E le tue sono le uniche ancora sveglie.",
		choices = [["Scarico io", {money = 260, xp = [0, 80], next = {health = -6}}, "Alle sei hai la schiena di un altro e le mani nere. I soldi sono caldi, però."], ["Dormo", {next = {health = 6}}, "Per una volta il corpo ringrazia."]]},
	{id = "bambini", where = "strada", after = 1, who = "", say = "I ragazzini del palazzo hanno disegnato un ring con il gesso sotto casa tua. Uno di loro fa te. Perde apposta, perché dice che così poi si rialza.",
		choices = [["Fammi vedere come fai me", {fame = 4, xp = [3, 60]}, "Cammina storto, con la testa bassa. È identico."], ["Io quello che sta a terra lo so fare", {fame = 5}, "Ti sei sdraiato sul gesso. Hanno contato fino a nove. Poi si è fermato il traffico."]]},
	{id = "vicino", where = "strada", after = 2, again = true, who = "coach", say = "Il fornaio dice che se gli scarichi la farina per una settimana ti dà pane e venti sacchi da sollevare. Cinquanta chili l'uno.",
		choices = [["Ci sto", {xp = [3, 100]}, "Al settimo giorno i sacchi sembrano cuscini. Al settimo giorno sogni la farina."], ["Solo il pane", {money = 40}, "Ti ha dato anche una focaccia. Per la faccia tosta."]]},
	{id = "sponsor", where = "leghe", after = 6, who = "manager", say = "Una marca di materassi vuole il tuo nome. Lo slogan è «Ti stende lui». Pagano bene, ma devi fare la pubblicità in pigiama.",
		choices = [["Dove firmo?", {money = 4000, fame = 3}, "Pigiama a righe. Tua zia l'ha già registrata."], ["Mai in pigiama", {fame = 6, xp = [0, 60]}, "Dicono che hai carattere. I materassi li fa il tuo prossimo avversario."], ["Mandaci il mio avversario", {next = {foe = 0.93}}, "Ha accettato. Ha girato fino alle tre. Domani avrà un sonno..."]]},
	{id = "spia", where = "leghe", after = 7, again = true, who = "manager", say = "Mi hanno offerto i filmati degli allenamenti del prossimo. Illegale? Diciamo ineducato. Costano.",
		choices = [["Comprali", {money = -1500, next = {foe = 0.90}}, "Guarda qui: prima del destro alza il sopracciglio. Il SOPRACCIGLIO, ti rendi conto?"], ["Lo scopro da solo", {xp = [1, 70]}, "Purista. I puristi mi rovinano il mestiere."]]},
	{id = "antidoping", where = "leghe", after = 8, who = "medico", say = "Controllo a sorpresa. Tutto pulito, complimenti. Il suo avversario invece mi ha dato un campione di aranciata.",
		choices = [["Lo squalifichi", {money = 2500, fame = -2}, "Vince a tavolino mezza borsa. La gente fischia, ma la gente non fa i prelievi."], ["No. Lo voglio davanti", {fame = 9, next = {foe = 1.10, purse = 1.5}}, "Lei è matto. Glielo scrivo nella cartella."]]},
	{id = "folla", where = "leghe", after = 9, again = true, who = "voce", say = "Il pubblico ha una canzone per te! È stonata, dura quattro minuti e nella seconda strofa sbagliano il nome. Entri con quella?",
		choices = [["Certo che entro con quella", {fame = 6, next = {power = 1.06}}, "Ventimila persone sbagliano il tuo nome TUTTE INSIEME. Meraviglioso."], ["Entro in silenzio", {next = {breath = 1.12}}, "Si sentivano i tuoi passi. Ho avuto paura persino io."]]},
	{id = "gigante", where = "leghe", after = 8, who = "manager", say = "Un pazzo miliardario mette una borsa tripla se il prossimo lo affronti mentre lui è al massimo: pagato, allenato, riposato.",
		choices = [["Triplo, hai detto?", {next = {foe = 1.18, purse = 3.0}}, "Triplo. Ho già ordinato la macchina."], ["Con la salute non si scherza", {next = {health = 5}}, "Parli come mia madre. Mia madre ha novantotto anni, in effetti."]]},
	{id = "vecchio", where = "leghe", after = 12, who = "coach", say = "Io una volta ho avuto uno come te. Più bravo, scusa. Ha smesso di ascoltarmi il giorno che ha comprato la macchina rossa. Tu che macchina vuoi?",
		choices = [["Vado in autobus", {xp = [2, 100]}, "Ecco. Linea quarantadue. Ti fa bene anche alle gambe."], ["Rossa. Ma guidi tu", {fame = 3, xp = [1, 80]}, "...Va bene. Ma la radio la scelgo io."]]},
	{id = "notte", where = "", after = 8, again = true, who = "", say = "Le tre di notte. Il sacco nell'angolo oscilla ancora, anche se nessuno lo tocca da un'ora.",
		choices = [["Altri dieci minuti", {xp = [0, 90], next = {health = -5}}, "Diventano novanta. All'alba il sacco ha una forma nuova, ed è la tua."], ["A letto", {next = {breath = 1.10, health = 5}}, "Il sacco si ferma da solo. Finalmente."]]},
	{id = "perso", where = "", after = 1, lost = 2, again = true, who = "coach", say = "Due di fila. E allora? Io ne ho persi undici di fila, una volta. Il dodicesimo l'ho perso anche quello, ma con più eleganza. Che facciamo?",
		choices = [["Ricominciamo dalle basi", {points = 2}, "Così si parla. Piede sinistro. No. L'altro sinistro."], ["Voglio subito la rivincita", {next = {power = 1.10, health = 8}}, "Va bene. Ma la rabbia la metti nelle gambe, non nella faccia."]]},
	{id = "serie", where = "", after = 5, won = 4, again = true, who = "coach", say = "Quattro di fila. Ti sei accorto che non mi chiedi più niente? Quando uno smette di fare domande, di solito il pavimento gli risponde.",
		choices = [["Cosa sbaglio?", {points = 1, xp = [1, 60]}, "Il gomito. Il GOMITO. Grazie, erano tre settimane che aspettavo."], ["Niente, a quanto pare", {fame = 5, next = {foe = 1.06}}, "Speriamo che tu abbia ragione. L'altro si sta allenando adesso."]]}]

const LOSSES: Array[String] = ["Il soffitto è più interessante di quanto pensassi. Ci sono undici crepe.", "Qualcuno spegne le luci prima che tu abbia finito di alzarti.", "In macchina non parla nessuno. Poi qualcuno accende la radio, piano.", "Ghiaccio, silenzio, ghiaccio.", "Hai imparato una cosa. Ha fatto male, quindi te la ricorderai."]
const WINS: Array[String] = ["Fuori piove, ma tu non te ne accorgi.", "Qualcuno grida il tuo nome. Quasi giusto.", "Le mani tremano ancora quando conti i soldi.", "Il {coach_role} non dice niente. Annuisce. È tantissimo.", "Metà di chi ti fischiava adesso ti offre da bere."]


static func origin_for(who: String, taken: Array, luck: int) -> String:
	if OF.has(who):
		return OF[who]
	var free := ORIGINS.keys().filter(func(id: String) -> bool: return not id in taken)
	if free.is_empty():
		free = ORIGINS.keys()
	return free[posmod(luck, free.size())]


## Something may happen tonight. {} = a quiet week.
static func event(c: Career) -> Dictionary:
	var under := not Circuits.is_league(c.here())
	var able := EVENTS.filter(func(e: Dictionary) -> bool:
		var there: bool = e.where == "" or e.where == c.here() or e.where == "sotto" and under or e.where == "leghe" and not under
		var known: bool = e.id in c.seen
		return there and c.fights() >= int(e.after) and (not known or e.get("again", false) and c.recent.find(e.id) < 0) \
			and (not e.has("needs") or e.needs in c.seen) and c.lost_run >= int(e.get("lost", 0)) and c.won_run >= int(e.get("won", 0)))
	if able.is_empty():
		return {}
	# What has a reason to happen comes first.
	var urgent := able.filter(func(e: Dictionary) -> bool: return e.has("lost") or e.has("won") and not e.id in c.seen)
	if urgent.size():
		return urgent[0]
	return able[randi() % able.size()]
