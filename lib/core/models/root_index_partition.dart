import 'dart:collection';

import 'file_record.dart';
import 'model_helpers.dart';

/// An immutable snapshot of one selected root's worker-owned file records.
final class RootIndexPartition {
  RootIndexPartition({
    required String rootPath,
    required Map<String, FileRecord> recordsByAbsolutePath,
  }) : rootPath = requiredModelValue(rootPath, 'rootPath'),
       recordsByAbsolutePath = UnmodifiableMapView(
         Map<String, FileRecord>.from(recordsByAbsolutePath),
       ) {
    for (final entry in this.recordsByAbsolutePath.entries) {
      if (entry.key != entry.value.absolutePath) {
        throw ArgumentError.value(
          entry.key,
          'recordsByAbsolutePath',
          'keys must be normalized record absolute paths',
        );
      }
    }
  }

  final String rootPath;
  final Map<String, FileRecord> recordsByAbsolutePath;

  Map<String, Object?> toDto() => <String, Object?>{
    'rootPath': rootPath,
    'records': recordsByAbsolutePath.values
        .map((record) => record.toDto())
        .toList(growable: false),
  };

  factory RootIndexPartition.fromDto(Map<Object?, Object?> dto) {
    final records = <String, FileRecord>{};
    for (final value in readModelList(dto, 'records')) {
      final record = FileRecord.fromDto(readModelMap(value, 'records[]'));
      records[record.absolutePath] = record;
    }
    return RootIndexPartition(
      rootPath: readModelString(dto, 'rootPath'),
      recordsByAbsolutePath: records,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RootIndexPartition &&
      rootPath == other.rootPath &&
      modelMapsEqual(recordsByAbsolutePath, other.recordsByAbsolutePath);

  @override
  int get hashCode => Object.hash(
    rootPath,
    Object.hashAllUnordered(recordsByAbsolutePath.entries),
  );
}
