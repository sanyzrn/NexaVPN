import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'analytics_controller.g.dart';

const String enableAnalyticsPrefKey = "enable_analytics";

// NexaVPN never enables upstream analytics, including after an upgrade.
bool readAnalyticsEnabled(SharedPreferences preferences) => false;

@Riverpod(keepAlive: true)
class AnalyticsController extends _$AnalyticsController with AppLogger {
  @override
  Future<bool> build() async {
    try {
      if (_preferences.getBool(enableAnalyticsPrefKey) == true) {
        await _preferences.setBool(enableAnalyticsPrefKey, false);
      }
    } catch (error, stackTrace) {
      loggy.warning('could not clear legacy analytics preference', error, stackTrace);
    }
    return false;
  }

  SharedPreferences get _preferences => ref.read(sharedPreferencesProvider).requireValue;

  Future<void> enableAnalytics() => disableAnalytics();

  Future<void> disableAnalytics() async {
    try {
      await _preferences.setBool(enableAnalyticsPrefKey, false);
    } finally {
      state = const AsyncData(false);
    }
  }
}
