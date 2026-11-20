import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/search/file_fingerprint.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('matches records with the same size and modification time', () {
    final record = FileRecord(
      id: '/tmp/example.txt',
      rootPath: '/tmp',
      absolutePath: '/tmp/example.txt',
      name: 'example.txt',
      extension: 'txt',
      fileType: 'TXT',
      directoryPath: '/tmp',
      sizeBytes: 42,
      modifiedAtEpochMs: 1000,
    );

    const fingerprint = FileFingerprint(sizeBytes: 42, modifiedAtEpochMs: 1000);

    expect(fingerprint.matches(record), isTrue);
    expect(fingerprint.storageKey, '42:1000');
  });

  test('detects size and modification changes', () {
    const sizeChanged = FileFingerprint(sizeBytes: 43, modifiedAtEpochMs: 1000);
    const timeChanged = FileFingerprint(sizeBytes: 42, modifiedAtEpochMs: 1001);
    final record = FileRecord(
      id: '/tmp/example.txt',
      rootPath: '/tmp',
      absolutePath: '/tmp/example.txt',
      name: 'example.txt',
      extension: 'txt',
      fileType: 'TXT',
      directoryPath: '/tmp',
      sizeBytes: 42,
      modifiedAtEpochMs: 1000,
    );

    expect(sizeChanged.matches(record), isFalse);
    expect(timeChanged.matches(record), isFalse);
  });
}
