import 'package:findora/core/models/domain_models.dart';

/// The maximum valid length of a search query in Unicode code points.
const int maximumSearchQueryCodePoints = 256;

/// The result of validating a query before it is sent to the search worker.
enum QueryValidationKind { empty, valid, tooLong }

/// A query validation result with its Unicode code-point length.
final class QueryValidation {
  const QueryValidation._(this.kind, this.codePointCount);

  final QueryValidationKind kind;
  final int codePointCount;

  bool get isValid => kind == QueryValidationKind.valid;
}

/// Counts Unicode code points rather than UTF-16 code units.
int unicodeCodePointCount(String value) => value.runes.length;

/// Applies the locale-independent normalization used for all search comparisons.
///
/// Dart's [String.toLowerCase] performs Unicode-aware, locale-independent case
/// conversion. Applying this one function to queries, filenames, and directory
/// paths ensures every comparison follows the same policy.
String caseFold(String value) => value.toLowerCase();

/// Validates a query without trimming it, because whitespace is searchable text.
QueryValidation validateSearchQuery(String query) {
  final codePointCount = unicodeCodePointCount(query);
  if (codePointCount == 0) {
    return const QueryValidation._(QueryValidationKind.empty, 0);
  }
  if (codePointCount > maximumSearchQueryCodePoints) {
    return QueryValidation._(QueryValidationKind.tooLong, codePointCount);
  }
  return QueryValidation._(QueryValidationKind.valid, codePointCount);
}

/// A pure match and its worker-computed deterministic relevance key.
final class SearchMatch {
  const SearchMatch({
    required this.record,
    required this.matchKind,
    required this.sortKey,
  });

  final FileRecord record;
  final SearchMatchKind matchKind;
  final SearchSortKey sortKey;

  SearchResult toSearchResult() =>
      SearchResult(record: record, matchKind: matchKind, sortKey: sortKey);
}

/// Performs pure matching and relevance-key construction for one record.
final class SearchMatcher {
  const SearchMatcher();

  /// Matches [record] against a case-folded, non-empty [normalizedQuery].
  ///
  /// Callers are responsible for query-length validation. The ordering of these
  /// checks gives contiguous filename matches precedence over directory matches
  /// and fuzzy-only matches, as required by the search relevance policy.
  SearchMatch? matchAny(FileRecord record, Iterable<String> normalizedTerms) {
    SearchMatch? strongest;
    for (final term in normalizedTerms) {
      final candidate = match(record, term);
      if (candidate == null) continue;
      if (strongest == null ||
          candidate.sortKey.compareTo(strongest.sortKey) < 0) {
        strongest = candidate;
      }
    }
    return strongest;
  }

  SearchMatch? matchFileNameAny(
    FileRecord record,
    Iterable<String> normalizedTerms,
  ) {
    SearchMatch? strongest;
    final foldedName = caseFold(record.name);
    for (final term in normalizedTerms) {
      final matchKind = _matchKind(foldedName, '', term);
      if (matchKind == null) continue;
      final candidate = SearchMatch(
        record: record,
        matchKind: matchKind,
        sortKey: SearchSortKey(
          matchRank: matchKind.index,
          fuzzySkippedCharacters: matchKind == SearchMatchKind.fuzzy
              ? _fuzzySkippedCharacters(foldedName, term)
              : 0,
          foldedName: foldedName,
          foldedDirectoryPath: caseFold(record.directoryPath),
          absolutePath: record.absolutePath,
        ),
      );
      if (strongest == null ||
          candidate.sortKey.compareTo(strongest.sortKey) < 0) {
        strongest = candidate;
      }
    }
    return strongest;
  }

  SearchMatch? match(FileRecord record, String normalizedQuery) {
    if (normalizedQuery.isEmpty) {
      return null;
    }

    final foldedName = caseFold(record.name);
    final foldedDirectoryPath = caseFold(record.directoryPath);
    final matchKind = _matchKind(
      foldedName,
      foldedDirectoryPath,
      normalizedQuery,
    );
    if (matchKind == null) {
      return null;
    }

    return SearchMatch(
      record: record,
      matchKind: matchKind,
      sortKey: SearchSortKey(
        matchRank: matchKind.index,
        fuzzySkippedCharacters: matchKind == SearchMatchKind.fuzzy
            ? _fuzzySkippedCharacters(foldedName, normalizedQuery)
            : 0,
        foldedName: foldedName,
        foldedDirectoryPath: foldedDirectoryPath,
        absolutePath: record.absolutePath,
      ),
    );
  }

  SearchMatchKind? _matchKind(
    String foldedName,
    String foldedDirectoryPath,
    String normalizedQuery,
  ) {
    if (foldedName.startsWith(normalizedQuery)) {
      return SearchMatchKind.namePrefixSubstring;
    }
    if (foldedName.contains(normalizedQuery)) {
      return SearchMatchKind.nameSubstring;
    }
    if (foldedDirectoryPath.contains(normalizedQuery)) {
      return SearchMatchKind.directorySubstring;
    }
    if (_isFuzzyMatch(foldedName, normalizedQuery)) {
      return SearchMatchKind.fuzzy;
    }
    return null;
  }

  bool _isFuzzyMatch(String foldedName, String normalizedQuery) {
    final nameCodePoints = foldedName.runes;
    var nextQueryIndex = 0;
    final queryCodePoints = normalizedQuery.runes.toList(growable: false);

    for (final nameCodePoint in nameCodePoints) {
      if (nameCodePoint == queryCodePoints[nextQueryIndex]) {
        nextQueryIndex += 1;
        if (nextQueryIndex == queryCodePoints.length) {
          return true;
        }
      }
    }
    return false;
  }

  int _fuzzySkippedCharacters(String foldedName, String normalizedQuery) {
    final nameCodePoints = foldedName.runes;
    final queryCodePoints = normalizedQuery.runes.toList(growable: false);
    var queryIndex = 0;
    var skippedCharacters = 0;
    var previousMatchIndex = -1;
    var nameIndex = 0;

    for (final nameCodePoint in nameCodePoints) {
      if (nameCodePoint == queryCodePoints[queryIndex]) {
        if (previousMatchIndex >= 0) {
          skippedCharacters += nameIndex - previousMatchIndex - 1;
        }
        previousMatchIndex = nameIndex;
        queryIndex += 1;
        if (queryIndex == queryCodePoints.length) {
          return skippedCharacters;
        }
      }
      nameIndex += 1;
    }

    throw StateError('A fuzzy-match score was requested for a non-match.');
  }
}
