import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/gen/translations_fa.g.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/theme/app_theme.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'dart:async';

import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connections/notifier/connections_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/model/connection_health.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/features/stats/notifier/stats_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/core/localization/fallback_localizations.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/adminbgservice/admin_bg.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/features/connection/data/connection_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/proxy/data/proxy_data_providers.dart';
import 'package:hiddify/features/stats/data/stats_data_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

/// The core interface with no native side: records kill-switch sync calls and
/// can pretend the platform keeps a firewall rule, so tests never touch the
/// host firewall or network.
class FakeCoreInterface extends CoreInterface {
  FakeCoreInterface({this.firewall = false});

  final bool firewall;
  final List<({bool on, bool allowLan, bool applePush})> killSwitchCalls = [];
  int releases = 0;

  @override
  bool get hasKillSwitchFirewall => firewall;

  @override
  Future<void> killSwitchChanged({required bool on, required bool allowLan, required bool applePush}) async {
    killSwitchCalls.add((on: on, allowLan: allowLan, applePush: applePush));
  }

  @override
  Future<AdminBgResponse?> releaseKillSwitchFirewall({bool elevate = false}) async {
    releases++;
    return AdminBgResponse()..killSwitchFirewall = false;
  }
}

/// A proxies notifier whose test can push a new list, e.g. after a profile
/// switch, to prove the page never keeps the old profile's servers.
class MutableFakeProxies extends ProxiesOverviewNotifier {
  final _controller = StreamController<OutboundGroup?>.broadcast();

  @override
  Stream<OutboundGroup?> build() => _controller.stream;

  void emit(OutboundGroup? group) => _controller.add(group);

  Future<void> close() => _controller.close();
}

/// Hand-written fakes for the redesigned screens. They mirror the real core
/// notifiers and return fixed data so widgets can be checked without a VPN.
/// A connection notifier whose status the test controls, so it can check a
/// real transition (disconnected to connected and back) and count toggles.
class FakeStreamConnection extends ConnectionNotifier {
  FakeStreamConnection(this.initial);

  final ConnectionStatus initial;
  final _controller = StreamController<ConnectionStatus>.broadcast();
  final List<String> calls = [];

  @override
  Stream<ConnectionStatus> build() async* {
    yield initial;
    yield* _controller.stream;
  }

  @override
  Future<void> toggleConnection() async {
    calls.add('toggle');
  }

  void emit(ConnectionStatus status) => _controller.add(status);

  Future<void> close() => _controller.close();
}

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

/// A fixed list of profiles, so the Profiles screen and the shell can render
/// without a database.
class FakeProfiles extends ProfilesNotifier {
  FakeProfiles(this.items);

  final List<ProfileEntity> items;

  @override
  Stream<List<ProfileEntity>> build() => Stream.value(items);
}

/// An active-profile notifier the test can switch, to check profile changes.
class FakeStreamProfile extends ActiveProfile {
  FakeStreamProfile(this.initial);

  final ProfileEntity? initial;
  final _controller = StreamController<ProfileEntity?>.broadcast();

  @override
  Stream<ProfileEntity?> build() async* {
    yield initial;
    yield* _controller.stream;
  }

  void emit(ProfileEntity? profile) => _controller.add(profile);

  Future<void> close() => _controller.close();
}

ProfileEntity fakeProfile({String name = 'My subscription', String id = 'p1'}) =>
    ProfileEntity.local(id: id, active: true, name: name, lastUpdate: DateTime(2026, 1, 1));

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

class FakeConnections extends ConnectionsNotifier {
  FakeConnections([ConnectionList? list]) : list = list ?? ConnectionList();

  final ConnectionList list;

  @override
  Stream<ConnectionList?> build() => Stream.value(list);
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
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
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
  ConnectionNotifier? connection,
  ProxiesOverviewNotifier? proxies,
  ConnectionHealth? health,
  FakeCoreInterface? core,
  bool unknownHealth = false,
  ActiveProfile? profile,
  ConnectionList? connections,
}) => [
  connectionNotifierProvider.overrideWith(() => connection ?? FakeConnectionNotifier(status)),
  activeProfileProvider.overrideWith(() => profile ?? FakeActiveProfile(fakeProfile())),
  activeProxyNotifierProvider.overrideWith(
    () => FakeActiveProxy(active ?? fakeOutbound('Germany · Frankfurt', delay: 38)),
  ),
  statsNotifierProvider.overrideWith(() => stats ?? FakeStats()),
  connectionsNotifierProvider.overrideWith(() => FakeConnections(connections)),
  // Default: a fully working path for a connected fake, so "Protected" is
  // earned. Pass [health] to model a degraded pick, a pending hop or unknown
  // health (null).
  connectionHealthProvider.overrideWith((ref) {
    if (unknownHealth) return null;
    if (health != null) return health;
    final current = ref.watch(connectionNotifierProvider).value;
    if (current is! Connected) return null;
    final server = active ?? fakeOutbound('Germany · Frankfurt', delay: 38);
    return ConnectionHealth(
      status: current,
      mainGroup: 'main',
      pickTag: server.tag,
      server: server,
      fastest: null,
      hop: null,
      chain: null,
    );
  }),
  if (proxies != null)
    proxiesOverviewNotifierProvider.overrideWith(() => proxies)
  else if (group != null)
    proxiesOverviewNotifierProvider.overrideWith(() => FakeProxies(group)),
  // A real service object around a fake core interface: no gRPC, no disk and
  // no firewall. Tests that check calls read [core].
  hiddifyCoreServiceProvider.overrideWith((ref) => HiddifyCoreService(ref, core: core ?? FakeCoreInterface())),
  connectionRepositoryProvider.overrideWith((ref) => throw UnimplementedError()),
  profileRepositoryProvider.overrideWith((ref) => throw UnimplementedError()),
  proxyRepositoryProvider.overrideWith((ref) => throw UnimplementedError()),
  statsRepositoryProvider.overrideWith((ref) => throw UnimplementedError()),
];
