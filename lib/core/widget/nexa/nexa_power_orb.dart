import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// The visual state of the main connect orb. It mirrors the core's real status;
/// there are no simulated states.
enum NexaOrbState { idle, busy, connected, failed }

/// The large circular connect control of the home screen: a radial orb with a
/// soft aura, two halo rings while busy, and a pressed-in feel. It is a real
/// button: tap toggles the connection, long press is wired to hold-to-stop.
class NexaPowerOrb extends StatefulWidget {
  const NexaPowerOrb({
    super.key,
    required this.state,
    required this.label,
    required this.semanticLabel,
    required this.onTap,
    this.onLongPress,
    this.icon = Icons.power_settings_new_rounded,
    this.size = 132,
    this.hint,
  });

  final NexaOrbState state;
  final String label;
  final String semanticLabel;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final IconData icon;
  final double size;
  final String? hint;

  @override
  State<NexaPowerOrb> createState() => _NexaPowerOrbState();
}

class _NexaPowerOrbState extends State<NexaPowerOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _halo = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  bool _pressed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncHalo();
  }

  @override
  void didUpdateWidget(covariant NexaPowerOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) _syncHalo();
  }

  void _syncHalo() {
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (widget.state == NexaOrbState.busy && !reduced) {
      if (!_halo.isAnimating) _halo.repeat();
    } else {
      _halo.stop();
      _halo.value = 0;
    }
  }

  @override
  void dispose() {
    _halo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final state = widget.state;
    final duration = NexaTokens.motion(context, NexaTokens.normal);
    final (a, b, ring, ink) = switch (state) {
      NexaOrbState.connected => (p.orbConnectedA, p.orbConnectedB, p.accent, p.accentInk),
      NexaOrbState.busy => (p.orbIdleA, p.orbIdleB, p.warn, p.text),
      NexaOrbState.failed => (p.orbIdleA, p.orbIdleB, p.danger, p.danger),
      NexaOrbState.idle => (p.orbIdleA, p.orbIdleB, p.orbIdleRing, p.text),
    };
    final glow = switch (state) {
      NexaOrbState.connected => p.accent.withValues(alpha: 0.30),
      NexaOrbState.busy => p.warn.withValues(alpha: 0.20),
      NexaOrbState.failed => p.danger.withValues(alpha: 0.18),
      NexaOrbState.idle => Colors.transparent,
    };
    final enabled = widget.onTap != null;
    final size = widget.size;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      hint: widget.hint,
      child: Tooltip(
        message: widget.hint ?? widget.semanticLabel,
        excludeFromSemantics: true,
        child: RepaintBoundary(
          child: SizedBox(
            width: size + 44,
            height: size + 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Halo rings: still under reduced motion, gentle pulse while busy.
                if (state == NexaOrbState.busy)
                  AnimatedBuilder(
                    animation: _halo,
                    builder: (context, _) {
                      final t = _halo.value;
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          _Halo(
                            size: size + 14 + 26 * t,
                            color: p.warn.withValues(alpha: (1 - t) * 0.30),
                          ),
                          _Halo(
                            size: size + 14 + 26 * ((t + 0.5) % 1),
                            color: p.warn.withValues(alpha: (1 - ((t + 0.5) % 1)) * 0.22),
                          ),
                        ],
                      );
                    },
                  )
                else if (state == NexaOrbState.connected)
                  _Halo(size: size + 16, color: p.accent.withValues(alpha: 0.16)),
                AnimatedContainer(
                  duration: duration,
                  curve: NexaTokens.easeOut,
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(center: const Alignment(-0.36, -0.44), radius: 0.9, colors: [a, b]),
                    border: Border.all(color: ring, width: 1.5),
                    boxShadow: [
                      if (glow != Colors.transparent) BoxShadow(color: glow, blurRadius: 34, spreadRadius: 2),
                      BoxShadow(color: p.shadow.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8)),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: widget.onTap,
                      onLongPress: widget.onLongPress,
                      onHighlightChanged: (value) => setState(() => _pressed = value),
                      customBorder: const CircleBorder(),
                      splashColor: Colors.white.withValues(alpha: 0.10),
                      highlightColor: Colors.white.withValues(alpha: 0.06),
                      child: AnimatedScale(
                        scale: _pressed ? 0.965 : 1,
                        duration: NexaTokens.motion(context, NexaTokens.fast),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(widget.icon, size: size * 0.25, color: ink),
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                widget.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  color: ink,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Halo extends StatelessWidget {
  const _Halo({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1.5),
      ),
    );
  }
}
