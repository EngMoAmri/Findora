import 'model_helpers.dart';

final List<FileCategoryDefinition> defaultFileCategoryDefinitions =
    <FileCategoryDefinition>[
      FileCategoryDefinition(
        key: 'video',
        name: 'Video',
        extensions: <String>['mp4', 'mov', 'mkv', 'avi', 'webm', 'm4v'],
      ),
      FileCategoryDefinition(
        key: 'audio',
        name: 'Audio',
        extensions: <String>['mp3', 'wav', 'flac', 'aac', 'ogg', 'm4a'],
      ),
      FileCategoryDefinition(
        key: 'image',
        name: 'Image',
        extensions: <String>['jpg', 'jpeg', 'png', 'gif', 'webp', 'svg'],
      ),
      FileCategoryDefinition(
        key: 'document',
        name: 'Document',
        extensions: <String>['pdf', 'doc', 'docx', 'txt', 'rtf', 'odt'],
      ),
      FileCategoryDefinition(
        key: 'archive',
        name: 'Archive',
        extensions: <String>['zip', 'tar', 'gz', '7z', 'rar'],
      ),
    ];

final class FileCategoryDefinition {
  FileCategoryDefinition({
    required this.key,
    required String name,
    required Iterable<String> extensions,
  }) : name = _normalizeName(name),
       extensions = _normalizeExtensions(extensions) {
    requiredModelValue(key, 'key');
    if (this.extensions.isEmpty) {
      throw ArgumentError.value(extensions, 'extensions', 'must not be empty');
    }
  }

  final String key;
  final String name;
  final List<String> extensions;

  FileCategoryDefinition copyWith({
    String? name,
    Iterable<String>? extensions,
  }) => FileCategoryDefinition(
    key: key,
    name: name ?? this.name,
    extensions: extensions ?? this.extensions,
  );

  Map<String, Object?> toDto() => <String, Object?>{
    'key': key,
    'name': name,
    'extensions': extensions,
  };

  factory FileCategoryDefinition.fromDto(Map<Object?, Object?> dto) {
    final rawExtensions = dto['extensions'];
    if (rawExtensions is! List) {
      throw FormatException('Expected a list for "extensions".');
    }
    return FileCategoryDefinition(
      key: readModelString(dto, 'key'),
      name: readModelString(dto, 'name'),
      extensions: rawExtensions.whereType<String>(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FileCategoryDefinition &&
      key == other.key &&
      name == other.name &&
      modelListsEqual(extensions, other.extensions);

  @override
  int get hashCode => Object.hash(key, name, Object.hashAll(extensions));
}

String _normalizeName(String value) {
  final normalized = value.trim();
  if (normalized.isEmpty) {
    throw ArgumentError.value(value, 'name', 'must not be empty');
  }
  return normalized;
}

List<String> _normalizeExtensions(Iterable<String> values) {
  final normalized = values
      .map(
        (value) => value.trim().replaceFirst(RegExp(r'^\\.'), '').toLowerCase(),
      )
      .where((value) => value.isNotEmpty)
      .where((value) => !value.contains(RegExp(r'[\\\\/\s]')))
      .toSet()
      .toList(growable: false);
  if (normalized.any((value) => value.contains('.'))) {
    throw ArgumentError.value(values, 'extensions', 'must be extension names');
  }
  return List<String>.unmodifiable(normalized);
}

List<FileCategoryDefinition> normalizeFileCategories(
  Iterable<FileCategoryDefinition> values,
) {
  final categories = <FileCategoryDefinition>[];
  final keys = <String>{};
  for (final category in values) {
    if (!keys.add(category.key)) {
      throw ArgumentError.value(values, 'categories', 'keys must be unique');
    }
    categories.add(category);
  }
  if (categories.isEmpty) {
    throw ArgumentError.value(values, 'categories', 'must not be empty');
  }
  return List<FileCategoryDefinition>.unmodifiable(categories);
}
