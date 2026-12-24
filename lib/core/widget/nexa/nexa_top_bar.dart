import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/core/theme/theme_preferences.dart';
import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The shared top bar of the redesigned pages: brand, live connection chip,
/// theme toggle and up to two page actions.
class NexaTopBar extends ConsumerWidget {
  const NexaTopBar({
    super.key,
    this.actions = const <Widget>[],
    this.title,
    this.showBack = false,
    this.backFallback = 'settings',
    this.leading,
    this.titleWidget,
  });

  final List<Widget> actions;

  /// When set, shown instead of the brand (sub-pages opened from Settings).
  final String? title;
  final bool showBack;

  /// Named route used when the page has nothing to pop back to.
  final String backFallback;

  /// Replaces the back button; for pages that ask before they close.
  final Widget? leading;

  /// Replaces the plain title text (for a title with a subtitle).
  final Widget? titleWidget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final p = context.nexa;
    final statusAsync = ref.watch(connectionNotifierProvider);
    final status = statusAsync.value;
    final active = ref.watch(activeProxyNotifierProvider).value;
    final connected = status?.isConnected ?? false;
    final failure = switch (statusAsync) {
      AsyncError() => true,
      AsyncValue(value: Disconnected(connectionFailure: final _?)) => true,
      _ => false,
    };
    final (dot, label, tone) = switch (status) {
      Connected() => (
        p.accent,
        active?.name.isNotEmpty == true ? active!.name : t.connection.connected,
        NexaBadgeTone.ok,
      ),
      Connecting() || HotReloading() => (p.warn, t.connection.connecting, NexaBadgeTone.warn),
      Disconnecting() => (p.warn, t.connection.disconnecting, NexaBadgeTone.warn),
      Waiting() || NoAvailableProxies() => (p.warn, t.connection.waiting, NexaBadgeTone.warn),
      _ when failure => (p.danger, t.connection.failed, NexaBadgeTone.danger),
      _ => (p.textMuted, t.nexa.connect.notConnected, NexaBadgeTone.muted),
    };
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 52,
      padding: const EdgeInsetsDirectional.only(start: 14, end: 8),
      decoration: BoxDecoration(
        color: p.shell,
        border: Border(bottom: BorderSide(color: p.border)),
      ),
      child: Row(
        children: [
          if (title != null || titleWidget != null) ...[
            if (leading != null)
              leading!
            else if (showBack)
              NexaIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: t.common.back,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.goNamed(backFallback);
                  }
                },
              ),
            Expanded(
              child:
                  titleWidget ??
                  Text(
                    title!,
                    style: Theme.of(context).textTheme.titleLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
            ),
          ] else ...[
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: NexaBrand(active: connected),
              ),
            ),
            Semantics(
              button: true,
              label: '${t.nexa.connect.connectionDetails}: $label',
              child: InkWell(
                borderRadius: BorderRadius.circular(NexaTokens.pill),
                onTap: () {
                  final location = GoRouterState.of(context).matchedLocation;
                  if (!location.startsWith('/home')) context.goNamed('home');
                },
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(NexaTokens.pill),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _StatusDot(color: dot, pulse: tone == NexaBadgeTone.warn),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: p.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
          ...actions,
          NexaIconButton(
            icon: dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            tooltip: t.nexa.settings.theme,
            onPressed: () async {
              await ref
                  .read(themePreferencesProvider.notifier)
                  .changeThemeMode(dark ? AppThemeMode.light : AppThemeMode.dark);
              // Keep the selected mode observable for tests and future menus.
            },
          ),
        ],
      ),
    );
  }
}

class _StatusDot extends StatefulWidget {
  const _StatusDot({required this.color, required this.pulse});
  final Color color;
  final bool pulse;

  @override
  State<_StatusDot> createState() => _StatusDotState();
}

class _StatusDotState extends State<_StatusDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (widget.pulse && !reduced) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_controller),
      child: Container(
        width: 6.5,
        height: 6.5,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: widget.color.withValues(alpha: 0.5), blurRadius: 6)],
        ),
      ),
    );
  }
}
