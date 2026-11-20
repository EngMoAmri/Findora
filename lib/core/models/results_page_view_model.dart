import 'search_result.dart';
import 'model_helpers.dart';

/// Results for the selected zero-based page; pages never contain over 100 rows.
final class ResultsPageViewModel {
  ResultsPageViewModel({
    required this.pageIndex,
    required this.pageCount,
    required this.totalCount,
    required List<SearchResult> results,
  }) : results = List<SearchResult>.unmodifiable(results) {
    if (pageIndex < 0 || pageCount < 0 || totalCount < 0) {
      throw ArgumentError('Page indexes and counts must not be negative.');
    }
    if (results.length > 100) {
      throw ArgumentError.value(
        results.length,
        'results',
        'must contain at most 100 results',
      );
    }
    if (pageCount == 0 &&
        (pageIndex != 0 || totalCount != 0 || results.isNotEmpty)) {
      throw ArgumentError(
        'An empty result collection has only page index zero.',
      );
    }
    if (pageCount > 0 && pageIndex >= pageCount) {
      throw ArgumentError.value(
        pageIndex,
        'pageIndex',
        'must select an existing page',
      );
    }
  }

  final int pageIndex;
  final int pageCount;
  final int totalCount;
  final List<SearchResult> results;

  @override
  bool operator ==(Object other) =>
      other is ResultsPageViewModel &&
      pageIndex == other.pageIndex &&
      pageCount == other.pageCount &&
      totalCount == other.totalCount &&
      modelListsEqual(results, other.results);

  @override
  int get hashCode =>
      Object.hash(pageIndex, pageCount, totalCount, Object.hashAll(results));
}
