part of '../nexa_widgets.dart';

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

/// A card that holds a group of setting rows (tiles, switches, fields).
class NexaListGroup extends StatelessWidget {
  const NexaListGroup({
    super.key,
    required this.children,
    this.margin = EdgeInsets.zero,
    this.padding = const EdgeInsets.symmetric(vertical: 4),
  });

  final List<Widget> children;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return NexaCard(
      margin: margin,
      padding: padding,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: children),
    );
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
