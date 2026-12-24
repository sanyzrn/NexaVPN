import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/adaptive_layout/my_adaptive_layout.dart';
import 'package:hiddify/core/router/go_router/routing_config_notifier.dart';
import 'package:hiddify/core/theme/app_theme.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/features/home/widget/nexa_connect_page.dart';
import 'package:hiddify/features/proxy/overview/nexa_servers_page.dart';
import 'package:hiddify/features/settings/overview/nexa_settings_page.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'nexa_test_fakes.dart';

GoRouter _router(bool mobile, String initialLocation) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => MyAdaptiveLayout(navigationShell: shell, isMobileBreakpoint: mobile),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/home', builder: (_, _) => const NexaConnectPage())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/servers', builder: (_, _) => const NexaServersPage())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/connections',
              builder: (_, _) => const Scaffold(body: Text('Connections page')),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/settings', builder: (_, _) => const NexaSettingsPage())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/logs',
              builder: (_, _) => const Scaffold(body: Text('Logs page')),
            ),
          ],
        ),
      ],
    ),
  ],
);

Future<void> _pumpShell(WidgetTester tester, GoRouter router, {bool mobile = true}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(404, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
      ...nexaBaseOverrides(proxies: FakeProxies(fakeGroup())),
    ],
  );
  addTearDown(container.dispose);
  await container.read(sharedPreferencesProvider.future);
  final theme = AppTheme(AppThemeMode.dark, null).darkTheme(null);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(theme: theme, routerConfig: router),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  test('branch helpers use the same index map on every breakpoint', () {
    for (final mobile in [true, false]) {
      expect(getIndexOfBranch(mobile, 'home'), 0);
      expect(getIndexOfBranch(mobile, 'servers'), 1);
      expect(getIndexOfBranch(mobile, 'connections'), 2);
      expect(getIndexOfBranch(mobile, 'settings'), 3);
      expect(getIndexOfBranch(mobile, 'logs'), 4);
      expect(getNameOfBranch(mobile, 3), 'settings');
    }
  });

  testWidgets('mobile dock highlights and opens the real Settings branch', (tester) async {
    await _pumpShell(tester, _router(true, '/settings'));

    // Before the fix the settings page highlighted "Logs" and tapping Settings opened Connections.
    expect(find.text('Privacy and protection'), findsOneWidget);
    expect(find.text('Logs page'), findsNothing);
    expect(find.text('Connections page'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('nexa-dest-0')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Protected'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nexa-dest-1')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Germany · Frankfurt'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('nexa-dest-4')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Logs page'), findsOneWidget);
  });

  testWidgets('desktop rail navigates to connections and settings', (tester) async {
    await _pumpShell(tester, _router(false, '/home'), mobile: false);
    await tester.tap(find.byKey(const ValueKey('nexa-dest-2')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Connections page'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nexa-dest-3')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Privacy and protection'), findsOneWidget);
  });
}
