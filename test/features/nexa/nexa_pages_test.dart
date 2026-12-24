import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/widget/nexa/nexa_power_orb.dart';
import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/home/widget/nexa_connect_page.dart';
import 'package:hiddify/features/providers/overview/nexa_providers_page.dart';
import 'package:hiddify/features/proxy/overview/nexa_servers_page.dart';
import 'package:hiddify/features/settings/overview/nexa_settings_page.dart';
import 'package:material_ui/material_ui.dart';

import 'nexa_test_fakes.dart';

void main() {
  group('Connect screen', () {
    testWidgets('shows the disconnected state and toggles the real notifier', (tester) async {
      final connection = FakeConnectionNotifier(const Disconnected());
      await pumpNexa(tester, const NexaConnectPage(), overrides: nexaBaseOverrides(connection: connection));

      expect(find.text('Not connected'), findsWidgets);
      expect(find.text('Germany · Frankfurt'), findsWidgets);
      await tester.tap(find.byType(NexaPowerOrb));
      await tester.pump(const Duration(milliseconds: 200));
      expect(connection.toggles, 1);
    });

    testWidgets('shows Protected and Disconnect while connected', (tester) async {
      await pumpNexa(tester, const NexaConnectPage(), overrides: nexaBaseOverrides(status: const Connected()));
      expect(find.text('Protected'), findsOneWidget);
      expect(find.text('Disconnect'), findsOneWidget);
      expect(find.text('38 ms'), findsWidgets);
    });

    testWidgets('connection details fold out traffic and tests', (tester) async {
      await pumpNexa(tester, const NexaConnectPage(), overrides: nexaBaseOverrides(status: const Connected()));
      expect(find.text('DOWNLOAD'), findsNothing);
      await tester.tap(find.text('Connection details'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('DOWNLOAD'), findsOneWidget);
      expect(find.text('UPLOAD'), findsOneWidget);
      expect(find.text('Connection tests'), findsOneWidget);
      expect(find.text('Test ping'), findsOneWidget);
    });

    testWidgets('renders in Persian right-to-left', (tester) async {
      await pumpNexa(
        tester,
        const NexaConnectPage(),
        overrides: nexaBaseOverrides(status: const Connected()),
        locale: AppLocale.fa,
        textDirection: TextDirection.rtl,
      );
      expect(find.text('محافظت‌شده'), findsOneWidget);
    });
  });

  group('Servers screen', () {
    testWidgets('searches and selects proxies', (tester) async {
      final proxies = FakeProxies(fakeGroup());
      await pumpNexa(tester, const NexaServersPage(), overrides: nexaBaseOverrides(proxies: proxies));

      expect(find.text('Germany · Frankfurt'), findsWidgets);
      expect(find.text('Netherlands · Amsterdam'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'tokyo');
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Japan · Tokyo'), findsOneWidget);
      expect(find.text('Netherlands · Amsterdam'), findsNothing);

      await tester.tap(find.text('Japan · Tokyo'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(proxies.selections, 1);
      expect(proxies.lastOutbound, 'Japan · Tokyo');
    });

    testWidgets('shows an empty state until the core runs', (tester) async {
      await pumpNexa(tester, const NexaServersPage(), overrides: nexaBaseOverrides(status: const Disconnected()));
      expect(find.text('Connect to load the servers'), findsOneWidget);
    });
  });

  group('Settings and providers', () {
    testWidgets('settings groups open and show the quick switches', (tester) async {
      await pumpNexa(tester, const NexaSettingsPage(), overrides: nexaBaseOverrides(), size: const Size(480, 900));
      expect(find.text('Connection'), findsOneWidget);
      expect(find.text('Privacy and protection'), findsOneWidget);
      expect(find.text('Kill switch'), findsWidgets);
      expect(find.byType(NexaSwitch), findsOneWidget);
      await tester.tap(find.text('Appearance'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('English'), findsOneWidget);
      expect(find.text('فارسی'), findsOneWidget);
    });

    testWidgets('providers page keeps optional providers disabled', (tester) async {
      await pumpNexa(tester, const NexaProvidersPage(), overrides: nexaBaseOverrides(), size: const Size(480, 900));
      expect(find.text('Windscribe'), findsOneWidget);
      expect(find.text('Firefox'), findsOneWidget);
      expect(find.text('Not available yet'), findsWidgets);
      final switches = tester.widgetList<NexaSwitch>(find.byType(NexaSwitch)).toList();
      expect(switches, isNotEmpty);
      expect(switches.every((s) => s.value == false && s.onChanged == null), isTrue);
    });
  });
}
