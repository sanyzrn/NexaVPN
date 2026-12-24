part of '../nexa_widgets.dart';

/// The NexaVPN mark: a stylised N drawn with the same strokes as the prototype.
class NexaBrandMark extends StatelessWidget {
  const NexaBrandMark({super.key, this.size = 14, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _BrandPainter(color ?? context.nexa.text), isComplex: false);
  }
}

class _BrandPainter extends CustomPainter {
  _BrandPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(5 * s, 19 * s)
      ..lineTo(5 * s, 5 * s)
      ..lineTo(19 * s, 19 * s)
      ..lineTo(19 * s, 5 * s);
    canvas.drawPath(path, stroke);
    final dot = Paint()..color = color;
    canvas.drawCircle(Offset(5 * s, 5 * s), 1.5 * s, dot);
    canvas.drawCircle(Offset(19 * s, 19 * s), 1.5 * s, dot);
  }

  @override
  bool shouldRepaint(_BrandPainter old) => old.color != color;
}

/// Brand mark in its small rounded tile plus the product name.
class NexaBrand extends StatelessWidget {
  const NexaBrand({super.key, this.active = false, this.compact = false});

  /// The tunnel is up: the mark takes the accent colour.
  final bool active;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accentDim : p.surfaceMuted,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: active ? p.accentGlow : p.border),
          ),
          child: NexaBrandMark(size: 13, color: active ? p.accent : p.text),
        ),
        if (!compact) ...[
          const SizedBox(width: 9),
          Flexible(
            child: Text(
              'NexaVPN',
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.text,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
                fontFamilyFallback: Theme.of(context).textTheme.bodyMedium?.fontFamilyFallback,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
