import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:findora/core/database/findora_database.dart';
import 'package:findora/core/models/domain_models.dart' as models;
import 'package:findora/features/search/domain/index_cache_repository.dart';
import 'package:findora/features/search/domain/persisted_index_snapshot.dart';

final class DriftIndexCacheRepository implements IndexCacheRepository {
  DriftIndexCacheRepository(this._database);

  static const _lastIndexedAtKey = 'lastIndexedAtEpochMs';
  static const _lastIndexDurationKey = 'lastIndexDurationMs';
  static const _lastIndexRunIdKey = 'lastIndexRunId';
  static const _indexGenerationKey = 'indexGeneration';
  static const _traversalElapsedKey = 'traversalElapsedMs';
  static const _metadataReadsKey = 'metadataReads';
  static const _fingerprintComparisonsKey = 'fingerprintComparisons';
  static const _changedRecordsCreatedKey = 'changedRecordsCreated';
  static const _persistenceElapsedKey = 'persistenceElapsedMs';
  static const _schemaVersionKey = 'schemaVersion';
  static const _indexSettingsKey = 'indexSettings';

  final FindoraDatabase _database;

  @override
  Future<PersistedIndexSnapshot> load() async {
    final locationRows = await _database.select(_database.locations).get();
    final fileRows = await _database.select(_database.fileRecords).get();
    final failureRows = await _database.select(_database.accessFailures).get();
    final metadataRows = await _database.select(_database.indexMetadata).get();

    final selectedRootPaths = locationRows.toList(growable: false)
      ..sort((left, right) => left.sortOrder.compareTo(right.sortOrder));
    final roots = selectedRootPaths.map((row) => row.path).toList();
    final recordsByRoot = <String, Map<String, models.FileRecord>>{
      for (final root in roots) root: <String, models.FileRecord>{},
    };

    for (var index = 0; index < fileRows.length; index++) {
      final row = fileRows[index];
      final records = recordsByRoot[row.rootPath];
      if (records == null) {
        throw StateError(
          'The cached file record references an unselected root.',
        );
      }
      final record = models.FileRecord(
        id: row.absolutePath,
        rootPath: row.rootPath,
        absolutePath: row.absolutePath,
        name: row.name,
        extension: row.extension,
        fileType: row.fileType,
        directoryPath: row.directoryPath,
        sizeBytes: row.sizeBytes,
        modifiedAtEpochMs: row.modifiedAtEpochMs,
      );
      records[record.absolutePath] = record;
      if (index % 512 == 511) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    final partitions = <String, models.RootIndexPartition>{
      for (final root in roots)
        root: models.RootIndexPartition(
          rootPath: root,
          recordsByAbsolutePath: recordsByRoot[root]!,
        ),
    };
    final metadata = _metadataFromRows(metadataRows);
    final settings = _settingsFromRows(metadataRows);
    final accessFailures = failureRows
        .map(
          (row) => models.AccessFailure(
            path: row.path,
            message: row.message,
            runId: row.runId,
          ),
        )
        .toList(growable: false);

    return PersistedIndexSnapshot(
      selectedRootPaths: roots,
      partitions: partitions,
      accessFailures: accessFailures,
      settings: settings,
      metadata: metadata,
    );
  }

  @override
  Future<void> saveSelectedLocations({
    required List<String> selectedRootPaths,
    required int savedAtEpochMs,
  }) async {
    final existingRows = await _database.select(_database.locations).get();
    final existingByPath = <String, Location>{
      for (final row in existingRows) row.path: row,
    };
    await _database.transaction(() async {
      for (var index = 0; index < selectedRootPaths.length; index++) {
        final path = selectedRootPaths[index];
        await _database
            .into(_database.locations)
            .insert(
              LocationsCompanion.insert(
                path: path,
                sortOrder: index,
                createdAtEpochMs:
                    existingByPath[path]?.createdAtEpochMs ?? savedAtEpochMs,
                lastIndexedAtEpochMs: Value(
                  existingByPath[path]?.lastIndexedAtEpochMs,
                ),
                lastIndexDurationMs: Value(
                  existingByPath[path]?.lastIndexDurationMs,
                ),
                lastIndexRunId: Value(existingByPath[path]?.lastIndexRunId),
              ),
              mode: InsertMode.insertOrReplace,
            );
      }
    });
  }

  @override
  Future<void> saveIndexSettings(models.IndexSettings settings) async {
    await _database
        .into(_database.indexMetadata)
        .insert(
          IndexMetadataCompanion.insert(
            key: _indexSettingsKey,
            value: jsonEncode(settings.toDto()),
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  @override
  Future<void> removeRoots(Iterable<String> rootPaths) async {
    final paths = rootPaths.toSet();
    if (paths.isEmpty) return;
    await _database.transaction(() async {
      for (final rootPath in paths) {
        await (_database.delete(
          _database.locations,
        )..where((row) => row.path.equals(rootPath))).go();
        await (_database.delete(
          _database.fileRecords,
        )..where((row) => row.rootPath.equals(rootPath))).go();
        await (_database.delete(
          _database.accessFailures,
        )..where((row) => row.rootPath.equals(rootPath))).go();
      }
    });
  }

  @override
  Future<void> saveCompletedIndex(PersistedIndexSnapshot snapshot) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final existingRows = await _database.select(_database.locations).get();
    final createdAtByPath = <String, int>{
      for (final row in existingRows) row.path: row.createdAtEpochMs,
    };
    final existingRecords = await _database.select(_database.fileRecords).get();
    final existingByRoot = <String, Map<String, FileRecord>>{};
    for (final row in existingRecords) {
      existingByRoot.putIfAbsent(
        row.rootPath,
        () => <String, FileRecord>{},
      )[row.absolutePath] = row;
    }
    final recordsToDelete = <String>[];
    final recordCompanions = <FileRecordsCompanion>[];
    for (final partition in snapshot.partitions.values) {
      final previous =
          existingByRoot[partition.rootPath] ?? const <String, FileRecord>{};
      final currentPaths = partition.recordsByAbsolutePath.keys.toSet();
      for (final oldPath in previous.keys) {
        if (!currentPaths.contains(oldPath)) recordsToDelete.add(oldPath);
      }
      for (final record in partition.recordsByAbsolutePath.values) {
        final oldRecord = previous[record.absolutePath];
        final unchanged =
            oldRecord != null &&
            oldRecord.sizeBytes == record.sizeBytes &&
            oldRecord.modifiedAtEpochMs == record.modifiedAtEpochMs &&
            oldRecord.name == record.name &&
            oldRecord.directoryPath == record.directoryPath &&
            oldRecord.extension == record.extension &&
            oldRecord.fileType == record.fileType;
        if (unchanged) continue;
        recordCompanions.add(
          FileRecordsCompanion.insert(
            absolutePath: record.absolutePath,
            rootPath: record.rootPath,
            name: record.name,
            extension: record.extension,
            fileType: record.fileType,
            directoryPath: record.directoryPath,
            sizeBytes: record.sizeBytes,
            modifiedAtEpochMs: record.modifiedAtEpochMs,
            lastSeenRunId: snapshot.metadata.lastIndexRunId ?? 0,
          ),
        );
      }
    }
    final selectedRoots = snapshot.selectedRootPaths.toSet();
    for (final oldRoot in existingByRoot.keys) {
      if (!selectedRoots.contains(oldRoot)) {
        recordsToDelete.addAll(existingByRoot[oldRoot]!.keys);
      }
    }
    final failureCompanions = snapshot.accessFailures
        .map(
          (failure) => AccessFailuresCompanion.insert(
            rootPath: _rootForFailure(failure.path, snapshot),
            path: failure.path,
            message: failure.message,
            runId: failure.runId,
            recordedAtEpochMs: now,
          ),
        )
        .toList(growable: false);

    final persistenceStopwatch = Stopwatch()..start();
    await _database.transaction(() async {
      for (final row in existingRows) {
        if (!selectedRoots.contains(row.path)) {
          await (_database.delete(
            _database.locations,
          )..where((location) => location.path.equals(row.path))).go();
        }
      }
      for (final absolutePath in recordsToDelete.toSet()) {
        await (_database.delete(
          _database.fileRecords,
        )..where((record) => record.absolutePath.equals(absolutePath))).go();
      }
      await _database.delete(_database.accessFailures).go();
      await _database.delete(_database.indexMetadata).go();

      await _database.batch((batch) {
        batch.insertAllOnConflictUpdate(_database.locations, [
          for (
            var index = 0;
            index < snapshot.selectedRootPaths.length;
            index++
          )
            LocationsCompanion.insert(
              path: snapshot.selectedRootPaths[index],
              sortOrder: index,
              createdAtEpochMs:
                  createdAtByPath[snapshot.selectedRootPaths[index]] ?? now,
              lastIndexedAtEpochMs: Value(
                snapshot.metadata.lastIndexedAtEpochMs,
              ),
              lastIndexDurationMs: Value(snapshot.metadata.lastIndexDurationMs),
              lastIndexRunId: Value(snapshot.metadata.lastIndexRunId),
            ),
        ]);
        if (recordCompanions.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _database.fileRecords,
            recordCompanions,
          );
        }
        if (failureCompanions.isNotEmpty) {
          batch.insertAll(_database.accessFailures, failureCompanions);
        }
        batch.insertAll(_database.indexMetadata, _metadataCompanions(snapshot));
      });
    });
    persistenceStopwatch.stop();
    await _database
        .into(_database.indexMetadata)
        .insert(
          IndexMetadataCompanion.insert(
            key: _persistenceElapsedKey,
            value: persistenceStopwatch.elapsedMilliseconds.toString(),
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  @override
  Future<void> close() => _database.close();

  models.IndexSettings _settingsFromRows(List<IndexMetadataData> rows) {
    final value = rows
        .where((row) => row.key == _indexSettingsKey)
        .map((row) => row.value)
        .firstOrNull;
    if (value == null) return models.IndexSettings();
    try {
      final decoded = jsonDecode(value);
      if (decoded is Map) {
        return models.IndexSettings.fromDto(
          Map<Object?, Object?>.from(decoded),
        );
      }
    } on FormatException {
      // Fall back to defaults when settings are corrupt.
    }
    return models.IndexSettings();
  }

  PersistedIndexMetadata _metadataFromRows(List<IndexMetadataData> rows) {
    final values = <String, String>{for (final row in rows) row.key: row.value};
    int? parseOptional(String key) {
      final value = values[key];
      return value == null ? null : int.tryParse(value);
    }

    return PersistedIndexMetadata(
      schemaVersion:
          int.tryParse(values[_schemaVersionKey] ?? '') ??
          persistedIndexSchemaVersion,
      lastIndexedAtEpochMs: parseOptional(_lastIndexedAtKey),
      lastIndexDurationMs: parseOptional(_lastIndexDurationKey),
      lastIndexRunId: parseOptional(_lastIndexRunIdKey),
      indexGeneration: int.tryParse(values[_indexGenerationKey] ?? '') ?? 0,
      traversalElapsedMs: int.tryParse(values[_traversalElapsedKey] ?? '') ?? 0,
      metadataReads: int.tryParse(values[_metadataReadsKey] ?? '') ?? 0,
      fingerprintComparisons:
          int.tryParse(values[_fingerprintComparisonsKey] ?? '') ?? 0,
      changedRecordsCreated:
          int.tryParse(values[_changedRecordsCreatedKey] ?? '') ?? 0,
      persistenceElapsedMs:
          int.tryParse(values[_persistenceElapsedKey] ?? '') ?? 0,
    );
  }

  List<IndexMetadataCompanion> _metadataCompanions(
    PersistedIndexSnapshot snapshot,
  ) {
    final metadata = snapshot.metadata;
    final values = <String, String>{
      _schemaVersionKey: metadata.schemaVersion.toString(),
      _indexGenerationKey: metadata.indexGeneration.toString(),
      _traversalElapsedKey: metadata.traversalElapsedMs.toString(),
      _metadataReadsKey: metadata.metadataReads.toString(),
      _fingerprintComparisonsKey: metadata.fingerprintComparisons.toString(),
      _changedRecordsCreatedKey: metadata.changedRecordsCreated.toString(),
      _persistenceElapsedKey: metadata.persistenceElapsedMs.toString(),
      _indexSettingsKey: jsonEncode(snapshot.settings.toDto()),
      if (metadata.lastIndexedAtEpochMs != null)
        _lastIndexedAtKey: metadata.lastIndexedAtEpochMs.toString(),
      if (metadata.lastIndexDurationMs != null)
        _lastIndexDurationKey: metadata.lastIndexDurationMs.toString(),
      if (metadata.lastIndexRunId != null)
        _lastIndexRunIdKey: metadata.lastIndexRunId.toString(),
    };
    return [
      for (final entry in values.entries)
        IndexMetadataCompanion.insert(key: entry.key, value: entry.value),
    ];
  }

  String _rootForFailure(String failurePath, PersistedIndexSnapshot snapshot) {
    for (final root in snapshot.selectedRootPaths) {
      if (failurePath == root || failurePath.startsWith('$root/')) {
        return root;
      }
    }
    return failurePath;
  }
}
