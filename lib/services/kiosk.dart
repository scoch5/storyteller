import 'dart:io';

import 'package:flutter/services.dart';

/// Blocco dell'app sul dispositivo.
///
/// iOS: nessuna app può impedire da sola di uscire. Si usa l'Accesso Guidato
/// del sistema, che il genitore attiva con un codice. L'app ne legge lo stato
/// e, solo su dispositivi supervisionati (Apple Configurator o MDM), può
/// avviarlo da sé.
///
/// Android: blocco schermo sull'app (screen pinning, startLockTask).
class Kiosk {
  static const _channel = MethodChannel('storyteller/kiosk');

  bool get isIOS => Platform.isIOS;

  Future<bool> isLocked() => _call('isLocked');

  /// Restituisce true se il blocco è partito.
  Future<bool> lock() => _call('lock');

  Future<bool> unlock() => _call('unlock');

  /// Tiene acceso lo schermo, per esempio mentre si legge.
  Future<void> keepAwake(bool on) => _call(on ? 'keepAwake' : 'letSleep');

  Future<bool> _call(String method) async {
    try {
      return await _channel.invokeMethod<bool>(method) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
