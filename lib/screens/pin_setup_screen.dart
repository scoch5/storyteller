import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/pin_pad.dart';
import 'home_screen.dart';
import 'parent_screen.dart';

/// Scelta del PIN: al primo avvio e dall'area genitori per cambiarlo.
class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key, required this.state, this.firstRun = false});

  final AppState state;
  final bool firstRun;

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  String? _first;
  String? _error;

  Future<bool> _onPin(String pin) async {
    if (_first == null) {
      setState(() {
        _first = pin;
        _error = null;
      });
      return false; // svuota il tastierino per la conferma
    }
    if (pin != _first) {
      setState(() {
        _first = null;
        _error = 'I due PIN non coincidono, ricomincia';
      });
      return false;
    }
    await widget.state.settings.setPin(pin);
    if (!mounted) return true;
    final nav = Navigator.of(context);
    if (widget.firstRun) {
      // Dopo il PIN si passa subito a configurare il catalogo.
      nav.pushReplacement(MaterialPageRoute(
        builder: (_) => HomeScreen(state: widget.state),
      ));
      nav.push(MaterialPageRoute(
        builder: (_) => ParentScreen(state: widget.state),
      ));
    } else {
      nav.pop();
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.firstRun
          ? null
          : AppBar(backgroundColor: Colors.transparent),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                widget.firstRun ? 'Benvenuto!' : 'Nuovo PIN',
                style: const TextStyle(fontSize: 28, color: AppColors.text),
              ),
              const SizedBox(height: 12),
              Text(
                _first == null
                    ? 'Scegli un PIN di 4 cifre per l\'area genitori.\n'
                        'Non dirlo al bambino.'
                    : 'Inserisci di nuovo il PIN per conferma',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textDim, fontSize: 16),
              ),
              SizedBox(
                height: 32,
                child: Center(
                  child: Text(
                    _error ?? '',
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                ),
              ),
              PinPad(key: ValueKey(_first == null), onCompleted: _onPin),
            ],
          ),
        ),
      ),
    );
  }
}
