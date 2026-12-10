import 'package:flutter/material.dart';

/// Fades and lifts its child in as it scrolls into view.
///
/// Wrap any shelf header, card row or banner with this to get a soft
/// reveal while scrolling. The effect is driven purely by scroll position,
/// so it costs no timers and never fights the list's own recycling: items
/// that are already on screen simply stay visible.
///
/// ```dart
/// ScrollReveal(
///   child: HomeSectionTitle('Recently played'),
/// )
/// ```
class ScrollReveal extends StatelessWidget {
  final Widget child;
  final double offset;

  /// How far (as a fraction of the child's height) the child must travel
  /// before it is fully visible. 0.25 ≈ reveal starts a quarter screen early.
  final double revealDistance;

  const ScrollReveal({
    super.key,
    required this.child,
    this.offset = 28,
    this.revealDistance = 0.25,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) return child;

    return LayoutBuilder(
      builder: (context, constraints) {
        return AnimatedBuilder(
          animation: Scrollable.maybeOf(context)?.position ??
              const AlwaysStoppedAnimation(0),
          builder: (context, _) {
            final position = Scrollable.maybeOf(context)?.position;
            if (position == null || !position.hasPixels ||
                !position.hasContentDimensions) {
              return child;
            }

            // Distance from the top of the viewport, normalised by child height.
            final height = constraints.hasBoundedHeight && constraints.maxHeight > 0
                ? constraints.maxHeight
                : 1.0;
            final widgetTop = _widgetOffsetInViewport(context);
            final revealAt = height * revealDistance;

            // 0 = just entering at the bottom, 1 = fully revealed.
            final progress =
                ((revealAt - widgetTop) / revealAt).clamp(0.0, 1.0);

            if (progress >= 1) return child;

            return Opacity(
              opacity: progress,
              child: Transform.translate(
                offset: Offset(0, (1 - progress) * offset),
                child: child,
              ),
            );
          },
        );
      },
    );
  }

  /// Where the top of this widget sits relative to the viewport bottom.
  double _widgetOffsetInViewport(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return 0;
    final topLeft = box.localToGlobal(Offset.zero);
    final screenHeight = MediaQuery.sizeOf(context).height;
    return screenHeight - topLeft.dy;
  }
}

/// Convenience: reveals children of a column/list one after another with a
/// small stagger, without needing an index.
class StaggeredReveal extends StatelessWidget {
  final List<Widget> children;
  final double spacing;
  final Duration step;

  const StaggeredReveal({
    super.key,
    required this.children,
    this.spacing = 0,
    this.step = const Duration(milliseconds: 60),
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0 && spacing > 0) SizedBox(height: spacing),
            children[i],
          ],
        ],
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: step * (children.length + 1),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        final widgets = <Widget>[];
        for (var i = 0; i < children.length; i++) {
          if (i > 0 && spacing > 0) widgets.add(SizedBox(height: spacing));
          final local = (t * (children.length + 1) - i).clamp(0.0, 1.0);
          widgets.add(
            Opacity(
              opacity: local,
              child: Transform.translate(
                offset: Offset(0, (1 - local) * 18),
                child: children[i],
              ),
            ),
          );
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: widgets);
      },
    );
  }
}
