import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'app_state.dart';
import 'screens/home_screen.dart';
import 'screens/pin_setup_screen.dart';
import 'services/carplay.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'net.dueper.storyteller.audio',
    androidNotificationChannelName: 'Storie',
    androidNotificationOngoing: true,
  );
  // Niente barre di sistema: meno cose da toccare per il bambino.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final state = await AppState.load();
  CarPlayService(state.library, state.player).start();
  runApp(StorytellerApp(state: state));
}

class StorytellerApp extends StatelessWidget {
  const StorytellerApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Storyteller',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Al primo avvio il genitore sceglie il PIN, poi configura il catalogo.
      home: state.settings.hasPin
          ? HomeScreen(state: state)
          : PinSetupScreen(state: state, firstRun: true),
    );
  }
}
