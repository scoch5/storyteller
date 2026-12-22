import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum StoryVote { like, dislike }

/// Quello che il dispositivo ricorda di una storia.
class StoryNote {
  const StoryNote({this.vote, this.heard = false, this.position});

  final StoryVote? vote;

  /// Ascoltata almeno una volta fino alla fine.
  final bool heard;

  /// Dove si è interrotto l'ascolto; null se si parte dall'inizio.
  final Duration? position;

  bool get _isEmpty => vote == null && !heard && position == null;

  Map<String, dynamic> _toJson() => {
        if (vote != null) 'vote': vote!.name,
        if (heard) 'heard': true,
        if (position != null) 'position': position!.inSeconds,
      };

  factory StoryNote._fromJson(Map<String, dynamic> json) {
    final position = json['position'];
    return StoryNote(
      vote: StoryVote.values.asNameMap()[json['vote']],
      heard: json['heard'] == true,
      position:
          position is int && position > 0 ? Duration(seconds: position) : null,
    );
  }
}

/// Voti, storie già ascoltate e punto di ripresa. Restano solo sul dispositivo.
class ListeningLog extends ChangeNotifier {
  ListeningLog(this._prefs) {
    _read();
  }

  static const _key = 'storyNotes';

  /// Prima di questo punto non vale la pena proporre di continuare.
  static const minResume = Duration(seconds: 10);

  /// Le storie finiscono con qualche secondo di sola musica: chi si ferma lì
  /// ha comunque sentito tutto.
  static const tail = Duration(seconds: 10);

  static bool atEnd(Duration position, Duration total) =>
      total > tail * 2 && position >= total - tail;

  final SharedPreferences _prefs;
  final _notes = <String, StoryNote>{};

  StoryNote of(String storyId) => _notes[storyId] ?? const StoryNote();

  /// Lo stesso voto una seconda volta lo toglie.
  Future<void> toggleVote(String storyId, StoryVote vote) {
    final old = of(storyId);
    return _set(
      storyId,
      StoryNote(
        vote: old.vote == vote ? null : vote,
        heard: old.heard,
        position: old.position,
      ),
    );
  }

  Future<void> setHeard(String storyId, bool heard) {
    final old = of(storyId);
    return _set(
      storyId,
      StoryNote(vote: old.vote, heard: heard, position: old.position),
    );
  }

  /// Ricorda a che punto è l'ascolto. Vicino alla fine la storia diventa
  /// "già ascoltata" e la prossima volta riparte dall'inizio.
  Future<void> saveProgress(String storyId, Duration position, Duration total) {
    if (atEnd(position, total)) return finished(storyId);
    final old = of(storyId);
    return _set(
      storyId,
      StoryNote(
        vote: old.vote,
        heard: old.heard,
        position: position < minResume ? null : position,
      ),
    );
  }

  Future<void> finished(String storyId) =>
      _set(storyId, StoryNote(vote: of(storyId).vote, heard: true));

  Future<void> _set(String storyId, StoryNote note) async {
    if (note._isEmpty) {
      _notes.remove(storyId);
    } else {
      _notes[storyId] = note;
    }
    notifyListeners();
    await _prefs.setString(
      _key,
      jsonEncode({for (final e in _notes.entries) e.key: e.value._toJson()}),
    );
  }

  void _read() {
    try {
      final json = jsonDecode(_prefs.getString(_key) ?? '{}') as Map;
      for (final e in json.entries) {
        _notes[e.key as String] =
            StoryNote._fromJson(e.value as Map<String, dynamic>);
      }
    } catch (_) {
      _notes.clear(); // dati rovinati: si riparte da zero
    }
  }
}
