import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/search/search_matcher.dart';

/// The worker-side result of validating, matching, ordering, and paginating a
/// query. [orderedResults] includes every match; a displayed page is derived
/// only when requested so no result is lost after the first 100 rows.
final class SearchEvaluation {
  SearchEvaluation({
    required this.queryValidation,
    required List<SearchResult> orderedResults,
  }) : orderedResults = List<SearchResult>.unmodifiable(orderedResults),
       totalCount = orderedResults.length,
       pageCount = _pageCountFor(orderedResults.length);

  final QueryValidation queryValidation;
  final List<SearchResult> orderedResults;
  final int totalCount;
  final int pageCount;

  /// Returns the complete, ordered selection for [pageIndex].
  ///
  /// An empty evaluation has no selectable pages and is represented by page
  /// zero with zero rows. A non-empty evaluation rejects indexes outside the
  /// calculated page range rather than silently selecting an unrelated page.
  ResultsPageViewModel page(int pageIndex) {
    if (pageCount == 0) {
      if (pageIndex != 0) {
        throw RangeError.range(pageIndex, 0, 0, 'pageIndex');
      }
      return ResultsPageViewModel(
        pageIndex: 0,
        pageCount: 0,
        totalCount: 0,
        results: const <SearchResult>[],
      );
    }
    if (pageIndex < 0 || pageIndex >= pageCount) {
      throw RangeError.range(pageIndex, 0, pageCount - 1, 'pageIndex');
    }

    final firstResultIndex = pageIndex * SearchEvaluator.resultsPerPage;
    final exclusiveEndIndex = firstResultIndex + SearchEvaluator.resultsPerPage;
    final finalResultIndex = exclusiveEndIndex > totalCount
        ? totalCount
        : exclusiveEndIndex;
    return ResultsPageViewModel(
      pageIndex: pageIndex,
      pageCount: pageCount,
      totalCount: totalCount,
      results: orderedResults.sublist(firstResultIndex, finalResultIndex),
    );
  }
}

/// Produces deterministic, deduplicated search results from index records.
final class SearchEvaluator {
  const SearchEvaluator({this.matcher = const SearchMatcher()});

  static const int resultsPerPage = 100;

  final SearchMatcher matcher;

  /// Returns no results for an empty or oversized [query].
  ///
  /// All values used for matching are case-folded by [SearchMatcher]. Duplicate
  /// absolute paths are resolved to their strongest relevance match before the
  /// final deterministic relevance ordering is applied.
  SearchEvaluation evaluate(Iterable<FileRecord> records, String query) {
    final queryValidation = validateSearchQuery(query);
    if (!queryValidation.isValid) {
      return SearchEvaluation(
        queryValidation: queryValidation,
        orderedResults: const <SearchResult>[],
      );
    }

    final normalizedQuery = caseFold(query);
    final matchesByAbsolutePath = <String, SearchMatch>{};
    for (final record in records) {
      final match = matcher.match(record, normalizedQuery);
      if (match == null) {
        continue;
      }

      final priorMatch = matchesByAbsolutePath[record.absolutePath];
      if (priorMatch == null || _compareMatches(match, priorMatch) < 0) {
        matchesByAbsolutePath[record.absolutePath] = match;
      }
    }

    final orderedMatches = matchesByAbsolutePath.values.toList()
      ..sort(_compareMatches);
    return SearchEvaluation(
      queryValidation: queryValidation,
      orderedResults: orderedMatches
          .map((match) => match.toSearchResult())
          .toList(growable: false),
    );
  }

