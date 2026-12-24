import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/utils/nexa_format.dart';
import 'package:hiddify/core/widget/nexa/nexa_power_orb.dart';
import 'package:hiddify/core/widget/nexa/nexa_top_bar.dart';
import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_session_provider.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/model/connection_health.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/stats/notifier/stats_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The main connection screen of NexaVPN. Every control reads or changes the
/// real connection notifier, active profile, proxies and traffic stats. No
/// state here is simulated.
class NexaConnectPage extends ConsumerStatefulWidget {
  const NexaConnectPage({super.key});

  @override
  ConsumerState<NexaConnectPage> createState() => _NexaConnectPageState();
}

class _NexaConnectPageState extends ConsumerState<NexaConnectPage> {
  Future<void> _toggle() async {
    final status = ref.read(connectionNotifierProvider).value;
    final notifier = ref.read(connectionNotifierProvider.notifier);
    final dialogs = ref.read(dialogNotifierProvider.notifier);
    if (status?.isRunning ?? false) {
      await notifier.toggleConnection();
      return;
    }
    if (ref.read(activeProfileProvider).value == null) {
      await dialogs.showNoActiveProfile();
      if (!mounted) return;
      await ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile();
      return;
    }
    final proceed = await dialogs.showExperimentalFeatureNotice();
    if (!proceed || !mounted) return;
    await notifier.toggleConnection();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationsProvider).requireValue;
    final p = context.nexa;

    final statusAsync = ref.watch(connectionNotifierProvider);
    final status = statusAsync.value;
    final failure = switch (statusAsync) {
      AsyncError(:final ConnectionFailure error) => error,
      AsyncValue(value: Disconnected(connectionFailure: final failure?)) => failure,
      _ => null,
    };
    final profile = ref.watch(activeProfileProvider).value;
    final active = ref.watch(activeProxyNotifierProvider).value;
    final running = status?.isRunning ?? false;
    final connected = status?.isConnected ?? false;
    final stats = ref.watch(statsNotifierProvider).value;
    final mode = ref.watch(ConfigOptions.serviceMode);
    final mixedPort = ref.watch(ConfigOptions.mixedPort);
    final sessionStart = ref.watch(connectionSessionStartProvider);
    // Hold-to-stop matches the original button: it applies while the core has
    // something to stop (connected, waiting, no proxies, connecting, reloading).
    final canStop =
        status is Connected ||
        status is Waiting ||
        status is NoAvailableProxies ||
        status is Connecting ||
        status is HotReloading;
    final holdToStop = ref.watch(ConfigOptions.killSwitchHoldToStop) && canStop;

    // Connected only says some server answers. The chain hop or the user's own
    // pick can still be down, and without a tested path the traffic validity
    // is unknown: claim "Protected" only when the whole path is confirmed.
    final health = ref.watch(connectionHealthProvider);
    final h = t.connection.health;
    final chainName = health?.chain?.present(t) ?? '';
    final degraded = connected && (health?.degraded ?? false);
    final hopPending = connected && (health?.hopPending ?? false);
    final protectedNow =
        connected && health != null && health.pick == HealthState.ok && health.hopState == HealthState.ok;
    final healthWarning = degraded || hopPending;
    final healthLabel = degraded
        ? (health!.pick == HealthState.failed ? h.pickDead : h.hopFailed(chain: chainName))
        : hopPending
        ? h.hopPending(chain: chainName)
        : null;

    final busy =
        status is Connecting ||
        status is Disconnecting ||
        status is HotReloading ||
        status is Waiting ||
        status is NoAvailableProxies;
    final orbState = failure != null
        ? NexaOrbState.failed
        : connected
        ? (healthWarning ? NexaOrbState.degraded : NexaOrbState.connected)
        : busy
        ? NexaOrbState.busy
        : NexaOrbState.idle;

