import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SessionKind { minutes, stories }

/// Quanto si può ascoltare prima che serva di nuovo un genitore: un tot di
/// minuti o di storie. Senza sessione non c'è limite.
///
/// - Minuti: conta solo il tempo di ascolto. Quando finiscono, la storia in
///   corso arriva alla fine.
/// - Storie: una storia conta dopo [tryout], così si può cambiare idea. Se è
///   già contata si può interrompere e riprendere finché non finisce.
class ListeningSession extends ChangeNotifier {
  ListeningSession(this._prefs) {
    _read();
  }

  static const _key = 'session';
  static const tryout = Duration(seconds: 30);

  final SharedPreferences _prefs;

  SessionKind? _kind;
  int _amount = 0;
  Duration _listened = Duration.zero;
  int _stories = 0;

  /// Storie già contate e non ancora finite.
  final _open = <String>{};
  final _tried = <String, Duration>{};

  /// Tempo che resta alla storia in corso dopo la fine dei minuti.
  Duration? _grace;

  SessionKind? get kind => _kind;
  int get amount => _amount;
  bool get active => _kind != null;

  bool get over => switch (_kind) {
        null => false,
        SessionKind.minutes => _listened.inSeconds >= _amount * 60,
        SessionKind.stories => _stories >= _amount,
      };

  /// "Ancora 12 min", "Ancora 1 storia", "Sessione finita"; null senza limite.
  String? get label {
    if (!active) return null;
    if (over) return 'Sessione finita';
    if (_kind == SessionKind.minutes) {
      final left = (_amount * 60 - _listened.inSeconds) / 60;
      return 'Ancora ${left.ceil()} min';
    }
    final left = _amount - _stories;
    return left == 1 ? 'Ancora 1 storia' : 'Ancora $left storie';
  }

  bool allows(String storyId) => !over || _open.contains(storyId);

  Future<void> start(SessionKind kind, int amount) {
    _reset();
    _kind = kind;
    _amount = amount;
    return save();
  }

  /// Toglie ogni limite.
  Future<void> clear() {
    _reset();
    return save();
  }

  void _reset() {
    _kind = null;
    _amount = 0;
    _listened = Duration.zero;
    _stories = 0;
    _open.clear();
    _tried.clear();
    _grace = null;
  }

  /// Aggiunge il tempo appena ascoltato; [left] è quanto manca alla fine della
  /// storia. Torna false quando bisogna fermarsi.
  bool listened(String storyId, Duration time, Duration left) {
    switch (_kind) {
      case null:
        return true;
      case SessionKind.minutes:
        if (over) {
          // Trascinando indietro la linea non si guadagna altro tempo.
          _grace = (_grace ?? Duration.zero) - time;
          return _grace! > Duration.zero;
        }
        final before = label;
        _listened += time;
        if (over) {
          _grace = left + const Duration(seconds: 3);
          save();
        } else if (label != before) {
          notifyListeners();
        }
      case SessionKind.stories:
        if (_open.contains(storyId)) return true;
        final tried = (_tried[storyId] ?? Duration.zero) + time;
        _tried[storyId] = tried;
        if (tried >= tryout) _count(storyId);
    }
    return true;
  }

  /// La storia è arrivata alla fine: per riascoltarla se ne conta un'altra.
  void finished(String storyId) {
    if (_kind != SessionKind.stories) return;
    if (!_open.contains(storyId)) _count(storyId);
    _open.remove(storyId);
    save();
  }

  void _count(String storyId) {
    _stories++;
    _tried.remove(storyId);
    _open.add(storyId);
    save();
  }

  /// Si salva su disco: chiudere l'app non azzera la sessione.
  Future<void> save() async {
    notifyListeners();
    final kind = _kind;
    if (kind == null) {
      await _prefs.remove(_key);
      return;
    }
    await _prefs.setString(
      _key,
      jsonEncode({
        'kind': kind.name,
        'amount': _amount,
        'listened': _listened.inSeconds,
        'stories': _stories,
        'open': _open.toList(),
      }),
    );
  }

  void _read() {
    try {
      final raw = _prefs.getString(_key);
      if (raw == null) return;
      final json = jsonDecode(raw) as Map<String, dynamic>;
      _amount = json['amount'] as int;
      _listened = Duration(seconds: json['listened'] as int);
      _stories = json['stories'] as int;
      _open.addAll((json['open'] as List).cast<String>());
      _kind = SessionKind.values.byName(json['kind'] as String);
    } catch (_) {
      _reset();
    }
  }
}
