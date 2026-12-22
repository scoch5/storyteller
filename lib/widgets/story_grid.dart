import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models/story.dart';
import '../screens/story_screen.dart';
import '../services/listening_log.dart';
import '../theme.dart';
import 'story_cover.dart';

/// Griglia di copertine (sliver): un tocco apre la pagina della storia.
class StoryGrid extends StatelessWidget {
  const StoryGrid({super.key, required this.state, required this.stories});

  final AppState state;
  final List<Story> stories;

  static const _spacing = 24.0;
  static const _maxCardWidth = 280.0;

  void _open(BuildContext context, Story story) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => StoryScreen(state: state, story: story),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final base = DefaultTextStyle.of(context).style;
    return ListenableBuilder(
      listenable:
          Listenable.merge([state.log, state.settings, state.session]),
      builder: (context, _) => SliverLayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.crossAxisExtent;
          final columns = math.max(
              1, (width / (_maxCardWidth + _spacing)).ceil());
          final cardWidth = (width - _spacing * (columns - 1)) / columns;
          // Altezza del titolo più lungo: si leggono tutti per intero e le
          // schede restano allineate.
          final caption = StoryCard.captionHeight(
              stories, cardWidth, scaler, base,
              length: state.settings.mode.canListen);
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: _spacing,
              crossAxisSpacing: _spacing,
              mainAxisExtent: cardWidth + caption,
            ),
            itemCount: stories.length,
            itemBuilder: (context, i) => StoryCard(
              state: state,
              story: stories[i],
              onTap: () => _open(context, stories[i]),
            ),
          );
        },
      ),
    );
  }
}

/// Copertina quadrata, titolo intero, durata e segni di voto e ascolto.
class StoryCard extends StatelessWidget {
  const StoryCard({
    super.key,
    required this.state,
    required this.story,
    required this.onTap,
  });

  final AppState state;
  final Story story;
  final VoidCallback onTap;

  static const _padding = EdgeInsets.symmetric(horizontal: 10, vertical: 10);
  static const _titleStyle = TextStyle(
    fontSize: 18,
    height: 1.2,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );
  static const _lengthStyle = TextStyle(
    fontSize: 15,
    height: 1.3,
    color: AppColors.textDim,
  );

  static const _onlyText = 'Da leggere';

  static double captionHeight(List<Story> stories, double cardWidth,
      TextScaler scaler, TextStyle base,
      {required bool length}) {
    double measure(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: base.merge(style)),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: math.max(0, cardWidth - _padding.horizontal));
      final height = painter.height;
      painter.dispose();
      return height;
    }

    var title = 0.0;
    for (final s in stories) {
      title = math.max(title, measure(s.title, _titleStyle));
    }
    final lengthHeight = length &&
            stories.any((s) => !s.hasAudio || s.info.minutes != null)
        ? 4 + measure(_onlyText, _lengthStyle)
        : 0.0;
    return (title + lengthHeight + _padding.vertical).ceilToDouble() + 1;
  }

  @override
  Widget build(BuildContext context) {
    final note = state.log.of(story.id);
    final canListen = state.settings.mode.canListen;
    final listen = canListen && story.hasAudio;
    final resting = listen && !state.session.allows(story.id);
    final minutes = story.info.minutes;
    // Tra le storie da ascoltare, quelle solo da leggere si riconoscono.
    final length = listen
        ? (minutes == null ? null : '$minutes min')
        : (canListen ? _onlyText : null);
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(
                    opacity: resting ? .35 : 1,
                    child: StoryCover(library: state.library, story: story),
                  ),
                  if (resting)
                    const Center(
                      child: Icon(
                        Icons.bedtime_rounded,
                        size: 44,
                        color: AppColors.text,
                        semanticLabel: 'Riposa',
                      ),
                    ),
                  Positioned(top: 10, right: 10, child: _Badges(note: note, listen: listen)),
                  if (listen)
                    if (_progress(note) case final value?)
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 6,
                        color: AppColors.accent,
                        backgroundColor: Colors.black54,
                        semanticsLabel: 'Ascolto iniziato',
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: _padding,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      story.title,
                      textAlign: TextAlign.center,
                      style: _titleStyle,
                    ),
                    if (length != null) ...[
                      const SizedBox(height: 4),
                      Text(length, style: _lengthStyle),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double? _progress(StoryNote note) {
    final position = note.position;
    final total = story.info.duration;
    if (position == null || total == null) return null;
    return (position.inSeconds / total.inSeconds).clamp(0.0, 1.0);
  }
}

class _Badges extends StatelessWidget {
  const _Badges({required this.note, required this.listen});

  final StoryNote note;
  final bool listen;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (note.heard) 
          _badge(Icons.check_rounded, listen ? 'Già ascoltata' : 'Già letta'),
        if (note.vote == StoryVote.like)
          _badge(Icons.favorite_rounded, 'Preferita'),
        if (note.vote == StoryVote.dislike)
          _badge(Icons.thumb_down_rounded, 'Non mi piace'),
      ],
    );
  }

  Widget _badge(IconData icon, String label) => Container(
        margin: const EdgeInsets.only(left: 6),
        padding: const EdgeInsets.all(6),
        decoration: const BoxDecoration(
          color: AppColors.background,
          shape: BoxShape.circle,
        ),
        child: Icon(icon,
            size: 18, color: AppColors.accent, semanticLabel: label),
      );
}
