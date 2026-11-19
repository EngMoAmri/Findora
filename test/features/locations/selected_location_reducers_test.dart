import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/path/path_policy.dart';
import 'package:findora/features/locations/selected_location_reducers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  final reducers = SelectedLocationReducers(
    pathPolicy: PathPolicy(
      context: p.Context(style: p.Style.posix, current: '/'),
    ),
  );

  group('SelectedLocationReducers.admit', () {
    test('adds normalized accessible unique roots', () {
      final result = reducers.admit(
        selectedRootPaths: const ['/data/existing'],
        candidates: const [
          LocationCandidate(path: '/data/new/../files', isAccessible: true),
        ],
      );

      expect(result.wasAdmitted, isTrue);
      expect(result.selectedRootPaths, ['/data/existing', '/data/files']);
      expect(result.error, isNull);
    });

    test('keeps all prior selections when a candidate is inaccessible', () {
      final result = reducers.admit(
        selectedRootPaths: const ['/data/a', '/data/b'],
        candidates: const [
          LocationCandidate(path: '/data/c', isAccessible: false),
        ],
      );

      expect(result.wasAdmitted, isFalse);
      expect(result.selectedRootPaths, ['/data/a', '/data/b']);
      expect(result.rejectedPath, '/data/c');
      expect(result.error, contains('/data/c'));
    });

    test('rejects canonical duplicates without changing prior selections', () {
      final result = reducers.admit(
        selectedRootPaths: const ['/data/files'],
        candidates: const [
          LocationCandidate(path: '/data/new/../files', isAccessible: true),
        ],
      );

      expect(result.wasAdmitted, isFalse);
      expect(result.selectedRootPaths, ['/data/files']);
      expect(result.error, contains('/data/files'));
    });

    test('rejects additions above the one hundred root limit', () {
      final existing = List<String>.generate(100, (index) => '/roots/$index');
      final result = reducers.admit(
        selectedRootPaths: existing,
        candidates: const [
          LocationCandidate(path: '/roots/extra', isAccessible: true),
        ],
      );

      expect(result.wasAdmitted, isFalse);
      expect(result.selectedRootPaths, existing);
      expect(result.rejectedPath, '/roots/extra');
      expect(result.error, contains('100'));
    });
  });

  test('remove excludes selected descendants and contained records only', () {
    final rootRecord = _record('/data/a/root.txt');
    final descendantRecord = _record('/data/a/nested/file.txt');
    final siblingRecord = _record('/data/archive/keep.txt');
    final result = reducers.remove(
      selectedRootPaths: const ['/data/a', '/data/a/nested', '/data/archive'],
      records: [rootRecord, descendantRecord, siblingRecord],
      rootPath: '/data/a',
    );

    expect(result.selectedRootPaths, ['/data/archive']);
    expect(result.removedRootPaths, ['/data/a', '/data/a/nested']);
    expect(result.retainedRecords, [siblingRecord]);
    expect(result.removedRecords, [rootRecord, descendantRecord]);
  });
}

FileRecord _record(String absolutePath) => FileRecord(
  id: absolutePath,
  rootPath: '/data',
  absolutePath: absolutePath,
  name: p.basename(absolutePath),
  extension: 'txt',
  fileType: 'Text',
  directoryPath: p.dirname(absolutePath),
  sizeBytes: 1,
  modifiedAtEpochMs: 0,
);
