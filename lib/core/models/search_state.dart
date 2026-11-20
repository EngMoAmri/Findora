enum SearchStatus { idle, waiting, searching, completed, warning, failed }

/// Search information that accompanies a displayed ordered result snapshot.
final class SearchState {
  SearchState({
    this.requestId = 0,
    this.status = SearchStatus.idle,
    this.elapsedMs,
    this.totalCount = 0,
    this.warning,
    this.error,
  }) {
    if (requestId < 0 ||
        totalCount < 0 ||
        (elapsedMs != null && elapsedMs! < 0)) {
      throw ArgumentError(
        'Search identifiers, counts, and elapsed time must not be negative.',
      );
    }
  }

  final int requestId;
  final SearchStatus status;
  final int? elapsedMs;
  final int totalCount;
  final String? warning;
  final String? error;

  factory SearchState.idle() => SearchState();

  @override
  bool operator ==(Object other) =>
      other is SearchState &&
      requestId == other.requestId &&
      status == other.status &&
      elapsedMs == other.elapsedMs &&
      totalCount == other.totalCount &&
      warning == other.warning &&
      error == other.error;

  @override
  int get hashCode =>
      Object.hash(requestId, status, elapsedMs, totalCount, warning, error);
}
