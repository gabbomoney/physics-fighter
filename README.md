# Physics Fighter: base fisica

Sandbox di combattimento con ragdoll attivi. Godot 4.8, Jolt Physics, 3D con gioco su un piano (2.5D).
Grafica volutamente provvisoria: manichini neutri, arena vuota.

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

| Azione | Desktop | Touch |
|---|---|---|
| Braccio sinistro / destro | tieni premuto tasto sinistro / destro del mouse e muovi | tieni premuto SX / DX e trascina |
| Camminare | A / D | joystick, orizzontale |
| Inclinarsi / abbassarsi | W / S | joystick, verticale |
| Guardia | Maiusc | Guardia |
| Schivata (tenere premuto) | Spazio, con A/D per la direzione | Schiva |
| Ricomincia | R | Ricomincia |
| Pausa | Esc | Pausa |
| Rallentatore | T | Rallentatore |
| Avversario: passivo, in guardia, attivo | O | Avversario |
| Pannello sviluppo | F3 | Pannello |
| Mostra i comandi touch su desktop | F2 | |

Il punto in cui premi è solo un'ancora: conta lo spostamento. Orizzontale = estendi o ritrai,
verticale = altezza, velocità del gesto = velocità della mano. Tirando indietro il braccio prima di
colpire, la mano si apre verso l'esterno e il colpo rientra ad arco, come un gancio.

## Test automatici

    tests/run_all.sh                 # tutti gli scenari, in parallelo
    VERBOSE=1 tests/run_all.sh push  # uno solo, con i dettagli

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
