part of '../nexa_widgets.dart';

/// The page body frame: centred, limited width, scrollable with compact padding.
class NexaPageBody extends StatelessWidget {
  const NexaPageBody({
    super.key,
    required this.child,
    this.maxWidth = 560,
    this.scrollable = true,
    this.padding = const EdgeInsets.fromLTRB(14, 12, 14, 20),
    this.controller,
  });

  final Widget child;
  final double maxWidth;
  final bool scrollable;
  final EdgeInsetsGeometry padding;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final content = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Padding(padding: padding, child: child),
    );
    if (!scrollable)
      return Center(
        child: SingleChildScrollView(controller: controller, child: content),
      );
    return SingleChildScrollView(
      controller: controller,
      physics: const ClampingScrollPhysics(),
      child: Center(child: content),
    );
  }
}

/// Subtle dotted canvas behind the main pages, as in the approved prototype.
class NexaDotBackground extends StatelessWidget {
  const NexaDotBackground({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _DotPainter(context.nexa.dot), child: child);
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 20.0;
    for (var x = 10.0; x < size.width; x += step) {
      for (var y = 10.0; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.color != color;
}
