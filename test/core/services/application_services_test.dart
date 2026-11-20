import 'package:findora/core/services/application_services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('system clock returns a current local timestamp', () {
    final before = DateTime.now();
    final observed = const SystemClock().now();
    final after = DateTime.now();

    expect(observed.isBefore(before), isFalse);
    expect(observed.isAfter(after), isFalse);
  });
}
