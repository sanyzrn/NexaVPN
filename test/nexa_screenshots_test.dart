// Renders the redesigned screens to PNG files under screenshots/ for visual
// review. Every notifier is replaced with a fake, so these are SIMULATED
// previews of the layout and states, not live connection tests. The shell and
// routes are the production ones (RoutingConfigNotifier + MyAdaptiveLayout).
//
// Run: flutter test test/nexa_screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';

import 'features/nexa/nexa_app_harness.dart';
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

OutboundGroup _serversGroup() {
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

ConnectionList _connectionList() {
  final list = ConnectionList();
  for (final (host, chain) in [('api.example.com', 'proxy · Germany'), ('cdn.example.net', 'direct')]) {
    final connection = Connection()
      ..id = 'c-$host'
      ..host = host
      ..destination = host
      ..network = 'tcp'
      ..protocol = 'https'
      ..process = 'browser'
      ..rule = chain;
    list.connections.add(connection);
  }
  return list;
}

Future<void> _shot(
  WidgetTester tester, {
  required String name,
  required NexaHarness harness,
  required Size size,
  required AppThemeMode themeMode,
  AppLocale locale = AppLocale.en,
  double pixelRatio = 1.5,
}) async {
  tester.view.physicalSize = size * pixelRatio;
  tester.view.devicePixelRatio = pixelRatio;
  addTearDown(tester.view.reset);

  final key = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: nexaMaterialApp(harness, themeMode: themeMode, locale: locale),
    ),
  );
  // Fixed pumps only: the connect screen keeps a one-second session timer.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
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

Future<void> _shotScreen(
  WidgetTester tester, {
  required String name,
  required Size size,
  required AppThemeMode themeMode,
  required String location,
  Breakpoints breakpoint = Breakpoints.mobile,
  AppLocale locale = AppLocale.en,
  ConnectionStatus status = const Connected(),
  FakeProxies? proxies,
  bool withProfiles = false,
  bool withConnections = false,
  OverridesList extra = const [],
}) async {
  final group = _serversGroup();
  final overrides = <Override>[
    ...nexaBaseOverrides(
      status: status,
      proxies: proxies ?? FakeProxies(group),
      active: fakeOutbound('Germany · Frankfurt', delay: 38),
      group: group,
      connections: withConnections ? _connectionList() : null,
    ),
    if (withProfiles) ...[
      profilesNotifierProvider.overrideWith(() => FakeProfiles([fakeProfile(), fakeProfile(name: 'Backup', id: 'p2')])),
      hasAnyProfileProvider.overrideWith((ref) => Stream.value(true)),
    ],
    ...extra,
  ];
  final harness = await createNexaHarness(
    breakpoint: breakpoint,
    overrides: overrides,
    initialLocation: location,
    locale: locale,
  );
  addTearDown(harness.dispose);
  await _shot(tester, name: name, harness: harness, size: size, themeMode: themeMode, locale: locale);
}

typedef OverridesList = List<Override>;

