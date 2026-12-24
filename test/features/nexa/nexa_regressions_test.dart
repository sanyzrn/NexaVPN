import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/fallback_localizations.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/theme/app_theme.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/core/widget/nexa/nexa_power_orb.dart';
import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_session_provider.dart';
import 'package:hiddify/features/home/widget/nexa_connect_page.dart';
import 'package:hiddify/features/kill_switch/data/kill_switch_firewall.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_controls.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_warning_dialog.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/proxy/model/connection_health.dart';
import 'package:hiddify/features/proxy/overview/nexa_servers_page.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/overview/nexa_settings_page.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'nexa_test_fakes.dart';

class FakeDialogs extends DialogNotifier {
  bool agree = true;
  bool confirm = true;
  final List<Widget> shown = [];
  final List<String> confirmTitles = [];

  @override
  Future<T?> show<T>(Widget child) async {
    shown.add(child);
    if (T == bool) return agree as T;
    return null;
  }

  @override
  Future<bool> showConfirmation({
    required String title,
    required String message,
    IconData? icon,
    String? positiveBtnTxt,
  }) async {
    confirmTitles.add(title);
    return confirm;
  }
}

typedef KillSwitchEnv = ({
  ProviderContainer container,
  FakeCoreInterface core,
  FakeDialogs dialogs,
  int Function() releases,
});

Future<KillSwitchEnv> _killSwitchEnv({bool agree = true, bool firewall = false}) async {
  SharedPreferences.setMockInitialValues({'service-mode': 'proxy', 'kill-switch': false});
  final dialogs = FakeDialogs()..agree = agree;
  final core = FakeCoreInterface(firewall: firewall);
  var releases = 0;
  final container = ProviderContainer(
    overrides: [
      translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
      dialogNotifierProvider.overrideWith(() => dialogs),
      hiddifyCoreServiceProvider.overrideWith((ref) => HiddifyCoreService(ref, core: core)),
      killSwitchFirewallReleaseProvider.overrideWithValue(({bool elevate = false}) async {
        releases++;
        return true;
      }),
    ],
  );
  addTearDown(container.dispose);
  await container.read(sharedPreferencesProvider.future);
  await container.read(ConfigOptions.serviceMode.notifier).update(ServiceMode.proxy);
  await container.read(ConfigOptions.killSwitch.notifier).update(false);
  return (container: container, core: core, dialogs: dialogs, releases: () => releases);
}

ConnectionHealth _health({int delay = 38, ChainType? chain}) {
  final server = fakeOutbound('Pick', delay: delay);
  return ConnectionHealth(
    status: const Connected(),
    mainGroup: 'main',
    pickTag: server.tag,
    server: server,
    fastest: null,
    hop: null,
    chain: chain,
  );
}

Finder _tooltip(String message) => find.byWidgetPredicate((w) => w is Tooltip && w.message == message);

