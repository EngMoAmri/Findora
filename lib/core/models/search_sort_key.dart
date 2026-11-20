import 'model_helpers.dart';

/// The worker-computed deterministic ordering data for a search match.
final class SearchSortKey implements Comparable<SearchSortKey> {
  const SearchSortKey({
    required this.matchRank,
    required this.fuzzySkippedCharacters,
    required this.foldedName,
    required this.foldedDirectoryPath,
    required this.absolutePath,
  });

  final int matchRank;
  final int fuzzySkippedCharacters;
  final String foldedName;
  final String foldedDirectoryPath;
  final String absolutePath;

  @override
  int compareTo(SearchSortKey other) {
    var comparison = matchRank.compareTo(other.matchRank);
    if (comparison != 0) return comparison;
    comparison = fuzzySkippedCharacters.compareTo(other.fuzzySkippedCharacters);
    if (comparison != 0) return comparison;
    comparison = foldedName.compareTo(other.foldedName);
    if (comparison != 0) return comparison;
    comparison = foldedDirectoryPath.compareTo(other.foldedDirectoryPath);
    if (comparison != 0) return comparison;
    return absolutePath.compareTo(other.absolutePath);
  }

  Map<String, Object?> toDto() => <String, Object?>{
    'matchRank': matchRank,
    'fuzzySkippedCharacters': fuzzySkippedCharacters,
    'foldedName': foldedName,
    'foldedDirectoryPath': foldedDirectoryPath,
    'absolutePath': absolutePath,
  };

  factory SearchSortKey.fromDto(Map<Object?, Object?> dto) => SearchSortKey(
    matchRank: readModelInt(dto, 'matchRank'),
    fuzzySkippedCharacters: readModelInt(dto, 'fuzzySkippedCharacters'),
    foldedName: readModelString(dto, 'foldedName'),
    foldedDirectoryPath: readModelString(dto, 'foldedDirectoryPath'),
    absolutePath: readModelString(dto, 'absolutePath'),
  );

  @override
  bool operator ==(Object other) =>
      other is SearchSortKey &&
      matchRank == other.matchRank &&
      fuzzySkippedCharacters == other.fuzzySkippedCharacters &&
      foldedName == other.foldedName &&
      foldedDirectoryPath == other.foldedDirectoryPath &&
      absolutePath == other.absolutePath;

  @override
  int get hashCode => Object.hash(
    matchRank,
    fuzzySkippedCharacters,
    foldedName,
    foldedDirectoryPath,
    absolutePath,
  );
}
