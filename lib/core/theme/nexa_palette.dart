import 'package:material_ui/material_ui.dart';

/// The NexaVPN visual system: "Obsidian Signal & Jade Pulse".
///
/// One palette per brightness, exposed as a [ThemeExtension] so every redesigned
/// screen reads the same tokens while the rest of the app keeps working through
/// the standard Material [ColorScheme] built from them in [AppTheme].
@immutable
class NexaPalette extends ThemeExtension<NexaPalette> {
  const NexaPalette({
    required this.canvas,
    required this.dot,
    required this.shell,
    required this.surface,
    required this.surfaceHover,
    required this.surfaceMuted,
    required this.inset,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentDim,
    required this.accentGlow,
    required this.accentInk,
    required this.warn,
    required this.warnDim,
    required this.danger,
    required this.dangerDim,
    required this.info,
    required this.infoDim,
    required this.buttonBg,
    required this.buttonText,
    required this.buttonHover,
    required this.orbIdleA,
    required this.orbIdleB,
    required this.orbIdleRing,
    required this.orbConnectedA,
    required this.orbConnectedB,
    required this.orbWarnA,
    required this.orbWarnB,
    required this.shadow,
  });

  final Color canvas;
  final Color dot;
  final Color shell;
  final Color surface;
  final Color surfaceHover;
  final Color surfaceMuted;
  final Color inset;
  final Color border;
  final Color borderStrong;
  final Color text;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentDim;
  final Color accentGlow;
  final Color accentInk;
  final Color warn;
  final Color warnDim;
  final Color danger;
  final Color dangerDim;
  final Color info;
  final Color infoDim;
  final Color buttonBg;
  final Color buttonText;
  final Color buttonHover;
  final Color orbIdleA;
  final Color orbIdleB;
  final Color orbIdleRing;
  final Color orbConnectedA;
  final Color orbConnectedB;
  final Color orbWarnA;
  final Color orbWarnB;
  final Color shadow;

  static const dark = NexaPalette(
    canvas: Color(0xFF07080A),
    dot: Color(0x0CFFFFFF),
    shell: Color(0xFF0E1013),
    surface: Color(0xFF15181C),
    surfaceHover: Color(0xFF1B1F25),
    surfaceMuted: Color(0xFF1E2229),
    inset: Color(0xFF0A0C0E),
    border: Color(0x14FFFFFF),
    borderStrong: Color(0x29FFFFFF),
    text: Color(0xFFF3F5F7),
    textSecondary: Color(0xFFA6B0BC),
    textMuted: Color(0xFF6C7684),
    accent: Color(0xFF2EE59D),
    accentDim: Color(0x212EE59D),
    accentGlow: Color(0x472EE59D),
    accentInk: Color(0xFF071911),
    warn: Color(0xFFF4B852),
    warnDim: Color(0x24F4B852),
    danger: Color(0xFFF06482),
    dangerDim: Color(0x24F06482),
    info: Color(0xFF62C2F5),
    infoDim: Color(0x2462C2F5),
    buttonBg: Color(0xFFF3F5F7),
    buttonText: Color(0xFF0D0F12),
    buttonHover: Color(0xFFFFFFFF),
    orbIdleA: Color(0xFF232830),
    orbIdleB: Color(0xFF13161A),
    orbIdleRing: Color(0x1AFFFFFF),
    orbConnectedA: Color(0xFF4FF4B2),
    orbConnectedB: Color(0xFF18B879),
    orbWarnA: Color(0xFFF8CA74),
    orbWarnB: Color(0xFFD98F1E),
    shadow: Color(0xB8000000),
  );

  static const light = NexaPalette(
    canvas: Color(0xFFEAECEF),
    dot: Color(0x0F111317),
    shell: Color(0xFFFFFFFF),
    surface: Color(0xFFF6F7F9),
    surfaceHover: Color(0xFFEEF0F4),
    surfaceMuted: Color(0xFFE9ECF0),
    inset: Color(0xFFF1F3F6),
    border: Color(0xFFE4E7EC),
    borderStrong: Color(0xFFC9CFD9),
    text: Color(0xFF111317),
    textSecondary: Color(0xFF4D5665),
    textMuted: Color(0xFF7F8896),
    accent: Color(0xFF0E9F6E),
    accentDim: Color(0x1C0E9F6E),
    accentGlow: Color(0x3D0E9F6E),
    accentInk: Color(0xFFFFFFFF),
    warn: Color(0xFFC67A0A),
    warnDim: Color(0x1FC67A0A),
    danger: Color(0xFFD63D5E),
    dangerDim: Color(0x1CD63D5E),
    info: Color(0xFF1D7EC4),
    infoDim: Color(0x1C1D7EC4),
    buttonBg: Color(0xFF111317),
    buttonText: Color(0xFFFFFFFF),
    buttonHover: Color(0xFF252A33),
    orbIdleA: Color(0xFFFFFFFF),
    orbIdleB: Color(0xFFE9ECF1),
    orbIdleRing: Color(0x17111317),
    orbConnectedA: Color(0xFF25C98D),
    orbConnectedB: Color(0xFF0B8B5E),
    orbWarnA: Color(0xFFF4B852),
    orbWarnB: Color(0xFFC67A0A),
    shadow: Color(0x1F0F172A),
  );

