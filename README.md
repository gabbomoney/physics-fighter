# Physics Fighter

Gioco di combattimento 3D basato sulla fisica: i pugni non sono animazioni, li guidi tu. Godot 4.8, Jolt Physics.
Si gioca offline, da soli, su telefono o computer.

- **Settantuno lottatori originali**, più quelli che riempiono le classifiche delle leghe.
- **Corpi scolpiti dal codice**: muscoli, grasso, volto, barba, tatuaggi. Allenandosi il fisico cambia davvero.
- **Aspetto a scelta**: petto nudo, canotta, maglietta o felpa; pantaloncini o pantaloni; guantoni,
  guantini MMA o mani nude; colori, capelli, barba, tatuaggi.
- **Sangue dinamico**: schizza nella direzione del colpo, cola, macchia pelle e vestiti, resta a terra e si secca.
  Si può ridurre o spegnere.
- **Tre formati**: 3 round da 1:30, 5 round da 1:30 con decisione ai punti, oppure fino all'ultimo sangue.
- **Carriera**: sei storie diverse, dalla strada al Messico o alla Russia fino a cinque leghe, con allenatori, manager, contratti e un nemico personale. Tre pesi, sempre a scelta.
- **Conta l'abilità**: chi schiva mentre l'altro carica guadagna un contrattacco molto più forte;
  chi tira a caso resta senza fiato.

## Gioca subito

**https://gabbomoney.github.io/physics-fighter/** (primo caricamento: circa 10 MB)

Per averlo come app sul telefono:

- **iPhone / iPad**: apri il link in Safari, tocca *Condividi*, poi *Aggiungi alla schermata Home*.
- **Android**: apri il link in Chrome, menu con i tre puntini, poi *Installa app* o *Aggiungi a schermata Home*.

Si gioca con il telefono in orizzontale. Dalla seconda apertura l'app installata funziona anche senza connessione.
La versione web è più lenta di una nativa, perciò sul telefono parte con qualità fisica bassa.

Per aggiornare il link dopo una modifica: fai il commit, poi `tools/publish_web.sh`. L'app installata si aggiorna da sola all'avvio.

## Avvio su desktop

Apri Godot, importa `project.godot`, premi F5. Oppure da terminale:

    /Applications/Godot.app/Contents/MacOS/Godot --path .

## Comandi

| Azione | Touch | Desktop |
|---|---|---|
| Pugno | tieni SX o DX e trascina: la mano segue il dito | tieni il tasto sinistro o destro del mouse e muovi |
| Schivata | **scorri** nell'area libera a destra, nella direzione voluta | Spazio + A/D/W/S |
| Guardia | **tieni fermo** il dito nell'area libera a destra | Maiusc |
| Camminare, abbassarsi | joystick a sinistra | A / D, S |
| Pausa | II, in alto al centro | Esc |

Le direzioni della schivata: indietro = arretri col busto, avanti = scatti dentro, giù = ti abbassi sotto
il pugno, su = esci di lato dalla linea. Le diagonali combinano i due movimenti.

La mano sta dove sta il dito, misurato dal punto in cui hai premuto: a sinistra è tirata indietro, a destra
è distesa, in alto è alta. Nessun aggancio, nessun affondo, nessun colpo completato da solo: per arrivare
da lontano ci si avvicina col joystick. La sensibilità si regola in Comandi, anche dalla pausa.

Più carichi il pugno da dietro, più fa male. Per il montante porta la mano in basso e strappa verso l'alto e avanti. Ogni pugno vale un colpo solo.
I colpi all'addome tolgono il fiato.

## Banco di prova per sviluppatori

`scenes/playground.tscn` è l'arena neutra con pannello dei parametri (F3), strumenti di debug,
rallentatore e avversario passivo. Il gioco vero parte da `scenes/main.tscn`.

## Test automatici

    tests/run_all.sh                 # tutti gli scenari, in parallelo
    VERBOSE=1 tests/run_all.sh push  # uno solo, con i dettagli
    QUALITY=0 HZ=90 tests/run_all.sh # alla frequenza usata dal browser del telefono

## Build Android

1. Godot: *Editor > Manage Export Templates*, scarica i template 4.8 (circa 1,35 GB).
2. Godot: *Project > Setup Android Build...* scarica e configura da solo Java e Android SDK (novità della 4.8).
3. Sul telefono attiva le opzioni sviluppatore e il debug USB, poi collegalo.
4. In *Project > Export > Android* cambia `com.example.physicsfighter` con un identificativo tuo.
5. Premi l'icona del telefono in alto a destra (one-click deploy), oppure *Export Project* per ottenere l'APK.

## Build iOS

1. Serve un Mac con **Xcode completo** (dall'App Store) e gli stessi template di esportazione.
2. In *Project > Export > iOS* inserisci l'App Store Team ID (10 caratteri) e un Bundle Identifier tuo.
3. *Export Project* in una cartella vuota, con un nome senza spazi: ottieni un progetto Xcode.
4. Aprilo in Xcode, collega l'iPhone, scegli il team in *Signing & Capabilities*, premi Run.

Prova su un dispositivo vero: il simulatore iOS supporta solo il renderer Compatibility.

Architettura, limiti noti e guida alla taratura: [docs/ARCHITETTURA.md](docs/ARCHITETTURA.md).
