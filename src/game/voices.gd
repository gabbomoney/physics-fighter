class_name Voices
extends RefCounted
## What the men of the arena say: coming in, hurt, winning, after killing you, dying. quirk is
## for the moment that makes their role (see Quirk).

const LINES := {
	&"toro": {hello = ["Vieni qui, piccolo.", "Spostati tu, io non freno.", "Ho già buttato giù due muri, oggi."],
		hurt = ["Mi hai fatto il solletico.", "Adesso mi hai fatto girare la testa. Male per te."], ahead = ["Sento le tue ossa. Belle.", "Resta in piedi, dai."], won = ["Te l'avevo detto di spostarti."], lost = ["Il muro... stavolta eri tu."]},
	&"ercole": {hello = ["Guardami bene. È l'ultima cosa che vedi.", "Tocca, tocca pure. È tutto vero.", "Ho sollevato gente più pesante di te. Con una mano."],
		hurt = ["Sono... solo... sudato.", "Aspetta che riprendo fiato."], ahead = ["Vuoi che ti faccia vedere l'altro bicipite?", "Non è nemmeno il braccio buono."], won = ["Forza. Tutta la vita solo forza."], lost = ["Tutti questi muscoli, e il fiato di un bambino."]},
	&"torre": {hello = ["Da quassù sembri già a terra.", "Com'è il tempo, laggiù?", "Ti ho visto arrivare ieri."],
		hurt = ["Basta. Lì. Sotto. No.", "Troppo vicino, non ti vedo nemmeno."], ahead = ["Allunga, allunga. Non ci arrivi.", "Potrei farlo da seduto."], won = ["Ti ho perso di vista. Ah, eccoti, sei per terra."], lost = ["Cadere da quest'altezza fa male due volte."]},
	&"tasso": {hello = ["Più sei alto, più fai rumore.", "Guarda in basso. Più in basso.", "Io scavo. Tu cadi."],
		hurt = ["Ancora! Io sotto ci vivo!", "Morde anche il tasso, sai?"], ahead = ["Le costole, vero? Sono la mia parte preferita.", "Un'altra buca, un'altra buca."], won = ["La tua tana la scavo io."], lost = ["Mi hai stanato. Bravo."]},
	&"lince": {hello = ["Prova.", "Dove guardi?", "Ti concedo tre tentativi."],
		hurt = ["Un graffio. Solo un graffio.", "Mi hai vista... mi hai visto."], ahead = ["Due. Te ne resta uno.", "Sei lento come un pomeriggio."], won = ["Finiti i tentativi."], lost = ["Una volta sola. Ne bastava una."]},
	&"botte": {hello = ["Colpisci pure. Io aspetto.", "Ho mangiato adesso, fai piano.", "Qui dentro ci sta anche il tuo pugno."],
		hurt = ["In faccia no! In faccia no!", "Ohi. Questa la sentivo."], ahead = ["È tutta sostanza, bello mio.", "Hai fame? Io sempre."], won = ["Peccato, volevo il bis."], lost = ["Rotolo via da solo, grazie."]},
	&"ladro": {hello = ["Non guardare me. Guarda in alto.", "Bella collana. Ah, non ce l'hai più.", "Ti cade qualcosa. Controlla, controlla."],
		hurt = ["Ehi! Le mani a posto le tengo io!", "Te lo restituisco, giuro!"], ahead = ["Senti che ti manca qualcosa? Indovina.", "Leggero, eh? Ti ho alleggerito io."], won = ["Adesso le tasche. Con calma."], lost = ["Va bene, va bene. Te lo ridò. Quasi tutto."], quirk = ["Questo fiato era tuo? Adesso è mio.", "Grazie, ne avevo giusto bisogno."]},
	&"veterano": {hello = ["Ho seppellito gente migliore di te.", "Ventidue cicatrici. Vuoi vedere la prossima?", "Con calma, ragazzo. La fretta l'ho già uccisa."],
		hurt = ["La schiena... maledetta schiena.", "Buono. Come quello che mi fece questa."], ahead = ["Errore. Ancora errore.", "Lo fanno tutti, al terzo minuto."], won = ["Un altro nome da ricordare."], lost = ["Finalmente. Ero stanco davvero."]},
	&"folle": {hello = ["Ancora! ANCORA!", "Ahah! Hai la testa a forma di melone!", "Ieri ho morso una lancia!"],
		hurt = ["SÌ! Così! Più forte!", "È MIO quel sangue? Che bel colore!"], ahead = ["Non scappare, stiamo giocando!", "Balla! Balla con me!"], won = ["Ti sei addormentato? Svegliati! Giochiamo!"], lost = ["Ahah... ah... che bella... giornata."]},
	&"maestro": {hello = ["Mostrami cosa hai imparato.", "Prima lezione: non sei pronto.", "Conosco già i tuoi prossimi tre colpi."],
		hurt = ["Interessante. Chi te l'ha insegnato?", "Finalmente un allievo."], ahead = ["Lo ripeti sempre, quel colpo.", "Seconda lezione: respira."], won = ["Bocciato."], lost = ["Non ho più niente da insegnarti."]},
	&"gorilla": {hello = ["Uh.", "Uh. Uh.", "Tu piccolo. Io stringo."],
		hurt = ["Gambe. Male. Gambe.", "UH!"], ahead = ["Uh uh uh!", "Tu rompi facile."], won = ["Uh."], lost = ["...uh."]},
	&"cavallo": {hello = ["Hai mai preso un calcio da un cavallo?", "Le mani le lascio a te.", "Occhio agli stinchi. Anzi, occhio e basta."],
		hurt = ["Ehi, sopra no!", "Mi hai azzoppato? Quasi."], ahead = ["Domani non cammini. Fidati.", "Questa era di riscaldamento."], won = ["Corri, adesso. Ah, non puoi."], lost = ["Quando il cavallo cade, si sa come finisce."]},
	&"scheletro": {hello = ["Io sono già morto una volta.", "Senti questo rumore? Sono io che respiro.", "Non c'è niente da colpire, qui."],
		hurt = ["Si è mosso qualcosa. Non doveva.", "Attento, si smonta."], ahead = ["Ti sto già scavando il posto.", "Freddo, vero?"], won = ["Benvenuto dalla mia parte."], lost = ["Due volte. Non mi era mai successo."]},
	&"macellaio": {hello = ["Di solito li appendo, dopo.", "Che tagli belli, che hai.", "Quanto pesi? Così, per curiosità."],
		hurt = ["Ti sei bruciato la cena.", "Il coltello... no, giusto, a mani nude."], ahead = ["Costata. Filetto. Spalla.", "Senti che morbido, adesso."], won = ["Lo incarto o lo mangia qui?"], lost = ["Mi hai fatto a fette tu."]},
	&"pugile": {hello = ["In guardia.", "Sinistro, destro, e poi ci salutiamo.", "Pulito. Mi raccomando, pulito."],
		hurt = ["Bel gancio. Davvero.", "Le gambe no, non vale!"], ahead = ["Jab. Jab. Lo vedi? No? Jab.", "Alza le mani, è gratis."], won = ["Uno, due, tre... dieci."], lost = ["Ai punti avrei vinto io."]},
	&"lottatore": {hello = ["Vieni, abbracciami.", "Queste orecchie me le hanno rotte in quaranta. Tutti morti.", "Io da vicino divento affettuoso."],
		hurt = ["Il mento! Lascia stare il mento!", "Non mollo. Non ho mai mollato."], ahead = ["Da qui non esci più.", "Senti come stringe?"], won = ["Dormi, dormi."], lost = ["Mollo. Prima volta in vita mia."]},
	&"ombra": {hello = ["Dietro di te.", "Sei sicuro che sono qui?", "Hai già sbagliato due volte e non lo sai."],
		hurt = ["Mi hai toccato. Nessuno mi tocca.", "Un raggio di luce. Fastidioso."], ahead = ["Di là. No. Di là.", "Colpisci l'aria benissimo."], won = ["Sparisci anche tu."], lost = ["A mezzogiorno... le ombre non ci sono."]},
	&"vecchio": {hello = ["Figliolo, ti si vede tutto in faccia.", "Ai miei tempi ti avrebbero già mangiato i leoni.", "Fai in fretta, che ho la minestra sul fuoco."],
		hurt = ["Piano, piano. Ho settant'anni.", "Questo me lo ricorderò. Forse."], ahead = ["Vedi? Lo sapevo ieri che lo facevi.", "Alza la guardia, che mi fai pena."], won = ["Vai a casa. Copriti, che fa freddo."], lost = ["Era ora. Mi facevano male i piedi."], quirk = ["Mio nipote picchia più forte.", "Tu non dormi abbastanza, si vede.", "Una volta qui era tutta sabbia. Anche adesso."]},
	&"cinghiale": {hello = ["GRRR.", "Spostati o ti sposto.", "Dritto! Solo dritto!"],
		hurt = ["GRRRAAH!", "Mi sono solo inciampato!"], ahead = ["Bum! Ancora! Bum!", "Non c'è niente dietro di te. A parte il muro."], won = ["Asfaltato."], lost = ["Dovevo... girare..."]},
	&"danzatore": {hello = ["Senti il ritmo?", "Uno, due, tre, e tu cadi sul quattro.", "Non pestarmi i piedi."],
		hurt = ["Mi hai fatto perdere il tempo!", "Fuori tempo. Fuori tempo."], ahead = ["E giro! E calcio! Applausi!", "Sei rigido, sciogliti."], won = ["Fine della musica."], lost = ["Che finale... inaspettato."]},
	&"soldato": {hello = ["Ordini sono ordini.", "Terza legione. Tu?", "Avanzo. Tu arretri. Semplice."],
		hurt = ["Ferita leggera. Proseguo.", "Linea rotta. La ricompongo."], ahead = ["Posizione conquistata.", "Mantieni la guardia, civile."], won = ["Territorio preso."], lost = ["Chiedo... il congedo."]},
	&"fabbro": {hello = ["Tieni ferma la testa.", "Batto il ferro. Tu sei il ferro.", "Scaldati bene, poi ti piego."],
		hurt = ["Hai la mano pesante. Vuoi un lavoro?", "Crepa piccola. Si salda."], ahead = ["Ancora due colpi e sei un cancello.", "Suona vuoto, qui dentro."], won = ["Lavoro finito."], lost = ["Mi hai spento la fornace."]},
	&"braccio": {hello = ["Il sinistro è di mio fratello piccolo. Il destro no.", "Non fissarlo. Va bene, fissalo.", "Lo alleno da solo. Solo lui."],
		hurt = ["Non il braccio! Tutto, ma non il braccio!", "Sono magro, mica di carta!"], ahead = ["Salutalo. Lui ti ha già salutato.", "Tranquillo, ne ho uno solo così."], won = ["Un braccio basta e avanza."], lost = ["Dovevo allenare anche il resto."]},
	&"mancino": {hello = ["Dall'altra parte. No, l'altra.", "Mi hanno sempre detto che ero sbagliato.", "Stringiamoci la mano. Quella giusta."],
		hurt = ["Al contrario fa male uguale.", "Hai capito il trucco? No, eh?"], ahead = ["Aspettavi il destro, vero?", "Sinistra. Sempre sinistra."], won = ["Sbagliato il lato. Peccato."], lost = ["Mi hai letto allo specchio."]},
	&"testone": {hello = ["Bussa pure. Non c'è nessuno.", "Ci rompo le noci, con questa. E i nasi.", "Hai sentito? Era un muro. Ha perso."],
		hurt = ["La pancia non vale!", "Pensare no, ma sentire sento."], ahead = ["Come stanno le nocche?", "Toc toc."], won = ["Sogni d'oro."], lost = ["Mi è venuto mal di testa. La prima volta."]},
	&"mulo": {hello = ["Non mi metto mai dietro nessuno. Tu sì.", "Testardo io? No. No. No.", "Spingi quanto vuoi, io da qui non mi muovo."],
		hurt = ["Ihh! Quello era cattivo!", "Non mi sposto lo stesso."], ahead = ["Fino a Ostia ti mando!", "Ti sei fatto male? Bene."], won = ["E lì rimani."], lost = ["Va bene, mi sposto."]},
	&"ubriaco": {hello = ["Ne vedo tre, di te. Meno male che ne basta uno.", "Hic. Dov'è l'uscita?", "Chi ha messo... la sabbia... sul pavimento?"],
		hurt = ["Non ho sentito niente. Davvero, niente.", "Mi hai versato il vino!"], ahead = ["L'ho fatto apposta? Non lo so!", "Ferma l'arena, che gira!"], won = ["Offri tu, la prossima."], lost = ["Buonanotte a tutti. Hic."]},
	&"buffone": {hello = ["Signore e signori, un pollo!", "Che faccia! Ah no, è proprio la tua.", "Facciamo che vinco io e tu ridi."],
		hurt = ["Ehi! Così rovini il trucco!", "Questa non era nella battuta!"], ahead = ["Bis! Bis! Bis!", "E per il prossimo numero: i tuoi denti!"], won = ["Inchino."], lost = ["Lo spettacolo... è finito."], quirk = ["Guarda, senza mani!", "Colpiscimi qui. Qui, dai. Paura?", "Sbadiglio. Scusa. Dicevi?"]},
	&"vigliacco": {hello = ["Io? No, c'è un errore, io vendo olive!", "Possiamo parlarne?", "Guarda, quello lì è più forte di me, prendi lui!"],
		hurt = ["Ahi! Ahi! Aiuto!", "Lo dico a mia madre!"], ahead = ["Scusa! Scusa! Tieni!", "Non volevo! Anzi sì!"], won = ["Ci sei cascato. Ci cascano tutti."], lost = ["Lo sapevo. Dovevo vendere olive."], quirk = ["Basta! Mi arrendo! Ho sei figli!", "No, ti prego! Sono finito, guarda!", "Pietà! Tregua! Pausa!"]},
	&"gemello": {hello = ["Ciao, me.", "Tranquillo, ti restituisco la faccia dopo.", "Mamma ha sempre preferito me."],
		hurt = ["Attento, quella è la nostra faccia!", "Fa male anche a te, vero?"], ahead = ["Lo avrei fatto anch'io. Anzi, l'ho fatto.", "So cosa pensi. Penso uguale."], won = ["Adesso Druso sono io."], lost = ["Bravo. Cioè, bravo io."]},
	&"vampiro": {hello = ["Buonasera. Che bel collo.", "Non mordo. Quasi mai.", "Che pelle delicata. Peccato."],
		hurt = ["Spreco. Tutto questo sangue per terra.", "Il sole non c'entra. Sei tu."], ahead = ["Delizioso.", "Ancora un sorso."], won = ["Grazie della cena."], lost = ["Chiudete... le tende."], quirk = ["Mi sento già molto meglio.", "Il tuo sangue mi sta benissimo."]},
	&"miccia": {hello = ["Non farmi arrabbiare. No, anzi: fallo.", "Tic. Tac.", "Mancano pochi centimetri di corda."],
		hurt = ["Senti odore di bruciato?", "Si scalda. Si scalda!"], ahead = ["Allontanatevi tutti!", "Tic tac tic tac!"], won = ["Bum."], lost = ["Era... bagnata..."], quirk = ["ADESSO SCOPPIO!", "La corda è finita!"]},
	&"monaco": {hello = ["Dopo di te.", "Chi ha fretta ha già perso.", "Io non combatto. Rispondo."],
		hurt = ["Il dolore è un ospite. Lo saluto.", "Accetto."], ahead = ["Hai colpito te stesso.", "Vuoi ancora parlare per primo?"], won = ["La pace sia con te. A lungo."], lost = ["Oggi ho imparato. Grazie."]},
	&"dormiglione": {hello = ["Zzz.", "Zzz... altri cinque minuti...", "Zzz... no mamma, oggi niente arena..."],
		hurt = ["Mi hai svegliato male, sai?", "Adesso non dormo più. E nemmeno tu."], ahead = ["Ti canto la ninna nanna.", "Dormi tu, adesso."], won = ["Finalmente silenzio."], lost = ["Zzz."], quirk = ["CHI MI HA SVEGLIATO?!", "Eh? Cosa? CHI È STATO?!"]},
	&"vetro": {hello = ["Non spingere, per favore.", "Uno solo. Il mio o il tuo.", "Vetro soffiato. Ma tagliente."],
		hurt = ["Crac. Hai sentito?", "Piano! Piano!"], ahead = ["Mi raccomando, non toccarmi.", "Te ne manca uno solo."], won = ["Neanche un graffio."], lost = ["Attento ai pezzi, che ti tagli."]},
	&"medico": {hello = ["Dica trentatré.", "Ho portato le bende. Per me.", "Allergie? Bene, non che cambi qualcosa."],
		hurt = ["Niente di grave. Per ora.", "Sutura, sutura, dove l'ho messa..."], ahead = ["Sento un rumore al costato. Era il mio pugno.", "Consiglio riposo. Lungo."], won = ["Ora del decesso: adesso."], lost = ["Medico... cura te stesso..."], quirk = ["Un minuto e sono come nuovo.", "Un punto qui, un punto lì. Fatto."]},
	&"attore": {hello = ["Essere o non essere. Per te, non essere.", "Silenzio in sala!", "Oggi muori tu. Domani, replica."],
		hurt = ["Che dolore! Che verità in questo dolore!", "Più pathos, più pathos!"], ahead = ["Il pubblico è con me.", "La tua parte finisce qui."], won = ["Applausi. Sipario."], lost = ["Stavolta... niente bis."], quirk = ["Scherzavo.", "Ci avevi creduto, eh?", "E ora, il secondo atto!"]},
	&"poeta": {hello = ["Rosa è il tramonto, viola il tuo occhio.", "Scrivo di te. Un verso corto.", "O tu che entri, fatti il naso buono."],
		hurt = ["Il mio sangue in rima col tuo.", "Ahi. Fa rima con guai."], ahead = ["Un pugno al petto, un altro alla milza.", "Che metrica, questa costola."], won = ["Fine del canto."], lost = ["L'ultimo verso... lo scrivi tu."], quirk = ["Cadono le foglie. E poi tu.", "Il vento parla piano. Io picchio forte.", "Dolce è la sera, amaro il mio gancio."]},
	&"becchino": {hello = ["Un metro e ottanta. Va bene quella di pino.", "Ti piace il lato ombra o il lato sole?", "Prego, si accomodi."],
		hurt = ["Non ho fatto la mia. Che distratto.", "Così mi rovini il vestito buono."], ahead = ["Stai già meglio, più rilassato.", "Fiori? Ne avevi amici?"], won = ["Prossimo."], lost = ["Almeno il posto lo so."], quirk = ["Sto scavando, tu continua pure.", "Hai preferenze per la scritta?", "Le spalle ci passano strette, ma ci passano."]},
	&"nobile": {hello = ["Che odore. Sei tu?", "Facciamo presto, ho ospiti a cena.", "Non toccarmi la tunica. Ah, non ce l'ho."],
		hurt = ["Questo lo pagherai.", "Servi! SERVI!"], ahead = ["Com'è noioso.", "Raddrizza la schiena, almeno per cadere."], won = ["Portatelo via."], lost = ["Non dite... a mio padre..."], quirk = ["COME OSI?! Il mio naso!", "Mi hai toccato. Tu. ME."]},
	&"gigante": {hello = ["...", "Tu piccolo. Io fame.", "Hanno alzato il cancello per me. Due volte."],
		hurt = ["GRAAH!", "Zanzara."], ahead = ["Schiaccio.", "Tu fermo."], won = ["Rotto."], lost = ["Io... stanco."]},
	&"bestia": {hello = ["Rrraaah!", "RRRAAAH!", "Hanno perso la chiave della mia gabbia."],
		hurt = ["RRR!", "Sangue. Mio. Male."], ahead = ["Corri! Mi piace quando corrono!", "RAAAH!"], won = ["Rrr..."], lost = ["Rrr... aah..."]},
	&"colosso": {hello = ["Torna a casa.", "La sabbia trema. Non sono i tuoi piedi.", "Ho aspettato. Adesso basta."],
		hurt = ["Una crepa.", "Me la ricordo, questa."], ahead = ["Pesi niente.", "Giù."], won = ["Era già finita prima."], lost = ["Anche le statue cadono."]},
	&"invitto": {hello = ["Quarantuno.", "Non ho mai perso. Non so nemmeno come si fa.", "Scegli tu come. Io scelgo quando."],
		hurt = ["È mio, questo sangue? Curioso.", "Così non va. Così non va."], ahead = ["Quarantuno, quasi.", "Ti stai comportando bene."], won = ["Quarantuno."], lost = ["Quaranta. Per sempre quaranta."]},
	&"montagna": {hello = ["Fame.", "Ho mangiato quello di prima. Era poco.", "Tu sei l'antipasto."],
		hurt = ["Digerisco.", "In faccia... no..."], ahead = ["Croccante.", "Ne vuoi ancora? Io sì."], won = ["Burp."], lost = ["Roma... trema..."]},
	&"titano": {hello = ["Inginocchiati.", "Mi hanno scolpito. Te ti hanno impastato.", "Io penso anche, purtroppo per te."],
		hurt = ["Una scheggia. Impossibile.", "Rifallo. Voglio capire come."], ahead = ["Marmo contro fango.", "Guarda come si fa."], won = ["Torna polvere."], lost = ["Allora... si può rompere..."]},
	&"boia": {hello = ["Tre. Due.", "Hai un ultimo desiderio? Troppo tardi.", "Conto i tuoi passi. Undici."],
		hurt = ["Uno.", "Ricomincio a contare."], ahead = ["Sei. Cinque.", "Collo sottile. Comodo."], won = ["Zero."], lost = ["Ho... perso il conto."]},
	&"re": {hello = ["Un altro.", "Cento sono passati da qui. Nessuno è uscito.", "Questa sabbia la conosco granello per granello."],
		hurt = ["Era da tanto che non sentivo niente.", "Bene. Finalmente bene."], ahead = ["Ti avevo quasi preso sul serio.", "Inchinati, adesso."], won = ["Centouno."], lost = ["La sabbia è tua. Trattala bene."]},
	&"minotauro": {hello = ["MUUUH!", "Sono uscito dal labirinto. Tu non esci di qui.", "Rosso. Vedo tutto rosso."],
		hurt = ["MUH! Un corno!", "Mi hai fatto vedere le stelle. ROSSE."], ahead = ["Al muro! Al muro!", "Corri, torero."], won = ["Olé."], lost = ["Il filo... qualcuno ha il filo..."]},
	&"golem": {hello = ["...", "Fango.", "Alzato. Colpire. Finito."],
		hurt = ["Crepa.", "Fango secco."], ahead = ["Colpire.", "Ancora."], won = ["Finito."], lost = ["Torno... fango."]},
}

