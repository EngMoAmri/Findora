import 'model_helpers.dart';

/// One readable filesystem entry captured from metadata.
///
/// Directory entries have [isDirectory] set to true and use an empty
/// extension.
final class FileRecord {
  FileRecord({
    required String id,
    required String rootPath,
    required String absolutePath,
    required String name,
    required String extension,
    required String fileType,
    required String directoryPath,
    required this.sizeBytes,
    required this.modifiedAtEpochMs,
    this.isDirectory = false,
  }) : id = requiredModelValue(id, 'id'),
       rootPath = requiredModelValue(rootPath, 'rootPath'),
       absolutePath = requiredModelValue(absolutePath, 'absolutePath'),
       name = requiredModelValue(name, 'name'),
       extension = extension.startsWith('.')
           ? extension.substring(1)
           : extension,
       fileType = requiredModelValue(fileType, 'fileType'),
       directoryPath = requiredModelValue(directoryPath, 'directoryPath') {
    if (this.id != this.absolutePath) {
      throw ArgumentError.value(
        id,
        'id',
        'must equal the normalized absolute path',
      );
    }
    if (sizeBytes < 0) {
      throw ArgumentError.value(sizeBytes, 'sizeBytes', 'must not be negative');
    }
  }

  final String id;
  final String rootPath;
  final String absolutePath;
  final String name;
  final String extension;
  final String fileType;
  final String directoryPath;
  final int sizeBytes;

  /// File modification time as raw epoch milliseconds, not formatted text.
  final int modifiedAtEpochMs;

  /// True when this record represents a directory rather than a file.
  final bool isDirectory;

  Map<String, Object?> toDto() => <String, Object?>{
    'id': id,
    'rootPath': rootPath,
    'absolutePath': absolutePath,
    'name': name,
    'extension': extension,
    'fileType': fileType,
    'directoryPath': directoryPath,
    'sizeBytes': sizeBytes,
    'modifiedAtEpochMs': modifiedAtEpochMs,
    'isDirectory': isDirectory,
  };

  factory FileRecord.fromDto(Map<Object?, Object?> dto) => FileRecord(
    id: readModelString(dto, 'id'),
    rootPath: readModelString(dto, 'rootPath'),
    absolutePath: readModelString(dto, 'absolutePath'),
    name: readModelString(dto, 'name'),
    extension: readModelString(dto, 'extension'),
    fileType: readModelString(dto, 'fileType'),
    directoryPath: readModelString(dto, 'directoryPath'),
    sizeBytes: readModelInt(dto, 'sizeBytes'),
    modifiedAtEpochMs: readModelInt(dto, 'modifiedAtEpochMs'),
    isDirectory: dto['isDirectory'] is bool
        ? dto['isDirectory']! as bool
        : false,
  );

  @override
  bool operator ==(Object other) =>
      other is FileRecord &&
      id == other.id &&
      rootPath == other.rootPath &&
      absolutePath == other.absolutePath &&
      name == other.name &&
      extension == other.extension &&
      fileType == other.fileType &&
      directoryPath == other.directoryPath &&
      sizeBytes == other.sizeBytes &&
      modifiedAtEpochMs == other.modifiedAtEpochMs &&
      isDirectory == other.isDirectory;

  @override
  int get hashCode => Object.hash(
    id,
    rootPath,
    absolutePath,
    name,
    extension,
    fileType,
    directoryPath,
    sizeBytes,
    modifiedAtEpochMs,
    isDirectory,
  );
}
