import 'model_helpers.dart';

enum FileAction { open, reveal, copyPath }

/// The result of a native file action, including safe information for errors.
final class ActionResult {
  ActionResult._({
    required this.action,
    required String absolutePath,
    required this.succeeded,
    String? message,
  }) : absolutePath = requiredModelValue(absolutePath, 'absolutePath'),
       message = (message?.trim().isEmpty ?? true) ? null : message;

  factory ActionResult.success(FileAction action, String absolutePath) =>
      ActionResult._(
        action: action,
        absolutePath: absolutePath,
        succeeded: true,
      );

  factory ActionResult.failure(
    FileAction action,
    String absolutePath,
    String message,
  ) => ActionResult._(
    action: action,
    absolutePath: absolutePath,
    succeeded: false,
    message: requiredModelValue(message, 'message'),
  );

  final FileAction action;
  final String absolutePath;
  final bool succeeded;
  final String? message;

  @override
  bool operator ==(Object other) =>
      other is ActionResult &&
      action == other.action &&
      absolutePath == other.absolutePath &&
      succeeded == other.succeeded &&
      message == other.message;

  @override
  int get hashCode => Object.hash(action, absolutePath, succeeded, message);
}
