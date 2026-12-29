# Architettura

## Flusso di un tick fisico

    InputRouter / OpponentBrain  ->  FighterIntent  ->  Fighter
      1. RagdollRig.sense()          legge lo stato simulato, una volta sola
      2. BalanceController.sense()   appoggi, punto di cattura
      3. StepController              quale piede muovere e dove
      4. ArmController               trascinamento -> bersaglio mano -> molla mano-petto (il gomito segue)
      5. BalanceController.update()  forza a terra possibile -> busto (+) e piedi (-)
      6. MuscleController.apply()    molle con coppia massima, risolte dentro Jolt
    ImpactTracker (dopo)             legge i contatti veri -> HitEvent, shock

`FighterIntent` è l'unico punto di contatto fra input e gioco: touch, mouse, IA e in futuro la rete
scrivono la stessa struttura.

## Cartelle

| Cartella | Contenuto |
|---|---|
| `src/core` | `Tuning` (tutti i parametri), `Platform` (qualità, area sicura, scala del touch) |
| `src/character` | anatomia, ragdoll, muscoli, braccia, equilibrio, passi, recupero, `Fighter` |
| `src/combat` | contatti fisici ed eventi di colpo |
| `src/input` | touch, desktop, instradamento, avversario di prova |
| `src/game` | il gioco: pagine e round (`GameFlow`), salute, fiato e giudici (`FightRules`), carriera (`Career`) |
| `src/look` | corpi scolpiti (`Sculptor`, `BodyMesh`), shader della pelle, vestiti (`Build`), elenco (`Roster`) |
| `src/gore` | sangue: gocce, macchie a terra, ferite, colate dipinte sul corpo |
| `src/audio` | suoni di `assets/sound`, costruiti da `tools/make_sounds.py` e `tools/make_music.py` |
| `src/camera`, `src/world`, `src/ui`, `src/debug` | camera, arena e assemblaggio, interfaccia, strumenti |
| `tests` | suite headless |

## Estendere

- **Nuovo personaggio**: una voce in `Roster.FIGHTERS`: nome, peso, quattro statistiche e aspetto.
- **Nuovo parametro**: una variabile e una riga in `Tuning.PARAMS`; il pannello si aggiorna da solo.
- **Nuovo ambiente**: una sottoclasse di `Arena` che ridefinisce `_decorate()`; pavimento e limiti ci sono già.

## Trappole già incontrate

- I limiti angolari dei giunti 6DOF in Godot hanno il segno opposto a quello naturale.
- Le maschere di collisione devono essere **simmetriche**: se solo uno dei due corpi vede l'altro, il
  motore gli dà massa infinita e crea quantità di moto dal nulla.
- L'impulso di contatto riportato dal motore ignora il braccio dietro il pugno: vedi `ImpactTracker`.

## Cosa è fisica e cosa è assistito

Fisica pura: traiettorie dei colpi, impatti, trasmissione attraverso i giunti, parate, cadute, passi.
In assenza di gravità la quantità di moto si conserva esattamente (test `momentum`).

Semplificazioni dichiarate:

0. **Stabilità.** `FootingController` aggiunge forze esterne che tengono il busto eretto, rivolto
   all'avversario e sulla linea di combattimento, e impediscono ai due di scambiarsi di lato. Molla la
   presa quando il personaggio è stordito o in aria, quindi i KO restano fisici. Con "Stabilità" a 0 si
   torna all'equilibrio interamente simulato.
1. **Gambe.** La forza di sostegno va direttamente fra piedi e busto (uguale e contraria, limitata da
   contatto, attrito e suola), non come coppia muscolare giunto per giunto.
2. **Rialzarsi.** È sorretto da una forza esterna limitata, isolata in `RecoveryController`.
3. **Shock.** La perdita di tono dopo un colpo è un modello semplice proporzionale all'impulso ricevuto.
4. **Mano guidata.** Il pugno è tirato verso il punto comandato da una molla lineare a forza limitata fra
   mano e petto, risolta dal motore (`RagdollRig.pull_hand`): spalla e gomito seguono. Nessuna mira: il
   comando è uno spostamento dal riposo, uguale per dito, mouse e computer. Tre aiuti dichiarati: la
   profondità si allinea all'avversario; oltre la lunghezza del braccio e nei colpi caricati il corpo entra
   (`ArmController.step_in`); un pugno che sale dal basso avanza su un arco (montante).
   Fra i due, le braccia si toccano solo quando qualcuno è in guardia: grovigli di avambracci
   rubavano la mano a chi la guidava.
