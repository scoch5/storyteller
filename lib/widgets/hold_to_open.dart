import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Pulsante che si attiva solo tenendolo premuto per qualche secondo.
/// Un tocco veloce del bambino non fa nulla. L'avanzamento appare al centro
/// dello schermo, perché il pollice copre il pulsante.
class HoldToOpen extends StatefulWidget {
  const HoldToOpen({
    super.key,
    required this.onOpen,
    required this.child,
    required this.label,
    this.duration = const Duration(seconds: 3),
  });

  final VoidCallback onOpen;
  final Widget child;

  /// Cosa si sta per aprire, mostrato mentre si tiene premuto.
  final String label;
  final Duration duration;

  @override
  State<HoldToOpen> createState() => _HoldToOpenState();
}

class _HoldToOpenState extends State<HoldToOpen>
    with SingleTickerProviderStateMixin {
  final _overlay = OverlayPortalController();
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.duration)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            _release();
            widget.onOpen();
          }
        });

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _press() {
    _overlay.show();
    _controller.forward(from: 0);
  }

  void _release() {
    _controller.reset();
    _overlay.hide();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _press(),
      onTapUp: (_) => _release(),
      onTapCancel: _release,
      child: OverlayPortal(
        controller: _overlay,
        overlayChildBuilder: (context) => IgnorePointer(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => _countdown(),
          ),
        ),
        child: SizedBox.square(
          dimension: 56,
          child: Center(child: widget.child),
        ),
      ),
    );
  }

  Widget _countdown() {
    final value = _controller.value;
    final left = (widget.duration * (1 - value)).inMilliseconds / 1000;
    return Opacity(
      // Entra sfumando: un tocco veloce si nota appena.
      opacity: (value * 8).clamp(0.0, 1.0),
      child: ColoredBox(
        color: Colors.black54,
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
