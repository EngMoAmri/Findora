import 'action_result.dart';
import 'index_settings.dart';
import 'index_state.dart';
import 'model_helpers.dart';
import 'search_preferences.dart';
import 'search_result.dart';
import 'search_state.dart';

/// The complete UI-owned application snapshot.
///
/// It deliberately contains no index partitions or record maps. Those mutable
/// structures remain owned by the background worker.
final class FindoraState {
  FindoraState({
    List<String> selectedRootPaths = const <String>[],
    this.query = '',
    IndexState? indexState,
    SearchState? searchState,
    List<SearchResult> orderedResults = const <SearchResult>[],
    this.fileRecordCount = 0,
    this.currentPageIndex = 0,
    this.isInitializing = true,
    IndexSettings? indexSettings,
    SearchPreferences? preferences,
    this.selectedResultId,
    this.locationError,
    this.lastActionResult,
  }) : selectedRootPaths = List<String>.unmodifiable(selectedRootPaths),
       indexState = indexState ?? IndexState.idle(),
       searchState = searchState ?? SearchState.idle(),
       indexSettings = indexSettings ?? IndexSettings(),
       preferences = preferences ?? SearchPreferences(),
       orderedResults = List<SearchResult>.unmodifiable(orderedResults) {
    if (currentPageIndex < 0 || fileRecordCount < 0) {
      throw ArgumentError(
        'Page and indexed-record counts must not be negative.',
      );
    }
    final roots = this.selectedRootPaths.toSet();
    if (roots.length != this.selectedRootPaths.length) {
      throw ArgumentError.value(
        selectedRootPaths,
        'selectedRootPaths',
        'must be unique',
      );
    }
    final resultIds = this.orderedResults
        .map((result) => result.record.id)
        .toSet();
    if (resultIds.length != this.orderedResults.length) {
      throw ArgumentError(
        'orderedResults must not contain duplicate absolute-path IDs.',
      );
    }
    if (selectedResultId != null && !resultIds.contains(selectedResultId)) {
      throw ArgumentError.value(
        selectedResultId,
        'selectedResultId',
        'must identify a displayed result',
      );
    }
  }

  final List<String> selectedRootPaths;
  final String query;
  final IndexState indexState;
  final SearchState searchState;
  final IndexSettings indexSettings;
  final SearchPreferences preferences;
  final List<SearchResult> orderedResults;
  final int fileRecordCount;
  final int currentPageIndex;
  final bool isInitializing;
  final String? selectedResultId;
  final String? locationError;
  final ActionResult? lastActionResult;

  FindoraState copyWith({
    List<String>? selectedRootPaths,
    String? query,
    IndexState? indexState,
    SearchState? searchState,
    IndexSettings? indexSettings,
    SearchPreferences? preferences,
    List<SearchResult>? orderedResults,
    int? fileRecordCount,
    int? currentPageIndex,
    bool? isInitializing,
    Object? selectedResultId = _unset,
    Object? locationError = _unset,
    Object? lastActionResult = _unset,
  }) => FindoraState(
    selectedRootPaths: selectedRootPaths ?? this.selectedRootPaths,
    query: query ?? this.query,
    indexState: indexState ?? this.indexState,
    searchState: searchState ?? this.searchState,
    indexSettings: indexSettings ?? this.indexSettings,
    preferences: preferences ?? this.preferences,
    orderedResults: orderedResults ?? this.orderedResults,
    fileRecordCount: fileRecordCount ?? this.fileRecordCount,
    currentPageIndex: currentPageIndex ?? this.currentPageIndex,
    isInitializing: isInitializing ?? this.isInitializing,
    selectedResultId: identical(selectedResultId, _unset)
        ? this.selectedResultId
        : selectedResultId as String?,
    locationError: identical(locationError, _unset)
        ? this.locationError
        : locationError as String?,
    lastActionResult: identical(lastActionResult, _unset)
        ? this.lastActionResult
        : lastActionResult as ActionResult?,
  );

  @override
  bool operator ==(Object other) =>
      other is FindoraState &&
      modelListsEqual(selectedRootPaths, other.selectedRootPaths) &&
      query == other.query &&
      indexState == other.indexState &&
      searchState == other.searchState &&
      indexSettings == other.indexSettings &&
      preferences == other.preferences &&
      modelListsEqual(orderedResults, other.orderedResults) &&
      fileRecordCount == other.fileRecordCount &&
      currentPageIndex == other.currentPageIndex &&
      isInitializing == other.isInitializing &&
      selectedResultId == other.selectedResultId &&
      locationError == other.locationError &&
      lastActionResult == other.lastActionResult;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(selectedRootPaths),
    query,
    indexState,
    searchState,
    indexSettings,
    preferences,
    Object.hashAll(orderedResults),
    fileRecordCount,
    currentPageIndex,
    isInitializing,
    selectedResultId,
    locationError,
    lastActionResult,
  );
}

const Object _unset = Object();