  SearchEvaluation evaluateStructured(
    Iterable<FileRecord> records,
    StructuredSearchQuery query,
  ) {
    if (!query.understood) {
      return SearchEvaluation(
        queryValidation: validateSearchQuery('structured'),
        orderedResults: const <SearchResult>[],
      );
    }

    final matches = <SearchResult>[];
    final extensionSet = query.extensions.map(caseFold).toSet();
    for (final record in records) {
      if (query.modifiedFromEpochMs != null &&
          record.modifiedAtEpochMs < query.modifiedFromEpochMs!) {
        continue;
      }
      if (query.modifiedUntilEpochMs != null &&
          record.modifiedAtEpochMs >= query.modifiedUntilEpochMs!) {
        continue;
      }
      if (extensionSet.isNotEmpty &&
          !extensionSet.contains(caseFold(record.extension))) {
        continue;
      }

      final match = matcher.matchFileNameAny(record, query.nameTerms);
      if (query.nameTerms.isNotEmpty && match == null) {
        continue;
      }
      final result =
          match?.toSearchResult() ??
          SearchResult(
            record: record,
            matchKind: SearchMatchKind.nameSubstring,
            sortKey: SearchSortKey(
              matchRank: SearchMatchKind.nameSubstring.index,
              fuzzySkippedCharacters: 0,
              foldedName: caseFold(record.name),
              foldedDirectoryPath: caseFold(record.directoryPath),
              absolutePath: record.absolutePath,
            ),
          );
      matches.add(result);
    }

    matches.sort(
      (left, right) => _compareStructuredResults(left, right, query.sort),
    );
    return SearchEvaluation(
      queryValidation: validateSearchQuery('structured'),
      orderedResults: matches,
    );
  }

  static int _compareStructuredResults(
    SearchResult left,
    SearchResult right,
    StructuredSearchSort sort,
  ) {
    if (sort == StructuredSearchSort.relevance) {
      return _compareMatches(
        SearchMatch(
          record: left.record,
          matchKind: left.matchKind,
          sortKey: left.sortKey,
        ),
        SearchMatch(
          record: right.record,
          matchKind: right.matchKind,
          sortKey: right.sortKey,
        ),
      );
    }

    var comparison = switch (sort) {
      StructuredSearchSort.sizeDescending => right.record.sizeBytes.compareTo(
        left.record.sizeBytes,
      ),
      StructuredSearchSort.sizeAscending => left.record.sizeBytes.compareTo(
        right.record.sizeBytes,
      ),
      StructuredSearchSort.modifiedDescending =>
        right.record.modifiedAtEpochMs.compareTo(left.record.modifiedAtEpochMs),
      StructuredSearchSort.modifiedAscending =>
        left.record.modifiedAtEpochMs.compareTo(right.record.modifiedAtEpochMs),
      StructuredSearchSort.relevance => 0,
    };
    if (comparison != 0) return comparison;
    comparison = caseFold(
      left.record.name,
    ).compareTo(caseFold(right.record.name));
    if (comparison != 0) return comparison;
    comparison = caseFold(
      left.record.directoryPath,
    ).compareTo(caseFold(right.record.directoryPath));
    if (comparison != 0) return comparison;
    return left.record.absolutePath.compareTo(right.record.absolutePath);
  }

  static int _compareMatches(SearchMatch left, SearchMatch right) {
    final sortKeyComparison = left.sortKey.compareTo(right.sortKey);
    if (sortKeyComparison != 0) {
      return sortKeyComparison;
    }

    // This only decides which duplicate representation of the same absolute
    // path survives. It leaves the specified result sort key unchanged.
    final rootPathComparison = left.record.rootPath.compareTo(
      right.record.rootPath,
    );
    if (rootPathComparison != 0) {
      return rootPathComparison;
    }
    final nameComparison = left.record.name.compareTo(right.record.name);
    if (nameComparison != 0) {
      return nameComparison;
    }
    final directoryComparison = left.record.directoryPath.compareTo(
      right.record.directoryPath,
    );
    if (directoryComparison != 0) {
      return directoryComparison;
    }
    final extensionComparison = left.record.extension.compareTo(
      right.record.extension,
    );
    if (extensionComparison != 0) {
      return extensionComparison;
    }
    final fileTypeComparison = left.record.fileType.compareTo(
      right.record.fileType,
    );
    if (fileTypeComparison != 0) {
      return fileTypeComparison;
    }
    final sizeComparison = left.record.sizeBytes.compareTo(
      right.record.sizeBytes,
    );
    if (sizeComparison != 0) {
      return sizeComparison;
    }
    return left.record.modifiedAtEpochMs.compareTo(
      right.record.modifiedAtEpochMs,
    );
  }
}

int _pageCountFor(int totalCount) =>
    (totalCount + SearchEvaluator.resultsPerPage - 1) ~/
    SearchEvaluator.resultsPerPage;
