import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The clock the session timer reads. Tests replace it to step time without waiting.
final nexaNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// When the current connection run began, kept for the life of the app (not
/// the Connect page) so the session duration does not reset when the page is
/// rebuilt or recreated.
///
/// Null means unknown: a connection that was already up before this provider
/// was created (for example after an app restart) has no known start time, and
/// the UI shows a dash instead of inventing one. A running-only change (hot
/// reload, waiting) keeps the original start; only leaving the running states
/// clears it.
final connectionSessionStartProvider = NotifierProvider<ConnectionSessionStartNotifier, DateTime?>(
  ConnectionSessionStartNotifier.new,
);

class ConnectionSessionStartNotifier extends Notifier<DateTime?> {
  bool _seenStatus = false;
  bool _wasRunning = false;

  @override
  DateTime? build() {
    final current = ref.read(connectionNotifierProvider).value;
    if (current != null) {
      // The status the app already has is the state it found, not a change.
      _seenStatus = true;
      _wasRunning = current.isRunning;
    }
    ref.listen(connectionNotifierProvider, (_, next) {
      final status = next.value;
      // A loading/errored core stream says nothing about the tunnel: keep the
      // start we already have rather than resetting the timer.
      if (status == null) return;
      final running = status.isRunning;
      if (!_seenStatus) {
        // The first status is the state the app found, not a change. A tunnel
        // that was already up has no known start: never invent one.
        _seenStatus = true;
        _wasRunning = running;
        state = null;
        return;
      }
      if (running && !_wasRunning) {
        state = ref.read(nexaNowProvider)();
      } else if (!running && _wasRunning) {
        state = null;
      }
      _wasRunning = running;
    });
    return null;
  }
}