5. **Autocollisioni.** Le gambe dello stesso personaggio non si toccano, e nemmeno le sue due braccia;
   polpacci e piedi ignorano quelli dell'avversario, altrimenti a distanza di pugno si inciampa sempre.

## Limiti noti

- Mai provato su un telefono vero: il touch è verificato con eventi multitouch sintetici.
- Con parametri estremi (forza braccia x3, smorzamento 0,1, massa 0,5) i giunti possono aprirsi
  visibilmente; ai valori base lo scarto resta sotto 5 cm anche con input casuali violenti.
- Non ci si può girare di spalle o spostare in profondità di proposito.

## Taratura: da dove partire

| Sensazione voluta | Parametri |
|---|---|
| Colpi più pesanti | Moltiplicatore impatto 1,3-1,6 |
| KO più facili o più difficili | Sensibilità allo shock |
| Personaggi più barcollanti | Forza equilibrio 0,7-0,8 |
| Braccia più pesanti | Forza braccia 0,7, Velocità braccia 9 |
| Telefono meno potente | Qualità fisica 0 (90 Hz, senza ombre) |
- Nel browser il motore lavora in sRGB, altrove in luce lineare: ogni shader nostro deve passare i colori
  da `OUTPUT_IS_SRGB` (vedi `tone`/`ink` in `body.gdshader`), altrimenti pelle e ombre risultano bruciate.
  Aspetto da giudicare sempre con `--rendering-method gl_compatibility`, quello che vedono i giocatori.
- **Calci** (`LegController`): stessa regola delle mani, molla lineare fra bacino e piede. Premere alza il ginocchio, il
  trascinamento porta il piede; sopra la cintura la gamba gira attorno all'anca come una porta. L'altra gamba regge
  davvero (`StepController.lift`). Le braccia fermano un calcio solo in guardia (`RagdollRig.set_legs_catch`).
  SX e DX pilotano braccia o gambe secondo `InputRouter.kicking` (tasto sopra la levetta, E da tastiera).

## Salvataggi
- `src/game/save_store.gd`: ogni salvataggio va su file (scritto a parte e poi scambiato, tenendo il precedente) e, nel browser, anche in `localStorage`. In lettura vince la copia intera più recente. Codici di recupero `PF1.<controllo>.<dati>`.
- `Career` (4 posti, `careers[career_slot]`) e `Story` salvano a ogni cambiamento; `from_dict` accetta solo valori sensati.

## Menu
- `src/ui/slab.gd`: la piastra inclinata di cui sono fatte tutte le schermate. `src/ui/menu_screen.gd`: pagine; palestra e caserma sono stanze con schede in basso (`flow.hub_tab`). I ritratti delle carriere li scatta `GameFlow._shoot` con una seconda camera.

## Pareti
- `Arena.limit` è la faccia interna delle pareti laterali, uguale per fisica, disegno, piedi e telecamera. `elastic` = corde. Ogni arena disegna le sue: `_round()` (muro che gira verso la telecamera), `ParkedCar`, rete, corde che si piegano. `struck()` e `thump()`: cosa fa e che suono ha quando ci si sbatte.
- `src/character/wall_sense.gd`: `send()` è la spinta di un colpo forte (la decide `FightRules._send`), `crashed` lo schianto, `escape()` la via d'uscita: schivata verso l'altro con le spalle al muro. Durante il passaggio `RagdollRig.set_ghost()` toglie le collisioni a tutti e due insieme.
- Il muro toglie vita ma non finisce nessuno da solo. Prova: `walls`.

## Piedi
- `BodyMesh.FOOT_RINGS` / `BOOT_RINGS`: anelli che girano attorno al collo del piede come un calzino, così tallone, caviglia e gamba sono una pelle sola. Le dita sono in `TOES`.

## Guardia
- `ArmController.GUARD` / `GUARD_ELBOW`: pugni alle tempie, avambracci verticali, gomiti chiusi. Con scudo o spada valgono `SHIELD_*` e `SWORD_*`.

