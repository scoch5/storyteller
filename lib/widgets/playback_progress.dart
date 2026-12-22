import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Linea di avanzamento con tempo trascorso e tempo rimanente.
/// Si trascina per andare avanti o indietro. Un semplice tocco non fa nulla,
/// così il bambino non salta per sbaglio.
class PlaybackProgress extends StatefulWidget {
  const PlaybackProgress({
    super.key,
    required this.position,
    required this.total,
    required this.onSeek,
  });

  final Duration position;

  /// Zero finché la durata non è nota.
  final Duration total;

  final Future<void> Function(Duration) onSeek;

  @override
  State<PlaybackProgress> createState() => _PlaybackProgressState();
}

class _PlaybackProgressState extends State<PlaybackProgress> {
  /// Il punto scelto col dito, finché il lettore non ci è arrivato.
  Duration? _target;

  Future<void> _seek(Duration to) async {
    await widget.onSeek(to);
    // Nel frattempo può essere iniziato un altro trascinamento.
    if (mounted && _target == to) setState(() => _target = null);
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.total;
    final position = _target ?? widget.position;
    final known = total > Duration.zero;
    final pos = known && position > total ? total : position;
    // Si parte dai secondi interi: trascorso + rimanente fa sempre il totale.
    final remaining = Duration(seconds: total.inSeconds - pos.inSeconds);
    const style = TextStyle(
      color: AppColors.playerText,
      fontSize: 16,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          SliderTheme(
            data: const SliderThemeData(
              trackHeight: 6,
              activeTrackColor: AppColors.playerProgress,
              inactiveTrackColor: AppColors.playerButton,
              disabledActiveTrackColor: AppColors.playerProgress,
              disabledInactiveTrackColor: AppColors.playerButton,
              thumbColor: AppColors.playerIcon,
              disabledThumbColor: AppColors.playerButton,
              overlayColor: Color(0x22FFFFFF),
              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 11),
              padding: EdgeInsets.symmetric(vertical: 16),
            ),
            child: Slider(
              allowedInteraction: SliderInteraction.slideOnly,
              max: known ? total.inMilliseconds.toDouble() : 1,
              value: known ? pos.inMilliseconds.toDouble() : 0,
              semanticFormatterCallback: (v) =>
                  formatTime(Duration(milliseconds: v.round())),
              onChanged: known
                  ? (v) => setState(
                      () => _target = Duration(milliseconds: v.round()))
                  : null,
              onChangeEnd: (v) => _seek(Duration(milliseconds: v.round())),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatTime(pos),
                style: style,
                semanticsLabel: 'Trascorso ${formatTime(pos)}',
              ),
              if (known)
                Text(
                  '-${formatTime(remaining)}',
                  style: style,
                  semanticsLabel: 'Rimanente ${formatTime(remaining)}',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 65 secondi -> "1:05"; oltre l'ora "1:02:03".
String formatTime(Duration d) {
  final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
  if (d.inHours == 0) return '${d.inMinutes}:$seconds';
  final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
  return '${d.inHours}:$minutes:$seconds';
}
