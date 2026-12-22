import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storyteller/app_state.dart';
import 'package:storyteller/models/story.dart';
import 'package:storyteller/screens/home_screen.dart';
import 'package:storyteller/screens/parent_screen.dart';
import 'package:storyteller/screens/reading_screen.dart';
import 'package:storyteller/screens/search_screen.dart';
import 'package:storyteller/screens/story_screen.dart';
import 'package:storyteller/services/kiosk.dart';
import 'package:storyteller/services/library.dart';
import 'package:storyteller/services/listening_log.dart';
import 'package:storyteller/services/listening_session.dart';
import 'package:storyteller/services/settings.dart';
import 'package:storyteller/services/story_player.dart';
import 'package:storyteller/widgets/story_grid.dart';

/// Annota soltanto da dove si chiede di partire.
class FakePlayer extends ChangeNotifier implements StoryPlayer {
  final starts = <Duration>[];
  @override
  Story? current;
  @override
  String? ended;

  @override
  Future<void> play(Story story, {Duration from = Duration.zero}) async {
    current = story;
    ended = null;
    starts.add(from);
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    current = null;
    notifyListeners();
  }

  @override
  Stream<Never> get stateStream => const Stream.empty();
  @override
  Stream<Duration> get positionStream => const Stream.empty();
  @override
  Duration? get duration => null;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeLibrary extends StoryLibrary {
  FakeLibrary(this.stories) : super(Directory('/non-esiste'));
  @override
  final List<Story> stories;
}

/// Annota soltanto quale catalogo viene chiesto.
class SyncSpy extends FakeLibrary {
  SyncSpy(this.asked) : super(const []);
  final List<Uri> asked;
  @override
  Future<SyncResult> sync(Uri catalogUrl,
      {http.Client? client,
      void Function(int done, int total)? onProgress}) async {
    asked.add(catalogUrl);
    return const SyncResult(total: 0, downloaded: 0, removed: 0, failed: []);
  }
}

const longTitle = 'La lucciola che aveva paura del buio';
const story = Story(
  id: 'lucciola',
  title: longTitle,
  version: 1,
  audioFile: 'a.mp3',
  info: StoryInfo(
    reader: 'Valeria',
    genre: 'Buonanotte',
    ageMin: 3,
    ageMax: 6,
    duration: Duration(seconds: 179),
    abstract: 'Lilla è una lucciola con un segreto.',
    text: 'C’era una volta una lucciola.\n\nSi chiamava Lilla.',
    parentNote: 'Parla della paura del buio.',
    questions: ['Tu che cosa fai quando è buio?', 'Perché è volata fuori?'],
  ),
);
const other = Story(
  id: 'altra',
  title: 'Altra',
  version: 1,
  audioFile: 'b.mp3',
  info: StoryInfo(duration: Duration(minutes: 8)),
);

const onlyText = Story(
  id: 'volpe',
  title: 'La volpe e l’uva',
  version: 1,
  info: StoryInfo(text: 'C’era una volta una volpe.'),
);

void main() {
  late AppState state;
  late FakePlayer player;

  Future<void> pump(WidgetTester t, Widget Function() home,
      {Size size = const Size(390, 844),
      List<Story> stories = const [story, other]}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    player = FakePlayer();
    state = AppState(
      settings: Settings(prefs),
      library: FakeLibrary(stories),
      log: ListeningLog(prefs),
      session: ListeningSession(prefs),
      player: player,
      kiosk: Kiosk(),
    );
    await t.pumpWidget(MaterialApp(home: home()));
  }

  testWidgets('mostra i dettagli e parte dall\'inizio', (t) async {
    await pump(t, () => StoryScreen(state: state, story: story));
    expect(find.text(longTitle), findsOneWidget);
    expect(find.text('Lilla è una lucciola con un segreto.'), findsOneWidget);
    expect(find.text('3 min  ·  3–6 anni  ·  Buonanotte'), findsOneWidget);
    expect(find.text('Da capo'), findsNothing);

    await t.tap(find.text('Ascolta'));
    expect(player.starts, [Duration.zero]);
  });

  testWidgets('storia interrotta: si continua o si ricomincia', (t) async {
    await pump(t, () => StoryScreen(state: state, story: story));
    const at = Duration(seconds: 75);
    await state.log.saveProgress('lucciola', at, const Duration(seconds: 179));
    await t.pump();

    await t.tap(find.text('Continua da 1:15'));
    await t.pumpAndSettle();
    await player.stop(); // da solo torna alla pagina della storia
    await t.pumpAndSettle();
    await t.tap(find.text('Da capo'));
    expect(player.starts, [at, Duration.zero]);
  });

  testWidgets('i voti si escludono, "già ascoltata" è a parte', (t) async {
    await pump(t, () => StoryScreen(state: state, story: story));
    for (final label in ['Mi piace', 'Già ascoltata', 'Non mi piace']) {
      await t.ensureVisible(find.text(label));
      await t.pumpAndSettle();
      await t.tap(find.text(label));
      await t.pump();
    }
    expect(state.log.of('lucciola').vote, StoryVote.dislike);
    expect(state.log.of('lucciola').heard, isTrue);
  });

  for (final size in const [
    Size(320, 568),
    Size(390, 844),
    Size(844, 390),
    Size(1024, 768),
  ]) {
    testWidgets('titoli interi e niente sbordi a $size', (t) async {
      await pump(
        t,
        () => Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(24),
                sliver: StoryGrid(state: state, stories: state.library.stories),
              ),
            ],
          ),
        ),
        size: size,
      );
      final title = t.renderObject<RenderBox>(find.text(longTitle));
      final card = t.renderObject<RenderBox>(find.byType(StoryCard).first);
      final bottom = title.localToGlobal(Offset(0, title.size.height)).dy;
      expect(bottom,
          lessThan(card.localToGlobal(Offset(0, card.size.height)).dy));
      expect(t.takeException(), isNull);