static var _last := {}


## Never the same one twice in a row.
static func line(id: StringName, moment: String) -> String:
	var said: Array = LINES.get(id, {}).get(moment, [])
	if said.is_empty():
		return ""
	var key := String(id) + moment
	var k := randi() % said.size()
	if said.size() > 1 and k == int(_last.get(key, -1)):
		k = (k + 1) % said.size()
	_last[key] = k
	return said[k]


## What they say when they see who is waiting for them.
const FEAR: Array[String] = [
	"Sei... sei Druso? Quel Druso?", "Mi avevano detto che era il giorno libero di Druso.", "Ho una famiglia. Volevo solo dirlo.", "La statua ti fa più basso.",
	"Da vicino sei peggio che nei racconti.", "Mio figlio ha una tua statuina. Posso perdere piano?", "Hanno estratto a sorte. Ho perso io.", "Non mi tremano le gambe. È il vento.",
	"Se ti batto, diventano matti. Se perdo, è normale. Va bene così.", "Ho già salutato tutti, stamattina.", "Dicono che non dormi mai. È vero?", "Gridano il tuo nome. Il mio nemmeno lo sanno."]


static func fear() -> String:
	var k := randi() % FEAR.size()
	if k == int(_last.get("paura", -1)):
		k = (k + 1) % FEAR.size()
	_last["paura"] = k
	return FEAR[k]
