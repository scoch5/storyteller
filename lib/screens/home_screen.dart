import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/hold_to_open.dart';
import '../widgets/session_info.dart';
import '../widgets/story_grid.dart';
import 'parent_screen.dart';
import 'pin_gate_screen.dart';
import 'search_screen.dart';

/// Schermata del bambino: le copertine grandi delle storie.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.state});

  final AppState state;

  void _openSearch(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SearchScreen(state: state),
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
    // Le copertine scorrono fino ai bordi: i margini di sistema spostano solo
    // i pulsanti e l'inizio e la fine della lista.
    final inset = MediaQuery.paddingOf(context);
    return PopScope(
      canPop: false, // il tasto indietro di Android non chiude l'app
      child: Scaffold(
        body: SafeArea(
          top: false,
          bottom: false,
          child: Stack(
            children: [
              ListenableBuilder(
                listenable: Listenable.merge([state.library, state.settings]),
                builder: (context, _) {
                  final stories = state.stories;
                  if (stories.isEmpty) return const _EmptyLibrary();
                  return Stack(
                    children: [
                      CustomScrollView(
                        slivers: [
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                                24, 72 + inset.top, 24, 24 + inset.bottom),
                            sliver: StoryGrid(state: state, stories: stories),
                          ),
                        ],
                      ),
                      Positioned(
                        top: 8 + inset.top,
                        left: 8,
                        // Come il lucchetto: solo l'icona, poco evidente.
                        child: IconButton(
                          tooltip: 'Cerca una storia',
                          style: IconButton.styleFrom(
                            minimumSize: const Size(56, 56),
                            foregroundColor: Colors.white24,
                          ),
                          onPressed: () => _openSearch(context),
                          icon: const Icon(Icons.search_rounded),
                        ),
                      ),
                    ],
                  );
                },
              ),
              Positioned(
                top: 8 + inset.top,
                left: 80,
                right: 80,
                height: 56,
                child: ListenableBuilder(
                  listenable:
                      Listenable.merge([state.session, state.settings]),
                  builder: (context, _) =>
                      Center(child: SessionPill(state: state)),
                ),
              ),
              Positioned(
                top: 8 + inset.top,
                right: 8,
                child: HoldToOpen(
                  onOpen: () => _openParentArea(context),
                  label: 'Area genitori',
                  hint: 'Tieni premuto il lucchetto per 3 secondi '
                      'per aprire l’area genitori',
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
