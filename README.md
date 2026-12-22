# Cantastorie

Il progetto e il bundle id si chiamano ancora `storyteller`: cambiano solo il nome visibile e l'icona.

App per far ascoltare storie audio ai bambini in autonomia. Flutter, iOS ora e Android poi.

- **Schermata del bambino**: copertine grandi con titolo, durata e segni di voto e ascolto; si tocca e si apre la pagina della storia.
- **Pagina della storia**: abstract, durata, età, genere, voto (mi piace / non mi piace), "già ascoltata" e pulsanti per ascoltare o leggere. Se l'ascolto era stato interrotto si può continuare o ricominciare da capo. In fondo, chiusa, c'è la sezione **Per i grandi**: cosa sapere prima e le domande da fare alla fine.
- **Durante l'ascolto**: schermo nero con titolo e lettore in cima, un solo pulsante grande (Play/Pausa), una X in alto a sinistra per uscire e linea di avanzamento con tempo trascorso e rimanente (si trascina per andare avanti o indietro; un semplice tocco non fa nulla). Lo schermo si spegne da solo come sempre, l'audio continua. A fine storia si torna alla sua pagina: il player non passa mai da solo alla successiva.
- **Parlatene insieme**: finita una storia, ascoltata o letta, l'app propone qualche domanda che un grande può leggere ad alta voce. Le domande arrivano dal catalogo.
- **Lettura**: il testo della storia a tutto schermo, con due pulsanti per ingrandirlo o rimpicciolirlo. Lo schermo resta acceso finché si legge e torna a spegnersi dopo 5 minuti senza tocchi. Leggere non consuma la sessione di ascolto e resta possibile anche quando è finita.
- **Ricerca**: lente in alto a sinistra. Testo libero, più filtri per età, durata, lettore, genere e "Le mie storie" (preferite, da ascoltare, da finire, già ascoltate, non piaciute).
- **Area genitori**: lucchetto in alto a destra, da tenere premuto 3 secondi (il conto alla rovescia appare al centro, dove il dito non lo copre), poi PIN. Un tocco veloce mostra solo come si fa. Qui si scaricano le storie, si avvia una sessione di ascolto, si gestisce il blocco dell'app e si cambia il PIN.
- **Ascolto, lettura o entrambi**: lo sceglie il genitore. Con la sola lettura spariscono audio, durata, lettore e sessione; con il solo ascolto spariscono il pulsante "Leggi" e le storie senza audio.
- **Sessione di ascolto** (facoltativa): il genitore abilita un tot di minuti o di storie; dopo serve il PIN per avviarne un'altra. I minuti contano solo l'ascolto. La storia in corso arriva comunque alla fine e, se interrotta, si può riprendere anche a minuti scaduti (tornando indietro di 2 minuti al massimo). Una storia conta dopo 30 secondi e, se interrotta, si riprende senza contarla di nuovo. Quando la sessione finisce le copertine si attenuano e compare "Le storie riposano". Chiudere l'app non azzera la sessione. Toccando "Ancora 1 storia" una finestra spiega cosa resta e, col PIN, permette di cambiare o togliere il limite.
- **Voti e ascolti** restano solo sul dispositivo. Una storia diventa "già ascoltata" quando arriva alla fine; il punto di ripresa si salva ogni 5 secondi e quando ci si ferma.
- **Offline**: le storie si scaricano una volta e poi si ascoltano senza internet.

## Il catalogo online

Carichi su un qualsiasi spazio web (Cloudflare R2, S3, il tuo hosting) gli MP3, le copertine e un `catalog.json`. L'indirizzo del catalogo è già nell'app (`catalogUrl` in `lib/services/library.dart`): nell'area genitori basta toccare **Aggiorna le storie**.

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
| `audio`   | sì, se manca `text` | percorso relativo al catalogo oppure URL completo. `.mp3`, `.m4a`, `.aac`, `.wav`. Senza `audio` la storia si può solo leggere: compare con "Lettura" o "Entrambi", non con "Ascolto" |
| `cover`   | no | `.jpg`, `.png`, `.webp`, quadrata o verticale. Se manca, l'app usa un riquadro colorato con l'iniziale |
| `reader`  | no | chi legge la storia: compare nel player e nella ricerca |
| `genre`   | no | un solo genere, scritto sempre allo stesso modo (es. `Avventura`) |
| `ageMin`, `ageMax` | no | età consigliata in anni, numeri interi da 0 a 18, estremi compresi. Se manca uno dei due, da quella parte non c'è limite |
| `duration` | no | durata in secondi, numero intero. Nell'app diventa minuti arrotondati, usati anche dal filtro (meno di 3, da 3 a 5, più di 5) |
| `abstract` | no | un paio di frasi che aiutano a scegliere la storia |
| `text` | no | testo da leggere, paragrafi separati da una riga vuota (`\n\n`). Se manca, il pulsante "Leggi" non compare |
| `parentNote` | no | una nota per il genitore: temi delicati o momenti che possono fare paura |
| `questions` | no | lista di domande aperte da leggere al bambino a fine storia (ne bastano 3) |
| `version` | no | numero intero, parte da 1. **Aumentalo quando sostituisci l'audio o la copertina**, altrimenti l'app non li riscarica |

Funzionamento dell'aggiornamento:

- Titolo, lettore, genere, età, durata, abstract, testo, nota e domande si aggiornano anche senza aumentare `version`.
- Quando una storia solo da leggere riceve l'`audio`, l'app lo scarica al primo aggiornamento.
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
    listening_log.dart   voti, storie già ascoltate, punto di ripresa
    listening_session.dart  sessione a minuti o a storie
    story_player.dart    riproduzione (just_audio + just_audio_background)
    settings.dart        URL catalogo, ascolto o lettura, grandezza del testo, PIN (hash con salt)
    kiosk.dart           canale nativo per Accesso Guidato / blocco app
  screens/               home, ricerca, pagina della storia, lettura, player, sessione, area genitori, PIN
  widgets/               tastierino PIN, copertina, pulsante "tieni premuto", stato della sessione, domande di fine storia
ios/Runner/AppDelegate.swift      canale nativo iOS (Accesso Guidato)
android/.../MainActivity.kt       canale nativo Android (startLockTask)
```

Material viene dal pacchetto `material_ui`: da Flutter 3.47 `package:flutter/material.dart` è deprecato.

## Idee per dopo

- Limite di volume.
- Pubblicazione sugli store: categoria Kids (niente link esterni né tracciamento, gate genitori già presente), privacy policy, icona e nome definitivi.
