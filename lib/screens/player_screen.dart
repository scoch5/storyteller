import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';

import '../app_state.dart';
import '../models/story.dart';
import '../theme.dart';
import '../widgets/playback_progress.dart';

/// Durante l'ascolto: schermo nero, titolo, pausa e avanzamento, tutto in
/// grigio per non attirare lo sguardo. Si esce con la X in alto, lontana dal
/// pulsante di pausa.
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

  /// A fine storia (o uscendo) si torna alla pagina della storia.
  void _onPlayerChanged() {
    if (widget.state.player.current == null && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.state.player;
    return PopScope(
      // Il tasto indietro di Android equivale alla X.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && player.current != null) player.stop();
      },
      child: Scaffold(
        backgroundColor: AppColors.playerBackground,
        body: SafeArea(
          child: Column(
            children: [
              Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(76, 18, 76, 0),
                    child: Center(
                      child: ListenableBuilder(
                        listenable: player,
                        builder: (context, _) =>
                            _StoryHeading(story: player.current),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: IconButton(
                      tooltip: 'Esci',
                      iconSize: 30,
                      style: IconButton.styleFrom(
                        minimumSize: const Size(56, 56),
                        backgroundColor: AppColors.playerButton,
                        foregroundColor: AppColors.playerIcon,
                      ),
                      onPressed: player.stop,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  // Si rimpicciolisce se lo schermo è basso.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: StreamBuilder<PlayerState>(
                      stream: player.stateStream,
                      builder: (context, snapshot) {
                        final playing = snapshot.data?.playing ?? false;
                        return _PlayerButton(
                          icon: playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          label: playing ? 'Pausa' : 'Play',
                          size: 148,
                          onPressed: player.togglePlayPause,
                        );
                      },
                    ),
                  ),
                ),
              ),
              StreamBuilder<Duration>(
                stream: player.positionStream,
                builder: (context, snapshot) => PlaybackProgress(
                  key: ValueKey(player.current?.id),
                  position: snapshot.data ?? Duration.zero,
                  total: player.duration ?? Duration.zero,
                  onSeek: player.seek,
                ),
              ),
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

/// Titolo della storia e chi la legge.
class _StoryHeading extends StatelessWidget {
  const _StoryHeading({required this.story});

  final Story? story;

  @override
  Widget build(BuildContext context) {
    final reader = story?.info.reader;
    return Column(
      children: [
        Text(
          story?.title ?? '',
          textAlign: TextAlign.center,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.playerText,
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (reader != null) ...[
          const SizedBox(height: 6),
          Text(
            'Legge $reader',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.playerText, fontSize: 17),
          ),
        ],
      ],
    );
  }
}
