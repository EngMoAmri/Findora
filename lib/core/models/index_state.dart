import 'access_failure.dart';
import 'model_helpers.dart';

enum IndexStatus {
  idle,
  running,
  completed,
  completedWithAccessFailures,
  failed,
}

/// Indexing information that the UI can render without owning index partitions.
final class IndexState {
  IndexState({
    this.status = IndexStatus.idle,
    this.runId = 0,
    this.completedRoots = 0,
    this.totalRoots = 0,
    this.entriesExamined = 0,
    this.recordsCreated = 0,
    this.elapsedMs,
    this.lastIndexedAtEpochMs,
    List<AccessFailure> accessFailures = const <AccessFailure>[],
    this.error,
  }) : accessFailures = List<AccessFailure>.unmodifiable(accessFailures) {
    if (runId < 0 ||
        completedRoots < 0 ||
        totalRoots < 0 ||
        entriesExamined < 0 ||
        recordsCreated < 0 ||
        (elapsedMs != null && elapsedMs! < 0) ||
        (lastIndexedAtEpochMs != null && lastIndexedAtEpochMs! < 0)) {
      throw ArgumentError(
        'Index counts and elapsed time must not be negative.',
      );
    }
    if (completedRoots > totalRoots) {
      throw ArgumentError('completedRoots cannot exceed totalRoots.');
    }
  }

  final IndexStatus status;
  final int runId;
  final int completedRoots;
  final int totalRoots;
  final int entriesExamined;
  final int recordsCreated;
  final int? elapsedMs;
  final int? lastIndexedAtEpochMs;
  final List<AccessFailure> accessFailures;
  final String? error;

  factory IndexState.idle() => IndexState();

  @override
  bool operator ==(Object other) =>
      other is IndexState &&
      status == other.status &&
      runId == other.runId &&
      completedRoots == other.completedRoots &&
      totalRoots == other.totalRoots &&
      entriesExamined == other.entriesExamined &&
      recordsCreated == other.recordsCreated &&
      elapsedMs == other.elapsedMs &&
      lastIndexedAtEpochMs == other.lastIndexedAtEpochMs &&
      modelListsEqual(accessFailures, other.accessFailures) &&
      error == other.error;

  @override
  int get hashCode => Object.hash(
    status,
    runId,
    completedRoots,
    totalRoots,
    entriesExamined,
    recordsCreated,
    elapsedMs,
    lastIndexedAtEpochMs,
    Object.hashAll(accessFailures),
    error,
  );
}
