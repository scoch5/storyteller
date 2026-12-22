import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../screens/pin_gate_screen.dart';
import '../screens/session_screen.dart';
import '../services/listening_session.dart';
import '../services/settings.dart';
import '../theme.dart';

/// PIN e poi la scelta di una sessione nuova (o di nessun limite).
Future<void> changeSession(BuildContext context, AppState state) async {
  final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(
    builder: (_) => PinGateScreen(settings: state.settings),
  ));
  if (ok != true || !context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => SessionScreen(session: state.session),
  ));
}

/// Quanto resta della sessione; toccandolo si apre la spiegazione.
/// Senza sessione non mostra nulla.
class SessionPill extends StatelessWidget {
  const SessionPill({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final label = _title(state.session);
    if (label == null || !state.settings.mode.canListen) {
      return const SizedBox.shrink();
    }
    return Material(
      color: AppColors.card,
      elevation: 8,
      shadowColor: Colors.black,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _explain(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, color: AppColors.text),
          ),
        ),
      ),
    );
  }

  Future<void> _explain(BuildContext context) async {
    final session = state.session;
    final change = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        scrollable: true,
        title: Text(_title(session) ?? ''),
        content: Text(
          '${_meaning(session, state.settings.mode)}\n\n'
          'Per aggiungere ascolto o togliere il limite serve un grande: '
          'tocca “Cambia” e scrive il PIN.',
          style: const TextStyle(
              fontSize: 18, height: 1.4, color: AppColors.text),
        ),
        actions: [
          TextButton(
            style: _button,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cambia'),
          ),
          FilledButton(
            style: _button,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Ho capito'),
          ),
        ],
      ),
    );
    if (change == true && context.mounted) await changeSession(context, state);
  }

  static final _button = ButtonStyle(
    minimumSize: WidgetStateProperty.all(const Size(48, 48)),
    textStyle: WidgetStateProperty.all(const TextStyle(fontSize: 18)),
  );

  /// Al bambino la fine si dice con calma; "Sessione finita" resta ai grandi.
  static String? _title(ListeningSession session) =>
      session.active && session.over ? 'Le storie riposano' : session.label;

  static String _meaning(ListeningSession session, StoryMode mode) {
    if (session.over) {
      const over = 'Per ora l’ascolto è finito.';
      return mode.canRead ? '$over Le storie si possono ancora leggere.' : over;
    }
    if (session.kind == SessionKind.minutes) {
      return 'È il tempo di ascolto che resta. Quando finisce, la storia in '
          'corso arriva comunque alla fine.';
    }
    return 'Sono le storie che si possono ancora ascoltare. Una storia conta '
        'dopo 30 secondi; se la interrompi, puoi riprenderla.';
  }
}
