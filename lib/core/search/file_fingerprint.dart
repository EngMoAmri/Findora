import 'package:findora/core/models/domain_models.dart';

/// Cheap, stable filesystem metadata used to detect unchanged records.
final class FileFingerprint {
  const FileFingerprint({
    required this.sizeBytes,
    required this.modifiedAtEpochMs,
  });

  final int sizeBytes;
  final int modifiedAtEpochMs;

  bool matches(FileRecord record) =>
      record.sizeBytes == sizeBytes &&
      record.modifiedAtEpochMs == modifiedAtEpochMs;

  /// A persisted representation for diagnostics and future cache tooling.
  String get storageKey => '$sizeBytes:$modifiedAtEpochMs';
}
