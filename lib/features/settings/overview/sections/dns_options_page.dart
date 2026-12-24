import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/widget/preference_tile.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class DnsOptionsPage extends HookConsumerWidget {
  const DnsOptionsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    return NexaSubpageScaffold(
      title: t.pages.settings.dns.title,
      body: NexaPageBody(
        maxWidth: 560,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NexaListGroup(
              padding: const EdgeInsets.symmetric(vertical: 6),
              children: [
                ValuePreferenceWidget(
                  value: ref.watch(ConfigOptions.remoteDnsAddress),
                  icon: Icons.vpn_lock_rounded,
                  preferences: ref.watch(ConfigOptions.remoteDnsAddress.notifier),
                  title: t.pages.settings.dns.remoteDns,
                ),
                ChoicePreferenceWidget(
                  selected: ref.watch(ConfigOptions.remoteDnsDomainStrategy),
                  preferences: ref.watch(ConfigOptions.remoteDnsDomainStrategy.notifier),
                  choices: DomainStrategy.values,
                  title: t.pages.settings.dns.remoteDnsDomainStrategy,
                  icon: Icons.sync_alt_rounded,
                  presentChoice: (value) => value.present(t),
                ),
                SwitchListTile.adaptive(
                  title: Text(t.pages.settings.dns.enableFakeDns),
                  secondary: const Icon(Icons.private_connectivity_rounded),
                  value: ref.watch(ConfigOptions.enableFakeDns),
                  onChanged: ref.read(ConfigOptions.enableFakeDns.notifier).update,
                ),
              ],
            ),
            const SizedBox(height: 10),
            NexaListGroup(
              padding: const EdgeInsets.symmetric(vertical: 6),
              children: [
                ValuePreferenceWidget(
                  title: t.pages.settings.dns.directDns,
                  icon: Icons.public_rounded,
                  value: ref.watch(ConfigOptions.directDnsAddress),
                  preferences: ref.watch(ConfigOptions.directDnsAddress.notifier),
                ),
                ChoicePreferenceWidget(
                  selected: ref.watch(ConfigOptions.directDnsDomainStrategy),
                  preferences: ref.watch(ConfigOptions.directDnsDomainStrategy.notifier),
                  choices: DomainStrategy.values,
                  title: t.pages.settings.dns.directDnsDomainStrategy,
                  icon: Icons.sync_alt_rounded,
                  presentChoice: (value) => value.present(t),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
