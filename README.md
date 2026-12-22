# Storyteller

App per far ascoltare storie audio ai bambini in autonomia. Flutter, iOS ora e Android poi.

- **Schermata del bambino**: copertine grandi; si tocca e parte la storia.
- **Durante l'ascolto**: schermo nero con tre pulsanti scuri (Stop, Play/Pausa, Avanti). Lo schermo si spegne da solo come sempre, l'audio continua.
- **Area genitori**: lucchetto in alto a destra, da tenere premuto 3 secondi, poi PIN. Qui si scaricano le storie, si gestisce il blocco dell'app e si cambia il PIN.
- **Offline**: le storie si scaricano una volta e poi si ascoltano senza internet.

## Il catalogo online

Carichi su un qualsiasi spazio web (Cloudflare R2, S3, il tuo hosting) gli MP3, le copertine e un `catalog.json`. Nell'area genitori inserisci l'indirizzo del catalogo e tocchi **Aggiorna le storie**.

```
https://storie.esempio.it/catalog.json
https://storie.esempio.it/audio/tre-porcellini.mp3
https://storie.esempio.it/covers/tre-porcellini.jpg
```

Esempio in [`catalog-example/catalog.json`](catalog-example/catalog.json).

| Campo     | Obbligatorio | Note |
|-----------|--------------|------|
| `id`      | sì | minuscole, cifre, `-` e `_`. Non cambiarlo mai: identifica la storia sul dispositivo |
| `title`   | sì | mostrato sotto la copertina |
| `audio`   | sì | percorso relativo al catalogo oppure URL completo. `.mp3`, `.m4a`, `.aac`, `.wav` |
| `cover`   | no | `.jpg`, `.png`, `.webp`, quadrata o verticale. Se manca, l'app usa un riquadro colorato con l'iniziale |
| `version` | no | numero intero, parte da 1. **Aumentalo quando sostituisci l'audio o la copertina**, altrimenti l'app non li riscarica |

Funzionamento dell'aggiornamento:

- L'ordine nel catalogo è l'ordine sullo schermo.
- Le storie tolte dal catalogo vengono cancellate dal dispositivo.
- Se un download fallisce resta la versione precedente.

Con Cloudflare R2: crea un bucket, attiva l'accesso pubblico (dominio `r2.dev` o un tuo dominio) e carica i file con la stessa struttura di cartelle.

Le storie devono essere tue: registrate da te, generate con una sintesi vocale, di pubblico dominio o con licenza. Estrarre l'audio da YouTube o YouTube Kids viola i loro termini e farebbe rifiutare l'app dall'App Store.

## Non far uscire il bambino dall'app

Nessuna app può impedire da sola l'uscita: lo fa il sistema operativo.

**iOS: Accesso Guidato** (Impostazioni › Accessibilità › Accesso Guidato)
1. Attivalo e imposta un codice.
2. Apri l'app, premi tre volte il tasto laterale (o Home) e tocca Avvia.
3. Per uscire: triplo clic e il codice.

L'area genitori mostra se l'Accesso Guidato è attivo. Su un dispositivo **supervisionato** (Apple Configurator o MDM) l'app può avviarlo da sola con il pulsante Blocca. Per un iPad dedicato solo alle storie si può anche configurare la "modalità app singola".

**Android: blocco app** (screen pinning). Il pulsante Blocca nell'area genitori fissa lo schermo sull'app. In Impostazioni › Sicurezza › Blocco app attiva "Chiedi PIN prima di sbloccare".

## Apple CarPlay

In auto il telefono ce l'ha l'adulto: sul display compare l'app con l'elenco **Storie** (copertine e titoli delle storie scaricate, senza PIN). Tocchi una storia e si apre la schermata "In riproduzione" di Apple. Funziona solo con le storie già scaricate sul telefono.