    final heroLabel = switch (status) {
      Connected() when healthWarning => healthLabel!,
      Connected() => protectedNow ? t.nexa.connect.protected : t.connection.connected,
      Connecting() => t.connection.connecting,
      Waiting() => t.connection.waiting,
      NoAvailableProxies() => t.connection.noAvailableProxies,
      HotReloading() => t.connection.hotReloading,
      Disconnecting() => t.connection.disconnecting,
      _ when failure != null => t.connection.failed,
      _ => t.nexa.connect.notConnected,
    };
    final heroColor = failure != null
        ? p.danger
        : connected
        ? (healthWarning ? p.warn : (protectedNow ? p.accent : p.text))
        : p.text;
    final orbLabel = switch (status) {
      Connected() || Waiting() || NoAvailableProxies() || HotReloading() => t.connection.disconnect,
      Connecting() => t.nexa.connect.cancel,
      Disconnecting() => t.connection.disconnecting,
      _ when failure != null => t.connection.tapToRetry,
      _ => t.nexa.connect.connect,
    };

    final delay = active?.urlTestDelay ?? 0;
    final pingValid = ConnectionConst.isValidDelay(delay);
    final activeName = active == null || active.name.isEmpty ? null : active.displayName(t);
    final pillTitle = activeName ?? profile?.name ?? t.nexa.connect.noProfile;
    final pillSubtitle = connected
        ? [
            if (pingValid) '$delay ms',
            if (active != null && active.typeWithoutStatus.isNotEmpty) active.typeWithoutStatus,
            protectedNow ? t.connection.connected : heroLabel,
          ].join(' · ')
        : profile != null
        ? t.nexa.connect.activeProfile
        : t.nexa.connect.addProfile;

    final down = stats?.downlink.toInt() ?? 0;
    final up = stats?.uplink.toInt() ?? 0;
    final downTotal = stats?.downlinkTotal.toInt() ?? 0;
    final upTotal = stats?.uplinkTotal.toInt() ?? 0;

