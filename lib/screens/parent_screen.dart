import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../services/library.dart';
import '../services/settings.dart';
import '../theme.dart';
import 'pin_setup_screen.dart';
import 'session_screen.dart';

/// Area genitori: catalogo, blocco dell'app, sessione di ascolto, PIN.
class ParentScreen extends StatefulWidget {
  const ParentScreen({super.key, required this.state});

  final AppState state;

  @override
  State<ParentScreen> createState() => _ParentScreenState();
}

class _ParentScreenState extends State<ParentScreen>
    with WidgetsBindingObserver {
  late final TextEditingController _url =
      TextEditingController(text: widget.state.settings.catalogUrl);
  String? _progress;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshLock();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _url.dispose();
    super.dispose();
  }

  // L'Accesso Guidato si attiva fuori dall'app: lo stato si rilegge al ritorno.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshLock();
  }

  Future<void> _refreshLock() async {
    final locked = await widget.state.kiosk.isLocked();
    if (mounted) setState(() => _locked = locked);
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _sync() async {
    final raw = _url.text.trim();
    final uri = Uri.tryParse(raw);
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
      _snack('Inserisci un indirizzo che inizi con https://');
      return;
    }
    await widget.state.settings.setCatalogUrl(raw);
    setState(() => _progress = 'Leggo il catalogo…');
    try {
      final r = await widget.state.library.sync(
        uri,
        onProgress: (done, total) {
          if (mounted) setState(() => _progress = 'Storia $done di $total');
        },
      );
      final parts = [
        '${r.total} storie pronte',
        if (r.downloaded > 0) '${r.downloaded} scaricate',
        if (r.removed > 0) '${r.removed} rimosse',
        if (r.failed.isNotEmpty) 'non scaricate: ${r.failed.join(', ')}',
      ];
      _snack(parts.join(' · '));
    } on SyncException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  Future<void> _toggleLock() async {
    final kiosk = widget.state.kiosk;
    if (_locked) {
      await kiosk.unlock();
    } else {
      final ok = await kiosk.lock();
      if (!ok && kiosk.isIOS) {
        _snack('Avvia l\'Accesso Guidato con il triplo clic, vedi le '
            'istruzioni qui sotto.');
      }
    }
    await _refreshLock();
  }

  @override
  Widget build(BuildContext context) {
    final library = widget.state.library;
    final settings = widget.state.settings;
    final kiosk = widget.state.kiosk;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Area genitori'),
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          const _Section('Ascolto e lettura'),
          ListenableBuilder(
            listenable: settings,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<StoryMode>(
                  showSelectedIcon: false,
                  segments: [
                    for (final m in StoryMode.values)
                      ButtonSegment(value: m, label: Text(m.label)),
                  ],
                  selected: {settings.mode},
                  onSelectionChanged: (v) => settings.setMode(v.single),
                ),
                const SizedBox(height: 8),
                Text(
                  switch (settings.mode) {
                    StoryMode.listen => 'Le storie si possono solo ascoltare. '
                        'Quelle senza audio non compaiono.',
                    StoryMode.read => 'Le storie si possono solo leggere, '
                        'senza audio e senza limiti di sessione.',
                    StoryMode.both =>
                      'Le storie si possono ascoltare o leggere. '
                          'Quelle ancora senza audio solo leggere.',
                  },
                  style: const TextStyle(color: AppColors.textDim),
                ),
              ],
            ),
          ),
          ListenableBuilder(
            listenable: Listenable.merge([widget.state.session, settings]),
            builder: (context, _) => ListTile(
              enabled: settings.mode.canListen,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.hourglass_bottom_rounded,
                  color: AppColors.accent),
              title: const Text('Sessione di ascolto'),
              subtitle: Text(widget.state.session.label ?? 'Nessun limite'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => SessionScreen(session: widget.state.session),
              )),
            ),
          ),

          const _Section('Storie'),
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Indirizzo del catalogo',
              hintText: 'https://…/catalog.json',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _progress == null ? _sync : null,
            icon: const Icon(Icons.download_rounded),
            label: const Text('Aggiorna le storie'),
          ),
          if (_progress != null) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
            const SizedBox(height: 6),
            Text(_progress!, style: const TextStyle(color: AppColors.textDim)),
          ],
          const SizedBox(height: 8),
          ListenableBuilder(
            listenable: library,
            builder: (context, _) => Text(
              library.stories.isEmpty
                  ? 'Nessuna storia sul dispositivo.'
                  : '${library.stories.length} storie sul dispositivo, '
                      'disponibili anche senza internet.',
              style: const TextStyle(color: AppColors.textDim),
            ),
          ),

          const _Section('Blocco dell\'app'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              _locked ? Icons.lock_rounded : Icons.lock_open_rounded,
              color: _locked ? Colors.greenAccent : Colors.orangeAccent,
            ),
            title: Text(_locked ? 'App bloccata' : 'App non bloccata'),
            subtitle: Text(kiosk.isIOS
                ? 'Usa l\'Accesso Guidato di iOS'
                : 'Usa il blocco app di Android'),
            trailing: kiosk.isIOS && !_locked
                ? null
                : TextButton(
                    onPressed: _toggleLock,
                    child: Text(_locked ? 'Sblocca' : 'Blocca'),
                  ),
          ),
          Text(
            kiosk.isIOS ? _iosHelp : _androidHelp,
            style: const TextStyle(color: AppColors.textDim, height: 1.4),
          ),

          const _Section('PIN'),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => PinSetupScreen(state: widget.state),
            )),
            child: const Text('Cambia PIN'),
          ),
          const SizedBox(height: 32),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(),
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Torna alle storie'),
            ),
          ),
        ],
      ),
    );
  }

  static const _iosHelp =
      'Per non far uscire il bambino dall\'app:\n'
      '1. Impostazioni › Accessibilità › Accesso Guidato: attivalo e '
      'imposta un codice.\n'
      '2. Apri questa app e premi tre volte il tasto laterale (o Home), '
      'poi tocca Avvia.\n'
      '3. Per uscire: triplo clic e il codice.\n'
      'Nelle Opzioni dell\'Accesso Guidato puoi anche disattivare i tasti '
      'del volume e impostare un limite di tempo.';

  static const _androidHelp =
      'Il tasto Blocca fissa lo schermo su questa app. Per renderlo sicuro: '
      'Impostazioni › Sicurezza › Blocco app (o "Fissa app") e attiva '
      '"Chiedi PIN prima di sbloccare".';
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppColors.accent,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
