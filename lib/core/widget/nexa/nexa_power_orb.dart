import 'dart:math' as math;

import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:hiddify/features/home/widget/key_hold.dart';
import 'package:material_ui/material_ui.dart';

/// The visual state of the main connect orb. It mirrors the core's real status;
/// there are no simulated states.
enum NexaOrbState { idle, busy, connected, degraded, failed }

/// The large circular connect control of the home screen: a radial orb with a
/// soft aura, two halo rings while busy, and a pressed-in feel. It is a real
/// button: tap toggles the connection. With [onHold] set (the kill switch's
/// hold-to-disconnect), the orb must be held for [holdDuration] while a ring
/// closes around it; a normal long press does nothing, so a stray hold cannot
/// drop the tunnel.
class NexaPowerOrb extends StatefulWidget {
  const NexaPowerOrb({
    super.key,
    required this.state,
    required this.label,
    required this.semanticLabel,
    required this.onTap,
    this.onLongPress,
    this.onHold,
    this.holdDuration = const Duration(milliseconds: 1500),
    this.icon = Icons.power_settings_new_rounded,
    this.size = 132,
    this.hint,
  });

  final NexaOrbState state;
  final String label;
  final String semanticLabel;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Called once the orb has been held for [holdDuration]. While set, a long
  /// press is consumed and a short release still calls [onTap].
  final VoidCallback? onHold;
  final Duration holdDuration;
  final IconData icon;
  final double size;
  final String? hint;

  @override
  State<NexaPowerOrb> createState() => _NexaPowerOrbState();
}

class _NexaPowerOrbState extends State<NexaPowerOrb> with TickerProviderStateMixin {
  late final AnimationController _halo = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  late final AnimationController _hold = AnimationController(vsync: this, duration: widget.holdDuration);
  bool _pressed = false;

  /// A completed hold already fired [NexaPowerOrb.onHold]; the tap that may
  /// follow on release must not run [NexaPowerOrb.onTap].
  bool _holdFired = false;

  @override
  void initState() {
    super.initState();
    _hold.addStatusListener(_onHoldStatus);
  }

  void _onHoldStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _holdFired = true;
    _hold.value = 0;
    widget.onHold?.call();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncHalo();
  }

  @override
  void didUpdateWidget(covariant NexaPowerOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) _syncHalo();
    if (widget.holdDuration != oldWidget.holdDuration) _hold.duration = widget.holdDuration;
    if (widget.onHold == null && oldWidget.onHold != null) {
      _hold.stop();
      _hold.value = 0;
      _holdFired = false;
    }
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

  void _startHold() {
    // A new press starts a new gesture. A hold that completed on the last press
    // stays consumed for that press only, so the next tap works at once.
    _holdFired = false;
    if (widget.onHold == null) return;
    _hold.forward(from: _hold.value);
  }

  void _endHold({required bool release}) {
    if (widget.onHold == null) return;
    if (_hold.isAnimating || _hold.value > 0) _hold.reverse();
    if (release && !_holdFired) widget.onTap?.call();
  }

  void _handleTap() {
    if (_holdFired) {
      _holdFired = false;
      return;
    }
    widget.onTap?.call();
  }

  @override
  void dispose() {
    _hold.removeStatusListener(_onHoldStatus);
    _hold.dispose();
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
      NexaOrbState.degraded => (p.orbWarnA, p.orbWarnB, p.warn, const Color(0xFF231704)),
      NexaOrbState.busy => (p.orbIdleA, p.orbIdleB, p.warn, p.text),
      NexaOrbState.failed => (p.orbIdleA, p.orbIdleB, p.danger, p.danger),
      NexaOrbState.idle => (p.orbIdleA, p.orbIdleB, p.orbIdleRing, p.text),
    };
    final glow = switch (state) {
      NexaOrbState.connected => p.accent.withValues(alpha: 0.30),
      NexaOrbState.degraded => p.warn.withValues(alpha: 0.26),
      NexaOrbState.busy => p.warn.withValues(alpha: 0.20),
      NexaOrbState.failed => p.danger.withValues(alpha: 0.18),
      NexaOrbState.idle => Colors.transparent,
    };
    final enabled = widget.onTap != null || widget.onHold != null;
    final size = widget.size;
    final holding = widget.onHold != null;
    final orb = Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _handleTap,
        // A long press must not stop the tunnel: only a completed hold does.
        // With hold-to-stop, the long press is consumed so it is not a tap.
        onLongPress: holding ? () {} : widget.onLongPress,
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
    );
    final button = holding
        ? KeyHold(
            enabled: true,
            onHoldStart: _startHold,
            onHoldEnd: () => _endHold(release: true),
            onHoldCancel: () => _endHold(release: false),
            child: Listener(
              onPointerDown: (_) => _startHold(),
              onPointerUp: (_) => _endHold(release: false),
              onPointerCancel: (_) => _endHold(release: false),
              child: orb,
            ),
          )
        : orb;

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
                  _Halo(size: size + 16, color: p.accent.withValues(alpha: 0.16))
                else if (state == NexaOrbState.degraded)
                  _Halo(size: size + 16, color: p.warn.withValues(alpha: 0.18)),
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
                  child: button,
                ),
                // The hold-to-stop ring: fills while pressed, drains when let go.
                if (holding)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _hold,
                        builder: (context, _) => _hold.value == 0
                            ? const SizedBox.shrink()
                            : CustomPaint(
                                painter: _HoldPainter(progress: _hold.value, color: p.danger),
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

/// The hold-to-stop at [progress], 0 to 1: the orb fills from below in [color]
/// and a ring closes around it clockwise from the top.
class _HoldPainter extends CustomPainter {
  const _HoldPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * 0.38;
    final face = Rect.fromCircle(center: center, radius: radius);
    canvas
      ..save()
      ..clipPath(Path()..addOval(face))
      ..drawRect(
        Rect.fromLTRB(face.left, face.bottom - face.height * progress, face.right, face.bottom),
        Paint()..color = color.withValues(alpha: .32),
      )
      ..restore()
      ..drawArc(
        Rect.fromCircle(center: center, radius: radius + 8),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(_HoldPainter old) => old.progress != progress || old.color != color;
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
