import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/fallback_localizations.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hiddify/core/router/deep_linking/my_app_links.dart';
import 'package:hiddify/core/router/go_router/routing_config_notifier.dart';
import 'package:hiddify/core/theme/app_theme.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/gen/translations_fa.g.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Builds the real production router and shell for a test: the same
/// RoutingConfigNotifier branches, MyAdaptiveLayout, pages and redirects the
/// app uses. Only notifiers that would talk to the VPN core are replaced.
class NexaHarness {
  NexaHarness({required this.container, required this.router});

  final ProviderContainer container;
  final GoRouter router;

  /// Changes the active breakpoint and makes sure the routing config follows
  /// at once (the app's Router also listens to it).
  void resizeTo(Breakpoints breakpoint) {
    container.read(activeBreakpointNotifierProvider.notifier).update(breakpoint);
    container.read(routingConfigNotifierProvider);
  }

  void dispose() {
    router.dispose();
    container.dispose();
    GoRouterNotifer.rConfig.value = loadingConfig;
  }
}

Future<NexaHarness> createNexaHarness({
  required Breakpoints breakpoint,
  List<Override> overrides = const [],
  String initialLocation = '/home',
  AppThemeMode themeMode = AppThemeMode.dark,
  AppLocale locale = AppLocale.en,
}) async {
  SharedPreferences.setMockInitialValues({});
  final container = ProviderContainer(
    overrides: [
      translationsProvider.overrideWith((ref) => locale == AppLocale.fa ? TranslationsFa() : locale.buildSync()),
      // The deep-link plugin has no platform side in a widget test.
      myAppLinksProvider.overrideWith((ref) => const Stream<String>.empty()),
      ...overrides,
    ],
  );
  await container.read(sharedPreferencesProvider.future);
  container.read(activeBreakpointNotifierProvider.notifier).update(breakpoint);

  GoRouterNotifer.rConfig.value = loadingConfig;
  // Create the router first, then hand it the real routing config, as the app does.
  final router = container.read(goRouterNotiferProvider);
  final config = container.read(routingConfigNotifierProvider);
  GoRouterNotifer.rConfig.value = config;
  if (initialLocation != '/home') router.go(initialLocation);
  return NexaHarness(container: container, router: router);
}

Widget nexaMaterialApp(
  NexaHarness harness, {
  AppThemeMode themeMode = AppThemeMode.dark,
  AppLocale locale = AppLocale.en,
  TransitionBuilder? builder,
}) {
  final appTheme = AppTheme(themeMode, 'Hiddify');
  return UncontrolledProviderScope(
    container: harness.container,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: themeMode == AppThemeMode.light ? appTheme.lightTheme(null) : appTheme.darkTheme(null),
      locale: Locale(locale.languageCode),
      supportedLocales: AppLocaleUtils.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      builder: builder,
      routerConfig: harness.router,
    ),
  );
}