      await state.log.saveProgress('lucciola', const Duration(minutes: 1),
          const Duration(seconds: 179));
      await t.tap(find.byType(StoryCard).first);
      await t.pumpAndSettle();
      expect(find.byType(StoryScreen), findsOneWidget);
      expect(find.text('Continua da 1:00'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('lo scorrimento arriva ai bordi, sotto i margini di sistema',
      (t) async {
    const screen = Size(390, 844);
    for (final home in <Widget Function()>[
      () => HomeScreen(state: state),
      () => SearchScreen(state: state),
      () => StoryScreen(state: state, story: story),
      () => ReadingScreen(state: state, story: story),
    ]) {
      t.view.padding = const FakeViewPadding(top: 59, bottom: 34);
      await pump(t, home);
      final vertical = find.byWidgetPredicate((w) =>
          w is Scrollable && w.axisDirection == AxisDirection.down);
      expect(t.getRect(vertical.first), Offset.zero & screen);
      // I pulsanti restano dentro i margini.
      for (final e in find.byType(IconButton).evaluate()) {
        expect(t.getRect(find.byWidget(e.widget)).top,
            greaterThanOrEqualTo(59));
      }
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('i pulsanti di ascolto stanno in basso', (t) async {
    t.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    await pump(t, () => StoryScreen(state: state, story: story));
    final button = t.getRect(find.text('Ascolta'));
    final read = t.getRect(find.text('Leggi'));
    expect(button.top, greaterThan(650));
    expect(read.top, greaterThan(button.bottom));
    expect(read.bottom, lessThan(844 - 34));
  });

  testWidgets('finita la storia si torna alla sua pagina', (t) async {
    await pump(t, () => StoryScreen(state: state, story: story));
    await t.tap(find.text('Ascolta'));
    await t.pumpAndSettle();
    expect(find.byType(StoryScreen), findsNothing);
    await player.stop();
    await t.pumpAndSettle();
    expect(find.byType(StoryScreen), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(568, 320), Size(1024, 768)]) {
    testWidgets('player a $size: solo pausa e la X per uscire', (t) async {
      await pump(t, () => StoryScreen(state: state, story: story), size: size);
      await t.tap(find.text('Ascolta'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(find.byIcon(Icons.skip_next_rounded), findsNothing);
      expect(find.byIcon(Icons.stop_rounded), findsNothing);
      await t.tap(find.byTooltip('Esci'));
      await t.pumpAndSettle();
      expect(player.current, isNull);
      expect(find.byType(StoryScreen), findsOneWidget);
    });
  }

  testWidgets('toccando quanto resta si spiega e, col PIN, si cambia',
      (t) async {
    await pump(t, () => HomeScreen(state: state), size: const Size(320, 568));
    await state.settings.setPin('1234');
    await state.session.start(SessionKind.stories, 1);
    await t.pump();
    await t.tap(find.text('Ancora 1 storia'));
    await t.pumpAndSettle();
    expect(find.textContaining('dopo 30 secondi'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tap(find.text('Ho capito'));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    await t.tap(find.text('Ancora 1 storia'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cambia'));
    await t.pumpAndSettle();
    for (final n in ['1', '2', '3', '4']) {
      await t.tap(find.text(n));
      await t.pump();
    }
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, -2000));
    await t.pumpAndSettle();
    await t.tap(find.text('Nessun limite'));
    await t.pump();
    await t.tap(find.text('Ascolto senza limite'));
    await t.pumpAndSettle();
    expect(state.session.active, isFalse);
    expect(find.text('Ancora 1 storia'), findsNothing);
  });

  testWidgets('sessione finita: serve il PIN per una nuova', (t) async {
    await pump(t, () => StoryScreen(state: state, story: story));
    await state.settings.setPin('1234');
    await state.session.start(SessionKind.stories, 1);
    await t.pump();
    expect(find.text('Ancora 1 storia'), findsOneWidget);
    state.session.finished('altra');
    await t.pump();
    expect(find.text('Per ora le storie riposano'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.text('Ascolta'), findsNothing);

    await t.tap(find.text('Nuova sessione (serve il PIN)'));
    await t.pumpAndSettle();
    expect(player.starts, isEmpty);
    expect(find.text('Avvia una nuova sessione'), findsNothing);
    for (final n in ['1', '2', '3', '4']) {
      await t.tap(find.text(n));
      await t.pump();
    }
    await t.pumpAndSettle();
    await t.tap(find.text('2 storie'));
    await t.pump();
    await t.tap(find.text('Avvia una nuova sessione'));
    await t.pumpAndSettle();
    expect(find.text('Ancora 2 storie'), findsOneWidget);
    await t.tap(find.text('Ascolta'));
    expect(player.starts, [Duration.zero]);
  });

  testWidgets('si legge anche a sessione finita, senza consumarla', (t) async {
    await pump(t, () => StoryScreen(state: state, story: story));
    await state.session.start(SessionKind.stories, 1);
    state.session.finished('altra');
    await t.pump();
    await t.tap(find.text('Leggi'));
    await t.pumpAndSettle();
    expect(find.text('Si chiamava Lilla.'), findsOneWidget);
    expect(player.starts, isEmpty);
    await t.tap(find.byTooltip('Indietro'));
    await t.pumpAndSettle();
    expect(find.byType(StoryScreen), findsOneWidget);
  });

  testWidgets('senza testo non c\'è "Leggi"', (t) async {
    await pump(t, () => StoryScreen(state: state, story: other));
    expect(find.text('Ascolta'), findsOneWidget);
    expect(find.text('Leggi'), findsNothing);
  });

  testWidgets('la grandezza del testo cambia, resta salvata e ha due estremi',
      (t) async {
    await pump(t, () => ReadingScreen(state: state, story: story),
        size: const Size(320, 568));
    double size() =>
        t.widget<Text>(find.text('Si chiamava Lilla.')).style!.fontSize!;
    expect(size(), 24);
    for (var i = 0; i < 6; i++) {
      await t.tap(find.byTooltip('Testo più grande'), warnIfMissed: false);
      await t.pump();
    }
    expect(size(), Settings.readingSizes.last);
    expect(state.settings.readingSize, Settings.readingSizes.length - 1);
    await t.tap(find.byTooltip('Testo più piccolo'));
    await t.pump();
    expect(size(), 34);
    expect(t.takeException(), isNull);
  });

  testWidgets('lo schermo resta acceso mentre si legge, ma non per sempre',
      (t) async {
    const channel = MethodChannel('storyteller/kiosk');
    final calls = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) async {
      calls.add(c.method);
      return true;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await pump(t, () => ReadingScreen(state: state, story: story));
    expect(calls, ['keepAwake']);
    await t.pump(ReadingScreen.idle);
    expect(calls, ['keepAwake', 'letSleep']);
    await t.tapAt(const Offset(200, 500));
    expect(calls.last, 'keepAwake');
    await t.pumpWidget(const SizedBox());
    expect(calls.last, 'letSleep');
  });

  testWidgets('il genitore sceglie ascolto, lettura o entrambi', (t) async {
    await pump(t, () => ParentScreen(state: state));
    expect(state.settings.mode, StoryMode.both);
    await t.tap(find.text('Lettura'));
    await t.pumpAndSettle();
    expect(state.settings.mode, StoryMode.read);
    await t.tap(find.text('Ascolto'));
    await t.pumpAndSettle();
    expect(state.settings.mode, StoryMode.listen);
    expect(t.takeException(), isNull);
  });

  testWidgets('area genitori: "Aggiorna le storie" usa il catalogo dell\'app',
      (t) async {
    final asked = <Uri>[];
    final lib = SyncSpy(asked);
    final s = AppState(
      settings: state.settings,
      library: lib,
      log: state.log,
      session: state.session,
      player: state.player,
      kiosk: state.kiosk,
    );
    await pump(t, () => ParentScreen(state: s));
    expect(find.byType(TextField), findsNothing);
    await t.tap(find.text('Aggiorna le storie'));
    await t.pumpAndSettle();
    expect(asked, [Uri.parse('https://storie.dueper.net/catalog.json')]);
    expect(t.takeException(), isNull);
  });

  testWidgets('solo ascolto: niente "Leggi"', (t) async {
    await pump(t, () => StoryScreen(state: state, story: story));
    await state.settings.setMode(StoryMode.listen);
    await t.pump();
    expect(find.text('Ascolta'), findsOneWidget);
    expect(find.text('Leggi'), findsNothing);
  });

  testWidgets('solo lettura: niente audio, durata, lettore e sessione',
      (t) async {
    await pump(t, () => StoryScreen(state: state, story: story));
    await state.settings.setMode(StoryMode.read);
    await state.session.start(SessionKind.stories, 1);
    await state.log.saveProgress('lucciola', const Duration(seconds: 75),
        const Duration(seconds: 179));
    state.session.finished('altra');
    await t.pump();
    for (final gone in [
      'Ascolta', 'Da capo', 'Per ora le storie riposano', //
      'Legge Valeria', 'Già ascoltata',
    ]) {
      expect(find.text(gone), findsNothing);
    }
    expect(find.text('3–6 anni  ·  Buonanotte'), findsOneWidget);
    expect(find.text('Già letta'), findsOneWidget);
    await t.tap(find.text('Leggi'));
    await t.pumpAndSettle();
    expect(find.byType(ReadingScreen), findsOneWidget);

    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(MaterialApp(home: SearchScreen(state: state)));
    expect(find.text('Da leggere'), findsOneWidget);
    expect(find.text('Durata'), findsNothing);
    expect(find.text('Chi legge'), findsNothing);
    expect(find.text('3 min'), findsNothing);
  });

  testWidgets('le storie senza audio compaiono solo quando si può leggere',
      (t) async {
    await pump(t, () => HomeScreen(state: state),
        stories: const [onlyText, story]);
    expect(find.text('Da leggere'), findsOneWidget);
    await state.settings.setMode(StoryMode.listen);
    await t.pump();
    expect(find.text(onlyText.title), findsNothing);
    expect(find.text(longTitle), findsOneWidget);
    await state.settings.setMode(StoryMode.read);
    await t.pump();
    expect(find.text(onlyText.title), findsOneWidget);
    expect(find.text('Da leggere'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('storia senza audio: "Leggi", anche a sessione finita',
      (t) async {
    await pump(t, () => HomeScreen(state: state), stories: const [onlyText]);
    await state.session.start(SessionKind.stories, 1);
    state.session.finished('altra');
    await t.pump();
    expect(find.byIcon(Icons.bedtime_rounded), findsNothing);
    await t.tap(find.text(onlyText.title));
    await t.pumpAndSettle();
    expect(find.text('Ascolta'), findsNothing);
    expect(find.text('Per ora le storie riposano'), findsNothing);
    expect(find.text('Già letta'), findsOneWidget);
    await t.tap(find.text('Leggi'));
    await t.pumpAndSettle();
    expect(find.byType(ReadingScreen), findsOneWidget);
  });

  testWidgets('finita la storia compaiono le domande, uscendo prima no',
      (t) async {
    await pump(t, () => StoryScreen(state: state, story: story),
        size: const Size(320, 568));
    await t.tap(find.text('Ascolta'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Esci'));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    await t.tap(find.text('Ascolta'));
    await t.pumpAndSettle();
    player.ended = story.id;
    await player.stop();
    await t.pumpAndSettle();
    expect(find.text('Parlatene insieme'), findsOneWidget);
    expect(find.text('Tu che cosa fai quando è buio?'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tap(find.text('Chiudi'));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(StoryScreen), findsOneWidget);
  });

  testWidgets('senza domande la storia finisce e basta', (t) async {
    await pump(t, () => StoryScreen(state: state, story: other));
    await t.tap(find.text('Ascolta'));
    await t.pumpAndSettle();
    player.ended = other.id;
    await player.stop();
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Per i grandi'), findsNothing);
  });

  testWidgets('in lettura le domande sono dopo il testo', (t) async {
    await pump(t, () => ReadingScreen(state: state, story: story));
    expect(t.getTopLeft(find.text('Parlatene insieme')).dy,
        greaterThan(t.getBottomLeft(find.text('Si chiamava Lilla.')).dy));
    expect(find.text('Perché è volata fuori?'), findsOneWidget);
  });

  testWidgets('nota e domande per i grandi si aprono con un tocco', (t) async {
    await pump(t, () => StoryScreen(state: state, story: story));
    expect(find.text('Parla della paura del buio.'), findsNothing);
    await t.ensureVisible(find.text('Per i grandi'));
    await t.pumpAndSettle();
    await t.drag(find.byType(SingleChildScrollView), const Offset(0, -800));
    await t.pumpAndSettle();
    await t.tap(find.text('Per i grandi'));
    await t.pumpAndSettle();
    expect(find.text('Parla della paura del buio.'), findsOneWidget);
    expect(find.text('Perché è volata fuori?'), findsOneWidget);
  });

  testWidgets('a sessione finita riposano tutte tranne quella da finire',
      (t) async {
    await pump(t, () => HomeScreen(state: state));
    expect(find.byIcon(Icons.bedtime_rounded), findsNothing);
    await state.session.start(SessionKind.minutes, 1);
    state.session.listened('lucciola', const Duration(minutes: 1));
    await state.log.saveProgress('lucciola', const Duration(seconds: 75),
        const Duration(seconds: 179));
    await t.pump();
    expect(find.text('Le storie riposano'), findsOneWidget);
    expect(find.byIcon(Icons.bedtime_rounded), findsOneWidget);
    await t.tap(find.text(longTitle));
    await t.pumpAndSettle();
    expect(find.text('Continua da 1:15'), findsOneWidget);
    expect(find.text('Da capo'), findsNothing);
  });

  testWidgets('la ricerca filtra per durata e per preferite', (t) async {
    await pump(t, () => SearchScreen(state: state), size: const Size(800, 1200));
    expect(find.byType(StoryCard), findsNWidgets(2));
    await t.tap(find.text('Più di 5 min'));
    await t.pump();
    expect(find.byType(StoryCard), findsOneWidget);
    expect(find.text('Altra'), findsOneWidget);
    await t.tap(find.text('Preferite'));
    await t.pump();
    expect(find.text('Nessuna storia trovata'), findsOneWidget);
    await state.log.toggleVote('altra', StoryVote.like);
    await t.pump();
    expect(find.text('Altra'), findsOneWidget);
  });
}