Come è fatta:
- `lib/services/carplay.dart` costruisce l'elenco con [`flutter_carplay`](https://pub.dev/packages/flutter_carplay) e lo aggiorna quando cambiano le storie o la storia in corso.
- `ios/Runner/AppDelegate.swift` e `SceneDelegate.swift` usano un solo motore Flutter condiviso fra telefono e auto, perché CarPlay può avviare l'app senza aprirla sul telefono.
- `Info.plist` registra la scena CarPlay (`flutter_carplay.FlutterCarPlaySceneDelegate`).
- `ios/Runner/CarPlaySimulator.entitlements` contiene il permesso `com.apple.developer.carplay-audio` ed è usato **solo nelle build per il simulatore**. Le build per iPhone restano firmabili anche senza l'approvazione di Apple.

### Provarlo nel simulatore

1. `flutter run` su un simulatore iPhone.
2. Nel simulatore: menu I/O › External Displays › CarPlay.
3. Scarica qualche storia dall'area genitori e controlla l'elenco sul display CarPlay.

### Quando è pronto: permesso di Apple

1. Chiedi il permesso CarPlay Audio su https://developer.apple.com/contact/carplay (serve l'account sviluppatore a pagamento).
2. Quando Apple approva, attiva la capability per l'App ID `net.dueper.storyteller` nel portale sviluppatori.
3. In `ios/Runner.xcodeproj` sostituisci `CODE_SIGN_ENTITLEMENTS[sdk=iphonesimulator*]` con `CODE_SIGN_ENTITLEMENTS`, così il permesso vale anche per i dispositivi.

Limite attuale: nella schermata "In riproduzione" di CarPlay il tasto "Avanti" non è attivo, perché il player carica una storia alla volta. Si cambia storia dall'elenco.

## Sviluppo

Flutter è installato in `~/development/flutter`. Aggiungilo al PATH:

```sh
echo 'export PATH="$HOME/development/flutter/bin:$PATH"' >> ~/.zshrc
```

```sh
flutter pub get
flutter analyze
flutter test
```

Per provare l'app su un dispositivo servono:

- **iOS**: Xcode (dall'App Store) e CocoaPods. Poi `flutter run` con l'iPhone collegato. Per distribuirla in famiglia ti serve un account Apple Developer (99 €/anno) e TestFlight.
- **Android**: Android Studio (SDK). Poi `flutter run` con il telefono collegato.

`flutter doctor` dice cosa manca.

### Struttura

```
lib/
  main.dart              avvio, audio in background, primo avvio → scelta PIN
  app_state.dart         contenitore dei servizi
  models/story.dart      Story (locale), CatalogEntry e lettura di catalog.json
  services/
    library.dart         storie sul dispositivo e sincronizzazione col catalogo
    story_player.dart    riproduzione (just_audio + just_audio_background)
    settings.dart        URL catalogo, opzioni, PIN (hash con salt)
    kiosk.dart           canale nativo per Accesso Guidato / blocco app
    carplay.dart         elenco delle storie su Apple CarPlay
  screens/               home, player, area genitori, PIN
  widgets/               tastierino PIN, copertina, pulsante "tieni premuto"
ios/Runner/AppDelegate.swift      motore condiviso telefono/CarPlay, canale Accesso Guidato
android/.../MainActivity.kt       canale nativo Android (startLockTask)
```

Material viene dal pacchetto `material_ui`: da Flutter 3.47 `package:flutter/material.dart` è deprecato.

## Idee per dopo

- Timer di spegnimento ("fermati tra 20 minuti").
- Limite di volume.
- Android Auto: con il player attuale il modo più semplice è passare da just_audio_background ad audio_service, che espone le storie ad Android Auto come app multimediale.
- Tasto "Avanti" anche su CarPlay e sulla schermata di blocco.
- Ripresa dal punto in cui ci si era fermati.
- Pubblicazione sugli store: categoria Kids (niente link esterni né tracciamento, gate genitori già presente), privacy policy, icona e nome definitivi.
