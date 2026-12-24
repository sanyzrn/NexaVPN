part of '../nexa_widgets.dart';

/// Spacing, radii and motion of the NexaVPN visual system.
abstract final class NexaTokens {
  static const xs = 4.0;
  static const sm = 6.0;
  static const md = 10.0;
  static const lg = 14.0;
  static const xl = 18.0;

  static const rXs = 6.0;
  static const rSm = 8.0;
  static const rMd = 12.0;
  static const rLg = 16.0;
  static const rXl = 22.0;
  static const pill = 999.0;

  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 220);
  static const slow = Duration(milliseconds: 480);

  static const easeOut = Cubic(0.22, 1, 0.36, 1);
  static const easeSpring = Cubic(0.34, 1.56, 0.64, 1);

  /// Motion duration that becomes zero when the system asks for reduced motion.
  static Duration motion(BuildContext context, [Duration duration = normal]) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

  /// Numbers that do not jitter as they change.
  static TextStyle mono(TextStyle? style) =>
      (style ?? const TextStyle()).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

extension NexaContext on BuildContext {
  NexaPalette get nexa => NexaPalette.of(this);
}
