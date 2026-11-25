import 'package:findora/core/models/domain_models.dart';

const int persistedIndexSchemaVersion = 1;

final class PersistedIndexMetadata {
  const PersistedIndexMetadata({
    this.schemaVersion = persistedIndexSchemaVersion,
    this.lastIndexedAtEpochMs,
    this.lastIndexDurationMs,
    this.lastIndexRunId,
    this.indexGeneration = 0,
    this.traversalElapsedMs = 0,
    this.metadataReads = 0,
    this.fingerprintComparisons = 0,
    this.changedRecordsCreated = 0,
    this.persistenceElapsedMs = 0,
  });

  final int schemaVersion;
  final int? lastIndexedAtEpochMs;
  final int? lastIndexDurationMs;
  final int? lastIndexRunId;
  final int indexGeneration;
  final int traversalElapsedMs;
  final int metadataReads;
  final int fingerprintComparisons;
  final int changedRecordsCreated;
  final int persistenceElapsedMs;
}

/// The stable index state restored before the worker begins accepting searches.
final class PersistedIndexSnapshot {
  PersistedIndexSnapshot({
    required List<String> selectedRootPaths,
    required Map<String, RootIndexPartition> partitions,
    required List<AccessFailure> accessFailures,
    IndexSettings? settings,
    SearchPreferences? searchPreferences,
    this.metadata = const PersistedIndexMetadata(),
  }) : selectedRootPaths = List<String>.unmodifiable(selectedRootPaths),
       partitions = Map<String, RootIndexPartition>.unmodifiable(
         Map<String, RootIndexPartition>.from(partitions),
       ),
       accessFailures = List<AccessFailure>.unmodifiable(accessFailures),
       settings = settings ?? IndexSettings(),
       searchPreferences = searchPreferences ?? SearchPreferences() {
    final roots = this.selectedRootPaths.toSet();
    if (roots.length != this.selectedRootPaths.length) {
      throw ArgumentError.value(
        selectedRootPaths,
        'selectedRootPaths',
        'must contain unique paths',
      );
    }
    for (final entry in this.partitions.entries) {
      if (entry.key != entry.value.rootPath || !roots.contains(entry.key)) {
        throw ArgumentError.value(
          entry.key,
          'partitions',
          'must identify a selected root partition',
        );
      }
    }
  }

  final List<String> selectedRootPaths;
  final Map<String, RootIndexPartition> partitions;
  final List<AccessFailure> accessFailures;
  final IndexSettings settings;
  final SearchPreferences searchPreferences;
  final PersistedIndexMetadata metadata;

  int get fileRecordCount => partitions.values.fold<int>(
    0,
    (count, partition) => count + partition.recordsByAbsolutePath.length,
  );

  factory PersistedIndexSnapshot.empty() => PersistedIndexSnapshot(
    selectedRootPaths: const <String>[],
    partitions: const <String, RootIndexPartition>{},
    accessFailures: const <AccessFailure>[],
  );
}
