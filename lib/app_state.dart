import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'services/kiosk.dart';
import 'services/library.dart';
import 'services/listening_log.dart';
import 'services/settings.dart';
import 'services/story_player.dart';

/// Contenitore dei servizi dell'app.
class AppState {
  AppState({
    required this.settings,
    required this.library,
    required this.log,
    required this.player,
    required this.kiosk,
  });

  final Settings settings;
  final StoryLibrary library;
  final ListeningLog log;
  final StoryPlayer player;
  final Kiosk kiosk;

  static Future<AppState> load() async {
    final settings = await Settings.load();
    final library = StoryLibrary(await getApplicationDocumentsDirectory());
    await library.load();
    final log = ListeningLog(await SharedPreferences.getInstance());
    return AppState(
      settings: settings,
      library: library,
      log: log,
      player: StoryPlayer(library, settings, log),
      kiosk: Kiosk(),
    );
  }
}
