import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models/story.dart';
import '../theme.dart';
import '../widgets/hold_to_open.dart';
import '../widgets/story_cover.dart';
import 'parent_screen.dart';
import 'pin_gate_screen.dart';
import 'player_screen.dart';

/// Schermata del bambino: le copertine grandi delle storie.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.state});

  final AppState state;

  void _openStory(BuildContext context, Story story) {
    state.player.play(story);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(state: state),
    ));
  }

  Future<void> _openParentArea(BuildContext context) async {
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => PinGateScreen(settings: state.settings),
    ));
    if (ok != true || !context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ParentScreen(state: state),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // il tasto indietro di Android non chiude l'app
      child: Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              ListenableBuilder(
                listenable: state.library,
                builder: (context, _) {
                  final stories = state.library.stories;
                  if (stories.isEmpty) return const _EmptyLibrary();
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 72, 24, 24),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 280,
                      mainAxisSpacing: 24,
                      crossAxisSpacing: 24,
                      childAspectRatio: 0.8,
                    ),
                    itemCount: stories.length,
                    itemBuilder: (context, i) => _StoryCard(
                      state: state,
                      story: stories[i],
                      onTap: () => _openStory(context, stories[i]),
                    ),
                  );
                },
              ),
              Positioned(
                top: 8,
                right: 8,
                child: HoldToOpen(
                  onOpen: () => _openParentArea(context),
                  child: const Icon(
                    Icons.lock_outline,
                    color: Colors.white24,
                    semanticLabel: 'Area genitori: tieni premuto',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({
    required this.state,
    required this.story,
    required this.onTap,
  });

  final AppState state;
  final Story story;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: StoryCover(library: state.library, story: story)),
            Container(
              height: 72, // spazio fisso per due righe: copertine allineate
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                story.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.nights_stay_rounded, size: 96, color: AppColors.accent),
            SizedBox(height: 24),
            Text(
              'Ancora nessuna storia.\nChiedi a un grande di aggiungerle!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, color: AppColors.text),
            ),
          ],
        ),
      ),
    );
  }
}