void main() {
  group('Kill switch goes through the shared controls', () {
    test('enabling asks the warning, switches to VPN mode and syncs the core', () async {
      final env = await _killSwitchEnv();
      await setKillSwitchWith(env.container.read, true);

      expect(env.dialogs.shown.single, isA<KillSwitchWarningDialog>());
      expect(env.container.read(ConfigOptions.serviceMode), ServiceMode.tun);
      expect(env.container.read(ConfigOptions.killSwitch), isTrue);
      expect(env.core.killSwitchCalls.single.on, isTrue);
      expect(env.releases(), 0);
    });

    test('cancelling the warning changes nothing', () async {
      final env = await _killSwitchEnv(agree: false);
      await setKillSwitchWith(env.container.read, true);

      expect(env.dialogs.shown, hasLength(1));
      expect(env.container.read(ConfigOptions.serviceMode), ServiceMode.proxy);
      expect(env.container.read(ConfigOptions.killSwitch), isFalse);
      expect(env.core.killSwitchCalls, isEmpty);
      expect(env.releases(), 0);
    });

    test('disabling syncs the core and releases the firewall', () async {
      final env = await _killSwitchEnv();
      await env.container.read(ConfigOptions.killSwitch.notifier).update(true);
      await setKillSwitchWith(env.container.read, false);

      expect(env.container.read(ConfigOptions.killSwitch), isFalse);
      expect(env.core.killSwitchCalls.single.on, isFalse);
      expect(env.releases(), 1);
      expect(env.dialogs.shown, isEmpty);
    });

    test('rapid on, off, on ends in one consistent state', () async {
      final env = await _killSwitchEnv();
      await setKillSwitchWith(env.container.read, true);
      await setKillSwitchWith(env.container.read, false);
      await setKillSwitchWith(env.container.read, true);

      expect(env.container.read(ConfigOptions.killSwitch), isTrue);
      expect(env.container.read(ConfigOptions.serviceMode), ServiceMode.tun);
      expect(env.core.killSwitchCalls.map((c) => c.on), [true, false, true]);
      expect(env.releases(), 1);
      expect(env.dialogs.shown, hasLength(2));
    });

    testWidgets('the Settings switch keeps the warning and mode change', (tester) async {
      final dialogs = FakeDialogs()..agree = true;
      final core = FakeCoreInterface();
      final container = await pumpNexa(
        tester,
        const NexaSettingsPage(),
        overrides: [
          ...nexaBaseOverrides(core: core),
          dialogNotifierProvider.overrideWith(() => dialogs),
        ],
        size: const Size(480, 900),
        prefs: const {'service-mode': 'proxy', 'kill-switch': false},
      );

      await tester.tap(find.byType(NexaSwitch).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(dialogs.shown.single, isA<KillSwitchWarningDialog>());
      expect(container.read(ConfigOptions.killSwitch), isTrue);
      expect(container.read(ConfigOptions.serviceMode), ServiceMode.tun);
      expect(core.killSwitchCalls.single.on, isTrue);
    });

    testWidgets('cancelling from the Settings switch leaves the switch off', (tester) async {
      final dialogs = FakeDialogs()..agree = false;
      final core = FakeCoreInterface();
      final container = await pumpNexa(
        tester,
        const NexaSettingsPage(),
        overrides: [
          ...nexaBaseOverrides(core: core),
          dialogNotifierProvider.overrideWith(() => dialogs),
        ],
        size: const Size(480, 900),
        prefs: const {'service-mode': 'proxy', 'kill-switch': false},
      );

      await tester.tap(find.byType(NexaSwitch).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(dialogs.shown.single, isA<KillSwitchWarningDialog>());
      expect(container.read(ConfigOptions.killSwitch), isFalse);
      expect(container.read(ConfigOptions.serviceMode), ServiceMode.proxy);
      expect(core.killSwitchCalls, isEmpty);
    });
  });

  group('Settings options keep import, export and confirmed reset', () {
    testWidgets('import and export menus list every original option', (tester) async {
      final dialogs = FakeDialogs()..confirm = false;
      await pumpNexa(
        tester,
        const NexaSettingsPage(),
        overrides: [...nexaBaseOverrides(), dialogNotifierProvider.overrideWith(() => dialogs)],
        size: const Size(480, 2400),
      );
      final t = AppLocale.en.buildSync();
      final options = t.pages.settings.options;

      // The options live in the Diagnostics group; open it first.
      await tester.tap(find.text(t.nexa.settings.diagnostics));
      await tester.pump(const Duration(milliseconds: 400));
      NexaButton buttonFor(String label) =>
          tester.widget<NexaButton>(find.ancestor(of: find.text(label), matching: find.byType(NexaButton)));

      // Open the import menu with the button's own callback, as a tap does.
      buttonFor(t.common.import).onPressed!();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(options.import.clipboard), findsOneWidget);
      expect(find.text(options.import.file), findsOneWidget);
      buttonFor(t.common.import).onPressed!();
      await tester.pump(const Duration(milliseconds: 400));

      buttonFor(t.common.export).onPressed!();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(options.export.anonymousToClipboard), findsOneWidget);
      expect(find.text(options.export.anonymousToFile), findsOneWidget);
      expect(find.text(options.export.allToClipboard), findsOneWidget);
      expect(find.text(options.export.allToFile), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.widgetWithText(NexaButton, t.common.reset), warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(dialogs.confirmTitles, contains(options.reset));
    });
  });

  group('Hold to disconnect is a 1,500 ms hold, not a long press', () {
    Future<({List<int> taps, List<int> holds})> pumpOrb(WidgetTester tester) async {
      final taps = <int>[];
      final holds = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme(AppThemeMode.dark, null).darkTheme(null),
          home: Scaffold(
            body: Center(
              child: NexaPowerOrb(
                state: NexaOrbState.connected,
                label: 'Disconnect',
                semanticLabel: 'Disconnect',
                onTap: () => taps.add(1),
                onHold: () => holds.add(1),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return (taps: taps, holds: holds);
    }

    testWidgets('a tap still toggles', (tester) async {
      final r = await pumpOrb(tester);
      await tester.tap(find.byType(NexaPowerOrb));
      await tester.pump(const Duration(milliseconds: 50));
      expect(r.taps, [1]);
      expect(r.holds, isEmpty);
    });

    testWidgets('a normal long press does nothing', (tester) async {
      final r = await pumpOrb(tester);
      final gesture = await tester.startGesture(tester.getCenter(find.byType(NexaPowerOrb)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 650));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 700));
      expect(r.holds, isEmpty);
      expect(r.taps, isEmpty);
    });

    testWidgets('letting go early cancels the hold', (tester) async {
      final r = await pumpOrb(tester);
      final gesture = await tester.startGesture(tester.getCenter(find.byType(NexaPowerOrb)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 900));
      expect(r.holds, isEmpty);
      expect(r.taps, isEmpty);
    });

    testWidgets('holding 1,500 ms stops once and does not also tap', (tester) async {
      final r = await pumpOrb(tester);
      final gesture = await tester.startGesture(tester.getCenter(find.byType(NexaPowerOrb)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 600));
      expect(r.holds, [1]);
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 100));
      expect(r.holds, [1]);
      expect(r.taps, isEmpty);
    });

    testWidgets('raised after the stop without a tap still works', (tester) async {
      final r = await pumpOrb(tester);
      final center = tester.getCenter(find.byType(NexaPowerOrb));
      var gesture = await tester.startGesture(center);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));
      expect(r.holds, isEmpty);
      gesture = await tester.startGesture(center);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 600));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 100));
      expect(r.holds, [1]);
      await tester.tap(find.byType(NexaPowerOrb));
      await tester.pump(const Duration(milliseconds: 50));
      expect(r.taps, [1]);
    });

    testWidgets('Connect page with the kill switch stops only after the hold', (tester) async {
      final connection = FakeStreamConnection(const Connected());
      addTearDown(connection.close);
      await pumpNexa(
        tester,
        const NexaConnectPage(),
        overrides: nexaBaseOverrides(connection: connection),
        prefs: const {'kill-switch': true, 'kill-switch-hold': true},
      );
      final center = tester.getCenter(find.byType(NexaPowerOrb));

      var gesture = await tester.startGesture(center);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 650));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 700));
      expect(connection.calls, isEmpty);

      gesture = await tester.startGesture(center);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 600));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 100));
      expect(connection.calls, ['toggle']);
    });
  });

  group('Connect page protection claims follow connection health', () {
    testWidgets('a dead pick is shown as degraded, not Protected', (tester) async {
      await pumpNexa(
        tester,
        const NexaConnectPage(),
        overrides: nexaBaseOverrides(status: const Connected(), health: _health(delay: -1)),
      );
      final t = AppLocale.en.buildSync();
      expect(find.text('Protected'), findsNothing);
      expect(find.text(t.connection.health.pickDead), findsOneWidget);
      final orb = tester.widget<NexaPowerOrb>(find.byType(NexaPowerOrb));
      expect(orb.state, NexaOrbState.degraded);
    });

    testWidgets('a pending chain hop is not Protected', (tester) async {
      await pumpNexa(
        tester,
        const NexaConnectPage(),
        overrides: nexaBaseOverrides(
          status: const Connected(),
          health: _health(chain: ChainType.unblocker),
        ),
      );
      final t = AppLocale.en.buildSync();
      final label = t.connection.health.hopPending(chain: ChainType.unblocker.present(t));
      expect(find.text('Protected'), findsNothing);
      expect(find.text(label), findsOneWidget);
      final orb = tester.widget<NexaPowerOrb>(find.byType(NexaPowerOrb));
      expect(orb.state, NexaOrbState.degraded);
    });

    testWidgets('unknown health or an untested pick is Connected, not Protected', (tester) async {
      await pumpNexa(
        tester,
        const NexaConnectPage(),
        overrides: nexaBaseOverrides(status: const Connected(), unknownHealth: true),
      );
      expect(find.text('Protected'), findsNothing);
      expect(find.text('Connected'), findsWidgets);

      await pumpNexa(
        tester,
        const NexaConnectPage(),
        overrides: nexaBaseOverrides(status: const Connected(), health: _health(delay: 0)),
      );
      expect(find.text('Protected'), findsNothing);
      expect(find.text('Connected'), findsWidgets);
    });

    testWidgets('a fully working path still says Protected', (tester) async {
      await pumpNexa(tester, const NexaConnectPage(), overrides: nexaBaseOverrides(status: const Connected()));
      expect(find.text('Protected'), findsOneWidget);
    });
  });

  group('Session duration', () {
    test('becomes known on a real transition, survives running changes and clears on stop', () async {
      SharedPreferences.setMockInitialValues({});
      final connection = FakeStreamConnection(const Disconnected());
      addTearDown(connection.close);
      var now = DateTime(2026, 1, 1, 12);
      final container = ProviderContainer(
        overrides: [
          connectionNotifierProvider.overrideWith(() => connection),
          nexaNowProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(connectionSessionStartProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();
      expect(container.read(connectionSessionStartProvider), isNull);

      connection.emit(const Connected());
      await pumpEventQueue();
      expect(container.read(connectionSessionStartProvider), now);

      now = now.add(const Duration(minutes: 5));
      connection.emit(const HotReloading());
      await pumpEventQueue();
      expect(container.read(connectionSessionStartProvider), DateTime(2026, 1, 1, 12));

      connection.emit(const Disconnected());
      await pumpEventQueue();
      expect(container.read(connectionSessionStartProvider), isNull);
    });

    test('a connection already up when first seen has no invented start', () async {
      SharedPreferences.setMockInitialValues({});
      final connection = FakeStreamConnection(const Connected());
      addTearDown(connection.close);
      var now = DateTime(2026, 1, 1, 12);
      final container = ProviderContainer(
        overrides: [
          connectionNotifierProvider.overrideWith(() => connection),
          nexaNowProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(connectionSessionStartProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();
      expect(container.read(connectionSessionStartProvider), isNull);

      now = now.add(const Duration(minutes: 2));
      connection.emit(const Waiting());
      await pumpEventQueue();
      expect(container.read(connectionSessionStartProvider), isNull);

      connection.emit(const Disconnected());
      connection.emit(const Connected());
      await pumpEventQueue();
      expect(container.read(connectionSessionStartProvider), now);
    });

    testWidgets('recreating the Connect page keeps the timer; unknown stays a dash', (tester) async {
      var now = DateTime(2026, 1, 1, 12);
      final connection = FakeStreamConnection(const Disconnected());
      addTearDown(connection.close);
      final container = await pumpNexa(
        tester,
        const NexaConnectPage(key: ValueKey('first')),
        overrides: [
          ...nexaBaseOverrides(connection: connection),
          nexaNowProvider.overrideWithValue(() => now),
        ],
      );
      connection.emit(const Connected());
      await tester.pump();
      await tester.tap(find.text('Connection details'));
      await tester.pump(const Duration(milliseconds: 400));
      now = now.add(const Duration(minutes: 1, seconds: 5));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('00:01:05'), findsOneWidget);

      final appTheme = AppTheme(AppThemeMode.dark, null);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: appTheme.darkTheme(null),
            locale: const Locale('en'),
            supportedLocales: AppLocaleUtils.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: const NexaConnectPage(key: ValueKey('second')),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Connection details'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('00:01:05'), findsOneWidget);
      expect(find.text('—'), findsNothing);

      final unknownConnection = FakeStreamConnection(const Connected());
      addTearDown(unknownConnection.close);
      final unknownContainer = await pumpNexa(
        tester,
        const NexaConnectPage(key: ValueKey('unknown')),
        overrides: [
          ...nexaBaseOverrides(status: const Connected(), connection: unknownConnection),
          nexaNowProvider.overrideWithValue(() => now),
        ],
      );
      await tester.tap(find.text('Connection details'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 1));
      expect(unknownContainer.read(connectionSessionStartProvider), isNull);
      expect(find.text('—'), findsOneWidget);
    });
  });

  group('Servers list order, unknown ping and profile switch', () {
    OutboundGroup groupWithUnknown() {
      final group = OutboundGroup()
        ..tag = 'main'
        ..selected = 'Germany · Frankfurt';
      group.items.addAll([
        fakeOutbound('Netherlands · Amsterdam', delay: 52),
        fakeOutbound('Zeta Node', delay: 0),
        fakeOutbound('Germany · Frankfurt', delay: 38),
        fakeOutbound('Japan · Tokyo', delay: 176),
      ]);
      return group;
    }

    double topOf(WidgetTester tester, String name) =>
        tester.getTopLeft(find.descendant(of: find.byKey(ValueKey('server-$name')), matching: find.text(name))).dy;

    testWidgets('All defaults to A–Z and shows unknown ping as a dash', (tester) async {
      await pumpNexa(
        tester,
        const NexaServersPage(),
        overrides: nexaBaseOverrides(proxies: FakeProxies(groupWithUnknown())),
      );
      expect(topOf(tester, 'Germany · Frankfurt'), lessThan(topOf(tester, 'Japan · Tokyo')));
      expect(topOf(tester, 'Japan · Tokyo'), lessThan(topOf(tester, 'Netherlands · Amsterdam')));
      expect(topOf(tester, 'Netherlands · Amsterdam'), lessThan(topOf(tester, 'Zeta Node')));
      expect(find.text('—'), findsOneWidget);
      expect(_tooltip('Latency not measured'), findsOneWidget);
    });

    testWidgets('Fastest puts measured latency first and unknown last', (tester) async {
      await pumpNexa(
        tester,
        const NexaServersPage(),
        overrides: nexaBaseOverrides(proxies: FakeProxies(groupWithUnknown())),
      );
      await tester.tap(find.text('Fastest').last);
      await tester.pump(const Duration(milliseconds: 250));
      expect(topOf(tester, 'Germany · Frankfurt'), lessThan(topOf(tester, 'Netherlands · Amsterdam')));
      expect(topOf(tester, 'Netherlands · Amsterdam'), lessThan(topOf(tester, 'Japan · Tokyo')));
      expect(topOf(tester, 'Japan · Tokyo'), lessThan(topOf(tester, 'Zeta Node')));
    });

    testWidgets('favorites filter keeps only starred servers and uses translated tooltips', (tester) async {
      await pumpNexa(
        tester,
        const NexaServersPage(),
        overrides: nexaBaseOverrides(proxies: FakeProxies(groupWithUnknown())),
      );
      expect(_tooltip('Add to favorites'), findsNWidgets(4));
      await tester.tap(
        find.descendant(of: find.byKey(const ValueKey('server-Japan · Tokyo')), matching: _tooltip('Add to favorites')),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(_tooltip('Remove from favorites'), findsOneWidget);

      await tester.tap(find.text('Favorites').last);
      await tester.pump(const Duration(milliseconds: 250));
      expect(
        find.descendant(of: find.byKey(const ValueKey('server-Japan · Tokyo')), matching: find.text('Japan · Tokyo')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('server-Germany · Frankfurt')), findsNothing);
    });

    testWidgets('switching profile hides the old servers and shows the new list A–Z', (tester) async {
      final profile = FakeStreamProfile(fakeProfile(name: 'First'));
      final proxies = MutableFakeProxies();
      addTearDown(profile.close);
      addTearDown(proxies.close);
      await pumpNexa(
        tester,
        const NexaServersPage(),
        overrides: nexaBaseOverrides(proxies: proxies, profile: profile),
      );
      proxies.emit(groupWithUnknown());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.enterText(find.byType(TextField).first, 'tokyo');
      await tester.tap(find.text('Fastest').last);
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(const ValueKey('server-Germany · Frankfurt')), findsNothing);

      profile.emit(ProfileEntity.local(id: 'p2', active: true, name: 'Second', lastUpdate: DateTime(2026, 1, 2)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      // The old profile's list is gone, not shown under the new profile.
      expect(find.byKey(const ValueKey('server-Germany · Frankfurt')), findsNothing);
      expect(find.byKey(const ValueKey('server-New York')), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      final next = OutboundGroup()
        ..tag = 'main'
        ..selected = 'New York';
      next.items.addAll([fakeOutbound('Zurich', delay: 40), fakeOutbound('New York', delay: 90)]);
      proxies.emit(next);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(const ValueKey('server-Germany · Frankfurt')), findsNothing);
      expect(find.byKey(const ValueKey('server-New York')), findsOneWidget);
      expect(find.byKey(const ValueKey('server-Zurich')), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField).first).controller?.text ?? '', isEmpty);
      expect(topOf(tester, 'New York'), lessThan(topOf(tester, 'Zurich')));
    });
  });
}