## Colosseo
- Sopravvivenza a mani nude: un uomo dopo l'altro, la vita resta quella, dopo ogni vittoria un dono. La morte chiude la corsa (`Story.run`), i record e la forza restano.
- `src/game/gladiators.gd`: tipi di avversario (toro, torre, tasso...), un gigante ogni cinque, doni, ranghi. `foe(depth, seed)` dà sempre lo stesso uomo per la stessa corsa.
- `src/game/sky_drops.gd`: `plan()` decide prima dell'incontro se cadrà qualcosa: un'arma in uno scontro su venti (mai contro i primi tre), un sasso in uno su cinque, mai due cose. Lo prende chi ci sta sopra senza essere colpito per `BEND` secondi. Il sasso è `blunt`: un pugno più pesante, senza lama.
- `src/look/gear.gd`: `_steer()` è il polso. Mano dritta = punta in avanti, mano dall'alto o dal basso = fendente. `pierce()` lascia passare la lama nel corpo, `leave_in()` la lascia al morto. Le armature (`armoury.gd`) ci sono ancora ma nessuno le indossa.
- `src/game/blade_rules.gd`: cosa fa un filo di lama. Un arto si perde solo su un uomo sotto `WORN`, con una ferita oltre `DEEP` nello stesso segmento e un ultimo taglio oltre `CLEAN`.
- `BladeRules.MOST`: quanta vita può togliere al massimo un colpo d'arma, chiunque la tenga.
- `Story.look`: capelli, barba, pelle e pantaloncini scelti dal giocatore. Petto e piedi restano nudi, la forza si guadagna solo combattendo.
- `FightRules._send(speed, effort)`: la spinta dipende dal rapporto dei pesi. Chi pesa metà più di te si muove solo con un colpo perfetto.
- `BloodSystem.savage`: più sangue, la sabbia non si pulisce tra un uomo e l'altro.
- Prove: `saves`, `gladiators`, `gladiators_more`.

## Avversari, palestra, fisico, cadute (versione 24)

- `Temper` descrive i caratteri: ritmo, colpi preferiti, schivate, punto debole, frasi. `OpponentBrain.become(id, colpo_che_lo_ha_battuto)` li usa; il cervello conta le abitudini del giocatore (`_habits`) e da dove schiva (`_escapes`).
- `FightRules.toll` è il prezzo di pugni e calci: 0,55 per strada, 0,80 nel Colosseo. Più basso, incontri più lunghi. `softness` rende vero il punto debole. I colpi a vuoto costano fiato.
- `Career._shape()` (con `Physique`) ricava muscoli, grasso e definizione dalle quattro qualità e dal peso scelto: il corpo non si salva, si ricalcola. `xp` sono i centesimi del prossimo punto.
- `Gym` sono i quattro allenamenti giocati; il voto (0-3) decide quanto vale la seduta.
- Cadute: `Fighter.drop()` per i KO (rigido o svuotato), `ArmController.let_go()` spegne la guida delle mani e `RagdollRig.hold_shoulders()` stringe le spalle ai limiti veri. Mai lasciare la guida accesa su un corpo a terra.
- `tests/human_bot.gd` gioca come una persona con il telefono: serve a misurare la difficoltà.

## Avversari che pensano
- `OpponentBrain.wits` (0..1, solo Colosseo, da `Gladiators`): serie vere (`SERIES` e quelle personali `moves`), che continuano se vanno a segno e si fermano se colpiscono l'aria; `_spoil()` disturba o evita il colpo caricato; risposta in serie dopo la schivata; attacco quando l'altro è senza fiato. Con 0 il cervello è quello della boxe.
- Misura: `HumanBot.good` 0,7 = giocatore medio, 1,8 = gioca tutti i giorni e carica tutto. Prova: `wits`.

## Luce
- Le ombre del sole non si spengono mai durante il gioco: nel browser (renderer Compatibility) un sole senza ombre è disegnato in un altro modo e tutta l'immagine si scurisce. Se il telefono fatica, `Platform` abbassa solo la risoluzione, a passi del 4%.
- Prova: `fairness`.

