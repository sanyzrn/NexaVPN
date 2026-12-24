import 'package:go_router/go_router.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/localization/locale_preferences.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/core/theme/theme_preferences.dart';
import 'package:hiddify/core/widget/nexa/nexa_top_bar.dart';
import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_controls.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/notifier/config_option/config_option_notifier.dart';
import 'package:hiddify/features/settings/notifier/reset_tunnel/reset_tunnel_notifier.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The redesigned Settings screen: compact collapsible groups that link to the
/// existing, fully featured settings pages and expose a few common switches
/// directly (theme, language, kill switch). No capability was removed.
class NexaSettingsPage extends ConsumerWidget {
  const NexaSettingsPage({super.key});

  Future<bool> _confirm(WidgetRef ref, String title, String message) {
    return ref.read(dialogNotifierProvider.notifier).showConfirmation(title: title, message: message);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final p = context.nexa;
    final mode = ref.watch(themePreferencesProvider);
    final locale = ref.watch(localePreferencesProvider);
    final profile = ref.watch(activeProfileProvider).value;
    final killSwitch = ref.watch(ConfigOptions.killSwitch);
    final version = ref.watch(appInfoProvider).value?.presentVersion;
    final goal = ref.watch(ConfigOptions.defaultProxy);
    final selectedTheme = mode == AppThemeMode.black ? AppThemeMode.dark : mode;
    final options = t.pages.settings.options;
    final optionsNotifier = ref.read(configOptionNotifierProvider.notifier);
    // The kill switch turns a proxy mode into VPN mode; its switch must go
    // through the shared controls so the warning, mode change, platform sync
    // and firewall release all still happen.
    Future<void> toggleKillSwitch(bool value) => setKillSwitch(ref, value);
    final core = ref.watch(hiddifyCoreServiceProvider);
    final hasVpnProfile = (PlatformUtils.isIOS || PlatformUtils.isMacOS) && core.core.hasVpnProfile;

    return Scaffold(
      backgroundColor: p.canvas,
      body: Column(
        children: [
          const NexaTopBar(),
          Expanded(
            child: NexaPageBody(
              maxWidth: 560,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(t.nexa.settings.title, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 10),
                  NexaSection(
                    icon: Icons.tune_rounded,
                    title: t.nexa.settings.connection,
                    subtitle: t.nexa.settings.connectionSummary,
                    initiallyExpanded: true,
                    children: [
                      NexaNavTile(
                        icon: Icons.settings_outlined,
                        title: t.nexa.settings.general,
                        subtitle: t.nexa.settings.generalSummary,
                        onTap: () => context.go(context.namedLocation('general')),
                      ),
                      NexaNavTile(
                        icon: Icons.input_rounded,
                        title: t.nexa.settings.inbound,
                        subtitle: t.nexa.settings.inboundSummary,
                        onTap: () => context.go(context.namedLocation('inboundOptions')),
                      ),
                      NexaNavTile(
                        icon: Icons.route_rounded,
                        title: t.nexa.settings.routing,
                        subtitle: t.nexa.settings.routingSummary,
                        onTap: () => context.go(context.namedLocation('routingOptions')),
                      ),
                      NexaNavTile(
                        icon: Icons.dns_rounded,
                        title: t.nexa.settings.dns,
                        subtitle: t.nexa.settings.dnsSummary,
                        onTap: () => context.go(context.namedLocation('dnsOptions')),
                      ),
                      NexaNavTile(
                        icon: Icons.content_cut_rounded,
                        title: t.nexa.settings.tlsTricks,
                        subtitle: t.nexa.settings.tlsTricksSummary,
                        onTap: () => context.go(context.namedLocation('tlsTricks')),
                      ),
                      NexaNavTile(
                        icon: Icons.auto_awesome_rounded,
                        title: t.nexa.settings.autoSelect,
                        subtitle: '${t.nexa.settings.autoSelectSummary} · ${goal.present(t)}',
                        onTap: () => context.go(context.namedLocation('autoSelect')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  NexaSection(
                    icon: Icons.shield_outlined,
                    title: t.nexa.settings.privacy,
                    subtitle: t.nexa.settings.privacySummary,
                    initiallyExpanded: true,
                    children: [
                      NexaNavTile(
                        icon: Icons.lock_outline_rounded,
                        title: t.nexa.settings.killSwitch,
                        subtitle: t.nexa.settings.killSwitchHint,
                        showChevron: false,
                        trailing: NexaSwitch(
                          value: killSwitch,
                          semanticLabel: t.nexa.settings.killSwitch,
                          onChanged: toggleKillSwitch,
                        ),
                        onTap: () => context.go(context.namedLocation('killSwitchOptions')),
                      ),
                      NexaNavTile(
                        icon: Icons.call_split_rounded,
                        title: t.nexa.settings.splitTunneling,
                        subtitle: t.nexa.settings.splitTunnelingSummary,
                        onTap: () => context.goNamed('appList'),
                      ),
                      NexaNavTile(
                        icon: Icons.webhook_rounded,
                        title: t.nexa.settings.freeProviders,
                        subtitle: t.nexa.settings.freeProvidersSummary,
                        onTap: () {
                          if (ref.read(hasAnyProfileProvider).value == false) {
                            ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile();
                          } else {
                            context.go(context.namedLocation('chainOptions'));
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  NexaSection(
                    icon: Icons.layers_outlined,
                    title: t.nexa.settings.profiles,
                    subtitle: profile?.name ?? t.nexa.settings.profilesSummary,
                    children: [
                      NexaNavTile(
                        icon: Icons.view_list_rounded,
                        title: t.nexa.settings.profiles,
                        subtitle: profile?.name ?? t.nexa.providers.noProfile,
                        onTap: () => context.goNamed('profiles'),
                      ),
                      NexaNavTile(
                        icon: Icons.add_rounded,
                        title: t.nexa.providers.addProfile,
                        subtitle: t.nexa.providers.importHint,
                        onTap: () => ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(),
                      ),
                      NexaNavTile(
                        icon: Icons.badge_outlined,
                        title: t.nexa.settings.subscription,
                        subtitle: t.nexa.settings.subscriptionSummary,
                        onTap: () => context.go(context.namedLocation('subscriptionOptions')),
                      ),
                      NexaNavTile(
                        icon: Icons.hub_outlined,
                        title: t.nexa.settings.providers,
                        subtitle: t.nexa.settings.providersSummary,
                        onTap: () => context.goNamed('providers'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  NexaSection(
                    icon: Icons.palette_outlined,
                    title: t.nexa.settings.appearance,
                    subtitle: t.nexa.settings.appearanceSummary,
                    children: [
                      Text(
                        t.nexa.settings.theme,
                        style: Theme.of(
                          context,
                        ).textTheme.labelSmall?.copyWith(color: p.textSecondary, letterSpacing: 0.2),
                      ),
                      const SizedBox(height: 5),
                      NexaSegmented<AppThemeMode>(
                        semanticLabel: t.nexa.settings.theme,
                        selected: selectedTheme,
                        onChanged: (value) => ref.read(themePreferencesProvider.notifier).changeThemeMode(value),
                        segments: [
                          NexaSegment(AppThemeMode.system, t.nexa.settings.system, icon: Icons.brightness_auto_rounded),
                          NexaSegment(AppThemeMode.light, t.nexa.settings.light, icon: Icons.light_mode_rounded),
                          NexaSegment(AppThemeMode.dark, t.nexa.settings.dark, icon: Icons.dark_mode_rounded),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        t.nexa.settings.language,
                        style: Theme.of(
                          context,
                        ).textTheme.labelSmall?.copyWith(color: p.textSecondary, letterSpacing: 0.2),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Expanded(
                            child: NexaButton(
                              label: 'English',
                              small: true,
                              expand: true,
                              icon: Icons.translate_rounded,
                              variant: locale == AppLocale.en ? NexaButtonVariant.accent : NexaButtonVariant.secondary,
                              onPressed: () => ref.read(localePreferencesProvider.notifier).changeLocale(AppLocale.en),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: NexaButton(
                              label: 'فارسی',
                              small: true,
                              expand: true,
                              icon: Icons.translate_rounded,
                              variant: locale == AppLocale.fa ? NexaButtonVariant.accent : NexaButtonVariant.secondary,
                              onPressed: () => ref.read(localePreferencesProvider.notifier).changeLocale(AppLocale.fa),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      NexaNavTile(
                        icon: Icons.language_rounded,
                        title: t.nexa.settings.languageMore,
                        subtitle: locale.name,
                        onTap: () => context.go(context.namedLocation('general')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  NexaSection(
                    icon: Icons.monitor_heart_outlined,
                    title: t.nexa.settings.diagnostics,
                    subtitle: t.nexa.settings.diagnosticsSummary,
                    children: [
                      NexaNavTile(
                        icon: Icons.terminal_rounded,
                        title: t.nexa.settings.logs,
                        subtitle: t.nexa.settings.logsSummary,
                        onTap: () => context.goNamed('logs'),
                      ),
                      NexaNavTile(
                        icon: Icons.construction_rounded,
                        title: t.nexa.settings.advanced,
                        subtitle: t.nexa.settings.advancedSummary,
                        onTap: () => context.go(context.namedLocation('advanced')),
                      ),
                      if (hasVpnProfile)
                        NexaNavTile(
                          icon: Icons.autorenew_rounded,
                          title: t.pages.settings.resetTunnel,
                          onTap: () => ref.read(resetTunnelNotifierProvider.notifier).run(),
                        ),
                      const Divider(height: 16),
                      Text(
                        t.nexa.settings.options,
                        style: Theme.of(
                          context,
                        ).textTheme.labelSmall?.copyWith(color: p.textSecondary, letterSpacing: 0.2),
                      ),
                      const SizedBox(height: 8),
                      // Import, export and reset keep the original options' menu:
                      // anonymous exports, the full export (with private values,
                      // confirmed first), and reset (confirmed first).
                      Row(
                        children: [
                          Expanded(
                            child: MenuAnchor(
                              menuChildren: [
                                MenuItemButton(
                                  leadingIcon: const Icon(Icons.content_paste_go_rounded, size: 18),
                                  onPressed: () async {
                                    final ok = await _confirm(
                                      ref,
                                      t.common.msg.import.confirm,
                                      t.dialogs.confirmation.settings.import.msg,
                                    );
                                    if (ok) await optionsNotifier.importFromClipboard();
                                  },
                                  child: Text(options.import.clipboard),
                                ),
                                MenuItemButton(
                                  leadingIcon: const Icon(Icons.file_open_outlined, size: 18),
                                  onPressed: () async {
                                    final ok = await _confirm(
                                      ref,
                                      t.common.msg.import.confirm,
                                      t.dialogs.confirmation.settings.import.msg,
                                    );
                                    if (ok) await optionsNotifier.importFromJsonFile();
                                  },
                                  child: Text(options.import.file),
                                ),
                              ],
                              builder: (context, controller, _) => NexaButton(
                                small: true,
                                expand: true,
                                icon: Icons.download_rounded,
                                label: t.common.import,
                                trailing: Icon(Icons.arrow_drop_down_rounded, size: 16, color: p.textSecondary),
                                onPressed: () => controller.isOpen ? controller.close() : controller.open(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: MenuAnchor(
                              menuChildren: [
                                MenuItemButton(
                                  leadingIcon: const Icon(Icons.content_copy_rounded, size: 18),
                                  onPressed: optionsNotifier.exportJsonClipboard,
                                  child: Text(options.export.anonymousToClipboard),
                                ),
                                MenuItemButton(
                                  leadingIcon: const Icon(Icons.file_download_outlined, size: 18),
                                  onPressed: optionsNotifier.exportJsonFile,
                                  child: Text(options.export.anonymousToFile),
                                ),
                                const PopupMenuDivider(),
                                MenuItemButton(
                                  leadingIcon: const Icon(Icons.copy_all_rounded, size: 18),
                                  onPressed: () async {
                                    final ok = await _confirm(
                                      ref,
                                      t.common.msg.import.confirm,
                                      t.nexa.settings.exportAllConfirmMsg,
                                    );
                                    if (ok) await optionsNotifier.exportJsonClipboard(excludePrivate: false);
                                  },
                                  child: Text(options.export.allToClipboard),
                                ),
                                MenuItemButton(
                                  leadingIcon: const Icon(Icons.save_alt_rounded, size: 18),
                                  onPressed: () async {
                                    final ok = await _confirm(
                                      ref,
                                      t.common.msg.import.confirm,
                                      t.nexa.settings.exportAllConfirmMsg,
                                    );
                                    if (ok) await optionsNotifier.exportJsonFile(excludePrivate: false);
                                  },
                                  child: Text(options.export.allToFile),
                                ),
                              ],
                              builder: (context, controller, _) => NexaButton(
                                small: true,
                                expand: true,
                                icon: Icons.upload_rounded,
                                label: t.common.export,
                                trailing: Icon(Icons.arrow_drop_down_rounded, size: 16, color: p.textSecondary),
                                onPressed: () => controller.isOpen ? controller.close() : controller.open(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          NexaButton(
                            small: true,
                            variant: NexaButtonVariant.danger,
                            icon: Icons.restart_alt_rounded,
                            label: t.common.reset,
                            onPressed: () async {
                              final ok = await _confirm(ref, options.reset, t.nexa.settings.resetConfirmMsg);
                              if (ok) await optionsNotifier.resetOption();
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  NexaCard(
                    padding: EdgeInsets.zero,
                    child: NexaNavTile(
                      icon: Icons.info_outline_rounded,
                      title: t.nexa.settings.about,
                      subtitle: version == null ? t.nexa.settings.aboutSummary : 'NexaVPN $version',
                      onTap: () => context.go(context.namedLocation('about')),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text(
                      ['NexaVPN${version == null ? '' : ' $version'}', if (profile != null) profile.name].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: NexaTokens.mono(
                        Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textMuted, fontSize: 10.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
