import 'package:findora/features/results/result_value_formatter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats byte counts using the locale captured at launch', () {
    final usFormatter = ResultValueFormatter(const Locale('en', 'US'));
    final germanFormatter = ResultValueFormatter(const Locale('de', 'DE'));

    expect(usFormatter.formatSizeBytes(1024), '1,024 bytes');
    expect(germanFormatter.formatSizeBytes(1024), '1.024 bytes');
  });

  test(
    'formats modification timestamps as local, locale-aware display text',
    () {
      final formatter = ResultValueFormatter(const Locale('en', 'US'));

      final formatted = formatter.formatModifiedAt(
        DateTime.utc(2026, 1, 2, 3, 4).millisecondsSinceEpoch,
      );

      expect(formatted, isNotEmpty);
      expect(formatted, contains('2026'));
    },
  );
}