  static NexaPalette of(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<NexaPalette>();
    if (palette != null) return palette;
    return theme.brightness == Brightness.dark ? dark : light;
  }

  @override
  NexaPalette copyWith({
    Color? canvas,
    Color? dot,
    Color? shell,
    Color? surface,
    Color? surfaceHover,
    Color? surfaceMuted,
    Color? inset,
    Color? border,
    Color? borderStrong,
    Color? text,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? accentDim,
    Color? accentGlow,
    Color? accentInk,
    Color? warn,
    Color? warnDim,
    Color? danger,
    Color? dangerDim,
    Color? info,
    Color? infoDim,
    Color? buttonBg,
    Color? buttonText,
    Color? buttonHover,
    Color? orbIdleA,
    Color? orbIdleB,
    Color? orbIdleRing,
    Color? orbConnectedA,
    Color? orbConnectedB,
    Color? orbWarnA,
    Color? orbWarnB,
    Color? shadow,
  }) => NexaPalette(
    canvas: canvas ?? this.canvas,
    dot: dot ?? this.dot,
    shell: shell ?? this.shell,
    surface: surface ?? this.surface,
    surfaceHover: surfaceHover ?? this.surfaceHover,
    surfaceMuted: surfaceMuted ?? this.surfaceMuted,
    inset: inset ?? this.inset,
    border: border ?? this.border,
    borderStrong: borderStrong ?? this.borderStrong,
    text: text ?? this.text,
    textSecondary: textSecondary ?? this.textSecondary,
    textMuted: textMuted ?? this.textMuted,
    accent: accent ?? this.accent,
    accentDim: accentDim ?? this.accentDim,
    accentGlow: accentGlow ?? this.accentGlow,
    accentInk: accentInk ?? this.accentInk,
    warn: warn ?? this.warn,
    warnDim: warnDim ?? this.warnDim,
    danger: danger ?? this.danger,
    dangerDim: dangerDim ?? this.dangerDim,
    info: info ?? this.info,
    infoDim: infoDim ?? this.infoDim,
    buttonBg: buttonBg ?? this.buttonBg,
    buttonText: buttonText ?? this.buttonText,
    buttonHover: buttonHover ?? this.buttonHover,
    orbIdleA: orbIdleA ?? this.orbIdleA,
    orbIdleB: orbIdleB ?? this.orbIdleB,
    orbIdleRing: orbIdleRing ?? this.orbIdleRing,
    orbConnectedA: orbConnectedA ?? this.orbConnectedA,
    orbConnectedB: orbConnectedB ?? this.orbConnectedB,
    orbWarnA: orbWarnA ?? this.orbWarnA,
    orbWarnB: orbWarnB ?? this.orbWarnB,
    shadow: shadow ?? this.shadow,
  );

  @override
  NexaPalette lerp(covariant NexaPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return NexaPalette(
      canvas: mix(canvas, other.canvas),
      dot: mix(dot, other.dot),
      shell: mix(shell, other.shell),
      surface: mix(surface, other.surface),
      surfaceHover: mix(surfaceHover, other.surfaceHover),
      surfaceMuted: mix(surfaceMuted, other.surfaceMuted),
      inset: mix(inset, other.inset),
      border: mix(border, other.border),
      borderStrong: mix(borderStrong, other.borderStrong),
      text: mix(text, other.text),
      textSecondary: mix(textSecondary, other.textSecondary),
      textMuted: mix(textMuted, other.textMuted),
      accent: mix(accent, other.accent),
      accentDim: mix(accentDim, other.accentDim),
      accentGlow: mix(accentGlow, other.accentGlow),
      accentInk: mix(accentInk, other.accentInk),
      warn: mix(warn, other.warn),
      warnDim: mix(warnDim, other.warnDim),
      danger: mix(danger, other.danger),
      dangerDim: mix(dangerDim, other.dangerDim),
      info: mix(info, other.info),
      infoDim: mix(infoDim, other.infoDim),
      buttonBg: mix(buttonBg, other.buttonBg),
      buttonText: mix(buttonText, other.buttonText),
      buttonHover: mix(buttonHover, other.buttonHover),
      orbIdleA: mix(orbIdleA, other.orbIdleA),
      orbIdleB: mix(orbIdleB, other.orbIdleB),
      orbIdleRing: mix(orbIdleRing, other.orbIdleRing),
      orbConnectedA: mix(orbConnectedA, other.orbConnectedA),
      orbConnectedB: mix(orbConnectedB, other.orbConnectedB),
      orbWarnA: mix(orbWarnA, other.orbWarnA),
      orbWarnB: mix(orbWarnB, other.orbWarnB),
      shadow: mix(shadow, other.shadow),
    );
  }
}