## Telefono
- `web/head.js` gira prima del motore (lo inserisce `tools/publish_web.sh`): misure vere dello schermo quando un iPhone apre l'app con quelle sbagliate, spazio per fotocamera e angoli (`PF_SAFE`, letto da `Platform.safe_rect`), due punti per pixel al massimo, niente domande bloccanti alla scheda grafica.
- Regole di fluidità: niente cicli punto per punto durante la partita (il sangue si timbra con `Image.blend_rect`), interfaccia ridisegnata solo quando cambia (`FightHud`, `TouchHud`), scenografia ferma fusa in un pezzo per materiale (`Arena._weld`; ciò che si muove va in `_loose` o `_alive()`).
- `ONLY_BUILD=1 tools/publish_web.sh` prepara il sito senza pubblicarlo.

## Ruoli del Colosseo
- `Gladiators.KINDS` / `GIANTS`: 40 ruoli e 10 giganti. `limbs` = quanto vale ogni braccio e gamba, `strong` = la mano su cui conta, `quirk` = l'abitudine che fa il ruolo.
- `src/game/quirk.gd`: le abitudini (vampiro, attore, dormiglione...). Agiscono solo su vita, fiato, forza e testa di quell'uomo; le regole restano uguali per tutti e due.
- `src/game/voices.gd`: cosa dicono, per ruolo e momento. Un ruolo nuovo deve avere tutte le voci: lo controlla la prova `roles`.
- `Story.beaten`: quanti ne ha battuti di ogni ruolo.
- Calci del computer: `PUNCHES` parte dal ginocchio alto, `_advance_strike` lascia alla gamba il tempo di girare.

## Corporature
- `Build.upper` (+1 petto e braccia, -1 gambe), `Build.neck`, `fat` da -0,4 (scheletro) a 1,6. La pancia è nella tabella del busto, più piena all'ombelico.

## Armi: punta e peso
Chi ha una punta (`Gear.pointed`) affonda con quasi ogni gesto: il pollice non va mai dritto, quindi solo un braccio davvero alzato o abbassato (oltre 0,27) taglia. Finché la punta non ha trovato nessuno (`Gear.seeking`) l'affondo non viene fermato, nemmeno da vicinissimo, dove la lama è già appoggiata e il motore non segnala un colpo. La mano resta ferma 0,42 s dentro (`ArmController.hold`). Chi non ha punta gira sempre dall'alto; la mazza non taglia, rompe (`BladeRules.crushed`) e rimbalza (`Gear.rebound`). Prova: scenario `arms`, con gesti storti e distanze da 0,72 a 1,15 m.

## Musica e folla
`tools/make_music.py` costruisce nove brani (stessa banda, tempi e giri diversi) e le voci della folla; `make_sounds.py` resta per gli effetti. `SoundKit.mood` sceglie per luogo, mai due volte di fila lo stesso, e cambia da solo dopo 100 s. `GameFlow._shout` è l'urlo: più bello il colpo, più forte.

## Gradi e onori
`Gladiators.RANKS` ha dodici gradi; `look` è ciò che si vede addosso (chiavi `Build.EARNED`, mai accettate da un codice). `Honours` disegna corona e mantello: una griglia di 5 x 8 punti a 40 Hz, interpolata, senza toccare la fisica. Più punti costano caro sul telefono. `Story.crowned` ricorda l'ultimo grado festeggiato, `Story.pride` cosa vuole mostrare. `ColosseumArena.honour` mette drappi e statua. `HeroCard` è la carta, `window.PF_SHARE` (`web/head.js`) la consegna al telefono. `Mementos` è l'album.

## Doni
`Gladiators.GIFTS`: ogni dono ha un massimo (`most`), vale solo per il prossimo (`next`) oppure cura (`heal`). Quattro scelte, due doni dopo un gigante (`Story.owed`). Chi ha meno di `DYING` trova sempre per primo il medico, sotto `HURT` l'acqua. Gli effetti fissi sono in `Story.arm`, quelli che cambiano durante lo scontro in `GameFlow._might`; `FightRules` ha per questo `craft`, `guarded`, `effort`, `agility`, `bruise`, `rhythm`. I salvataggi con troppe copie vengono convertiti in altri doni in `Story.from_dict`.

