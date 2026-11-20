const List<String> defaultExcludedDirectoryNames = <String>[
  '.aws-sam',
  '.cache',
  '.dart_tool',
  '.expo',
  '.git',
  '.gradle',
  '.mypy_cache',
  '.next',
  '.nuxt',
  '.parcel-cache',
  '.pytest_cache',
  '.ruff_cache',
  '.serverless',
  '.svelte-kit',
  '.terraform',
  '.tox',
  '.turbo',
  '.venv',
  '__pycache__',
  'bin',
  'build',
  'CMakeFiles',
  'cmake-build-debug',
  'cmake-build-release',
  'coverage',
  'dist',
  'node_modules',
  'obj',
  'out',
  'target',
  'venv',
];

const List<String> defaultExcludedFileExtensions = <String>[
  'a',
  'cache',
  'class',
  'dll',
  'dylib',
  'exe',
  'ilk',
  'log',
  'o',
  'obj',
  'pdb',
  'pyc',
  'pyo',
  'so',
  'tmp',
  'wasm',
];

/// Rules that control which filesystem entries the indexer visits.
final class IndexSettings {
  IndexSettings({
    this.skipHiddenFiles = true,
    this.skipHiddenDirectories = true,
    Iterable<String> excludedDirectoryNames = defaultExcludedDirectoryNames,
    Iterable<String> excludedFileExtensions = defaultExcludedFileExtensions,
  }) : excludedDirectoryNames = _normalizeSettings(excludedDirectoryNames),
       excludedFileExtensions = _normalizeSettings(excludedFileExtensions);

  final bool skipHiddenFiles;
  final bool skipHiddenDirectories;
  final List<String> excludedDirectoryNames;
  final List<String> excludedFileExtensions;

  IndexSettings copyWith({
    bool? skipHiddenFiles,
    bool? skipHiddenDirectories,
    Iterable<String>? excludedDirectoryNames,
    Iterable<String>? excludedFileExtensions,
  }) => IndexSettings(
    skipHiddenFiles: skipHiddenFiles ?? this.skipHiddenFiles,
    skipHiddenDirectories: skipHiddenDirectories ?? this.skipHiddenDirectories,
    excludedDirectoryNames:
        excludedDirectoryNames ?? this.excludedDirectoryNames,
    excludedFileExtensions:
        excludedFileExtensions ?? this.excludedFileExtensions,
  );

  Map<String, Object?> toDto() => <String, Object?>{
    'skipHiddenFiles': skipHiddenFiles,
    'skipHiddenDirectories': skipHiddenDirectories,
    'excludedDirectoryNames': excludedDirectoryNames,
    'excludedFileExtensions': excludedFileExtensions,
  };

  factory IndexSettings.fromDto(Map<Object?, Object?> dto) => IndexSettings(
    skipHiddenFiles: dto['skipHiddenFiles'] is bool
        ? dto['skipHiddenFiles']! as bool
        : true,
    skipHiddenDirectories: dto['skipHiddenDirectories'] is bool
        ? dto['skipHiddenDirectories']! as bool
        : true,
    excludedDirectoryNames: _settingsStringList(
      dto['excludedDirectoryNames'],
      defaultExcludedDirectoryNames,
    ),
    excludedFileExtensions: _settingsStringList(
      dto['excludedFileExtensions'],
      defaultExcludedFileExtensions,
    ),
  );

  @override
  bool operator ==(Object other) =>
      other is IndexSettings &&
      skipHiddenFiles == other.skipHiddenFiles &&
      skipHiddenDirectories == other.skipHiddenDirectories &&
      _listsEqual(excludedDirectoryNames, other.excludedDirectoryNames) &&
      _listsEqual(excludedFileExtensions, other.excludedFileExtensions);

  @override
  int get hashCode => Object.hash(
    skipHiddenFiles,
    skipHiddenDirectories,
    Object.hashAll(excludedDirectoryNames),
    Object.hashAll(excludedFileExtensions),
  );
}

List<String> _normalizeSettings(Iterable<String> values) =>
    List<String>.unmodifiable(
      values
          .map((value) => value.trim().toLowerCase())
          .where((value) => value.isNotEmpty)
          .toSet()
          .toList(growable: false),
    );

List<String> _settingsStringList(Object? value, List<String> fallback) {
  if (value is! List) return fallback;
  return value.whereType<String>().toList(growable: false);
}

bool _listsEqual<T>(List<T> left, List<T> right) {
  if (identical(left, right)) return true;
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}
