import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The advanced menu of the settings: tools that analyse the user's network.
class AdvancedPage extends ConsumerWidget {
  const AdvancedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    return NexaSubpageScaffold(
      title: t.pages.settings.advanced.title,
      body: NexaPageBody(
        maxWidth: 560,
        child: NexaListGroup(
          padding: const EdgeInsets.symmetric(vertical: 6),
          children: [
            ListTile(
              leading: const Icon(Icons.troubleshoot_rounded),
              title: Text(t.pages.filternet.title),
              subtitle: Text(t.pages.filternet.entrySubtitle),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.goNamed('filternet'),
            ),
          ],
        ),
      ),
    );
  }
}
