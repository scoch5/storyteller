import 'package:path_provider/path_provider.dart';

import 'services/kiosk.dart';
import 'services/library.dart';
import 'services/settings.dart';
import 'services/story_player.dart';

/// Contenitore dei servizi dell'app.
class AppState {
  AppState({
    required this.settings,
    required this.library,
    required this.player,
    required this.kiosk,
  });

  final Settings settings;
  final StoryLibrary library;
  final StoryPlayer player;
  final Kiosk kiosk;

  static Future<AppState> load() async {
    final settings = await Settings.load();
    final library = StoryLibrary(await getApplicationDocumentsDirectory());
    await library.load();
    return AppState(
      settings: settings,
      library: library,
      player: StoryPlayer(library, settings),
      kiosk: Kiosk(),
    );
  }
}
