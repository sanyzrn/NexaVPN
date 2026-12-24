import 'dart:ui' show FontFeature;

import 'package:hiddify/core/theme/nexa_palette.dart';
import 'package:material_ui/material_ui.dart';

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

/// Flat bordered card.
class NexaCard extends StatelessWidget {
  const NexaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: NexaTokens.lg, vertical: 12),
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.color,
    this.borderColor,
    this.radius = NexaTokens.rMd,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final double radius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor ?? p.border),
    );
    final content = Padding(padding: padding, child: child);
    final card = Material(
      color: color ?? p.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : Semantics(
              button: true,
              label: semanticLabel,
              child: InkWell(onTap: onTap, customBorder: shape, child: content),
            ),
    );
    final wrapped = semanticLabel != null && onTap == null
        ? Semantics(container: true, label: semanticLabel, child: card)
        : card;
    return Padding(padding: margin, child: wrapped);
  }
}

/// A title with a muted caption. Small uppercase caption used inside cards.
class NexaSectionLabel extends StatelessWidget {
  const NexaSectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final label = Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: p.textMuted, letterSpacing: 0.6),
    );
    if (trailing == null) return label;
    return Row(
      children: [
        Expanded(child: label),
        trailing!,
      ],
    );
  }
}

/// Collapsible settings/detail section. Its header is a full-width button with a
/// rotating chevron; the body animates open and closed and folds to nothing.
class NexaSection extends StatefulWidget {
  const NexaSection({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.children = const <Widget>[],
    this.initiallyExpanded = false,
    this.onExpandedChanged,
    this.padding = const EdgeInsets.fromLTRB(12, 10, 12, 12),
    this.headerTrailing,
    this.semanticKey,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;
  final List<Widget> children;
  final bool initiallyExpanded;
  final ValueChanged<bool>? onExpandedChanged;
  final EdgeInsetsGeometry padding;

  /// Replaces the chevron at the header's end (e.g. a switch that stays visible while closed).
  final Widget? headerTrailing;
  final Key? semanticKey;

  @override
  State<NexaSection> createState() => _NexaSectionState();
}

class _NexaSectionState extends State<NexaSection> {
  late bool _expanded = widget.initiallyExpanded;

  void _toggle() {
    setState(() => _expanded = !_expanded);
    widget.onExpandedChanged?.call(_expanded);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final duration = NexaTokens.motion(context);
    return NexaCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            key: widget.semanticKey,
            button: true,
            expanded: _expanded,
            label: widget.subtitle == null ? widget.title : '${widget.title}. ${widget.subtitle}',
            child: InkWell(
              onTap: _toggle,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 10, 10),
                child: Row(
                  children: [
                    if (widget.leading != null || widget.icon != null) ...[
                      widget.leading ??
                          Container(
                            width: 26,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: p.surfaceMuted,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(color: p.border),
                            ),
                            child: Icon(widget.icon, size: 14, color: p.textSecondary),
                          ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
                            const SizedBox(height: 1),
                            Text(
                              widget.subtitle!,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textSecondary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (widget.trailing != null) ...[const SizedBox(width: 6), widget.trailing!],
                    if (widget.headerTrailing != null) ...[
                      const SizedBox(width: 6),
                      widget.headerTrailing!,
                    ] else ...[
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: duration,
                        curve: NexaTokens.easeOut,
                        child: Icon(Icons.expand_more_rounded, size: 18, color: p.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: duration,
            curve: NexaTokens.easeOut,
            alignment: AlignmentDirectional.topStart,
            child: _expanded
                ? Padding(
                    padding: widget.padding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: widget.children,
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// One choice of a [NexaSegmented] control.
class NexaSegment<T> {
  const NexaSegment(this.value, this.label, {this.icon});
  final T value;
  final String label;
  final IconData? icon;
}

/// Compact segmented control with a sliding selection indicator. Works in RTL
/// because the indicator is placed with [AlignmentDirectional].
class NexaSegmented<T> extends StatelessWidget {
  const NexaSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.expanded = true,
    this.semanticLabel,
  });

  final List<NexaSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool expanded;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final index = segments.indexWhere((s) => s.value == selected);
    final selectedIndex = index < 0 ? 0 : index;
    final count = segments.length;
    final duration = NexaTokens.motion(context);
    final track = Container(
      height: 32,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.inset,
        borderRadius: BorderRadius.circular(NexaTokens.rSm),
        border: Border.all(color: p.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = 2.0;
          final itemWidth = count == 0 ? 0.0 : (constraints.maxWidth - gap * (count - 1)) / count;
          final alignX = count <= 1 ? 0.0 : -1 + (selectedIndex * 2) / (count - 1);
          return Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [
              if (count > 0)
                AnimatedAlign(
                  duration: duration,
                  curve: NexaTokens.easeOut,
                  alignment: AlignmentDirectional(alignX, 0),
                  child: Container(
                    width: itemWidth,
                    height: double.infinity,
                    decoration: BoxDecoration(
                      color: p.surfaceMuted,
                      borderRadius: BorderRadius.circular(NexaTokens.rXs),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: p == NexaPalette.dark ? 0.22 : 0.06),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              Row(
                children: [
                  for (var i = 0; i < segments.length; i++) ...[
                    if (i > 0) const SizedBox(width: gap),
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == selectedIndex,
                        label: segments[i].label,
                        onTap: () {
                          if (segments[i].value != selected) onChanged(segments[i].value);
                        },
                        child: ExcludeSemantics(
                          child: InkWell(
                            key: ValueKey('nexa-seg-${segments[i].label}'),
                            borderRadius: BorderRadius.circular(NexaTokens.rXs),
                            onTap: () {
                              if (segments[i].value != selected) onChanged(segments[i].value);
                            },
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (segments[i].icon != null) ...[
                                        Icon(
                                          segments[i].icon,
                                          size: 13,
                                          color: i == selectedIndex ? p.text : p.textMuted,
                                        ),
                                        const SizedBox(width: 4),
                                      ],
                                      Text(
                                        segments[i].label,
                                        maxLines: 1,
                                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                          color: i == selectedIndex ? p.text : p.textMuted,
                                          fontWeight: i == selectedIndex ? FontWeight.w600 : FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          );
        },
      ),
    );
    final sized = expanded ? SizedBox(width: double.infinity, child: track) : track;
    return Semantics(container: true, explicitChildNodes: true, label: semanticLabel, child: sized);
  }
}

/// Compact pill switch with semantics and a spring thumb.
class NexaSwitch extends StatelessWidget {
  const NexaSwitch({super.key, required this.value, required this.onChanged, this.semanticLabel});

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final enabled = onChanged != null;
    final duration = NexaTokens.motion(context, NexaTokens.fast);
    final visual = AnimatedContainer(
      duration: duration,
      width: 36,
      height: 20,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: value ? p.accent : p.surfaceMuted,
        borderRadius: BorderRadius.circular(NexaTokens.pill),
        border: Border.all(color: value ? p.accent : p.borderStrong),
      ),
      child: AnimatedAlign(
        duration: NexaTokens.motion(context, NexaTokens.normal),
        curve: NexaTokens.easeSpring,
        alignment: AlignmentDirectional(value ? 1 : -1, 0),
        child: Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(color: value ? p.accentInk : p.textSecondary, shape: BoxShape.circle),
        ),
      ),
    );
    return Semantics(
      toggled: value,
      enabled: enabled,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        child: SizedBox(
          width: 44,
          height: 34,
          child: Center(
            child: Opacity(opacity: enabled ? 1 : 0.45, child: visual),
          ),
        ),
      ),
    );
  }
}

enum NexaBadgeTone { ok, warn, danger, info, muted }

class NexaBadge extends StatelessWidget {
  const NexaBadge(this.label, {super.key, this.tone = NexaBadgeTone.muted, this.icon});

  final String label;
  final NexaBadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final (bg, fg) = switch (tone) {
      NexaBadgeTone.ok => (p.accentDim, p.accent),
      NexaBadgeTone.warn => (p.warnDim, p.warn),
      NexaBadgeTone.danger => (p.dangerDim, p.danger),
      NexaBadgeTone.info => (p.infoDim, p.info),
      NexaBadgeTone.muted => (p.surfaceMuted, p.textMuted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(NexaTokens.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 11, color: fg), const SizedBox(width: 3)],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Square icon button, 32 px visual with a comfortable hit area.
class NexaIconButton extends StatelessWidget {
  const NexaIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.size = 32,
    this.iconSize = 16,
    this.color,
    this.selected = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;
  final double iconSize;
  final Color? color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        excludeFromSemantics: true,
        child: Material(
          color: selected ? p.accentDim : Colors.transparent,
          borderRadius: BorderRadius.circular(NexaTokens.rSm),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(NexaTokens.rSm),
            hoverColor: p.surfaceHover,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                icon,
                size: iconSize,
                color: enabled
                    ? (color ?? (selected ? p.accent : p.textSecondary))
                    : p.textMuted.withValues(alpha: 0.4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum NexaButtonVariant { primary, accent, secondary, ghost, danger }

class NexaButton extends StatefulWidget {
  const NexaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = NexaButtonVariant.secondary,
    this.icon,
    this.small = false,
    this.expand = false,
    this.trailing,
  });

  final String label;
  final VoidCallback? onPressed;
  final NexaButtonVariant variant;
  final IconData? icon;
  final bool small;
  final bool expand;
  final Widget? trailing;

  @override
  State<NexaButton> createState() => _NexaButtonState();
}

class _NexaButtonState extends State<NexaButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final enabled = widget.onPressed != null;
    final (bg, fg, border) = switch (widget.variant) {
      NexaButtonVariant.primary => (p.buttonBg, p.buttonText, Colors.transparent),
      NexaButtonVariant.accent => (p.accent, p.accentInk, Colors.transparent),
      NexaButtonVariant.secondary => (p.surfaceMuted, p.text, p.border),
      NexaButtonVariant.ghost => (Colors.transparent, p.textSecondary, Colors.transparent),
      NexaButtonVariant.danger => (p.dangerDim, p.danger, Colors.transparent),
    };
    final radius = BorderRadius.circular(NexaTokens.rSm);
    final height = widget.small ? 30.0 : 36.0;
    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: widget.small ? 13 : 15, color: enabled ? fg : fg.withValues(alpha: 0.5)),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: enabled ? fg : fg.withValues(alpha: 0.45),
              fontWeight: widget.variant == NexaButtonVariant.secondary || widget.variant == NexaButtonVariant.ghost
                  ? FontWeight.w500
                  : FontWeight.w600,
              fontSize: widget.small ? 11.5 : 12.5,
            ),
          ),
        ),
        if (widget.trailing != null) ...[const SizedBox(width: 6), widget.trailing!],
      ],
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: AnimatedScale(
        scale: _pressed && enabled ? 0.975 : 1,
        duration: NexaTokens.motion(context, NexaTokens.fast),
        child: Material(
          color: enabled ? bg : bg.withValues(alpha: 0.45),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: enabled ? border : border.withValues(alpha: 0.4)),
          ),
          child: InkWell(
            onTap: widget.onPressed,
            onHighlightChanged: (value) => setState(() => _pressed = value),
            customBorder: RoundedRectangleBorder(borderRadius: radius),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: height, minWidth: widget.expand ? double.infinity : 0),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: widget.small ? 10 : 13, vertical: widget.small ? 5 : 8),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NexaSearchField extends StatelessWidget {
  const NexaSearchField({super.key, required this.hint, required this.onChanged, this.controller, this.clearLabel});

  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final String? clearLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final effective = controller;
    return SizedBox(
      height: 34,
      child: TextField(
        controller: effective,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: Theme.of(context).textTheme.bodyMedium,
        decoration: InputDecoration(
          hintText: hint,
          fillColor: p.inset,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          prefixIcon: Icon(Icons.search_rounded, size: 16, color: p.textMuted),
          prefixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          suffixIcon: effective == null
              ? null
              : ValueListenableBuilder<TextEditingValue>(
                  valueListenable: effective,
                  builder: (context, value, _) => value.text.isEmpty
                      ? const SizedBox.shrink()
                      : NexaIconButton(
                          icon: Icons.close_rounded,
                          size: 26,
                          iconSize: 13,
                          tooltip: clearLabel ?? 'Clear',
                          onPressed: () {
                            effective.clear();
                            onChanged('');
                          },
                        ),
                ),
          suffixIconConstraints: const BoxConstraints(minWidth: 30, minHeight: 30),
        ),
      ),
    );
  }
}

class NexaProgressBar extends StatelessWidget {
  const NexaProgressBar({super.key, required this.value, this.color, this.height = 4});

  /// 0..1
  final double value;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    return ClipRRect(
      borderRadius: BorderRadius.circular(NexaTokens.pill),
      child: Container(
        height: height,
        color: p.inset,
        alignment: AlignmentDirectional.centerStart,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
          duration: NexaTokens.motion(context, NexaTokens.normal),
          curve: NexaTokens.easeOut,
          builder: (context, v, _) => FractionallySizedBox(
            widthFactor: v,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(color: color ?? p.accent, borderRadius: BorderRadius.circular(NexaTokens.pill)),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small centred empty/error/offline state with an optional action.
class NexaEmptyState extends StatelessWidget {
  const NexaEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.tone = NexaBadgeTone.muted,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final NexaBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final toneColor = switch (tone) {
      NexaBadgeTone.ok => p.accent,
      NexaBadgeTone.warn => p.warn,
      NexaBadgeTone.danger => p.danger,
      NexaBadgeTone.info => p.info,
      NexaBadgeTone.muted => p.textMuted,
    };
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: p.border),
                ),
                child: Icon(icon, size: 21, color: toneColor),
              ),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
              if (message != null) ...[
                const SizedBox(height: 5),
                Text(
                  message!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ],
              if (action != null) ...[const SizedBox(height: 14), action!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Settings-style navigation row used by the redesigned Settings and Providers
/// pages. Tap target is at least 48 px tall for touch.
class NexaNavTile extends StatelessWidget {
  const NexaNavTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.showChevron = true,
    this.accent = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    return Semantics(
      button: onTap != null,
      label: subtitle == null ? title : '$title. $subtitle',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(NexaTokens.rSm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent ? p.accentDim : p.surfaceMuted,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: accent ? p.accentGlow : p.border),
                  ),
                  child: Icon(icon, size: 14, color: accent ? p.accent : p.textSecondary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: onTap == null ? p.textMuted : p.text,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 1),
                        Text(
                          subtitle!,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing!],
                if (showChevron && onTap != null) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded, size: 17, color: p.textMuted),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Text-only field row used inside expandable sections (label over a field).
class NexaField extends StatelessWidget {
  const NexaField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: p.textSecondary, letterSpacing: 0.2),
        ),
        const SizedBox(height: 5),
        child,
      ],
    );
  }
}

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
