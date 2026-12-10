import 'package:flutter/material.dart';

/// Wraps a tappable card so it dips slightly while pressed and springs back.
///
/// Gives list rows, album/artist cards and shelf tiles a tactile response
/// without changing their layout. Purely cosmetic: the tap handler stays on
/// whatever widget is inside, so hit-testing is untouched.
///
/// ```dart
/// PressScale(
///   child: InkWell(onTap: ..., child: ...),
/// )
/// ```
class PressScale extends StatefulWidget {
  final Widget child;
  final double scaleDown;
  final Duration duration;

  const PressScale({
    super.key,
    required this.child,
    this.scaleDown = 0.97,
    this.duration = const Duration(milliseconds: 120),
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    reverseDuration: const Duration(milliseconds: 220),
  );

  late final Animation<double> _scale = Tween(
    begin: 1.0,
    end: widget.scaleDown,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _press() => _controller.forward();
  void _release() => _controller.reverse();

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;

    return Listener(
      onPointerDown: (_) => _press(),
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      onPointerSignal: (_) => _release(),
      child: ScaleTransition(
        scale: _scale,
        alignment: Alignment.center,
        child: widget.child,
      ),
    );
  }
}
