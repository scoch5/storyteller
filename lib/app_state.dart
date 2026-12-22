import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/story.dart';
import 'services/kiosk.dart';
import 'services/library.dart';
import 'services/listening_log.dart';
import 'services/listening_session.dart';
import 'services/settings.dart';
import 'services/story_player.dart';

/// Contenitore dei servizi dell'app.
class AppState {
  AppState({
    required this.settings,
    required this.library,
    required this.log,
    required this.session,
    required this.player,
    required this.kiosk,
  });

  final Settings settings;
  final StoryLibrary library;
  final ListeningLog log;
  final ListeningSession session;
  final StoryPlayer player;
  final Kiosk kiosk;

  /// Le storie da mostrare: quelle senza audio solo quando si può leggere.
  List<Story> get stories => [
        for (final s in library.stories)
          if (s.hasAudio || settings.mode.canRead) s,
      ];

  static Future<AppState> load() async {
    final settings = await Settings.load();
    final library = StoryLibrary(await getApplicationDocumentsDirectory());
    await library.load();
    final prefs = await SharedPreferences.getInstance();
    final log = ListeningLog(prefs);
    final session = ListeningSession(prefs);
    return AppState(
      settings: settings,
      library: library,
      log: log,
      session: session,
      player: StoryPlayer(library, log, session),
      kiosk: Kiosk(),
    );
  }
}
