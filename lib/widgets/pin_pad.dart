import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Tastierino numerico per il PIN dei genitori (4 cifre).
class PinPad extends StatefulWidget {
  const PinPad({super.key, required this.onCompleted, this.length = 4});

  final int length;

  /// Ritorna true se il PIN va bene; con false il tastierino si svuota.
  final Future<bool> Function(String pin) onCompleted;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';
  bool _busy = false;

  Future<void> _press(String digit) async {
    if (_busy || _pin.length >= widget.length) return;
    setState(() => _pin += digit);
    if (_pin.length < widget.length) return;
    _busy = true;
    final ok = await widget.onCompleted(_pin);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!ok) _pin = '';
    });
  }

  void _backspace() {
    if (_busy || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < widget.length; i++)
              Container(
                margin: const EdgeInsets.all(10),
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < _pin.length ? AppColors.accent : null,
                  border: Border.all(color: AppColors.textDim, width: 2),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['', '0', '<'],
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [for (final key in row) _key(key)],
          ),
      ],
    );
  }

  Widget _key(String key) {
    if (key.isEmpty) return const SizedBox(width: 88, height: 88);
    final isBack = key == '<';
    return Padding(
      padding: const EdgeInsets.all(6),
      child: SizedBox(
        width: 76,
        height: 76,
        child: TextButton(
          style: TextButton.styleFrom(
            shape: const CircleBorder(),
            backgroundColor: isBack ? null : AppColors.card,
            foregroundColor: AppColors.text,
          ),
          onPressed: isBack ? _backspace : () => _press(key),
          child: isBack
              ? const Icon(Icons.backspace_outlined, semanticLabel: 'Cancella')
              : Text(key, style: const TextStyle(fontSize: 28)),
        ),
      ),
    );
  }
}
