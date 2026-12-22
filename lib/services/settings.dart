import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  // Ascolto ---------------------------------------------------------------

  /// A fine storia passa alla successiva. Spento: a fine storia si torna
  /// all'elenco (meglio per la nanna).
  bool get autoplayNext => _prefs.getBool('autoplayNext') ?? false;

  Future<void> setAutoplayNext(bool value) async {
    await _prefs.setBool('autoplayNext', value);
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
