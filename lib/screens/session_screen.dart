import 'package:material_ui/material_ui.dart';

import '../services/listening_session.dart';
import '../theme.dart';

/// Il genitore sceglie quanto si può ascoltare: minuti, storie o senza limite.
/// Ci si arriva solo dopo il PIN.
class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key, required this.session});

  final ListeningSession session;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  static const _minutes = [10, 15, 20, 30, 45, 60];
  static const _stories = [1, 2, 3, 4, 5];

  // Si parte dall'ultima scelta: per rinnovarla basta un tocco.
  late SessionKind? _kind = widget.session.kind;
  late int _amount = widget.session.amount;

  void _confirm() {
    final kind = _kind;
    if (kind == null) {
      widget.session.clear();
    } else {
      widget.session.start(kind, _amount);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sessione di ascolto'),
        backgroundColor: Colors.transparent,
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            textStyle:
                const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          onPressed: _confirm,
          child: Text(_kind == null
              ? 'Ascolto senza limite'
              : 'Avvia una nuova sessione'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Text(
            'Quando la sessione finisce, per ascoltare ancora serve il PIN.',
            style: TextStyle(color: AppColors.textDim, height: 1.4),
          ),
          _title('A minuti'),
          _choices(SessionKind.minutes, _minutes, (n) => '$n min'),
          _help('Conta solo il tempo di ascolto. Allo scadere, la storia in '
              'corso arriva fino alla fine.'),
          _title('A storie'),
          _choices(SessionKind.stories, _stories,
              (n) => n == 1 ? '1 storia' : '$n storie'),
          _help('Una storia conta dopo 30 secondi di ascolto. Se viene '
              'interrotta si può riprendere senza contarla di nuovo.'),
          _title('Senza limite'),
          Align(
            alignment: Alignment.centerLeft,
            child: _chip('Nessun limite', _kind == null,
                () => setState(() => _kind = null)),
          ),
        ],
      ),
    );
  }

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(top: 28, bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
      );

  Widget _help(String text) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          text,
          style: const TextStyle(color: AppColors.textDim, height: 1.4),
        ),
      );

  Widget _choices(
          SessionKind kind, List<int> values, String Function(int) label) =>
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final n in values)
            _chip(
              label(n),
              _kind == kind && _amount == n,
              () => setState(() {
                _kind = kind;
                _amount = n;
              }),
            ),
        ],
      );

  Widget _chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
        label: Text(label),
        labelStyle: TextStyle(
          fontSize: 17,
          color: selected ? AppColors.background : AppColors.text,
        ),
        padding: const EdgeInsets.all(8),
        showCheckmark: false,
        backgroundColor: AppColors.card,
        selectedColor: AppColors.accent,
        selected: selected,
        onSelected: (_) => onTap(),
      );
}
