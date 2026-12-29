class_name Banter
extends RefCounted
## What they say while they fight, on top of the great moments of Voices. mid: whenever they
## feel like it. hit: a good one of theirs has landed. ouch: a good one of yours has.
## brink: they are about to go. Whoever has little to say (see QUIET) never borrows words.

const LINES := {
	&"orso": {mid = ["Tu correre. Io aspettare.", "Neve più dura di te.", "Vieni qui, fa caldo vicino a me.", "Io non fretta. Io inverno lungo.", "Zampa destra o zampa sinistra?"],
		hit = ["Zampata.", "Tu volato!"], ouch = ["Hm. Miele.", "Ancora, lì prude."], brink = ["Sento... tana... lontana..."]},
	&"luchador": {mid = ["La terza fila mi vede bene?", "Questa si chiama la Colomba Ubriaca!", "La maschera resta su, sia chiaro.", "Un applauso anche per lui, dai!", "Aspetta, la rifaccio più bella."],
		hit = ["¡OLÉ!", "E la gente impazzisce!"], ouch = ["Mi hai storto la maschera!", "Non sulla faccia! È in affitto!"], brink = ["Abbassate... le luci..."]},
	&"gallo": {mid = ["Quando parto te ne accorgi dopo.", "Sto ricaricando. Non guardare.", "Beccata in arrivo!", "Nel mio cortile si balla così.", "Conta fino a tre. Non ci arrivi."],
		hit = ["Cinque! Preso!", "Becco!"], ouch = ["Le penne!", "Mi hai preso mentre respiravo!"], brink = ["Un'altra raffica... solo una..."]},
	&"bombardiere": {mid = ["Lo senti che si carica?", "Non lo tiro finché non sono sicuro.", "Sto prendendo le misure.", "Tre metri di rincorsa, tre denti.", "Più ti muovi, più mi diverto."],
		hit = ["Boato.", "E ho tenuto il freno."], ouch = ["Mi hai fatto partire il colpo a vuoto!", "Questo mi ha svegliato."], brink = ["L'ultimo... lo tengo... per te..."]},
	&"volpe": {mid = ["Il piede davanti, figliolo.", "Risparmia il fiato, che poi ti serve.", "Questa finta l'ho inventata io.", "Guardi le mani. Guarda i fianchi.", "Un tempo per un gancio così ti offrivano da bere."],
		hit = ["Scuola vecchia.", "Quello non te lo aspettavi. Nessuno se lo aspetta."], ouch = ["La schiena! Piano con la schiena!", "Ben fatto. Peccato farlo a me."], brink = ["Mi manca... una sedia..."]},
	&"zanzara": {mid = ["Bzz bzz.", "Sono qui. No, qui. No, qui.", "Hai un livido nuovo. Conta.", "Uno in più, uno in meno...", "Più ti agiti, più ti pungo."],
		hit = ["Punto. Punto. Punto.", "Assaggiato."], ouch = ["Con la ciabatta no!", "Troppo grosso, quel pugno!"], brink = ["Sento... odore di zampirone..."]},
	&"macchina": {mid = ["Uno. Due. Corpo. Gancio.", "Temperatura normale.", "Ritmo invariato.", "Resta in posizione.", "Pausa non prevista."],
		hit = ["Pezzo conforme.", "Sequenza corretta."], ouch = ["Urto rilevato.", "Tolleranza superata."], brink = ["Olio... serve olio..."]},
	&"toro": {mid = ["Il muro è dietro di te. Volevo dirtelo.", "Io una marcia sola ho, ma è buona.", "Non è rabbia. È peso.", "Lo senti il terreno? Sono io.", "Scansati, dai. Se ci riesci."],
		hit = ["Permesso.", "Scusa, non freno."], ouch = ["Chi ha spento la luce?", "Ehi, le corna no!"], brink = ["Un'altra carica... l'ultima..."]},
	&"ercole": {mid = ["Questo muscolo qui non ha nemmeno un nome.", "Mia madre mi pesava con le mucche.", "Ti piacciono? Le ho fatte io.", "Aspetta, trovo la luce giusta.", "Non sudo. Brillo."],
		hit = ["E non stavo nemmeno contraendo.", "Destro. Si chiama Ercolino."], ouch = ["Attento all'addominale, è nuovo!", "Lì non sono allenato!"], brink = ["Mi si sgonfia... tutto..."]},
	&"torre": {mid = ["Quassù piove. Lì no?", "Ho visto casa tua. Bel tetto.", "Se cado ti faccio ombra.", "Parla più forte, sei lontano.", "Le porte le odio più di te."],
		hit = ["Consegna dall'alto.", "Ti è caduto qualcosa addosso?"], ouch = ["Hai preso la scala?", "Colpisci basso. Per forza."], brink = ["Sento che... pendo..."]},
	&"tasso": {mid = ["Dormo con un occhio aperto. E mordo con l'altro.", "Le tue caviglie parlano di te.", "Sotto si sta freschi.", "Una costola alla volta, senza fretta.", "Ti giro intorno, tu giri la testa. Perfetto."],
		hit = ["Trovata. Questa era la nona.", "Scavo, scavo..."], ouch = ["Il tetto! Cade il tetto!", "Mi hai preso il muso!"], brink = ["Torno... nella buca..."]},
	&"lince": {mid = ["Ti sta tremando la spalla sinistra.", "Io ti vedo anche se chiudo gli occhi.", "Hai respirato. Male.", "Silenzio. Sto scegliendo dove.", "Un passo falso. Ne aspetto un altro."],
		hit = ["Unghie.", "Già andata via."], ouch = ["Mi hai presa la coda!", "Troppo vicino. Colpa mia."], brink = ["Le mie sette vite... quante erano?"]},
	&"botte": {mid = ["Dai, tocca. Porta fortuna.", "Questa pancia ha una storia. Lunga.", "Dopo di te c'è la cena. Sbrigati.", "È vino rosso, qui. Qui invece bianco.", "Non sono lento. Sto digerendo."],
		hit = ["Offre la casa.", "Assaggia questa!"], ouch = ["Mi torna su il pranzo!", "Occhio che perdo il tappo!"], brink = ["Si è... svuotata..."]},
	&"ladro": {mid = ["Bella cintura. Era tua?", "Guarda! Un'aquila! ... Niente, ci ho provato.", "Ho già le chiavi di casa tua.", "Quante dita hai? Ricontale.", "Io non scappo. Vado a mettere al sicuro."],
		hit = ["E questo me lo segno sul conto.", "Preso. Colto. Rubato."], ouch = ["Al ladro! Ah no, sono io.", "Quello era un pugno onesto. Che schifo."], brink = ["Ti rendo tutto! Anche i sandali!"]},
	&"veterano": {mid = ["Alla tua età avevo ancora due orecchie.", "Vuoi un consiglio? No, tienitelo.", "Quel piede. Sempre quel piede.", "Ne ho visti dieci come te. Nove li ricordo.", "Ho più sabbia io nelle ossa che l'arena."],
		hit = ["Questo si chiama mestiere.", "L'ho imparato da uno che poi ho ucciso."], ouch = ["Ventitré. Con questa fanno ventitré.", "Quella spalla era già rotta. Pazienza."], brink = ["È lunga, la strada fino a terra..."]},
	&"folle": {mid = ["La sabbia mi ha detto il tuo nome!", "Facciamo a testate? Uno, due, tre... NO!", "Sento le campane! Sei tu che suoni?", "Ho dato un nome a ogni dente che perdo!", "Shhh! Il leone dorme. Quale leone? QUELLO!"],
		hit = ["Ding! Ding! Ding!", "Hai fatto un rumore bellissimo!"], ouch = ["Rifallo! Rifallo! RIFALLO!", "Ho visto il futuro! C'era un sasso!"], brink = ["Guardate! Volano... tutte quelle lucciole..."]},
	&"maestro": {mid = ["Il gomito. Dentro.", "Hai appena fatto quello che pensavo.", "Interrogazione a sorpresa.", "Non guardare le mani, guarda il petto.", "Chi ti ha insegnato? Digli di smettere."],
		hit = ["Pagina dodici.", "Questo era sul programma."], ouch = ["Ottimo. Otto meno.", "Rifallo più lento, che prendo nota."], brink = ["L'allievo... ha studiato..."]},
	&"gorilla": {mid = ["Uh uh. Tu uva. Io schiaccio uva.", "Io grande. Tu? No.", "Petto fa bum. Senti? Bum.", "Uh. Fame.", "Mani mie, albero tuo."],
		hit = ["UH! Preso!", "Bum!"], ouch = ["Uh?!", "No bello. NO BELLO."], brink = ["Io... stanco... uh."]},
	&"cavallo": {mid = ["Senti come gratta la sabbia?", "Le mani servono per mangiare.", "Da dove parte? Indovina.", "Mio padre correva al Circo. Davanti ai carri.", "Tieni gli stinchi bassi. Ah, sono già lì."],
		hit = ["Zoccolo!", "Senti che ferro?"], ouch = ["Le redini! Lascia le redini!", "Non si colpisce chi galoppa!"], brink = ["Mi cedono... tutte e quattro..."]},
	&"scheletro": {mid = ["Cric. Crac. È solo il ginocchio.", "Non mangio da marzo. Quale marzo, non so.", "La notte mi scambiano per una rete.", "Attento agli spigoli.", "Ci vediamo dall'altra parte. Tengo il posto."],
		hit = ["Osso su osso.", "Sono tutto gomiti."], ouch = ["Aspetta, mi è caduta una costola.", "Questa era da sinistra o da destra?"], brink = ["Di nuovo... quella luce..."]},
	&"macellaio": {mid = ["Girati un attimo. No, così va bene.", "Tenero. Tenero. Qui un po' duro.", "Il cliente vuole la spalla.", "Con le ossa ci faccio il brodo.", "Dieci anni e mai una lamentela."],
		hit = ["Un etto e mezzo. Lascio?", "Battuta fine."], ouch = ["Mi hai preso per una bistecca?", "Al sangue. Il mio, però."], brink = ["Chiudo... bottega..."]},
	&"pugile": {mid = ["Testa, corpo, testa. Semplice.", "Respira col naso, dilettante.", "I piedi vincono, le mani firmano.", "Sinistro. Lo rivedi tra poco.", "Bella guardia. Peccato per il resto."],
		hit = ["Punto.", "Pulito come l'acqua."], ouch = ["Mi hai letto. Bravo.", "Sto bene. Sto bene. Sto bene."], brink = ["Non gettate... la spugna..."]},
	&"lottatore": {mid = ["Non scappare, voglio solo stringerti.", "Hai un collo bellissimo per una presa.", "L'olio lo metto dopo.", "Vieni, ti insegno a cadere.", "Tre dita rotte, e stringo meglio di prima."],
		hit = ["Ecco, così stiamo più vicini.", "E adesso l'abbraccio."], ouch = ["Mi hai aperto la presa!", "Il mento, sempre il mento!"], brink = ["Le mani... non si chiudono più..."]},
	&"ombra": {mid = ["Quello che guardi non sono io.", "Ho cambiato lato mentre battevi gli occhi.", "Di notte sono ovunque.", "Il tuo respiro mi dice dove sei.", "Non girarti."],
		hit = ["Non l'hai visto. Nessuno lo vede.", "Buio."], ouch = ["Come hai fatto a trovarmi?", "Hai colpito il buio, e lui si è fatto male."], brink = ["Sta arrivando... il giorno..."]},
	&"vecchio": {mid = ["Stai dritto con la schiena, che poi ti viene la gobba.", "Mangi abbastanza?", "Questo colpo lo tirava già mio nonno.", "Aspetta, che mi si è addormentata la gamba.", "Ho dei sandali più vecchi di te."],
		hit = ["Questo te lo dovevano dare da piccolo.", "Educazione."], ouch = ["Non ho più i denti di una volta. Due in meno.", "Guarda che io domani lo sento!"], brink = ["Ditelo a mia moglie... che ho mangiato..."]},
	&"cinghiale": {mid = ["GRRR. Ghiande. E poi te.", "La strada più corta è attraverso di te!", "Io le porte non le apro!", "Fermo lì! FERMO LÌ!", "Annuso paura. E cipolla."],
		hit = ["TRAVOLTO!", "Zanna!"], ouch = ["GRUNF!", "Chi ha messo un pugno lì?!"], brink = ["Ho... finito... la rincorsa..."]},
	&"danzatore": {mid = ["Un, due, cha. Tu sei rimasto a un.", "Il pubblico guarda i miei piedi. Tu no?", "Balli o stai fermo per scelta?", "Questa figura si chiama \"addio\".", "Leggero. Come se la sabbia scottasse."],
		hit = ["E piroetta!", "Dolore in tre quarti!"], ouch = ["Mi hai pestato un piede! No, la faccia!", "Il ritmo! Rispetta il ritmo!"], brink = ["Ultimo... giro... di danza..."]},
	&"soldato": {mid = ["Settore sinistro scoperto.", "Marciavo trenta miglia per molto meno.", "Il centurione picchiava peggio.", "Nessuna ritirata. Mai.", "Rancio tra un'ora. Chiudiamo prima."],
		hit = ["Bersaglio colpito.", "Breccia aperta."], ouch = ["Perdite accettabili.", "Scudo! Ah già, niente scudo."], brink = ["Tenere... la posizione..."]},
	&"fabbro": {mid = ["Scintille ne fai poche. Sei umido.", "Un chiodo si raddrizza in due colpi. Tu?", "Sento odore di ferro. Sei tu che sanguini.", "Le mani così vengono in vent'anni.", "Fermo, che ti do la forma."],
		hit = ["Dang!", "Sul calco. Perfetto."], ouch = ["Ti assumo. Giuro, ti assumo.", "Martello buono, il tuo."], brink = ["Si raffredda... la forgia..."]},
	&"braccio": {mid = ["Lui mangia, io guardo.", "Vuole salutarti. Ti conviene di no.", "Di notte dorme sul cuscino, io per terra.", "L'altro? L'altro fa compagnia.", "Ogni mattina gli do il buongiorno."],
		hit = ["Bravo, piccolo mio!", "Bacino. Se l'è meritato."], ouch = ["Io no! Prendi lui, ma io no!", "Sono tutto braccio, abbi pietà!"], brink = ["Salvate... lui..."]},
	&"mancino": {mid = ["Dimmi: da che parte arriva?", "A scuola mi legavano la mano. Adesso scusati.", "Il destro è per firmare.", "Guarda questa. Bravo. Era quell'altra.", "Allo specchio sono normale."],
		hit = ["Sorpresa da sinistra!", "Lato sbagliato, amico."], ouch = ["Ehi, quello è il mio trucco!", "Mi hai girato!"], brink = ["Da che parte... si cade?"]},
	&"testone": {mid = ["Toc toc. Chi è? La mia fronte.", "I cuscini li rompo.", "Pensare fa male. Per fortuna non penso.", "Con questa ho aperto tre porte e un matrimonio.", "Colpisci qui. Dai. Offro io."],
		hit = ["Crac. Non ero io.", "Usa la testa, dicevano."], ouch = ["Sotto non vale! Sotto sono morbido!", "Ho sentito un'idea. Ahi."], brink = ["C'è... eco... qui dentro..."]},
	&"mulo": {mid = ["No.", "Ho detto no.", "Spingi, spingi. Mi grattano la schiena così.", "Se mi tiri le orecchie calcio più forte.", "Porto pesi peggiori di te. In salita."],
		hit = ["E vai a Ostia!", "Avevo detto: non dietro."], ouch = ["Non cambio idea lo stesso.", "Ihh-oh! Maleducato!"], brink = ["Va bene... forse... mi siedo..."]},
	&"ubriaco": {mid = ["Tu nel mezzo, stai fermo. Voi due pure.", "Chi muove l'arena? Smettetela!", "Brindo a te. A te e a tuo fratello lì.", "Hic. Questa era una parola.", "Ho lasciato l'anfora accesa."],
		hit = ["L'ho preso? Quale dei tre?", "Salute!"], ouch = ["Grazie, mi si è raddrizzato tutto.", "Ho perso il tappo!"], brink = ["Ultimo... giro... poi a casa..."]},
	&"buffone": {mid = ["Sai qual è il colmo per te? Io!", "Attento, dietro di te c'è un pubblico.", "Un applauso al mio assistente! Sei tu.", "Tirami un pugno, che mi si è addormentata la guancia.", "Fermi tutti! Mi si è slacciato il sorriso."],
		hit = ["Ta-daaa!", "Risate registrate!"], ouch = ["Questo era fuori copione!", "Pubblico, non ridete di me! Ah, è il mio lavoro."], brink = ["Non ridono... più..."]},
	&"vigliacco": {mid = ["Ti pago! Quanto vuoi? Ho delle olive!", "Guarda, facciamo che ho perso e andiamo a cena.", "Non in faccia, ho un colloquio!", "Mia zia sa che sono qui!", "Tremo di freddo. È freddo, vero?"],
		hit = ["Oddio, scusa! Funziona?!", "Non sono stato io!"], ouch = ["Lo sapevo! LO SAPEVO!", "Aiuto! Qualcuno! Chiunque!"], brink = ["Sono già morto, vai pure avanti!"]},
	&"gemello": {mid = ["Stesso naso. Il mio più dritto.", "Se vinco io, chi ha vinto?", "Lo dico a mamma. Alla nostra mamma.", "Da piccolo ti rubavo il pane.", "Muovi la destra. Ecco, anch'io."],
		hit = ["Questo te l'ho insegnato io.", "Ti ho colpito, e un po' mi dispiace. No."], ouch = ["Bello. Lo uso dopo.", "Adesso siamo di nuovo diversi."], brink = ["Restane... almeno... uno..."]},
	&"vampiro": {mid = ["Che gruppo sei? Rosso, spero.", "La luna oggi è in ritardo.", "Sei pallido. Ti dona.", "Senti il battito? Io sì. Il tuo.", "Tre secoli, e ancora questa sabbia nei sandali."],
		hit = ["Annata eccellente.", "Un assaggio, niente di più."], ouch = ["Aglio! Hai mangiato aglio!", "Attento, è il mantello buono."], brink = ["L'alba... no... l'alba..."]},
	&"miccia": {mid = ["Tic.", "Tac.", "Non soffiare! NON SOFFIARE!", "Mi fumano le orecchie. Guarda, fumano.", "Conta fino a dieci. Io arrivo a sei."],
		hit = ["Era solo una scintilla!", "PAM!"], ouch = ["Hai appena accorciato la corda.", "Fuoco! C'è del fuoco!"], brink = ["Tre... due... uno..."]},
	&"monaco": {mid = ["Il vento non ha fretta.", "Hai molta rabbia. Posala lì.", "Una goccia, poi un'altra, poi la roccia.", "Ascolta: non c'è niente. Bello, vero?", "Il pugno più forte è quello che aspetta."],
		hit = ["Così sia.", "L'hai cercato tu. Io ho aperto la mano."], ouch = ["Anche questo passerà.", "Ringrazio."], brink = ["Il cerchio... si chiude..."]},
	&"dormiglione": {mid = ["Che ore sono? No, non dirmelo.", "Stavo sognando te. Perdevi.", "Mi appoggio un attimo. Un attimo solo.", "Abbassate la voce, lassù!", "Dopo questa, letto."],
		hit = ["Buonanotte.", "Tieni, è la mia ninna nanna."], ouch = ["Ero nella parte bella del sogno!", "Va bene, va bene, mi alzo!"], brink = ["Finalmente... si dorme..."]},
	&"vetro": {mid = ["Non respirarmi addosso.", "Ho sentito un cric. Dimmi che eri tu.", "Mi hanno portato qui nella paglia.", "Un colpo. Il primo che arriva ha ragione.", "Fragile. C'è scritto anche dietro."],
		hit = ["Taglia, vero?", "Schegge."], ouch = ["CRAC!", "Si è staccato qualcosa. Lo vedi per terra?"], brink = ["Raccoglietemi... piano..."]},
	&"medico": {mid = ["Respiri profondamente. Finché può.", "Lingua fuori. Bene. La rimetta.", "Prende qualcosa, per quella faccia?", "Due al giorno, dopo i pasti. Di pugni.", "La visita è gratis, il resto no."],
		hit = ["Sentirà un piccolo fastidio.", "Diagnosi confermata."], ouch = ["Mi serve un secondo parere.", "Frattura composta. La mia compostezza, no."], brink = ["Il paziente... sono io..."]},
	&"attore": {mid = ["Più luce! Sul mio lato buono!", "Improvvisi male, ragazzo.", "Questa battuta la dico meglio di spalle.", "Dov'è il suggeritore quando serve?", "Tragedia o commedia? Decidi tu."],
		hit = ["E qui la folla trattiene il fiato!", "Colpo di scena!"], ouch = ["Ah! Trafitto! No, solo un pugno.", "Esco di scena? Mai!"], brink = ["Luci... giù le luci..."]},
	&"poeta": {mid = ["Il tuo naso, che poema. Ora è un haiku.", "Cadi. Fa rima con tutto.", "Sull'arena la polvere, sulla polvere tu.", "Mi manca una parola. Ah: livido.", "Ho pianto scrivendoti. Dal ridere."],
		hit = ["Punto e a capo.", "Metafora? No, gancio."], ouch = ["Questa era prosa!", "Hai spezzato il verso. E un dente."], brink = ["Finisce... in minore..."]},
	&"becchino": {mid = ["Mani incrociate o lungo i fianchi?", "Terra asciutta, oggi. Si scava bene.", "Sorridi. No, meno. Così, resta così.", "Ho uno sconto per chi viene da solo.", "Tuo cugino sta comodissimo."],
		hit = ["Un palmo più sotto.", "Metto da parte la pala."], ouch = ["Ehi, il cliente sei tu.", "Prenotavo per uno, non per due."], brink = ["Con tutte quelle... che ho scavato..."]},
	&"nobile": {mid = ["Il mio schiavo picchia meglio. E cucina.", "Quanto dura ancora, questa cosa?", "Sai chi è mio padre?", "Il vino qui sa di piede.", "Ti comprerei, ma non saprei dove metterti."],
		hit = ["Ringrazia, almeno.", "Un dono di famiglia."], ouch = ["Il profilo! Attento al profilo!", "Volgare. Efficace, ma volgare."], brink = ["Io non cado... mi... adagio..."]},
	&"gigante": {mid = ["Tu formica.", "Fame. Tu piccolo. Va bene lo stesso.", "Cielo basso, oggi.", "Buco piccolo. Io stretto. Io arrabbiato."],
		hit = ["Piatto.", "Rotto?"], ouch = ["Chi punge?!", "GRRAH! Piccolo cattivo!"], brink = ["Terra... vicina..."]},
	&"bestia": {mid = ["RRRAH! Catena rotta!", "Sangue! Lo sento!", "Grrr. Corri. CORRI!", "Niente cibo. Tre giorni."],
		hit = ["RAAAH!", "Carne!"], ouch = ["RRAAUGH!", "Grrr... male..."], brink = ["Aauu..."]},
	&"colosso": {mid = ["Sono fermo. Sei tu che ti muovi troppo.", "Hanno costruito il muro intorno a me.", "Il tuo pugno. Era quello?", "Un passo. Basta uno.", "Ascolta la sabbia."],
		hit = ["Pesa, eh.", "Marmo."], ouch = ["Una scheggia.", "Lassù. Di nuovo."], brink = ["Il piedistallo... cede..."]},
	&"invitto": {mid = ["Trentanove hanno detto la stessa cosa.", "Il numero sette saltellava così.", "Ti dimentico già.", "Non è niente di personale. Non lo è mai.", "Prego, il centro è tuo."],
		hit = ["Come gli altri.", "Scrivi: quarantuno."], ouch = ["Ah. Quindi è così che si sente.", "Fammi vedere di nuovo."], brink = ["Zero... sconfitte... quasi..."]},
	&"montagna": {mid = ["Hai del sale?", "Il bue di stamattina scappava meglio.", "Quando mi siedo, tremano le case.", "Mastico piano, io.", "Sento odore di arrosto. Sei tu al sole."],
		hit = ["Gnam.", "Pestato a dovere."], ouch = ["In bocca no, che mangio!", "Mi hai fatto passare... no, ho ancora fame."], brink = ["Frana... frana tutto..."]},
	&"titano": {mid = ["Tu sei di carne. Che scelta triste.", "Le statue non sudano.", "Gli dei mi hanno chiesto il permesso.", "Ho posato per tre templi.", "Guardami e impara cos'è una linea."],
		hit = ["Scalpello.", "Proporzioni perfette."], ouch = ["Hai graffiato un capolavoro.", "Impossibile. Di nuovo impossibile."], brink = ["Polvere... anch'io..."]},
	&"boia": {mid = ["Nove passi.", "Otto.", "Il cappuccio l'ho lasciato a casa. Per te.", "Non chiedono mai il mio nome.", "Sette. Hai fatto un passo indietro."],
		hit = ["Quattro.", "Netto."], ouch = ["Perso il conto. Peggio per te.", "Dodici. Ricomincio da dodici."], brink = ["Il mio... ultimo passo..."]},
	&"re": {mid = ["In ginocchio stai comodo, vedrai.", "Ho regnato su gente più alta.", "La folla urla. Prima urlava me.", "Questa corona pesa. Prova tu.", "Ogni granello qui ha un nome."],
		hit = ["Tassa pagata.", "Così si governa."], ouch = ["Ribelle. Mi piaci.", "Finalmente qualcuno."], brink = ["Il trono... è di chi resta..."]},
	&"minotauro": {mid = ["MUUH! Sinistra, destra, sinistra... muro!", "Nel labirinto l'eco parlava meglio di te.", "Chi ha un mantello rosso? Chi?!", "Ogni sette anni me ne davano sette. Ho fame arretrata.", "Sbuffo. Quando sbuffo, corri."],
		hit = ["INCORNATO!", "Olé lo dico io!"], ouch = ["MUH?!", "Sulle corna! Proprio sulle corna!"], brink = ["Era... un vicolo cieco..."]},
	&"golem": {mid = ["Camminare.", "Parola in bocca. Dice: colpire.", "Pioggia no. Pioggia male.", "Tu acqua. Io fango."],
		hit = ["Fatto.", "Piatto."], ouch = ["Pezzo. Caduto.", "Sbagliato."], brink = ["Asciugo..."]},
	# In the ring, by temper. The dancer, the soldier and the teacher are the same as above.
	&"neutro": {mid = ["Dai, facci vedere.", "Tranquillo. C'è tempo.", "Bella serata, eh?", "Ti facevo più veloce."], hit = ["Quella era buona.", "Sentita?"], ouch = ["Ok. Sentita.", "Bel colpo, lo ammetto."], brink = ["Non ancora... non ancora..."]},
	&"picchiatore": {mid = ["Lo carico. Lo carico...", "Schiva questo, se vuoi. Il prossimo no.", "Le mani mi prudono dalla mattina.", "Fermo un secondo, che ti sistemo."], hit = ["Eccolo!", "Quello era il piccolo."], ouch = ["Carezza.", "Rifallo, se hai il coraggio."], brink = ["Me ne basta... uno..."]},
	&"attendista": {mid = ["Prego, dopo di te.", "Io sto bene qui.", "Quando vuoi. Anche domani.", "Ti stai per muovere. Ecco."], hit = ["Grazie dell'occasione.", "Risposta esatta."], ouch = ["Non l'avevo prevista.", "Buona. Segnata."], brink = ["Aspettavo... troppo..."]},
	&"fantasma": {mid = ["Fuochino. Acqua. Acqua.", "Ero lì. Adesso no.", "Ti serve una lanterna?", "Stai litigando con l'aria."], hit = ["Bu.", "Sfiorato. Io, però."], ouch = ["Ehi, mi vedi?!", "Troppo solido, oggi."], brink = ["Sto... svanendo..."]},
	&"martello": {mid = ["Dentro. Dentro. Dentro.", "Qui sotto lavoro io.", "Respira. Finché te lo lascio.", "Non mi allontani, scordatelo."], hit = ["Costola.", "E un'altra."], ouch = ["Il mento! Ancora il mento!", "Entro lo stesso."], brink = ["Il manico... si è rotto..."]},
	&"cecchino": {mid = ["Resta lì. Perfetto.", "Un metro e trenta. Precisi.", "Ti ho già preso le misure.", "Ogni passo avanti costa un pugno."], hit = ["Centro.", "Da qui non sbaglio."], ouch = ["Hai saltato la fila!", "Fuori dalla mia zona!"], brink = ["Non... metto a fuoco..."]},
	&"fortezza": {mid = ["È chiuso. Riprova domani.", "Bussa più forte.", "Ho visto assedi peggiori.", "Quando ti stanchi, apro io."], hit = ["Dalle mura.", "Olio bollente."], ouch = ["Hai trovato la crepa.", "Sotto, sempre sotto."], brink = ["Cedono... le mura..."]},
	&"calciatore": {mid = ["Le mani? Per i guanti.", "Guarda su. No, giù. No, su.", "Tibia dura, eh? La mia.", "Tieniti a distanza. La mia."], hit = ["Fischio finale.", "Collo pieno!"], ouch = ["Fallo!", "Mi hai preso sull'appoggio!"], brink = ["Non mi regge... più..."]},
	&"furbo": {mid = ["C'è l'arbitro che ti chiama.", "Hai una cosa sul mento. Tra poco.", "Destra! No. Sinistra! No.", "Sai che stai vincendo? Rilassati."], hit = ["Ah, guardavi l'altra?", "Troppo facile."], ouch = ["Avevo detto pausa!", "Questa volta non fingevo."], brink = ["Scherzavo... giuro... scherzavo..."]},
	&"furia": {mid = ["Più vicino! PIÙ VICINO!", "Non sento niente! Dai!", "Ancora in piedi? Bene!", "Mi si scaldano le mani!"], hit = ["ANCORA!", "Alzati, che continuo!"], ouch = ["SÌ! Adesso sì!", "Questa la restituisco doppia!"], brink = ["Non... mi... fermo..."]},
}

