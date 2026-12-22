import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';

import '../app_state.dart';
import '../theme.dart';

/// Durante l'ascolto: schermo nero e tre pulsanti grandi e scuri.
/// Lo schermo si spegne da solo come al solito, l'audio continua.
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.state});

  final AppState state;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  @override
  void initState() {
    super.initState();
    widget.state.player.addListener(_onPlayerChanged);
  }

  @override
  void dispose() {
    widget.state.player.removeListener(_onPlayerChanged);
    super.dispose();
  }

  /// A fine storia (o dopo Stop) si torna all'elenco.
  void _onPlayerChanged() {
    if (widget.state.player.current == null && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.state.player;
    return PopScope(
      // Il tasto indietro di Android equivale a Stop.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && player.current != null) player.stop();
      },
      child: Scaffold(
        backgroundColor: AppColors.playerBackground,
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 24),
              ListenableBuilder(
                listenable: player,
                builder: (context, _) => Text(
                  player.current?.title ?? '',
                  style: const TextStyle(
                    color: AppColors.playerButton,
                    fontSize: 18,
                  ),
                ),
              ),
              const Spacer(),
              StreamBuilder<PlayerState>(
                stream: player.stateStream,
                builder: (context, snapshot) {
                  final playing = snapshot.data?.playing ?? false;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _PlayerButton(
                        icon: Icons.stop_rounded,
                        label: 'Stop',
                        size: 84,
                        onPressed: player.stop,
                      ),
                      _PlayerButton(
                        icon: playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        label: playing ? 'Pausa' : 'Play',
                        size: 132,
                        onPressed: player.togglePlayPause,
                      ),
                      _PlayerButton(
                        icon: Icons.skip_next_rounded,
                        label: 'Avanti',
                        size: 84,
                        onPressed: player.next,
                      ),
                    ],
                  );
                },
              ),
              const Spacer(),
              _ProgressLine(state: widget.state),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayerButton extends StatelessWidget {
  const _PlayerButton({
    required this.icon,
    required this.label,
    required this.size,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final double size;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: AppColors.playerButton,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: size * 0.6, color: AppColors.playerIcon),
          ),
        ),
      ),
    );
  }
}

/// Barra di avanzamento sottilissima e quasi invisibile.
class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: state.player.positionStream,
      builder: (context, snapshot) {
        final total = state.player.duration?.inMilliseconds ?? 0;
        final pos = snapshot.data?.inMilliseconds ?? 0;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: LinearProgressIndicator(
            value: total > 0 ? (pos / total).clamp(0.0, 1.0) : 0,
            minHeight: 3,
            color: AppColors.playerButton,
            backgroundColor: const Color(0xFF0A0A0A),
          ),
        );
      },
    );
  }
}
