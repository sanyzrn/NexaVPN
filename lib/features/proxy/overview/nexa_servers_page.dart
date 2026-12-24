import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/utils/nexa_format.dart';
import 'package:hiddify/core/widget/nexa/nexa_top_bar.dart';
import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/overview/sections/auto_select_page.dart' show DefaultProxyIcon;
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

enum _ServerSort { all, fastest, favorites }

/// The redesigned Servers screen. It lists the proxies the running core sent
/// for the active profile (or the selected routing-rule group), searches and
/// sorts them, remembers favorites locally, and changes the active proxy through
/// [ProxiesOverviewNotifier.changeProxy]. Smart connect changes the core's auto
/// ranking goal through [MainOutboundsNotifier.chooseAutoMode].
class NexaServersPage extends ConsumerStatefulWidget {
  const NexaServersPage({super.key});

  @override
  ConsumerState<NexaServersPage> createState() => _NexaServersPageState();
}

class _NexaServersPageState extends ConsumerState<NexaServersPage> {
  final _search = TextEditingController();
  String _query = '';
  _ServerSort _sort = _ServerSort.all;

  /// True from the moment the active profile changes until the core sends the
  /// new profile's list. The old group is hidden meanwhile, never shown under
  /// the new profile with stale names or pings.
  bool _awaitingProfileList = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final dialogs = ref.read(dialogNotifierProvider.notifier);
    if (ref.read(activeProfileProvider).value == null) {
      await dialogs.showNoActiveProfile();
      if (!mounted) return;
      await ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile();
      return;
    }
    if (await dialogs.showExperimentalFeatureNotice() && mounted) {
      await ref.read(connectionNotifierProvider.notifier).toggleConnection();
    }
  }

  Future<void> _toggleFavorite(String tag) async {
    final current = ref.read(Preferences.nexaFavoriteServers);
    final next = current.contains(tag) ? current.where((element) => element != tag).toList() : [...current, tag];
    await ref.read(Preferences.nexaFavoriteServers.notifier).update(next);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationsProvider).requireValue;
    final p = context.nexa;
    final running = ref.watch(serviceRunningProvider);
    final proxies = ref.watch(proxiesOverviewNotifierProvider);
    final favorites = ref.watch(Preferences.nexaFavoriteServers);

    // A new profile has different servers. Drop the search and sort, and hide
    // the old group until the core sends the new profile's list, so no old
    // name or ping is ever shown under the new profile.
    ref.listen(activeProfileProvider.select((value) => value.value?.id), (previous, next) {
      // Only a real switch: the first profile load (null to an id) is not one.
      if (previous == null || previous == next) return;
      _search.clear();
      setState(() {
        _query = '';
        _sort = _ServerSort.all;
        _awaitingProfileList = true;
      });
    });
    ref.listen(proxiesOverviewNotifierProvider, (_, next) {
      if (_awaitingProfileList && next.hasValue) {
        setState(() => _awaitingProfileList = false);
      }
    });

    return Scaffold(
      backgroundColor: p.canvas,
      body: Column(
        children: [
          const NexaTopBar(),
          Expanded(
            child: !running
                ? NexaEmptyState(
                    icon: Icons.public_off_rounded,
                    title: t.nexa.servers.connectFirst,
                    message: t.nexa.servers.connectFirstHint,
                    action: NexaButton(
                      label: t.nexa.servers.connect,
                      variant: NexaButtonVariant.accent,
                      icon: Icons.power_settings_new_rounded,
                      onPressed: _connect,
                    ),
                  )
                : proxies.when(
                    loading: () => Center(child: CircularProgressIndicator(strokeWidth: 2, color: p.accent)),
                    error: (_, _) => NexaEmptyState(
                      icon: Icons.error_outline_rounded,
                      tone: NexaBadgeTone.danger,
                      title: t.pages.proxies.loadFailed,
                      action: NexaButton(
                        label: t.connection.tapToRetry,
                        icon: Icons.refresh_rounded,
                        onPressed: () => ref.invalidate(proxiesOverviewNotifierProvider),
                      ),
                    ),
                    data: (group) {
                      if (_awaitingProfileList) {
                        return Center(child: CircularProgressIndicator(strokeWidth: 2, color: p.accent));
                      }
                      if (group == null) {
                        return NexaEmptyState(
                          icon: Icons.dns_outlined,
                          title: t.nexa.servers.empty,
                          message: t.nexa.servers.connectFirstHint,
                          action: NexaButton(
                            label: t.nexa.servers.refresh,
                            icon: Icons.refresh_rounded,
                            onPressed: () => ref.invalidate(proxiesOverviewNotifierProvider),
                          ),
                        );
                      }
                      return _ServersBody(
                        group: group,
                        sort: _sort,
                        query: _query,
                        favorites: favorites,
                        searchController: _search,
                        onQueryChanged: (value) => setState(() => _query = value),
                        onSortChanged: (value) => setState(() => _sort = value),
                        onToggleFavorite: _toggleFavorite,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ServersBody extends ConsumerWidget {
  const _ServersBody({
    required this.group,
    required this.sort,
    required this.query,
    required this.favorites,
    required this.searchController,
    required this.onQueryChanged,
    required this.onSortChanged,
    required this.onToggleFavorite,
  });

  final OutboundGroup group;
  final _ServerSort sort;
  final String query;
  final List<String> favorites;
  final TextEditingController searchController;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<_ServerSort> onSortChanged;
  final ValueChanged<String> onToggleFavorite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final p = context.nexa;
    final notifier = ref.read(proxiesOverviewNotifierProvider.notifier);
    final goal = ref.watch(ConfigOptions.defaultProxy);
    final active = ref.watch(activeProxyNotifierProvider).value;
    final groups = notifier.groups;

    final all = group.items.where((item) => !item.isGroup).toList();
    final q = query.trim().toLowerCase();
    bool matches(OutboundInfo item) =>
        q.isEmpty || item.name.toLowerCase().contains(q) || item.typeWithoutStatus.toLowerCase().contains(q);
    var listed = all.where(matches).toList();
    // Default order (All), and the tie-break order for the other views, is A–Z.
    listed.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    if (sort == _ServerSort.favorites) listed = listed.where((item) => favorites.contains(item.tag)).toList();
    if (sort == _ServerSort.fastest) {
      listed.sort((a, b) {
        final ad = ConnectionConst.isValidDelay(a.urlTestDelay) ? a.urlTestDelay : null;
        final bd = ConnectionConst.isValidDelay(b.urlTestDelay) ? b.urlTestDelay : null;
        if (ad == null && bd == null) return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        if (ad == null) return 1;
        if (bd == null) return -1;
        return ad.compareTo(bd);
      });
    }

    return NexaPageBody(
      maxWidth: 560,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(t.nexa.servers.title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 1),
                    Text(
                      '${listed.length} / ${all.length} · ${group.tag.isNotEmpty ? group.tag : t.nexa.servers.group}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              NexaButton(
                label: t.nexa.servers.refresh,
                small: true,
                icon: Icons.refresh_rounded,
                onPressed: group.keepTopPicking ? null : () => notifier.urlTest(group.tag),
              ),
            ],
          ),
          const SizedBox(height: 10),
          NexaSection(
            icon: Icons.auto_awesome_rounded,
            title: t.nexa.servers.autoSelect,
            subtitle: goal.present(t),
            children: [
              Text(
                t.nexa.servers.autoSelectHint,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textSecondary),
              ),
              const SizedBox(height: 6),
              for (final mode in DefaultProxy.values)
                _GoalRow(
                  mode: mode,
                  selected: mode == goal,
                  onTap: () => ref.read(mainOutboundsNotifierProvider.notifier).chooseAutoMode(mode),
                ),
            ],
          ),
          const SizedBox(height: 10),
          NexaSearchField(
            hint: t.nexa.servers.search,
            controller: searchController,
            clearLabel: t.common.clear,
            onChanged: onQueryChanged,
          ),
          const SizedBox(height: 8),
          NexaSegmented<_ServerSort>(
            semanticLabel: t.nexa.servers.title,
            selected: sort,
            onChanged: onSortChanged,
            segments: [
              NexaSegment(_ServerSort.all, t.nexa.servers.all),
              NexaSegment(_ServerSort.fastest, t.nexa.servers.fastest),
              NexaSegment(_ServerSort.favorites, t.nexa.servers.favorites),
            ],
          ),
          if (groups.length > 1) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final g in groups)
                  NexaButton(
                    small: true,
                    label: g.tag == groups.first.tag
                        ? t.pages.proxies.mainGroup
                        : (g.tag.isEmpty ? t.nexa.servers.group : g.tag),
                    variant: g.tag == group.tag ? NexaButtonVariant.accent : NexaButtonVariant.secondary,
                    onPressed: g.tag == group.tag ? null : () => notifier.showGroup(g.tag),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          if (listed.isEmpty)
            NexaCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    sort == _ServerSort.favorites ? Icons.star_border_rounded : Icons.search_off_rounded,
                    size: 22,
                    color: p.textMuted,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    sort == _ServerSort.favorites && q.isEmpty ? t.nexa.servers.noFavorites : t.nexa.servers.noResults,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textMuted),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (final item in listed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: _ServerRow(
                      key: ValueKey('server-${item.tag}'),
                      item: item,
                      selected: group.selected == item.tag,
                      active: active?.tag == item.tag,
                      favorite: favorites.contains(item.tag),
                      onTap: () => notifier.changeProxy(group.tag, item.tag),
                      onToggleFavorite: () => onToggleFavorite(item.tag),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _GoalRow extends ConsumerWidget {
  const _GoalRow({required this.mode, required this.selected, required this.onTap});

  final DefaultProxy mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final p = context.nexa;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(NexaTokens.rSm));
    return Semantics(
      button: true,
      selected: selected,
      label: '${mode.present(t)}. ${mode.describe(t)}',
      child: Material(
        color: selected ? p.accentDim : Colors.transparent,
        shape: shape,
        child: InkWell(
          onTap: selected ? null : onTap,
          customBorder: shape,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  Icon(mode.icon, size: 15, color: selected ? p.accent : p.textSecondary),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          mode.present(t),
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: selected ? p.accent : p.text,
                          ),
                        ),
                        Text(
                          mode.describe(t),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textSecondary, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  if (selected) ...[const SizedBox(width: 6), Icon(Icons.check_rounded, size: 16, color: p.accent)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ServerRow extends ConsumerWidget {
  const _ServerRow({
    super.key,
    required this.item,
    required this.selected,
    required this.active,
    required this.favorite,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final OutboundInfo item;
  final bool selected;
  final bool active;
  final bool favorite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final p = context.nexa;
    final text = Theme.of(context).textTheme;
    final delay = item.urlTestDelay;
    final pingValid = ConnectionConst.isValidDelay(delay);
    final pingTone = !pingValid
        ? NexaBadgeTone.muted
        : delay < 150
        ? NexaBadgeTone.ok
        : delay < 400
        ? NexaBadgeTone.warn
        : NexaBadgeTone.danger;
    final type = item.typeWithoutStatus;
    return Semantics(
      button: true,
      selected: selected,
      label: '${item.name}${type.isEmpty ? '' : ', $type'}, ${pingValid ? '$delay ms' : t.nexa.servers.pingUnknown}',
      child: AnimatedContainer(
        duration: NexaTokens.motion(context, NexaTokens.fast),
        curve: NexaTokens.easeOut,
        decoration: BoxDecoration(
          color: selected ? p.surfaceMuted : p.surface,
          borderRadius: BorderRadius.circular(NexaTokens.rMd),
          border: Border.all(color: selected ? p.accentGlow : p.border),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(NexaTokens.rMd),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 4, 8),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? p.accentDim : p.inset,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: selected ? p.accentGlow : p.border),
                    ),
                    child: Icon(
                      selected ? Icons.check_rounded : Icons.dns_outlined,
                      size: 15,
                      color: selected ? p.accent : p.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall?.copyWith(
                                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (active) ...[
                              const SizedBox(width: 6),
                              NexaBadge(t.nexa.servers.live, tone: NexaBadgeTone.ok),
                            ],
                          ],
                        ),
                        const SizedBox(height: 1),
                        Row(
                          children: [
                            if (type.isNotEmpty)
                              Flexible(
                                child: Text(
                                  type,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodySmall?.copyWith(color: p.textSecondary, fontSize: 11),
                                ),
                              ),
                            if (!pingValid && item.resting) ...[
                              const SizedBox(width: 6),
                              Text(
                                '· ${item.status.name.toLowerCase()}',
                                style: text.bodySmall?.copyWith(color: p.textMuted, fontSize: 11),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Tooltip(
                    message: pingValid ? '$delay ms' : t.nexa.servers.pingUnknown,
                    excludeFromSemantics: true,
                    child: NexaBadge(pingValid ? nexaFormatPing(delay) : '—', tone: pingTone),
                  ),
                  NexaIconButton(
                    icon: favorite ? Icons.star_rounded : Icons.star_border_rounded,
                    tooltip: favorite ? t.nexa.servers.unfavorite : t.nexa.servers.favorite,
                    selected: favorite,
                    color: favorite ? p.warn : p.textMuted,
                    size: 30,
                    iconSize: 16,
                    onPressed: onToggleFavorite,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
