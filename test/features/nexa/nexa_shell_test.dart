import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hiddify/core/router/go_router/routing_config_notifier.dart';
import 'package:hiddify/features/connections/widget/connections_page.dart';
import 'package:hiddify/features/log/overview/logs_page.dart';
import 'package:hiddify/features/providers/overview/nexa_providers_page.dart';
import 'package:hiddify/features/proxy/overview/nexa_servers_page.dart';
import 'package:hiddify/features/settings/overview/nexa_settings_page.dart';
import 'package:hiddify/features/home/widget/nexa_connect_page.dart';
import 'package:material_ui/material_ui.dart';

import 'nexa_app_harness.dart';
import 'nexa_test_fakes.dart';

/// Uses the real RoutingConfigNotifier routes, including its conditional
/// Connections branch: four branches on mobile, five on wide layouts.
void main() {
  Future<NexaHarness> pumpApp(
    WidgetTester tester, {
    required Breakpoints breakpoint,
    String initialLocation = '/home',
  }) async {
    tester.view.physicalSize = breakpoint == Breakpoints.mobile ? const Size(404, 800) : const Size(1100, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final harness = await createNexaHarness(
      breakpoint: breakpoint,
      initialLocation: initialLocation,
      overrides: nexaBaseOverrides(proxies: FakeProxies(fakeGroup())),
    );
    addTearDown(harness.dispose);
    await tester.pumpWidget(nexaMaterialApp(harness));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    return harness;
  }

  test('branch helpers match the real branch lists per breakpoint', () {
    expect([for (var i = 0; i < 4; i++) getNameOfBranch(true, i)], ['home', 'servers', 'settings', 'logs']);
    expect(
      [for (var i = 0; i < 5; i++) getNameOfBranch(false, i)],
      ['home', 'servers', 'connections', 'settings', 'logs'],
    );
    expect(getIndexOfBranch(true, 'settings'), 2);
    expect(getIndexOfBranch(true, 'logs'), 3);
    expect(getIndexOfBranch(false, 'connections'), 2);
    expect(getIndexOfBranch(false, 'settings'), 3);
    expect(getIndexOfBranch(false, 'logs'), 4);
  });

  testWidgets('mobile dock opens every real branch and marks Settings selected', (tester) async {
    final handle = tester.ensureSemantics();
    final harness = await pumpApp(tester, breakpoint: Breakpoints.mobile);
    expect(find.byType(NexaConnectPage), findsOneWidget);
    expect(find.byKey(const ValueKey('nexa-dest-connections')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('nexa-dest-servers')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(NexaServersPage), findsOneWidget);
    expect(find.text('Germany · Frankfurt'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('nexa-dest-settings')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(NexaSettingsPage), findsOneWidget);
    expect(find.text('Privacy and protection'), findsOneWidget);
    expect(harness.router.state.uri.toString(), '/settings');
    // The Settings destination is the selected one, not Logs.
    final settings = tester.getSemantics(find.byKey(const ValueKey('nexa-dest-settings')));
    expect(settings.getSemanticsData().flagsCollection.isSelected.name, 'isTrue');

    await tester.tap(find.byKey(const ValueKey('nexa-dest-logs')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LogsPage), findsOneWidget);
    expect(harness.router.state.uri.toString(), '/logs');

    await tester.tap(find.byKey(const ValueKey('nexa-dest-home')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(NexaConnectPage), findsOneWidget);
    handle.dispose();
  });

  testWidgets('desktop rail navigates to Connections, Settings and Logs', (tester) async {
    final harness = await pumpApp(tester, breakpoint: Breakpoints.desktop);
    for (final name in ['home', 'servers', 'connections', 'settings', 'logs']) {
      expect(find.byKey(ValueKey('nexa-dest-$name')), findsOneWidget, reason: '$name destination');
    }

    await tester.tap(find.byKey(const ValueKey('nexa-dest-connections')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ConnectionsPage), findsOneWidget);
    expect(harness.router.state.uri.toString(), '/connections');

    await tester.tap(find.byKey(const ValueKey('nexa-dest-settings')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(NexaSettingsPage), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nexa-dest-logs')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LogsPage), findsOneWidget);
    expect(harness.router.state.uri.toString(), '/logs');
  });

  testWidgets('nested settings page pushes and system back pops to Settings, then Home', (tester) async {
    final harness = await pumpApp(tester, breakpoint: Breakpoints.mobile, initialLocation: '/settings/providers');
    expect(find.byType(NexaProvidersPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(NexaProvidersPage), findsNothing);
    expect(find.byType(NexaSettingsPage), findsOneWidget);
    expect(harness.router.state.uri.toString(), '/settings');

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(harness.router.state.uri.toString(), '/home');
    expect(find.byType(NexaConnectPage), findsOneWidget);
  });

  testWidgets('resizing across the mobile/desktop breakpoint keeps Settings and adds Connections', (tester) async {
    final harness = await pumpApp(tester, breakpoint: Breakpoints.mobile, initialLocation: '/settings');
    expect(find.byType(NexaSettingsPage), findsOneWidget);
    expect(find.byKey(const ValueKey('nexa-dest-connections')), findsNothing);

    tester.view.physicalSize = const Size(1100, 800);
    harness.resizeTo(Breakpoints.desktop);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));

    expect(find.byType(NexaSettingsPage), findsOneWidget);
    expect(harness.router.state.uri.toString(), '/settings');
    expect(find.byKey(const ValueKey('nexa-dest-connections')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nexa-dest-connections')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ConnectionsPage), findsOneWidget);

    // Go to Settings on the rail, then back to a phone width: the rail becomes
    // a dock with four destinations and Settings stays selected.
    await tester.tap(find.byKey(const ValueKey('nexa-dest-settings')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(NexaSettingsPage), findsOneWidget);

    tester.view.physicalSize = const Size(404, 800);
    harness.resizeTo(Breakpoints.mobile);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byKey(const ValueKey('nexa-dest-connections')), findsNothing);
    expect(find.byKey(const ValueKey('nexa-dest-settings')), findsOneWidget);
    expect(find.byKey(const ValueKey('nexa-dest-logs')), findsOneWidget);
    expect(find.byType(NexaSettingsPage), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nexa-dest-logs')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LogsPage), findsOneWidget);
  });

  testWidgets('deep link to /intro opens the Connect screen', (tester) async {
    // Production redirect: no first-run intro gate.
    final harness = await createNexaHarness(breakpoint: Breakpoints.mobile, overrides: nexaBaseOverrides());
    addTearDown(harness.dispose);
    tester.view.physicalSize = const Size(404, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    harness.router.go('/intro');
    await tester.pumpWidget(nexaMaterialApp(harness));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(harness.router.state.uri.toString(), '/home');
    expect(find.byType(NexaConnectPage), findsOneWidget);
  });

  // Keeps SystemNavigator.pop import used when a back press reaches Home.
  testWidgets('system back at Home leaves the app', (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') calls.add(call.method);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await pumpApp(tester, breakpoint: Breakpoints.mobile);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(calls, contains('SystemNavigator.pop'));
  });
}
