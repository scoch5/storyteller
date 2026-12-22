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
import '../widgets/talk.dart';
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

  bool get _listen => _mode.canListen && story.hasAudio;

  /// Si torna qui quando la storia finisce o si esce; le domande compaiono
  /// solo se è stata ascoltata fino alla fine.
  Future<void> _play({Duration from = Duration.zero}) async {
    state.player.play(story, from: from);
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(state: state),
    ));
    if (!mounted || story.info.questions.isEmpty) return;
    if (state.player.ended == story.id) await showTalk(context, story);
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
      if (_listen)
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
              if (info.reader != null && _listen) ...[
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
                    label: _listen ? 'Già ascoltata' : 'Già letta',
                    selected: note.heard,
                    onTap: () => state.log.setHeard(story.id, !note.heard),
                  ),
                ],
              ),
              if (info.parentNote != null || info.questions.isNotEmpty) ...[
                const SizedBox(height: 12),
                _ForGrownUps(info: info),
              ],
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
    final listen = _listen;
    // Leggere non consuma la sessione di ascolto: resta sempre possibile.
    final read = _mode.canRead && story.info.text != null;
    final more = [
      if (listen && from != null && state.session.canRestart(story.id))
        _secondary(Icons.replay_rounded, 'Da capo', _play),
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
              if (listen && allowed && state.session.active) ...[
                Center(child: SessionPill(state: state)),
                const SizedBox(height: 8),
              ],
              if (listen && allowed)
                _main(
                  Icons.play_arrow_rounded,
                  from == null
                      ? 'Ascolta'
                      : 'Continua da ${formatTime(from)}',
                  () => _play(from: from ?? Duration.zero),
                )
              else if (listen)
                _Resting(onGrownUp: () => changeSession(context, state))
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

/// Sessione finita: un saluto calmo, senza un pulsante che invita a chiedere
/// ancora. L'accesso per i grandi è piccolo e grigio.
class _Resting extends StatelessWidget {
  const _Resting({required this.onGrownUp});

  final VoidCallback onGrownUp;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bedtime_rounded, size: 28, color: AppColors.text),
            SizedBox(width: 12),
            Flexible(
              child: Text(
                'Per ora le storie riposano',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 21, color: AppColors.text),
              ),
            ),
          ],
        ),
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: AppColors.textDim,
            textStyle: const TextStyle(fontSize: 15),
          ),
          onPressed: onGrownUp,
          child: const Text('Nuova sessione (serve il PIN)'),
        ),
      ],
    );
  }
}

/// Nota e domande per l'adulto, chiuse finché non si toccano.
class _ForGrownUps extends StatelessWidget {
  const _ForGrownUps({required this.info});

  final StoryInfo info;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      title: const Text('Per i grandi', style: TextStyle(fontSize: 17)),
      textColor: AppColors.text,
      collapsedTextColor: AppColors.textDim,
      iconColor: AppColors.text,
      collapsedIconColor: AppColors.textDim,
      shape: const Border(),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        if (info.parentNote != null) ...[
          _heading('Da sapere prima'),
          Text(
            info.parentNote!,
            style: const TextStyle(
                fontSize: 17, height: 1.4, color: AppColors.text),
          ),
        ],
        if (info.questions.isNotEmpty) ...[
          if (info.parentNote != null) const SizedBox(height: 20),
          _heading('${TalkQuestions.title}, alla fine'),
          TalkQuestions(questions: info.questions, size: 17),
        ],
      ],
    );
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.accent,
          ),
        ),
      );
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
