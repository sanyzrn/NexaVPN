// Renders the redesigned screens to PNG files under screenshots/ for visual
// review. Every notifier is replaced with a fake, so these are SIMULATED
// previews of the layout and states, not live connection tests.
//
// Run: flutter test test/nexa_screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/fallback_localizations.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/adaptive_layout/my_adaptive_layout.dart';
import 'package:hiddify/core/theme/app_theme.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/home/widget/nexa_connect_page.dart';
import 'package:hiddify/features/providers/overview/nexa_providers_page.dart';
import 'package:hiddify/features/proxy/overview/nexa_servers_page.dart';
import 'package:hiddify/features/settings/overview/nexa_settings_page.dart';
import 'package:hiddify/gen/translations_fa.g.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/nexa/nexa_test_fakes.dart';

Future<ByteData> _fontBytes(String path) async {
  final bytes = await File(path).readAsBytes();
  return ByteData.sublistView(Uint8List.fromList(bytes));
}

Future<void> _loadFonts() async {
  final loader = FontLoader('Hiddify');
  for (final name in ['Hiddify-Regular.ttf', 'Hiddify-Medium.ttf', 'Hiddify-Bold.ttf']) {
    loader.addFont(_fontBytes('assets/fonts/$name'));
  }
  await loader.load();

  final home = Platform.environment['HOME'] ?? '';
  final iconFont = File('$home/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFont.existsSync()) {
    final icons = FontLoader('MaterialIcons')..addFont(_fontBytes(iconFont.path));
    await icons.load();
  }
}

GoRouter _shellRouter({required bool mobile, required String initialLocation}) => GoRouter(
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
          routes: [GoRoute(path: '/connections', builder: (_, _) => const SizedBox.shrink())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/settings', builder: (_, _) => const NexaSettingsPage())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/logs', builder: (_, _) => const SizedBox.shrink())],
        ),
      ],
    ),
  ],
);

Future<void> _shot(
  WidgetTester tester, {
  required String name,
  required Widget app,
  required Size size,
  double pixelRatio = 2,
}) async {
  tester.view.physicalSize = size * pixelRatio;
  tester.view.devicePixelRatio = pixelRatio;
  addTearDown(tester.view.reset);

  final key = GlobalKey();
  await tester.pumpWidget(RepaintBoundary(key: key, child: app));
  // Fixed pumps only: the connect screen keeps a one-second session timer.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));

  final errors = <FlutterErrorDetails>[];
  final previous = FlutterError.onError;
  FlutterError.onError = errors.add;
  await tester.pump(const Duration(milliseconds: 50));
  FlutterError.onError = previous;
  expect(errors, isEmpty, reason: 'layout errors while rendering $name');

  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('screenshots')..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required String name,
  required GoRouter Function(ProviderContainer container) build,
  required Size size,
  required AppThemeMode themeMode,
  AppLocale locale = AppLocale.en,
  ConnectionStatus status = const Connected(),
  FakeProxies? proxies,
}) async {
  SharedPreferences.setMockInitialValues({});
  final container = ProviderContainer(
    overrides: [
      translationsProvider.overrideWith((ref) => locale == AppLocale.fa ? TranslationsFa() : locale.buildSync()),
      ...nexaBaseOverrides(status: status, proxies: proxies),
    ],
  );
  addTearDown(container.dispose);
  await container.read(sharedPreferencesProvider.future);

  final appTheme = AppTheme(themeMode, 'Hiddify');
  final app = UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: themeMode == AppThemeMode.light ? appTheme.lightTheme(null) : appTheme.darkTheme(null),
      locale: Locale(locale.languageCode),
      supportedLocales: AppLocaleUtils.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      routerConfig: build(container),
    ),
  );
  await _shot(tester, name: name, app: app, size: size);
}

GoRouter _directRouter(Widget page) => GoRouter(
  initialLocation: '/',
  routes: [GoRoute(path: '/', builder: (_, _) => page)],
);

void main() {
  setUpAll(_loadFonts);

  const mobile = Size(404, 720);
  const desktop = Size(980, 640);

  testWidgets('screenshots: connect screen states', (tester) async {
    await _pumpApp(
      tester,
      name: 'connect_disconnected_dark',
      size: mobile,
      themeMode: AppThemeMode.dark,
      status: const Disconnected(),
      build: (_) => _shellRouter(mobile: true, initialLocation: '/home'),
    );
    await _pumpApp(
      tester,
      name: 'connect_connected_dark',
      size: mobile,
      themeMode: AppThemeMode.dark,
      build: (_) => _shellRouter(mobile: true, initialLocation: '/home'),
    );
    await _pumpApp(
      tester,
      name: 'connect_connected_light',
      size: mobile,
      themeMode: AppThemeMode.light,
      build: (_) => _shellRouter(mobile: true, initialLocation: '/home'),
    );
    await _pumpApp(
      tester,
      name: 'connect_connected_fa_rtl',
      size: mobile,
      themeMode: AppThemeMode.dark,
      locale: AppLocale.fa,
      build: (_) => _shellRouter(mobile: true, initialLocation: '/home'),
    );
  });

  testWidgets('screenshots: mobile servers, settings, providers', (tester) async {
    await _pumpApp(
      tester,
      name: 'servers_dark',
      size: mobile,
      themeMode: AppThemeMode.dark,
      proxies: FakeProxies(fakeGroup()),
      build: (_) => _shellRouter(mobile: true, initialLocation: '/servers'),
    );
    await _pumpApp(
      tester,
      name: 'settings_light',
      size: mobile,
      themeMode: AppThemeMode.light,
      build: (_) => _shellRouter(mobile: true, initialLocation: '/settings'),
    );
    await _pumpApp(
      tester,
      name: 'providers_dark',
      size: mobile,
      themeMode: AppThemeMode.dark,
      build: (_) => _directRouter(const NexaProvidersPage()),
    );
  });

  testWidgets('screenshots: desktop layouts', (tester) async {
    await _pumpApp(
      tester,
      name: 'desktop_connect_dark',
      size: desktop,
      themeMode: AppThemeMode.dark,
      build: (_) => _shellRouter(mobile: false, initialLocation: '/home'),
    );
    await _pumpApp(
      tester,
      name: 'desktop_servers_dark',
      size: desktop,
      themeMode: AppThemeMode.dark,
      proxies: FakeProxies(fakeGroup()),
      build: (_) => _shellRouter(mobile: false, initialLocation: '/servers'),
    );
    await _pumpApp(
      tester,
      name: 'desktop_settings_light',
      size: desktop,
      themeMode: AppThemeMode.light,
      build: (_) => _shellRouter(mobile: false, initialLocation: '/settings'),
    );
  });
}
