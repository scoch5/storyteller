import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../models/story.dart';
import 'library.dart';
import 'listening_log.dart';
import 'listening_session.dart';

/// Riproduzione delle storie. Continua anche a schermo spento.
class StoryPlayer extends ChangeNotifier {
  StoryPlayer(this._library, this._log, this._session) {
    _sub = _player.playerStateStream.listen(_onState);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  final StoryLibrary _library;
  final ListeningLog _log;
  final ListeningSession _session;
  final AudioPlayer _player = AudioPlayer();
  late final StreamSubscription<PlayerState> _sub;
  late final Timer _ticker;

  /// Tempo passato dall'ultimo giro di [_tick] in riproduzione.
  final _clock = Stopwatch();
  int _ticks = 0;

  /// Vero quando il lettore ha davvero caricato [_current]: durante un cambio
  /// di storia la posizione è ancora quella della precedente.
  bool _loaded = false;

  Story? _current;
  String? _ended;

  /// L'id dell'ultima storia, se è stata ascoltata fino alla fine.
  String? get ended => _ended;

  /// La storia in corso; null quando la riproduzione è ferma.
  Story? get current => _current;

  Stream<PlayerState> get stateStream => _player.playerStateStream;
  Stream<Duration> get positionStream => _player.positionStream;
  Duration? get duration => _player.duration;
  bool get playing => _player.playing;

  /// Fa partire la storia, da capo o dal punto [from]. A sessione finita non
  /// parte e ferma quella in corso.
  Future<void> play(Story story, {Duration from = Duration.zero}) async {
    final audio = story.audioFile;
    if (audio == null || !_session.allows(story.id)) return stop();
    _saveProgress();
    _ended = null;
    _loaded = false;
    _current = story;
    notifyListeners();
    final cover = story.coverFile;
    try {
      await _player.setAudioSource(AudioSource.file(
        _library.absolute(audio),
        tag: MediaItem(
          id: story.id,
          title: story.title,
          artist: story.info.reader,
          artUri: cover == null ? null : Uri.file(_library.absolute(cover)),
        ),
      ), initialPosition: from);
    } catch (_) {
      if (_current == story) await stop();
      return;
    }
    // Nel frattempo si può essere usciti o aver scelto un'altra storia.
    if (_current != story) return;
    _loaded = true;
    // Non si attende: il future di play() finisce solo alla pausa.
    unawaited(_player.play());
  }

  Future<void> togglePlayPause() async {
    if (_player.playing) {
      _saveProgress();
      await _player.pause();
    } else {
      unawaited(_player.play());
    }
  }

  /// Salta a un punto della storia in corso.
  Future<void> seek(Duration to) async {
    if (!_loaded) return;
    await _player.seek(_session.seek(_player.position, to));
    _saveProgress();
  }

  Future<void> stop() async {
    _saveProgress();
    final story = _current;
    final total = _player.duration;
    // Chi esce sulla musica finale ha comunque sentito tutto.
    if (_loaded &&
        story != null &&
        total != null &&
        ListeningLog.atEnd(_player.position, total)) {
      _ended = story.id;
      _session.finished(story.id);
    }
    _loaded = false;
    await _player.stop();
    _current = null;
    notifyListeners();
  }

  void _tick() {
    final story = _current;
    final total = _player.duration;
    if (!_loaded || !_player.playing || story == null || total == null) {
      _clock
        ..stop()
        ..reset();
      return;
    }
    final time = _clock.elapsed;
    _clock
      ..reset()
      ..start();
    _session.listened(story.id, time);
    // Salvataggio periodico: resta tutto anche se l'app viene chiusa.
    if (++_ticks % 5 == 0) {
      _saveProgress();
      if (_session.active) unawaited(_session.save());
    }
  }

  void _saveProgress() {
    final story = _current;
    final total = _player.duration;
    if (!_loaded || story == null || total == null) return;
    unawaited(_log.saveProgress(story.id, _player.position, total));
  }

  void _onState(PlayerState state) {
    if (state.processingState != ProcessingState.completed) return;
    final story = _current;
    if (story == null || !_loaded) return;
    _loaded = false;
    _ended = story.id;
    unawaited(_log.finished(story.id));
    _session.finished(story.id);
    stop(); // mai avanti da soli: si torna alla pagina della storia
  }

  @override
  void dispose() {
    _ticker.cancel();
    _sub.cancel();
    _player.dispose();
    super.dispose();
  }
}