void main() {
  setUpAll(_loadFonts);

  const mobile = Size(404, 720);
  const desktop = Size(1100, 720);

  testWidgets('screenshots: mobile dark primary screens', (tester) async {
    await _shotScreen(
      tester,
      name: 'connect_disconnected_dark',
      size: mobile,
      themeMode: AppThemeMode.dark,
      location: '/home',
      status: const Disconnected(),
    );
    await _shotScreen(
      tester,
      name: 'connect_connected_dark',
      size: mobile,
      themeMode: AppThemeMode.dark,
      location: '/home',
    );
    await _shotScreen(tester, name: 'servers_dark', size: mobile, themeMode: AppThemeMode.dark, location: '/servers');
    await _shotScreen(tester, name: 'settings_dark', size: mobile, themeMode: AppThemeMode.dark, location: '/settings');
    await _shotScreen(
      tester,
      name: 'providers_dark',
      size: mobile,
      themeMode: AppThemeMode.dark,
      location: '/settings/providers',
    );
    await _shotScreen(
      tester,
      name: 'logs_dark',
      size: mobile,
      themeMode: AppThemeMode.dark,
      location: '/logs',
      withConnections: true,
    );
    await _shotScreen(
      tester,
      name: 'profiles_dark',
      size: mobile,
      themeMode: AppThemeMode.dark,
      location: '/settings/profiles',
      withProfiles: true,
    );
  });

  testWidgets('screenshots: settings subpages', (tester) async {
    await _shotScreen(
      tester,
      name: 'settings_dns_dark',
      size: mobile,
      themeMode: AppThemeMode.dark,
      location: '/settings/dns-options',
    );
    await _shotScreen(
      tester,
      name: 'settings_inbound_dark',
      size: mobile,
      themeMode: AppThemeMode.dark,
      location: '/settings/inbound-options',
    );
    await _shotScreen(
      tester,
      name: 'settings_auto_select_dark',
      size: mobile,
      themeMode: AppThemeMode.dark,
      location: '/settings/auto-select',
    );
    await _shotScreen(
      tester,
      name: 'settings_kill_switch_dark',
      size: mobile,
      themeMode: AppThemeMode.dark,
      location: '/settings/kill-switch',
    );
    await _shotScreen(
      tester,
      name: 'settings_tls_light',
      size: mobile,
      themeMode: AppThemeMode.light,
      location: '/settings/tls-tricks',
    );
  });

  testWidgets('screenshots: mobile light and Persian RTL', (tester) async {
    await _shotScreen(
      tester,
      name: 'connect_connected_light',
      size: mobile,
      themeMode: AppThemeMode.light,
      location: '/home',
    );
    await _shotScreen(tester, name: 'servers_light', size: mobile, themeMode: AppThemeMode.light, location: '/servers');
    await _shotScreen(
      tester,
      name: 'settings_light',
      size: mobile,
      themeMode: AppThemeMode.light,
      location: '/settings',
    );
    await _shotScreen(
      tester,
      name: 'connect_connected_fa_rtl',
      size: mobile,
      themeMode: AppThemeMode.dark,
      location: '/home',
      locale: AppLocale.fa,
    );
    await _shotScreen(
      tester,
      name: 'servers_fa_rtl',
      size: mobile,
      themeMode: AppThemeMode.dark,
      location: '/servers',
      locale: AppLocale.fa,
    );
    await _shotScreen(
      tester,
      name: 'settings_fa_rtl',
      size: mobile,
      themeMode: AppThemeMode.dark,
      location: '/settings',
      locale: AppLocale.fa,
    );
  });

  testWidgets('screenshots: desktop layouts', (tester) async {
    await _shotScreen(
      tester,
      name: 'desktop_connect_dark',
      size: desktop,
      themeMode: AppThemeMode.dark,
      location: '/home',
      breakpoint: Breakpoints.desktop,
    );
    await _shotScreen(
      tester,
      name: 'desktop_servers_dark',
      size: desktop,
      themeMode: AppThemeMode.dark,
      location: '/servers',
      breakpoint: Breakpoints.desktop,
    );
    await _shotScreen(
      tester,
      name: 'desktop_connections_dark',
      size: desktop,
      themeMode: AppThemeMode.dark,
      location: '/connections',
      breakpoint: Breakpoints.desktop,
      withConnections: true,
    );
    await _shotScreen(
      tester,
      name: 'desktop_settings_light',
      size: desktop,
      themeMode: AppThemeMode.light,
      location: '/settings',
      breakpoint: Breakpoints.desktop,
    );
    await _shotScreen(
      tester,
      name: 'desktop_providers_light',
      size: desktop,
      themeMode: AppThemeMode.light,
      location: '/settings/providers',
      breakpoint: Breakpoints.desktop,
    );
  });
}
