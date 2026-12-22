import 'package:material_ui/material_ui.dart';

/// Pulsante che si attiva solo tenendolo premuto per qualche secondo.
/// Un tocco veloce del bambino non fa nulla.
class HoldToOpen extends StatefulWidget {
  const HoldToOpen({
    super.key,
    required this.onOpen,
    required this.child,
    this.duration = const Duration(seconds: 3),
  });

  final VoidCallback onOpen;
  final Widget child;
  final Duration duration;

  @override
  State<HoldToOpen> createState() => _HoldToOpenState();
}

class _HoldToOpenState extends State<HoldToOpen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.duration)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            _controller.reset();
            widget.onOpen();
          }
        });

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _controller.forward(from: 0),
      onTapUp: (_) => _controller.reset(),
      onTapCancel: _controller.reset,
      child: SizedBox(
        width: 56,
        height: 56,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => CircularProgressIndicator(
                value: _controller.value,
                strokeWidth: 3,
                color: Colors.white24,
                backgroundColor: Colors.transparent,
              ),
            ),
            widget.child,
          ],
        ),
      ),
    );
  }
}
