import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Pulsante che si attiva solo tenendolo premuto per qualche secondo.
/// Un tocco veloce spiega soltanto come si fa. L'avanzamento appare al centro
/// dello schermo, perché il pollice copre il pulsante.
class HoldToOpen extends StatefulWidget {
  const HoldToOpen({
    super.key,
    required this.onOpen,
    required this.child,
    required this.label,
    required this.hint,
    this.duration = const Duration(seconds: 3),
  });

  final VoidCallback onOpen;
  final Widget child;

  /// Cosa si sta per aprire, mostrato mentre si tiene premuto.
  final String label;

  /// Spiegazione che appare per qualche secondo dopo un tocco veloce.
  final String hint;
  static const hintTime = Duration(seconds: 4);

  final Duration duration;

  @override
  State<HoldToOpen> createState() => _HoldToOpenState();
}

class _HoldToOpenState extends State<HoldToOpen>
    with SingleTickerProviderStateMixin {
  final _overlay = OverlayPortalController();
  final _button = GlobalKey();

  /// Attivo mentre si legge la spiegazione.
  Timer? _hint;

  /// Se lo sfondo è già scuro il conto alla rovescia non deve sfumare.
  bool _fade = true;
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.duration)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            _controller.reset();
            _overlay.hide();
            widget.onOpen();
          }
        });

  @override
  void dispose() {
    _hint?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _press() {
    _fade = _hint == null;
    _hint?.cancel();
    _hint = null;
    _overlay.show();
    _controller.forward(from: 0);
  }

  void _release() {
    if (!_controller.isAnimating) return; // si è già aperta
    _hint = Timer(HoldToOpen.hintTime, () {
      _hint = null;
      _overlay.hide();
    });
    _controller.reset();
  }

  void _close() {
    _hint?.cancel();
    _hint = null;
    _overlay.hide();
  }

  /// La spiegazione copre tutto lo schermo: toccando altrove si chiude, ma il
  /// lucchetto si può premere subito, senza aspettare che sparisca.
  bool _onButton(Offset point) {
    final box = _button.currentContext!.findRenderObject()! as RenderBox;
    return (Offset.zero & box.size).contains(box.globalToLocal(point));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: _button,
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _press(),
      onTapUp: (_) => _release(),
      onTapCancel: _release,
      child: OverlayPortal(
        controller: _overlay,
        overlayChildBuilder: (context) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _onButton(d.globalPosition) ? _press() : _close(),
          onTapUp: (_) => _release(),
          onTapCancel: _release,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) =>
                _hint == null ? _countdown() : _explanation(),
          ),
        ),
        child: SizedBox.square(
          dimension: 56,
          child: Center(child: widget.child),
        ),
      ),
    );
  }

  Widget _explanation() => ColoredBox(
    color: AppColors.backdrop,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Material(
          color: AppColors.card,
          elevation: 12,
          shadowColor: Colors.black,
          borderRadius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_outline,
                  size: 44,
                  color: AppColors.accent,
                ),
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    widget.hint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      height: 1.4,
                      color: AppColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _countdown() {
    final value = _controller.value;
    final left = (widget.duration * (1 - value)).inMilliseconds / 1000;
    return Opacity(
      // Entra sfumando: un tocco veloce si nota appena.
      opacity: _fade ? (value * 8).clamp(0.0, 1.0) : 1,
      child: ColoredBox(
        color: AppColors.backdrop,
        child: Center(
          child: Material(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(28),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox.square(
                    dimension: 120,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: value,
                          strokeWidth: 8,
                          color: AppColors.accent,
                          backgroundColor: AppColors.background,
                        ),
                        Center(
                          child: Text(
                            '${left.ceil()}',
                            style: const TextStyle(
                              fontSize: 44,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    widget.label,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Continua a tenere premuto',
                    style: TextStyle(fontSize: 16, color: AppColors.textDim),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
