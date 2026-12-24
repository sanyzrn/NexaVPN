import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_update_dialog.dart';
import 'package:hiddify/features/profile/widget/profile_tile.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProfilesPage extends HookConsumerWidget {
  const ProfilesPage({super.key});

  Future<void> _removeInactive(WidgetRef ref) async {
    final notifier = ref.read(profilesNotifierProvider.notifier);
    final inactive = await notifier.findInactive();
    if (inactive.isEmpty) {
      final t = ref.read(translationsProvider).requireValue;
      ref.read(inAppNotificationControllerProvider).showInfoToast(t.pages.profiles.removeInactive.none);
      return;
    }
    final ids = await ref.read(dialogNotifierProvider.notifier).showRemoveInactiveProfiles(inactive);
    if (ids == null || ids.isEmpty) return;
    await notifier.deleteProfiles([
      for (final item in inactive)
        if (ids.contains(item.profile.id)) item.profile,
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final asyncProfiles = ref.watch(profilesNotifierProvider);
    final p = context.nexa;

    ref.listen(hasAnyProfileProvider, (_, next) {
      if (next.value == false) {
        context.goNamed('home');
      }
    });

    return NexaSubpageScaffold(
      title: t.pages.profiles.title,
      actions: [
        NexaIconButton(
          onPressed: () => startProfilesUpdate(ref),
          icon: Icons.sync_rounded,
          tooltip: t.pages.profiles.updateSubscriptions,
        ),
        NexaIconButton(
          onPressed: () => _removeInactive(ref),
          icon: Icons.delete_sweep_rounded,
          tooltip: t.pages.profiles.removeInactive.action,
        ),
        NexaIconButton(
          onPressed: () => ref.read(dialogNotifierProvider.notifier).showSortProfiles(),
          icon: Icons.sort_rounded,
          tooltip: t.common.sort,
        ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async => await ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(),
        label: Text(t.pages.profiles.add),
        icon: const Icon(Icons.add_rounded),
      ),
      body: asyncProfiles.when(
        data: (data) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 84),
              buildDefaultDragHandles: false,
              // onReorderItem reports newIndex already adjusted for the dragged item's removal
              onReorderItem: (oldIndex, newIndex) =>
                  ref.read(profilesNotifierProvider.notifier).reorder(oldIndex, newIndex),
              itemBuilder: (context, index) => Padding(
                // the gap a separated list would put between items, kept on the item itself
                key: ValueKey(data[index].id),
                padding: EdgeInsets.only(bottom: index < data.length - 1 ? 8 : 0),
                child: ProfileTile(profile: data[index], dragIndex: index),
              ),
              itemCount: data.length,
            ),
          ),
        ),
        loading: () => Center(child: CircularProgressIndicator(color: p.accent)),
        error: (error, stackTrace) => NexaEmptyState(
          icon: Icons.error_outline_rounded,
          title: t.presentShortError(error),
          tone: NexaBadgeTone.danger,
        ),
      ),
    );
  }
}
