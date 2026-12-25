# Physics Fighter

Gioco di combattimento 3D basato sulla fisica: i pugni non sono animazioni, li guidi tu. Godot 4.8, Jolt Physics.
Si gioca offline, da soli, su telefono o computer.

- **Due lottatori originali**: Nico Zolfo (veloce, fragile) e Bruno Cenere (lento, pesantissimo).
- **Tre luoghi**: gabbia, ring, vicolo.
- **Sfide senza fine**: ogni vittoria rende l'avversario più sveglio. Si vince al meglio dei tre round.
- **Conta l'abilità**: chi schiva mentre l'altro carica il pugno guadagna un contrattacco molto più forte;
  chi tira a caso resta senza fiato, e i suoi pugni diventano lenti e deboli.

## Gioca subito

**https://gabbomoney.github.io/physics-fighter/** (primo caricamento: circa 10 MB)

Per averlo come app sul telefono:

- **iPhone / iPad**: apri il link in Safari, tocca *Condividi*, poi *Aggiungi alla schermata Home*.
- **Android**: apri il link in Chrome, menu con i tre puntini, poi *Installa app* o *Aggiungi a schermata Home*.

Si gioca con il telefono in orizzontale. Dalla seconda apertura l'app installata funziona anche senza connessione.
La versione web è più lenta di una nativa, perciò sul telefono parte con qualità fisica bassa.

Per aggiornare il link dopo una modifica: fai il commit, poi `tools/publish_web.sh`.

## Avvio su desktop

Apri Godot, importa `project.godot`, premi F5. Oppure da terminale:

    /Applications/Godot.app/Contents/MacOS/Godot --path .

## Comandi

| Azione | Touch | Desktop |
|---|---|---|
| Pugno diretto | tocco secco su SX o DX | clic secco sinistro o destro |
| Braccio libero (ganci, montanti, finte) | tieni SX o DX e trascina | tieni il tasto del mouse e muovi |
| Schivata | **scorri** nell'area libera a destra, nella direzione voluta | Spazio + A/D/W/S |
| Guardia | **tieni fermo** il dito nell'area libera a destra | Maiusc |
| Camminare, abbassarsi | joystick a sinistra | A / D, S |
| Pausa | II, in alto al centro | Esc |

Le direzioni della schivata: indietro = arretri col busto, avanti = scatti dentro, giù = ti abbassi sotto
il pugno, su = esci di lato dalla linea. Le diagonali combinano i due movimenti.

Se colpisci da lontano il personaggio fa un affondo da solo. Uno scatto veloce diventa un pugno completo
anche se alzi subito il dito. Tirando indietro il braccio prima di colpire, il colpo rientra ad arco.
Trascinando dritto o verso l'alto miri alla testa, verso il basso al corpo.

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