## For everybody who can hold a conversation: you missed him, you keep away, you are finished,
## he sees you coming back at him.
const COMMON := {
	"miss": ["Aria fresca, grazie.", "Ero lì un attimo fa.", "Hai spaventato una mosca.", "Quasi. Anzi, no.", "Il pavimento non ti ha fatto niente.", "Più a sinistra. No, più a casa.",
		"Ti sei fatto male da solo?", "Bello. Lo rifai con me davanti?", "Il vento ringrazia.", "Mancato. Lo dico per il pubblico in fondo."],
	"far": ["Ci scriviamo, o vieni qui?", "Ti sento appena, da laggiù.", "L'uscita è dall'altra parte.", "Hai paura o stai prendendo la rincorsa?", "Io ho tutto il giorno.",
		"La folla ha pagato, sai?", "Vieni, vieni. Non mordo. Quasi.", "Aspetti un invito scritto?"],
	"low": ["Ti vedo doppio. No, sei tu che traballi.", "Hai il colore della cenere.", "Un soffio e vai giù.", "Siediti, che sei stanco.", "Le ginocchia ti tradiscono.",
		"Saluta la folla. Adesso è il momento.", "Vuoi dire due parole, prima?", "Ancora uno e andiamo tutti a casa."],
	"stood": ["Ancora in piedi? Ma di cosa sei fatto?", "Tu non eri morto?", "Va bene, sei duro. L'ho capito.", "Quanti ne hai ancora?", "Cadi, per favore. Per favore.", "Mi stanco io prima di te."]}
const QUIET: Array[StringName] = [&"gorilla", &"gigante", &"bestia", &"golem"]

static var _last := {}


static func line(id: StringName, moment: String) -> String:
	var said: Array = LINES.get(id, {}).get(moment, [])
	if said.is_empty() and not id in QUIET:
		said = COMMON.get(moment, [])
	if said.is_empty():
		return ""
	# A shuffled deck for each: everything is heard once before anything comes back.
	var key := String(id) + moment
	var deck: Array = _last.get(key, [])
	if deck.is_empty():
		deck = range(said.size())
		deck.shuffle()
	var k: int = deck.pop_back()
	_last[key] = deck
	return said[k]


static func count() -> int:
	var n := 0
	for id: StringName in LINES:
		for moment: String in LINES[id]:
			n += (LINES[id][moment] as Array).size()
	for moment: String in COMMON:
		n += (COMMON[moment] as Array).size()
	return n
