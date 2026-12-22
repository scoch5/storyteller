import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models/story.dart';
import '../services/settings.dart';
import '../theme.dart';
import '../widgets/talk.dart';

/// Il testo della storia, da leggere da soli o insieme.
class ReadingScreen extends StatefulWidget {
  const ReadingScreen({super.key, required this.state, required this.story});

  final AppState state;
  final Story story;

  /// Senza tocchi per questo tempo lo schermo può di nuovo spegnersi.
  static const idle = Duration(minutes: 5);

  @override
  State<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends State<ReadingScreen> {
  Settings get _settings => widget.state.settings;
  Timer? _idle;

  @override
  void initState() {
    super.initState();
    _stayAwake();
  }

  @override
  void dispose() {
    _idle?.cancel();
    widget.state.kiosk.keepAwake(false);
    super.dispose();
  }

  void _stayAwake() {
    if (!(_idle?.isActive ?? false)) widget.state.kiosk.keepAwake(true);
    _idle?.cancel();
    _idle = Timer(
        ReadingScreen.idle, () => widget.state.kiosk.keepAwake(false));
  }

  @override
  Widget build(BuildContext context) {
    final bars = MediaQuery.paddingOf(context);
    return Scaffold(
      body: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _stayAwake(),
        child: ListenableBuilder(
          listenable: _settings,
          builder: (context, _) => Stack(
            children: [
              Positioned.fill(child: _text(bars)),
              Positioned(
                top: bars.top + 8,
                left: bars.left + 8,
                right: bars.right + 8,
                child: Row(
                  children: [
                    _button('Indietro', const Icon(Icons.arrow_back_rounded),
                        () => Navigator.of(context).pop()),
                    const Spacer(),
                    _sizeButton('Testo più piccolo', 'A−', -1),
                    const SizedBox(width: 8),
                    _sizeButton('Testo più grande', 'A+', 1),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _text(EdgeInsets bars) {
    final size = Settings.readingSizes[_settings.readingSize];
    return SingleChildScrollView(
      padding: bars + const EdgeInsets.fromLTRB(24, 80, 24, 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.story.title,
                style: TextStyle(
                  fontSize: size * 1.25,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
              for (final p in widget.story.info.paragraphs) ...[
                SizedBox(height: size * .9),
                Text(
                  p,
                  style: TextStyle(
                    fontSize: size,
                    height: 1.55,
                    color: AppColors.text,
                  ),
                ),
              ],
              if (widget.story.info.questions case final questions
                  when questions.isNotEmpty) ...[
                SizedBox(height: size * 2),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        TalkQuestions.title,
                        style: TextStyle(
                          fontSize: size,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TalkQuestions(questions: questions, size: size),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _sizeButton(String tooltip, String label, int step) {
    final next = _settings.readingSize + step;
    final possible = next >= 0 && next < Settings.readingSizes.length;
    return _button(
      tooltip,
      Text(label,
          textScaler: TextScaler.noScaling,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
      possible ? () => _settings.setReadingSize(next) : null,
    );
  }

  Widget _button(String tooltip, Widget icon, VoidCallback? onPressed) =>
      IconButton(
        tooltip: tooltip,
        iconSize: 30,
        style: IconButton.styleFrom(
          minimumSize: const Size(56, 56),
          backgroundColor: AppColors.card,
          disabledBackgroundColor: AppColors.card,
          foregroundColor: AppColors.text,
          disabledForegroundColor: AppColors.textDim.withValues(alpha: .4),
        ),
        onPressed: onPressed,
        icon: icon,
      );
}
