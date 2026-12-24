import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/utils/nexa_format.dart';

void main() {
  test('bytes use binary units and keep one decimal above bytes', () {
    expect(nexaFormatBytes(0), '0 B');
    expect(nexaFormatBytes(512), '512 B');
    expect(nexaFormatBytes(1024), '1.0 KB');
    expect(nexaFormatBytes(1024 * 1024 * 3.5), '3.5 MB');
    expect(nexaFormatBytes(-4), '0 B');
  });

  test('rates always show KB/s below one MB/s', () {
    expect(nexaFormatRate(0), '0.0 KB/s');
    expect(nexaFormatRate(512), '0.5 KB/s');
    expect(nexaFormatRate(1024 * 1024 * 2.5), '2.5 MB/s');
  });

  test('duration pads hours, minutes and seconds', () {
    expect(nexaFormatDuration(Duration.zero), '00:00:00');
    expect(nexaFormatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)), '01:02:03');
    expect(nexaFormatDuration(const Duration(seconds: -5)), '00:00:00');
  });

  test('ping shows a dash while unknown', () {
    expect(nexaFormatPing(0), '—');
    expect(nexaFormatPing(38), '38 ms');
  });
}
