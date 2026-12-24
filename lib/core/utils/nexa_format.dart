/// Small pure formatters used by the NexaVPN screens.
library;

String nexaFormatBytes(num bytes, {int decimals = 1}) {
  if (bytes.isNaN || bytes.isInfinite || bytes < 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  if (unit == 0) return '${value.round()} B';
  return '${value.toStringAsFixed(decimals)} ${units[unit]}';
}

/// Bytes per second, e.g. `12.4 KB/s`.
String nexaFormatRate(num bytesPerSecond) {
  if (bytesPerSecond <= 0) return '0.0 KB/s';
  if (bytesPerSecond < 1024) return '${(bytesPerSecond / 1024).toStringAsFixed(1)} KB/s';
  return '${nexaFormatBytes(bytesPerSecond)}/s';
}

/// Elapsed session time as `HH:MM:SS`.
String nexaFormatDuration(Duration duration) {
  final d = duration.isNegative ? Duration.zero : duration;
  final h = d.inHours.toString().padLeft(2, '0');
  final m = (d.inMinutes % 60).toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '$h:$m:$s';
}

/// A ping value for a row: `38 ms`, or a dash while unknown.
String nexaFormatPing(int delayMs) => delayMs > 0 ? '$delayMs ms' : '—';
