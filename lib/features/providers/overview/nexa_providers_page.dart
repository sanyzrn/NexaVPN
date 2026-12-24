import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/widget/nexa/nexa_top_bar.dart';
import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Provider settings. The built-in engine is the only provider that connects
/// today; it runs the user's own profiles and subscriptions without an account.
///
/// Windscribe and Firefox are shown as optional, future integrations. This
/// build has no sign-in for them, so their controls stay disabled and nothing
/// here claims they work. Psiphon and WARP remain the free hops of the built-in
/// engine and link to the existing chain settings.
class NexaProvidersPage extends ConsumerWidget {
  const NexaProvidersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final p = context.nexa;
    final profile = ref.watch(activeProfileProvider).value;
    final psiphonConsent = ref.watch(Preferences.psiphonConsentGiven);
    final warpConsent = ref.watch(Preferences.warpConsentGiven);
    final chain = ref.watch(ConfigOptions.chainStatus);

    return Scaffold(
      backgroundColor: p.canvas,
      body: Column(
        children: [
          NexaTopBar(title: t.nexa.providers.title, showBack: true),
          Expanded(
            child: NexaPageBody(
              maxWidth: 560,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NexaCard(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: p.accentDim,
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(color: p.accentGlow),
                              ),
                              child: Icon(Icons.shield_rounded, size: 17, color: p.accent),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          t.nexa.providers.builtIn,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const NexaBadge('sing-box', tone: NexaBadgeTone.info),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    t.nexa.providers.builtInDetail,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                          decoration: BoxDecoration(
                            color: p.inset,
                            borderRadius: BorderRadius.circular(NexaTokens.rSm),
                            border: Border.all(color: p.border),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.layers_outlined, size: 15, color: p.textSecondary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      t.nexa.providers.activeProfile,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.labelSmall?.copyWith(color: p.textMuted, letterSpacing: 0.3),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      profile?.name ?? t.nexa.providers.noProfile,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                              if (profile != null)
                                const NexaBadge('OK', tone: NexaBadgeTone.ok)
                              else
                                NexaBadge(t.nexa.providers.noProfile, tone: NexaBadgeTone.muted),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: NexaButton(
                                label: t.nexa.providers.addProfile,
                                variant: NexaButtonVariant.accent,
                                icon: Icons.add_rounded,
                                small: true,
                                onPressed: () => ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: NexaButton(
                                label: t.nexa.providers.manageProfiles,
                                icon: Icons.view_list_rounded,
                                small: true,
                                onPressed: () => context.goNamed('profiles'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Text(
                          t.nexa.providers.importHint,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  NexaCard(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        NexaSectionLabel(
                          t.nexa.settings.freeProviders,
                          trailing: NexaBadge(
                            chain.key,
                            tone: chain == ChainStatus.off ? NexaBadgeTone.muted : NexaBadgeTone.ok,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          t.nexa.settings.freeProvidersSummary,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            NexaBadge(
                              'Psiphon',
                              tone: psiphonConsent ? NexaBadgeTone.ok : NexaBadgeTone.muted,
                              icon: Icons.public_rounded,
                            ),
                            NexaBadge(
                              'WARP',
                              tone: warpConsent ? NexaBadgeTone.ok : NexaBadgeTone.muted,
                              icon: Icons.cloud_outlined,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        NexaButton(
                          label: t.nexa.settings.freeProviders,
                          small: true,
                          variant: NexaButtonVariant.ghost,
                          icon: Icons.webhook_rounded,
                          onPressed: () {
                            if (profile == null) {
                              ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile();
                            } else {
                              context.go(context.namedLocation('chainOptions'));
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        NexaSectionLabel(t.nexa.providers.optional),
                        const SizedBox(height: 5),
                        Text(
                          t.nexa.providers.optionalHint,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  _OptionalProviderCard(
                    icon: Icons.shield_outlined,
                    title: t.nexa.providers.windscribe,
                    detail: t.nexa.providers.windscribeDetail,
                    badge: t.nexa.providers.notAvailable,
                  ),
                  const SizedBox(height: 8),
                  _OptionalProviderCard(
                    icon: Icons.travel_explore_rounded,
                    title: t.nexa.providers.firefox,
                    detail: t.nexa.providers.firefoxDetail,
                    badge: t.nexa.providers.planned,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lock_outline_rounded, size: 13, color: p.textMuted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${t.nexa.providers.noAuth}. ${t.nexa.providers.localOnly}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textMuted, fontSize: 11),
                        ),
                      ),
                    ],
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

class _OptionalProviderCard extends StatelessWidget {
  const _OptionalProviderCard({required this.icon, required this.title, required this.detail, required this.badge});

  final IconData icon;
  final String title;
  final String detail;
  final String badge;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    return NexaCard(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 8, 10),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.surfaceMuted,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: p.border),
            ),
            child: Icon(icon, size: 16, color: p.textSecondary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  detail,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              NexaBadge(badge),
              const SizedBox(height: 4),
              // Off and disabled: no sign-in exists in this build.
              const NexaSwitch(value: false, onChanged: null),
            ],
          ),
        ],
      ),
    );
  }
}
