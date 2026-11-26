import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/search/search_matcher.dart';
import 'package:test/test.dart';

void main() {
  test('normal search matches names but not parent directory paths', () {
    const matcher = SearchMatcher();
    final record = FileRecord(
      id: '/documents/kiroween/report.txt',
      rootPath: '/documents',
      absolutePath: '/documents/kiroween/report.txt',
      name: 'report.txt',
      extension: 'txt',
      fileType: 'TXT',
      directoryPath: '/documents/kiroween',
      sizeBytes: 1,
      modifiedAtEpochMs: 0,
    );

    expect(matcher.match(record, 'kiroween'), isNull);
    expect(matcher.match(record, 'report'), isNotNull);
  });
}
