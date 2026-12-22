import 'package:flutter/foundation.dart';
import 'package:flutter_carplay/flutter_carplay.dart';

import '../models/story.dart';
import 'library.dart';
import 'story_player.dart';

/// Elenco delle storie sul display dell'auto (Apple CarPlay).
///
/// In auto il telefono ce l'ha l'adulto: niente PIN, si sceglie la storia
/// dal display e parte la schermata "In riproduzione" di Apple, che usa
/// titolo, copertina e comandi già pubblicati da just_audio_background.
///
/// Sul dispositivo vero serve il permesso CarPlay Audio di Apple
/// (com.apple.developer.carplay-audio); nel simulatore funziona già.
class CarPlayService {
  CarPlayService(this._library, this._player);

  final StoryLibrary _library;
  final StoryPlayer _player;
  FlutterCarplay? _carplay;

  static const _rootId = 'storie';

  /// Va chiamato all'avvio dell'app: CarPlay può aprire l'app senza che il
  /// telefono mostri nulla.
  void start() {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    final carplay = FlutterCarplay();
    _carplay = carplay;
    carplay.addListenerOnConnectionChange((status) {
      if (status == ConnectionStatusTypes.connected) _refresh();
    });
    _library.addListener(_refresh);
    _player.addListener(_refresh);
    _setRoot();
  }

  bool get _connected =>
      FlutterCarplay.connectionStatus == ConnectionStatusTypes.connected.name;

  Future<void> _setRoot() async {
    try {
      await FlutterCarplay.setRootTemplate(
        rootTemplate: CPListTemplate(
          id: _rootId,
          title: 'Storie',
          systemIcon: 'book.fill',
          emptyViewTitleVariants: const ['Nessuna storia'],
          emptyViewSubtitleVariants: const [
            'Scaricale dall\'area genitori sul telefono',
          ],
          sections: _sections(),
        ),
        animated: false,
      );
    } catch (e) {
      debugPrint('CarPlay: root non impostata ($e)');
    }
  }

  /// Storie nuove o storia in corso cambiata: se l'auto è collegata si
  /// aggiorna l'elenco visibile, altrimenti si prepara quello che CarPlay
  /// mostrerà al collegamento.
  Future<void> _refresh() async {
    final carplay = _carplay;
    if (carplay == null) return;
    if (!_connected) return _setRoot();
    try {
      await carplay.updateListTemplateSections(
        elementId: _rootId,
        sections: _sections(),
      );
    } catch (e) {
      debugPrint('CarPlay: elenco non aggiornato ($e)');
    }
  }

  List<CPListSection> _sections() {
    final stories = _library.stories;
    if (stories.isEmpty) return const [];
    final currentId = _player.current?.id;
    return [
      CPListSection(
        id: 'storie-sezione',
        items: [
          for (final story in stories)
            CPListItem(
              id: 'storia-${story.id}',
              text: story.title,
              image: _coverPath(story),
              isPlaying: story.id == currentId,
              playingIndicatorLocation:
                  CPListItemPlayingIndicatorLocation.trailing,
              onPress: (complete, _) async {
                try {
                  await _player.play(story);
                  await FlutterCarplay.showSharedNowPlaying(animated: true);
                } finally {
                  complete();
                }
              },
            ),
        ],
      ),
    ];
  }

  /// Il plugin vuole "file://" seguito dal percorso così com'è.
  String? _coverPath(Story story) {
    final cover = story.coverFile;
    return cover == null ? null : 'file://${_library.absolute(cover)}';
  }
}
