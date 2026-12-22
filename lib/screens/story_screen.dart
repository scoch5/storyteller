import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models/story.dart';
import '../services/listening_log.dart';
import '../services/settings.dart';
import '../theme.dart';
import '../widgets/playback_progress.dart';
import '../widgets/session_info.dart';
import '../widgets/story_cover.dart';
import 'player_screen.dart';
import 'reading_screen.dart';

/// Pagina della storia: di cosa parla, il voto e i pulsanti per ascoltarla.
class StoryScreen extends StatefulWidget {
  const StoryScreen({super.key, required this.state, required this.story});

  final AppState state;
  final Story story;

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen> {
  AppState get state => widget.state;
  StoryMode get _mode => state.settings.mode;

  Story get story => widget.story;

  void _play(BuildContext context, {Duration from = Duration.zero}) {
    state.player.play(story, from: from);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(state: state),
    ));
  }

  void _read() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ReadingScreen(state: state, story: story),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([state.log, state.session, state.settings]),
      builder: (context, _) {
        final note = state.log.of(story.id);
        return Scaffold(
          // Il testo scorre fino ai bordi, sotto i pulsanti: l'altezza della
          // barra in basso arriva al contenuto come margine.
          extendBody: true,
          bottomNavigationBar: _playButtons(context, note),
          body: SafeArea(
            top: false,
            bottom: false,
            child: LayoutBuilder(
              builder: (context, box) {
                final wide = box.maxWidth > box.maxHeight;
                final bars = MediaQuery.paddingOf(context);
                final inset =
                    EdgeInsets.only(top: bars.top + 64, bottom: bars.bottom);
                final free = box.maxHeight - inset.vertical;
                return Stack(
                  children: [
                    Positioned.fill(
                      child: wide
                          ? Row(
                              children: [
                                Expanded(
                                  child: Padding(
                                    padding: inset +
                                        const EdgeInsets.symmetric(
                                            horizontal: 24),
                                    child: Center(child: _cover()),
                                  ),
                                ),
                                Expanded(child: _details(note, inset)),
                              ],
                            )
                          : _details(note, inset,
                              coverSize: math.min(
                                  math.max(free * .45, 120),
                                  box.maxWidth - 48)),
                    ),
                    Positioned(
                      top: bars.top + 8,
                      left: 8,
                      child: IconButton(
                        tooltip: 'Indietro',
                        iconSize: 30,
                        style: IconButton.styleFrom(
                          minimumSize: const Size(56, 56),
                          backgroundColor: AppColors.background,
                          foregroundColor: AppColors.text,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _cover() => AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: StoryCover(library: state.library, story: story),
        ),
      );

  Widget _details(StoryNote note, EdgeInsets inset, {double? coverSize}) {
    final info = story.info;
    final facts = [
      if (_mode.canListen)
        if (info.minutes case final m?) '$m min',
      ?info.ageLabel,
      ?info.genre,
    ];
    return SingleChildScrollView(
      padding: inset + const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              if (coverSize != null) ...[
                SizedBox.square(dimension: coverSize, child: _cover()),
                const SizedBox(height: 20),
              ],
              Text(
                story.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 28,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              if (info.reader != null && _mode.canListen) ...[
                const SizedBox(height: 8),
                Text(
                  'Legge ${info.reader}',
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(fontSize: 17, color: AppColors.textDim),
                ),
              ],
              if (facts.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  facts.join('  ·  '),
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(fontSize: 17, color: AppColors.textDim),
                ),
              ],
              if (info.abstract != null) ...[
                const SizedBox(height: 16),
                Text(
                  info.abstract!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 19,
                    height: 1.4,
                    color: AppColors.text,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Mark(
                    icon: Icons.favorite_rounded,
                    label: 'Mi piace',
                    selected: note.vote == StoryVote.like,
                    onTap: () => state.log.toggleVote(story.id, StoryVote.like),
                  ),
                  _Mark(
                    icon: Icons.thumb_down_rounded,
                    label: 'Non mi piace',
                    selected: note.vote == StoryVote.dislike,
                    onTap: () =>
                        state.log.toggleVote(story.id, StoryVote.dislike),
                  ),
                  _Mark(
                    icon: Icons.check_rounded,
                    label: _mode.canListen ? 'Già ascoltata' : 'Già letta',
                    selected: note.heard,
                    onTap: () => state.log.setHeard(story.id, !note.heard),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _main(IconData icon, String label, VoidCallback onPressed) =>
      FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(64),
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.background,
          textStyle:
              const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 32),
        label: Text(label),
      );

  Widget _secondary(IconData icon, String label, VoidCallback onPressed) =>
      TextButton.icon(
        style: TextButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          foregroundColor: AppColors.text,
          textStyle: const TextStyle(fontSize: 19),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 26),
        label: Text(label),
      );

  /// Sempre visibili in basso, anche con un abstract lungo.
  Widget _playButtons(BuildContext context, StoryNote note) {
    final from = note.position;
    final allowed = state.session.allows(story.id);
    final bars = MediaQuery.paddingOf(context);
    final listen = _mode.canListen;
    // Leggere non consuma la sessione di ascolto: resta sempre possibile.
    final read = _mode.canRead && story.info.text != null;
    final more = [
      if (listen && from != null && allowed)
        _secondary(Icons.replay_rounded, 'Da capo', () => _play(context)),
      if (listen && read)
        _secondary(Icons.menu_book_rounded, 'Leggi', _read),
    ];
    return Container(
      padding: EdgeInsets.fromLTRB(
          24 + bars.left, 40, 24 + bars.right, 16 + bars.bottom),
      // Sfuma: il testo che passa sotto i pulsanti svanisce, senza una fascia.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.background.withValues(alpha: 0),
            AppColors.background,
          ],
          stops: const [0, .22],
        ),
      ),
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (listen && state.session.active) ...[
                Center(child: SessionPill(state: state)),
                const SizedBox(height: 8),
              ],
              if (listen)
                _main(
                  allowed ? Icons.play_arrow_rounded : Icons.lock_rounded,
                  !allowed
                      ? 'Chiedi a un grande'
                      : from == null
                          ? 'Ascolta'
                          : 'Continua da ${formatTime(from)}',
                  allowed
                      ? () => _play(context, from: from ?? Duration.zero)
                      : () => changeSession(context, state),
                )
              else if (read)
                _main(Icons.menu_book_rounded, 'Leggi', _read)
              else
                const Text(
                  'Questa storia non si può ancora leggere.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, color: AppColors.text),
                ),
              if (more.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(children: [for (final b in more) Expanded(child: b)]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Pulsante a interruttore con icona grande e parola sotto.
class _Mark extends StatelessWidget {
  const _Mark({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        toggled: selected,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: selected ? AppColors.accent : AppColors.card,
                  child: Icon(
                    icon,
                    size: 28,
                    color: selected ? AppColors.background : AppColors.textDim,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: selected ? AppColors.accent : AppColors.textDim,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