    return Scaffold(
      backgroundColor: p.canvas,
      body: Column(
        children: [
          NexaTopBar(
            actions: [
              NexaIconButton(
                icon: Icons.layers_outlined,
                tooltip: t.nexa.connect.profiles,
                onPressed: () => ref.read(bottomSheetsNotifierProvider.notifier).showProfilesOverview(),
              ),
              NexaIconButton(
                icon: Icons.add_rounded,
                tooltip: t.nexa.connect.addProfile,
                onPressed: () => ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(),
              ),
            ],
          ),
          Expanded(
            child: NexaDotBackground(
              child: NexaPageBody(
                maxWidth: 420,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 14),
                    Center(
                      child: NexaPowerOrb(
                        state: orbState,
                        label: orbLabel,
                        semanticLabel: orbLabel,
                        hint: holdToStop ? t.pages.killSwitch.holdToStop : null,
                        onTap: () async {
                          if (holdToStop) {
                            ref.read(inAppNotificationControllerProvider).showInfoToast(t.pages.killSwitch.stopHint);
                            return;
                          }
                          await _toggle();
                        },
                        // Hold-to-disconnect: 1,500 ms with a closing ring. A normal
                        // long press does nothing while the kill switch protects the tunnel.
                        onHold: holdToStop
                            ? () => ref.read(connectionNotifierProvider.notifier).toggleConnection()
                            : null,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      heroLabel,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 15, color: heroColor),
                    ),
                    if (healthWarning) ...[
                      const SizedBox(height: 4),
                      NexaButton(
                        label: t.nexa.connect.connectionHealth,
                        small: true,
                        variant: NexaButtonVariant.ghost,
                        icon: Icons.monitor_heart_outlined,
                        onPressed: () => ref.read(bottomSheetsNotifierProvider.notifier).showConnectionHealth(),
                      ),
                    ],
                    const SizedBox(height: 3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            connected && active != null ? active.displayName(t) : mode.present(t),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textMuted),
                          ),
                        ),
                        if (failure != null) ...[
                          const SizedBox(width: 4),
                          Semantics(
                            button: true,
                            label: t.nexa.connect.showError,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(4),
                              onTap: () =>
                                  ref.read(dialogNotifierProvider.notifier).showCustomAlertFromErr(failure.present(t)),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                child: Text(
                                  t.nexa.connect.showError,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: p.danger,
                                    fontWeight: FontWeight.w600,
                                    decoration: TextDecoration.underline,
                                    decorationColor: p.danger,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    NexaCard(
                      onTap: () => context.goNamed('servers'),
                      semanticLabel: '$pillTitle. $pillSubtitle',
                      padding: const EdgeInsetsDirectional.fromSTEB(11, 9, 9, 9),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: connected ? p.accentDim : p.surfaceMuted,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: connected ? p.accentGlow : p.border),
                            ),
                            child: Icon(
                              connected ? Icons.public_rounded : Icons.dns_outlined,
                              size: 17,
                              color: connected ? p.accent : p.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  pillTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  pillSubtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          if (pingValid) ...[
                            const SizedBox(width: 6),
                            NexaBadge(nexaFormatPing(delay), tone: delay < 150 ? NexaBadgeTone.ok : NexaBadgeTone.warn),
                          ],
                          const SizedBox(width: 4),
                          Icon(Icons.chevron_right_rounded, size: 18, color: p.textMuted),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    NexaSection(
                      icon: Icons.tune_rounded,
                      title: t.nexa.connect.connectionDetails,
                      subtitle: '${nexaFormatRate(down)} ↓ · ${nexaFormatRate(up)} ↑',
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _MetricTile(
                                icon: Icons.arrow_downward_rounded,
                                label: t.nexa.connect.download,
                                value: nexaFormatRate(down),
                                sub: '${t.nexa.connect.session}: ${nexaFormatBytes(downTotal)}',
                                active: connected,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _MetricTile(
                                icon: Icons.arrow_upward_rounded,
                                label: t.nexa.connect.upload,
                                value: nexaFormatRate(up),
                                sub: '${t.nexa.connect.session}: ${nexaFormatBytes(upTotal)}',
                                active: connected,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                          decoration: BoxDecoration(
                            color: p.inset,
                            borderRadius: BorderRadius.circular(NexaTokens.rSm),
                            border: Border.all(color: p.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _MetaCell(
                                  label: t.nexa.connect.duration,
                                  child: _SessionDurationText(start: sessionStart, running: running),
                                ),
                              ),
                              Expanded(
                                child: _MetaCell(label: t.nexa.connect.mode, value: mode.present(t)),
                              ),
                              Expanded(
                                child: _MetaCell(label: t.nexa.connect.port, value: '$mixedPort', monoValue: true),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    t.nexa.connect.connectionTests,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    t.nexa.connect.testConnectionHint,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            NexaButton(
                              label: t.nexa.connect.testConnection,
                              small: true,
                              icon: Icons.bolt_rounded,
                              onPressed: running
                                  ? () => ref.read(activeProxyNotifierProvider.notifier).urlTest('')
                                  : null,
                            ),
                          ],
                        ),
                        if (running) ...[
                          const SizedBox(height: 6),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: NexaButton(
                              label: t.nexa.connect.connectionHealth,
                              small: true,
                              variant: NexaButtonVariant.ghost,
                              icon: Icons.monitor_heart_outlined,
                              onPressed: () => ref.read(bottomSheetsNotifierProvider.notifier).showConnectionHealth(),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    NexaCard(
                      padding: const EdgeInsets.all(6),
                      child: Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          NexaButton(
                            label: t.pages.home.quickSettings,
                            small: true,
                            variant: NexaButtonVariant.ghost,
                            icon: Icons.tune_rounded,
                            onPressed: () => ref.read(bottomSheetsNotifierProvider.notifier).showQuickSettings(),
                          ),
                          NexaButton(
                            label: t.pages.networkCheck.title,
                            small: true,
                            variant: NexaButtonVariant.ghost,
                            icon: Icons.wifi_tethering_rounded,
                            onPressed: () => context.goNamed('networkCheck'),
                          ),
                          NexaButton(
                            label: t.pages.leakTest.title,
                            small: true,
                            variant: NexaButtonVariant.ghost,
                            icon: Icons.water_drop_outlined,
                            onPressed: () => context.goNamed('leakTest'),
                          ),
                          if (running)
                            NexaButton(
                              label: t.pages.connections.title,
                              small: true,
                              variant: NexaButtonVariant.ghost,
                              icon: Icons.swap_vert_rounded,
                              onPressed: () => context.goNamed('connections'),
                            ),
                        ],
                      ),
                    ),
                    if (profile == null) ...[
                      const SizedBox(height: 10),
                      NexaCard(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    t.nexa.connect.noProfile,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    t.nexa.providers.importHint,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            NexaButton(
                              label: t.nexa.connect.addProfile,
                              small: true,
                              variant: NexaButtonVariant.accent,
                              icon: Icons.add_rounded,
                              onPressed: () => ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
    required this.active,
  });

  final IconData icon;
  final String label;
  final String value;
  final String sub;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: p.inset,
        borderRadius: BorderRadius.circular(NexaTokens.rSm),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 11, color: active ? p.accent : p.textMuted),
              const SizedBox(width: 4),
              Text(
                label.toUpperCase(),
                style: text.labelSmall?.copyWith(color: p.textMuted, letterSpacing: 0.4, fontSize: 9.5),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: NexaTokens.mono(text.titleSmall?.copyWith(fontWeight: FontWeight.w700, fontSize: 13)),
            ),
          ),
          const SizedBox(height: 1),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: NexaTokens.mono(text.bodySmall?.copyWith(color: p.textMuted, fontSize: 10.5)),
          ),
        ],
      ),
    );
  }
}

class _MetaCell extends StatelessWidget {
  const _MetaCell({required this.label, this.value, this.child, this.monoValue = false})
    : assert(value != null || child != null);

  final String label;
  final String? value;
  final Widget? child;
  final bool monoValue;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final text = Theme.of(context).textTheme;
    final valueStyle = text.labelMedium?.copyWith(
      color: p.text,
      fontWeight: FontWeight.w600,
      fontSize: 11.5,
      fontFeatures: monoValue ? const [FontFeature.tabularFigures()] : null,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.bodySmall?.copyWith(color: p.textMuted, fontSize: 10.5),
        ),
        const SizedBox(height: 2),
        child ??
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value!, maxLines: 1, style: valueStyle),
            ),
      ],
    );
  }
}

/// The session time. Kept out of the page's build so only this small text
/// repaints every second; the start time lives in the app-level session
/// provider, so leaving and opening the Connect page keeps the same duration.
/// A connection with no known start (app restarted while it was up) shows a
/// dash, never a time counted from when the page opened.
class _SessionDurationText extends ConsumerStatefulWidget {
  const _SessionDurationText({required this.start, required this.running});

  final DateTime? start;
  final bool running;

  @override
  ConsumerState<_SessionDurationText> createState() => _SessionDurationTextState();
}

class _SessionDurationTextState extends ConsumerState<_SessionDurationText> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant _SessionDurationText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.start == null) != (widget.start == null) || oldWidget.running != widget.running) _syncTicker();
  }

  void _syncTicker() {
    _ticker?.cancel();
    _ticker = null;
    if (widget.start != null && widget.running) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.start;
    final text = start != null
        ? nexaFormatDuration(ref.read(nexaNowProvider)().difference(start))
        : widget.running
        ? '—'
        : nexaFormatDuration(Duration.zero);
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: context.nexa.text,
      fontWeight: FontWeight.w600,
      fontSize: 11.5,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(text, maxLines: 1, style: style),
    );
  }
}
