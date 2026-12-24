import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/gen/translations_fa.g.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/theme/app_theme.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/features/stats/notifier/stats_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/core/localization/fallback_localizations.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/features/connection/data/connection_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/proxy/data/proxy_data_providers.dart';
import 'package:hiddify/features/stats/data/stats_data_providers.dart';
import 'package:hiddify/features/home_widget/home_widget_links.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hand-written fakes for the redesigned screens. They mirror the real core
/// notifiers and return fixed data so widgets can be checked without a VPN.
class FakeConnectionNotifier extends ConnectionNotifier {
  FakeConnectionNotifier(this.status);

  final ConnectionStatus status;
  int toggles = 0;

  @override
  Stream<ConnectionStatus> build() => Stream.value(status);

  @override
  Future<void> toggleConnection() async {
    toggles++;
  }
}

class FakeActiveProfile extends ActiveProfile {
  FakeActiveProfile(this.profile);

  final ProfileEntity? profile;

  @override
  Stream<ProfileEntity?> build() => Stream.value(profile);
}

ProfileEntity fakeProfile({String name = 'My subscription'}) =>
    ProfileEntity.local(id: 'p1', active: true, name: name, lastUpdate: DateTime(2026, 1, 1));

OutboundInfo fakeOutbound(String name, {int delay = 38, String type = 'VLESS', bool isGroup = false}) => OutboundInfo()
  ..tag = name
  ..tagDisplay = name
  ..type = type
  ..urlTestDelay = delay
  ..isGroup = isGroup;

class FakeActiveProxy extends ActiveProxyNotifier {
  FakeActiveProxy(this.info);

  final OutboundInfo info;
  int tests = 0;

  @override
  AsyncValue<OutboundInfo> build() => AsyncData(info);

  @override
  Future<void> urlTest(String? groupTag_) async {
    tests++;
  }
}

class FakeStats extends StatsNotifier {
  FakeStats([SystemInfo? info]) : info = info ?? SystemInfo.create();

  final SystemInfo info;

  @override
  Stream<SystemInfo> build() => Stream.value(info);
}

OutboundGroup fakeGroup({String selected = 'Germany · Frankfurt'}) {
  final group = OutboundGroup()
    ..tag = 'main'
    ..selected = selected;
  group.items.addAll([
    fakeOutbound('Germany · Frankfurt', delay: 38),
    fakeOutbound('Netherlands · Amsterdam', delay: 52),
    fakeOutbound('Japan · Tokyo', delay: 176),
  ]);
  return group;
}

class FakeProxies extends ProxiesOverviewNotifier {
  FakeProxies(this.group);

  final OutboundGroup group;
  int selections = 0;
  int tests = 0;
  String? lastOutbound;

  @override
  Stream<OutboundGroup?> build() => Stream.value(group);

  @override
  Future<void> changeProxy(String groupTag, String outboundTag) async {
    selections++;
    lastOutbound = outboundTag;
  }

  @override
  Future<void> urlTest(String groupTag) async {
    tests++;
  }
}

/// Pumps one screen with the Nexa theme, English (or Persian) translations and
/// mocked preferences. Uses fixed pumps: pages with session timers never settle.
Future<ProviderContainer> pumpNexa(
  WidgetTester tester,
  Widget page, {
  List<Override> overrides = const [],
  Size size = const Size(420, 800),
  AppThemeMode themeMode = AppThemeMode.dark,
  AppLocale locale = AppLocale.en,
  TextDirection? textDirection,
  double pixelRatio = 1,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = pixelRatio;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      translationsProvider.overrideWith((ref) => locale == AppLocale.fa ? TranslationsFa() : locale.buildSync()),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await container.read(sharedPreferencesProvider.future);

  final appTheme = AppTheme(themeMode, null);
  final child = MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: themeMode == AppThemeMode.light ? appTheme.lightTheme(null) : appTheme.darkTheme(null),
    locale: Locale(locale.languageCode),
    supportedLocales: AppLocaleUtils.supportedLocales,
    localizationsDelegates: appLocalizationsDelegates,
    builder: textDirection == TextDirection.rtl
        ? (context, child) => Directionality(textDirection: TextDirection.rtl, child: child ?? const SizedBox())
        : null,
    home: page,
  );
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: child));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  return container;
}

/// Providers every redesigned page may read, with an idle or connected fake.
List<Override> nexaBaseOverrides({
  ConnectionStatus status = const Connected(),
  OutboundInfo? active,
  OutboundGroup? group,
  FakeStats? stats,
  FakeConnectionNotifier? connection,
  FakeProxies? proxies,
}) => [
  connectionNotifierProvider.overrideWith(() => connection ?? FakeConnectionNotifier(status)),
  activeProfileProvider.overrideWith(() => FakeActiveProfile(fakeProfile())),
  activeProxyNotifierProvider.overrideWith(
    () => FakeActiveProxy(active ?? fakeOutbound('Germany · Frankfurt', delay: 38)),
  ),
  statsNotifierProvider.overrideWith(() => stats ?? FakeStats()),
  if (proxies != null)
    proxiesOverviewNotifierProvider.overrideWith(() => proxies)
  else if (group != null)
    proxiesOverviewNotifierProvider.overrideWith(() => FakeProxies(group)),
  // Not used by the redesigned pages, but kept so no provider touches a real core.
  hiddifyCoreServiceProvider.overrideWith((ref) => throw UnimplementedError()),
  connectionRepositoryProvider.overrideWith((ref) => throw UnimplementedError()),
  profileRepositoryProvider.overrideWith((ref) => throw UnimplementedError()),
  proxyRepositoryProvider.overrideWith((ref) => throw UnimplementedError()),
  statsRepositoryProvider.overrideWith((ref) => throw UnimplementedError()),
];
