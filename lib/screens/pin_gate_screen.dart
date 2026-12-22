import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/settings.dart';
import '../theme.dart';
import '../widgets/pin_pad.dart';

/// Chiede il PIN prima dell'area genitori. Torna true se è corretto.
/// Dopo 3 errori il tastierino si blocca per 30 secondi.
class PinGateScreen extends StatefulWidget {
  const PinGateScreen({super.key, required this.settings});

  final Settings settings;

  @override
  State<PinGateScreen> createState() => _PinGateScreenState();
}

class _PinGateScreenState extends State<PinGateScreen> {
  static const _maxAttempts = 3;
  static const _lockout = Duration(seconds: 30);

  int _failures = 0;
  String? _message;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<bool> _check(String pin) async {
    if (widget.settings.checkPin(pin)) {
      Navigator.of(context).pop(true);
      return true;
    }
    _failures++;
    if (_failures >= _maxAttempts) {
      setState(() => _message = 'Troppi tentativi. Riprova tra 30 secondi.');
      _timer = Timer(_lockout, () {
        if (mounted) {
          setState(() {
            _failures = 0;
            _message = null;
          });
        }
      });
    } else {
      setState(() => _message = 'PIN errato');
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final locked = _failures >= _maxAttempts;
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const Text(
                'Area genitori',
                style: TextStyle(fontSize: 26, color: AppColors.text),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 24,
                child: Text(
                  _message ?? 'Inserisci il PIN',
                  style: TextStyle(
                    color: _message == null
                        ? AppColors.textDim
                        : Colors.redAccent,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              IgnorePointer(
                ignoring: locked,
                child: Opacity(
                  opacity: locked ? 0.3 : 1,
                  child: PinPad(onCompleted: _check),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
