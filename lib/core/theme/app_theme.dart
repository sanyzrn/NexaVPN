import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/core/theme/nexa_palette.dart';
import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:hiddify/gen/fonts.gen.dart';
import 'package:material_ui/material_ui.dart';

class AppTheme {
  AppTheme(this.mode, this.fontFamily);
  final AppThemeMode mode;
  final String? fontFamily;

  /// Fonts tried, before the system's, for what a style's own font has no glyph for: the app's font,
  /// so Persian in a text with another font (monospace) is still Shabnam, then the flag font, so a
  /// flag emoji is the same on every platform and Iran's is the lion and sun. Its line box fits in
  /// the app font's: a flag does not make a line taller.
  static const fontFamilyFallback = [FontFamily.hiddify, FontFamily.emoji];

  ThemeData lightTheme(ColorScheme? lightColorScheme) => _theme(NexaPalette.light, Brightness.light, lightColorScheme);

  ThemeData darkTheme(ColorScheme? darkColorScheme) => _theme(
    mode.trueBlack
        ? NexaPalette.dark.copyWith(canvas: Colors.black, shell: const Color(0xFF060607), inset: Colors.black)
        : NexaPalette.dark,
    Brightness.dark,
    darkColorScheme,
  );

  ThemeData _theme(NexaPalette p, Brightness brightness, ColorScheme? systemScheme) {
    var scheme = ColorScheme(
      brightness: brightness,
      primary: p.accent,
      onPrimary: p.accentInk,
      primaryContainer: p.accentDim,
      onPrimaryContainer: p.accent,
      secondary: p.info,
      onSecondary: brightness == Brightness.dark ? const Color(0xFF04131D) : Colors.white,
      secondaryContainer: p.surfaceMuted,
      onSecondaryContainer: p.text,
      tertiary: p.warn,
      onTertiary: brightness == Brightness.dark ? const Color(0xFF1E1403) : Colors.white,
      error: p.danger,
      onError: brightness == Brightness.dark ? const Color(0xFF24060D) : Colors.white,
      errorContainer: p.dangerDim,
      onErrorContainer: p.danger,
      surface: p.shell,
      onSurface: p.text,
      onSurfaceVariant: p.textSecondary,
      surfaceDim: p.canvas,
      surfaceBright: p.surfaceHover,
      surfaceContainerLowest: p.inset,
      surfaceContainerLow: p.surface,
      surfaceContainer: p.surface,
      surfaceContainerHigh: p.surfaceMuted,
      surfaceContainerHighest: p.surfaceMuted,
      outline: p.borderStrong,
      outlineVariant: p.border,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: p.text,
      onInverseSurface: p.shell,
      inversePrimary: p.accent,
      surfaceTint: Colors.transparent,
    );

    // Android's dynamic colours, when the system provides them, take over the
    // accent roles; the Nexa surfaces and palette stay as they are.
    if (systemScheme != null) {
      scheme = scheme.copyWith(
        primary: systemScheme.primary,
        onPrimary: systemScheme.onPrimary,
        primaryContainer: systemScheme.primaryContainer,
        onPrimaryContainer: systemScheme.onPrimaryContainer,
        secondary: systemScheme.secondary,
        onSecondary: systemScheme.onSecondary,
        inversePrimary: systemScheme.primary,
      );
    }

    final baseText = Typography.material2021(platform: defaultTargetPlatform).englishLike;
    TextStyle? style(TextStyle? s, {double? size, FontWeight? weight, double? height, double? letterSpacing}) =>
        s?.copyWith(
          fontSize: size,
          fontWeight: weight,
          height: height,
          letterSpacing: letterSpacing,
          color: p.text,
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
        );

    final textTheme = TextTheme(
      displayLarge: style(baseText.displayLarge, weight: FontWeight.w700, letterSpacing: -0.02),
      displayMedium: style(baseText.displayMedium, weight: FontWeight.w700, letterSpacing: -0.02),
      displaySmall: style(baseText.displaySmall, weight: FontWeight.w700, letterSpacing: -0.02),
      headlineLarge: style(baseText.headlineLarge, size: 26, weight: FontWeight.w700, letterSpacing: -0.025),
      headlineMedium: style(baseText.headlineMedium, size: 22, weight: FontWeight.w700, letterSpacing: -0.025),
      headlineSmall: style(baseText.headlineSmall, size: 19, weight: FontWeight.w700, letterSpacing: -0.02),
      titleLarge: style(baseText.titleLarge, size: 16, weight: FontWeight.w700, letterSpacing: -0.02, height: 1.25),
      titleMedium: style(baseText.titleMedium, size: 13.5, weight: FontWeight.w600, letterSpacing: -0.005, height: 1.3),
      titleSmall: style(baseText.titleSmall, size: 12.5, weight: FontWeight.w600, height: 1.3),
      bodyLarge: style(baseText.bodyLarge, size: 14, height: 1.5),
      bodyMedium: style(baseText.bodyMedium, size: 13, height: 1.45),
      bodySmall: style(baseText.bodySmall, size: 11.5, height: 1.45),
      labelLarge: style(baseText.labelLarge, size: 12.5, weight: FontWeight.w600, height: 1.3),
      labelMedium: style(baseText.labelMedium, size: 11.5, weight: FontWeight.w500, height: 1.3),
      labelSmall: style(baseText.labelSmall, size: 10.5, weight: FontWeight.w600, letterSpacing: 0.04, height: 1.3),
    ).apply(bodyColor: p.text, displayColor: p.text);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      textTheme: textTheme,
      scaffoldBackgroundColor: p.canvas,
      canvasColor: p.shell,
      disabledColor: p.textMuted.withValues(alpha: 0.45),
      hoverColor: p.surfaceHover,
      highlightColor: p.accentDim,
      splashColor: p.accentDim,
      focusColor: p.accentDim,
      dividerColor: p.border,
      extensions: <ThemeExtension<dynamic>>{p, ConnectionButtonTheme.light},
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvas,
        foregroundColor: p.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 52,
        titleSpacing: 16,
        iconTheme: IconThemeData(color: p.textSecondary, size: 19),
        actionsIconTheme: IconThemeData(color: p.textSecondary, size: 19),
        titleTextStyle: textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: p.border),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: p.inset,
        hintStyle: textTheme.bodyMedium?.copyWith(color: p.textMuted, fontSize: 12.5),
        labelStyle: textTheme.bodySmall?.copyWith(color: p.textSecondary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: p.accent, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: p.danger),
        ),
      ),
      listTileTheme: ListTileThemeData(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 1),
        minVerticalPadding: 8,
        iconColor: p.textSecondary,
        textColor: p.text,
        titleTextStyle: textTheme.titleSmall,
        subtitleTextStyle: textTheme.bodySmall?.copyWith(color: p.textSecondary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.accentInk : p.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.accent : p.surfaceMuted,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.accent : p.borderStrong,
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.accent : p.textMuted,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.accent : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(p.accentInk),
        side: BorderSide(color: p.borderStrong, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.shell,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.border),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: p.textSecondary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.shell,
        modalBackgroundColor: p.shell,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: p.borderStrong),
        ),
        textStyle: textTheme.bodyMedium,
        menuPadding: const EdgeInsets.all(4),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(p.surface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(0),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: p.borderStrong),
            ),
          ),
        ),
      ),
      iconTheme: IconThemeData(color: p.textSecondary, size: 19),
      primaryIconTheme: IconThemeData(color: p.textSecondary, size: 19),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.accent,
        selectionColor: p.accentDim,
        selectionHandleColor: p.accent,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accent,
        linearTrackColor: p.inset,
        circularTrackColor: p.inset,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.accent,
        inactiveTrackColor: p.surfaceMuted,
        thumbColor: p.accent,
        overlayColor: p.accentDim,
        valueIndicatorColor: p.surfaceMuted,
        valueIndicatorTextStyle: textTheme.labelMedium?.copyWith(color: p.text),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.surfaceMuted,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: p.borderStrong),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: p.text),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.surfaceMuted,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: p.text),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: p.borderStrong),
        ),
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.shell,
        indicatorColor: p.accentDim,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 60,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelSmall?.copyWith(
            color: states.contains(WidgetState.selected) ? p.accent : p.textMuted,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
            letterSpacing: 0,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) =>
              IconThemeData(color: states.contains(WidgetState.selected) ? p.accent : p.textSecondary, size: 20),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: p.shell,
        indicatorColor: p.accentDim,
        selectedIconTheme: IconThemeData(color: p.accent, size: 20),
        unselectedIconTheme: IconThemeData(color: p.textSecondary, size: 20),
        selectedLabelTextStyle: textTheme.labelSmall?.copyWith(color: p.accent, letterSpacing: 0),
        unselectedLabelTextStyle: textTheme.labelSmall?.copyWith(color: p.textMuted, letterSpacing: 0),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.accent,
        foregroundColor: p.accentInk,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          side: WidgetStatePropertyAll(BorderSide(color: p.border)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? p.accentDim : p.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? p.accent : p.textSecondary,
          ),
          textStyle: WidgetStatePropertyAll(textTheme.labelMedium),
          visualDensity: VisualDensity.compact,
        ),
      ),
      splashFactory: InkRipple.splashFactory,
    );
  }

  CupertinoThemeData cupertinoThemeData(bool sysDark, ColorScheme? lightColorScheme, ColorScheme? darkColorScheme) {
    final bool isDark = switch (mode) {
      AppThemeMode.system => sysDark,
      AppThemeMode.light => false,
      AppThemeMode.dark => true,
      AppThemeMode.black => true,
    };
    final def = CupertinoThemeData(brightness: isDark ? Brightness.dark : Brightness.light);
    TextStyle withFonts(TextStyle style) =>
        style.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback);
    final defaultMaterialTheme = isDark ? darkTheme(darkColorScheme) : lightTheme(lightColorScheme);
    return MaterialBasedCupertinoThemeData(
      materialTheme: defaultMaterialTheme.copyWith(
        cupertinoOverrideTheme: def.copyWith(
          textTheme: CupertinoTextThemeData(
            textStyle: withFonts(def.textTheme.textStyle),
            actionTextStyle: withFonts(def.textTheme.actionTextStyle),
            navActionTextStyle: withFonts(def.textTheme.navActionTextStyle),
            navTitleTextStyle: withFonts(def.textTheme.navTitleTextStyle),
            navLargeTitleTextStyle: withFonts(def.textTheme.navLargeTitleTextStyle),
            pickerTextStyle: withFonts(def.textTheme.pickerTextStyle),
            dateTimePickerTextStyle: withFonts(def.textTheme.dateTimePickerTextStyle),
            tabLabelTextStyle: withFonts(def.textTheme.tabLabelTextStyle),
          ).copyWith(),
          barBackgroundColor: def.barBackgroundColor,
          scaffoldBackgroundColor: def.scaffoldBackgroundColor,
        ),
      ),
    );
  }
}
