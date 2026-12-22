import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Come si usano le storie, scelto dal genitore.
enum StoryMode {
  listen('Ascolto'),
  read('Lettura'),
  both('Entrambi');

  const StoryMode(this.label);
  final String label;

  bool get canListen => this != read;
  bool get canRead => this != listen;
}

class Settings extends ChangeNotifier {
  Settings(this._prefs);

  final SharedPreferences _prefs;

  static Future<Settings> load() async =>
      Settings(await SharedPreferences.getInstance());

  // Catalogo online -------------------------------------------------------

  String get catalogUrl => _prefs.getString('catalogUrl') ?? '';

  Future<void> setCatalogUrl(String value) async {
    await _prefs.setString('catalogUrl', value.trim());
    notifyListeners();
  }

  // Ascolto e lettura -----------------------------------------------------

  StoryMode get mode =>
      StoryMode.values.asNameMap()[_prefs.getString('storyMode')] ??
      StoryMode.both;

  Future<void> setMode(StoryMode value) async {
    await _prefs.setString('storyMode', value.name);
    notifyListeners();
  }

  // Lettura ---------------------------------------------------------------

  static const readingSizes = <double>[20, 24, 28, 34, 40];

  /// Posizione in [readingSizes] della grandezza scelta per il testo.
  int get readingSize =>
      (_prefs.getInt('readingSize') ?? 1).clamp(0, readingSizes.length - 1);

  Future<void> setReadingSize(int value) async {
    await _prefs.setInt(
        'readingSize', value.clamp(0, readingSizes.length - 1));
    notifyListeners();
  }

  // PIN genitori ----------------------------------------------------------

  bool get hasPin => _prefs.getString('pinHash') != null;

  Future<void> setPin(String pin) async {
    final rnd = Random.secure();
    final salt = base64Encode(List<int>.generate(16, (_) => rnd.nextInt(256)));
    await _prefs.setString('pinSalt', salt);
    await _prefs.setString('pinHash', _hash(salt, pin));
    notifyListeners();
  }

  bool checkPin(String pin) {
    final salt = _prefs.getString('pinSalt');
    final hash = _prefs.getString('pinHash');
    if (salt == null || hash == null) return false;
    return _hash(salt, pin) == hash;
  }

  static String _hash(String salt, String pin) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();
}