## Corpi grossi
Lo scheletro è uguale per tutti: `src/character/flesh.gd` sa quanto la pelle è lontana dalle ossa. Lo usano le mani (`ArmController._around_belly`), il corpo contro cui si fermano i pugni (`Flesh.shape`, sull'addome) e, per ultimo, il braccio che si vede (`BodyVisual._ease_arm`). Se cambi le misure del busto in `BodyMesh._torso_table`, cambia anche `Flesh.ROWS`. Prova: `flesh`.

## Impatto
`GameFlow._savour`: un colpo buono ferma il tempo, infossa la carne (`BodyVisual.dent`, nel vertex shader, coordinate del mondo), piega il corpo (`Fighter.flinch`: molla `_whip` sul busto, collo molle, una mano sulla pancia) e sposta l'occhio (`FightCamera.kick`). Il giocatore si piega la metà e non perde mai le mani. Il primo fotogramma dopo aver cambiato `Engine.time_scale` porta ancora il passo vecchio: mai dividere `dt` senza un tetto.

## Movenze e chiacchiere
`src/character/mime.gd`: 39 gesti, da due a quattro per ruolo (`OF`; il primo è il suo). `OpponentBrain._mannerisms` li fa solo quando può permetterselo e li interrompe appena arriva qualcosa. `src/game/banter.gd`: le frasi durante lo scontro; `GameFlow.chat` decide quando. Ogni ruolo nuovo deve avere gesti e frasi: lo controlla `roles`. Prova: `manners`.

## Peso
Forze e molle sono tarate su 78 kg. Per chi pesa di più tutto passa da `BodyProfile.heft()` (spostare) e `bulk()` (girare): molle dei giunti, equilibrio, guida di mani e piedi, rialzarsi. Una forza nuova senza questi fattori fa crollare di lato i giganti. Chi si scansa resta attraversabile finché i corpi non sono davvero separati (`WallSense._part`); chi si rialza torna sulla linea (`RecoveryController`). Prova: `giants`.

## Carriera: storie, luoghi, contratti
- `Saga.ORIGINS`: sei storie. Ognuna ha il suo percorso (`route`, l'ultima tappa è sempre `leghe`), allenatore, manager, nemico, scene. `Saga.OF` lega i quattro amici a quattro storie diverse; gli altri ne ricevono una non ancora in corso negli altri posti. `Saga.EVENTS`: cosa può succedere tra un incontro e l'altro (scelte con effetti, vedi `Career.apply`).
- `Circuits.PLACES`: tre luoghi senza licenza (un round solo, senza tempo, `DARK_TOLL`, un solo conteggio) e cinque leghe con regole, borse e gusti (`loves`). `boxing` vieta i calci a tutti e due (`InputRouter.fists_only`, `OpponentBrain.boxer`).
- `Career.bouts()` dice chi si può affrontare stasera; `Career.close()` fa i conti dopo la campana. `queue` sono le scene in attesa, come testo (`event:busta`, `meet:1`): si salvano così.
- `Career.edge` (-0,45..1,5) misura quanto il giocatore è più forte del previsto: sale se vince senza fatica, scende se perde, parte dal record del Colosseo (`GameFlow._form`). Alza livello, testa (`wits`), colpi e mento degli avversari.
- `People`: allenatori (ognuno con un vantaggio vero, `Career.arm`), manager (quanto trattengono, quanto sanno trattare). Si vedono in 3D accanto al lottatore (`BodyVisual.shift`).
- `Rivals.PEOPLE`: 48 persone fatte a mano; `Rivals.ranked` riempie le classifiche (dodici corporature, nomi per paese). `Roster.FIGHTERS` = i primi 23 + tutti questi: aggiungere solo in fondo, i salvataggi usano l'indice.
- `Physique`: leggero sempre magro, medio statua, massimo pieno.
- Un salvataggio senza `origin` viene dalle versioni prima della storia: `Career._from_before`.
- Prove: `career`, `career_road` (tutte le storie fino in fondo), `weights`, `saves`.

## Contro il muro
Chi si rialza con le spalle al muro spinge via l'altro (`FightRules._make_room`), per sei secondi è difficile da rimettere giù (`Fighter.poise`) e a ogni caduta del round regge di più. Il computer, colpito all'angolo, esce passando sotto. Prova: `corner_trap`.
