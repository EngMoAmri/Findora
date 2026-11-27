import 'package:drift/native.dart';
import 'package:findora/core/database/findora_database.dart';
import 'package:findora/core/models/domain_models.dart' as models;
import 'package:findora/features/search/data/drift_index_cache_repository.dart';
import 'package:findora/features/search/domain/persisted_index_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FindoraDatabase database;
  late DriftIndexCacheRepository repository;

  setUp(() {
    database = FindoraDatabase(NativeDatabase.memory());
    repository = DriftIndexCacheRepository(database);
  });

  tearDown(() => database.close());

  test('round-trips locations, records, failures, and metadata', () async {
    const root = '/tmp/findora';
    final record = models.FileRecord(
      id: '$root/example.txt',
      rootPath: root,
      absolutePath: '$root/example.txt',
      name: 'example.txt',
      extension: 'txt',
      fileType: 'TXT',
      directoryPath: root,
      sizeBytes: 42,
      modifiedAtEpochMs: 1000,
    );
    final snapshot = PersistedIndexSnapshot(
      selectedRootPaths: const <String>[root],
      partitions: <String, models.RootIndexPartition>{
        root: models.RootIndexPartition(
          rootPath: root,
          recordsByAbsolutePath: <String, models.FileRecord>{record.id: record},
        ),
      },
      accessFailures: <models.AccessFailure>[
        models.AccessFailure(
          path: '$root/private',
          message: 'Denied',
          runId: 7,
        ),
      ],
      settings: models.IndexSettings(
        skipHiddenFiles: false,
        excludedDirectoryNames: const <String>['generated'],
        excludedFileExtensions: const <String>['bak'],
      ),
      metadata: const PersistedIndexMetadata(
        lastIndexedAtEpochMs: 2000,
        lastIndexDurationMs: 12,
        lastIndexRunId: 7,
        indexGeneration: 3,
        metadataReads: 1,
        fingerprintComparisons: 1,
        changedRecordsCreated: 0,
      ),
    );

    await repository.saveCompletedIndex(snapshot);
    final restored = await repository.load();

    expect(restored.selectedRootPaths, <String>[root]);
    expect(restored.partitions[root]!.recordsByAbsolutePath[record.id], record);
    expect(restored.accessFailures.single.path, '$root/private');
    expect(restored.metadata.lastIndexRunId, 7);
    expect(restored.metadata.indexGeneration, 3);
    expect(restored.settings.skipHiddenFiles, isFalse);
    expect(restored.settings.excludedDirectoryNames, <String>['generated']);
    expect(restored.settings.excludedFileExtensions, <String>['bak']);
    expect(restored.fileRecordCount, 1);
  });

  test('does not persist the cloud AI API key in SQLite', () async {
    await repository.saveSearchPreferences(
      models.SearchPreferences(
        cloudApiKey: 'secret-api-key',
        cloudBaseUrl: 'https://example.test/v1',
        cloudModel: 'test-model',
      ),
    );

    final rows = await database.select(database.indexMetadata).get();
    final stored = rows.singleWhere((row) => row.key == 'searchPreferences');
    expect(stored.value, isNot(contains('secret-api-key')));

    final restored = await repository.load();
    expect(restored.searchPreferences.cloudApiKey, isEmpty);
    expect(restored.searchPreferences.cloudBaseUrl, 'https://example.test/v1');
    expect(restored.searchPreferences.cloudModel, 'test-model');
  });

  test('removes a root and its dependent records', () async {
    const root = '/tmp/findora';
    await repository.saveSelectedLocations(
      selectedRootPaths: const <String>[root],
      savedAtEpochMs: 1,
    );

    await repository.removeRoots(const <String>[root]);

    final restored = await repository.load();
    expect(restored.selectedRootPaths, isEmpty);
    expect(restored.partitions, isEmpty);
    expect(restored.accessFailures, isEmpty);
  });
}
