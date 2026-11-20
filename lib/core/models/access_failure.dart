import 'model_helpers.dart';

/// A path that could not be indexed, with a safe message for display.
final class AccessFailure {
  AccessFailure({
    required String path,
    required String message,
    required this.runId,
  }) : path = requiredModelValue(path, 'path'),
       message = requiredModelValue(message, 'message') {
    if (runId < 0) {
      throw ArgumentError.value(runId, 'runId', 'must not be negative');
    }
  }

  final String path;
  final String message;
  final int runId;

  Map<String, Object?> toDto() => <String, Object?>{
    'path': path,
    'message': message,
    'runId': runId,
  };

  factory AccessFailure.fromDto(Map<Object?, Object?> dto) => AccessFailure(
    path: readModelString(dto, 'path'),
    message: readModelString(dto, 'message'),
    runId: readModelInt(dto, 'runId'),
  );

  @override
  bool operator ==(Object other) =>
      other is AccessFailure &&
      path == other.path &&
      message == other.message &&
      runId == other.runId;

  @override
  int get hashCode => Object.hash(path, message, runId);
}
