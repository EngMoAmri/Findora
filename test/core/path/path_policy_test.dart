import 'package:findora/core/path/path_policy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  final policy = PathPolicy(
    context: p.Context(style: p.Style.posix, current: '/'),
  );

  group('PathPolicy', () {
    test('normalizes paths to absolute host-context paths', () {
      expect(policy.normalizeRoot('/data/a/../files/'), '/data/files');
    });

    test('recognizes a root and descendants from relative path segments', () {
      expect(policy.isWithin('/data/a', '/data/a'), isTrue);
      expect(policy.isWithin('/data/a/nested/item.txt', '/data/a'), isTrue);
      expect(policy.isDescendant('/data/a/nested', '/data/a'), isTrue);
      expect(policy.isDescendant('/data/a', '/data/a'), isFalse);
    });

    test('does not treat a similarly prefixed sibling as a descendant', () {
      expect(policy.isWithin('/data/archive/item.txt', '/data/a'), isFalse);
    });
  });
}
