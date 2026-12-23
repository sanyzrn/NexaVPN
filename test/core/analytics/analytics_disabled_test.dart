import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/analytics/analytics_controller.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('legacy analytics consent is cleared and cannot be re-enabled', () async {
    SharedPreferences.setMockInitialValues({enableAnalyticsPrefKey: true});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final prefs = await container.read(sharedPreferencesProvider.future);
    expect(readAnalyticsEnabled(prefs), isFalse);
    expect(await container.read(analyticsControllerProvider.future), isFalse);
    expect(prefs.getBool(enableAnalyticsPrefKey), isFalse);
    await container.read(analyticsControllerProvider.notifier).enableAnalytics();
    expect(container.read(analyticsControllerProvider).requireValue, isFalse);
    expect(prefs.getBool(enableAnalyticsPrefKey), isFalse);
    expect(Environment.sentryDSN, isEmpty);
  });
}
