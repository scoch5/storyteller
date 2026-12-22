import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../models/story.dart';
import 'library.dart';
import 'settings.dart';

/// Riproduzione delle storie. Continua anche a schermo spento.
class StoryPlayer extends ChangeNotifier {
  StoryPlayer(this._library, this._settings) {
    _sub = _player.playerStateStream.listen(_onState);
  }

  final StoryLibrary _library;
  final Settings _settings;
  final AudioPlayer _player = AudioPlayer();
  late final StreamSubscription<PlayerState> _sub;

  Story? _current;

  /// La storia in corso; null quando la riproduzione è ferma.
  Story? get current => _current;

  Stream<PlayerState> get stateStream => _player.playerStateStream;
  Stream<Duration> get positionStream => _player.positionStream;
  Duration? get duration => _player.duration;
  bool get playing => _player.playing;

  Future<void> play(Story story) async {
    _current = story;
    notifyListeners();
    final cover = story.coverFile;
    try {
      await _player.setAudioSource(AudioSource.file(
        _library.absolute(story.audioFile),
        tag: MediaItem(
          id: story.id,
          title: story.title,
          artUri: cover == null ? null : Uri.file(_library.absolute(cover)),
        ),
      ));
    } catch (_) {
      await stop();
      return;
    }
    // Non si attende: il future di play() finisce solo alla pausa.
    unawaited(_player.play());
  }

  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      unawaited(_player.play());
    }
  }

  Future<void> stop() async {
    await _player.stop();
    _current = null;
    notifyListeners();
  }

  /// Storia successiva dell'elenco; dopo l'ultima ricomincia dalla prima.
  Future<void> next() async {
    final stories = _library.stories;
    if (stories.isEmpty) return stop();
    final i = stories.indexWhere((s) => s.id == _current?.id);
    await play(stories[(i + 1) % stories.length]);
  }

  void _onState(PlayerState state) {
    if (state.processingState != ProcessingState.completed) return;
    if (_current == null) return;
    if (_settings.autoplayNext && _library.stories.length > 1) {
      next();
    } else {
      stop();
    }
  }

  @override
  void dispose() {
    _sub.cancel();
    _player.dispose();
    super.dispose();
  }
}
