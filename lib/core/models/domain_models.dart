import 'dart:collection';

/// One readable, non-directory file captured from filesystem metadata.
///
/// Path values are supplied by the worker after host-path normalization. The
/// normalized absolute path is the session-stable record identifier.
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
  }) : id = _required(id, 'id'),
       rootPath = _required(rootPath, 'rootPath'),
       absolutePath = _required(absolutePath, 'absolutePath'),
       name = _required(name, 'name'),
       extension = extension.startsWith('.')
           ? extension.substring(1)
           : extension,
       fileType = _required(fileType, 'fileType'),
       directoryPath = _required(directoryPath, 'directoryPath') {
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
  };

  factory FileRecord.fromDto(Map<Object?, Object?> dto) {
    return FileRecord(
      id: _string(dto, 'id'),
      rootPath: _string(dto, 'rootPath'),
      absolutePath: _string(dto, 'absolutePath'),
      name: _string(dto, 'name'),
      extension: _string(dto, 'extension'),
      fileType: _string(dto, 'fileType'),
      directoryPath: _string(dto, 'directoryPath'),
      sizeBytes: _int(dto, 'sizeBytes'),
      modifiedAtEpochMs: _int(dto, 'modifiedAtEpochMs'),
    );
  }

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
      modifiedAtEpochMs == other.modifiedAtEpochMs;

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
  );
}

/// An immutable snapshot of one selected root's worker-owned file records.
///
/// The worker may keep a mutable map internally, but snapshots and messages
/// expose only this unmodifiable view. This type never belongs in UI state.
final class RootIndexPartition {
  RootIndexPartition({
    required String rootPath,
    required Map<String, FileRecord> recordsByAbsolutePath,
  }) : rootPath = _required(rootPath, 'rootPath'),
       recordsByAbsolutePath = UnmodifiableMapView(
         Map<String, FileRecord>.from(recordsByAbsolutePath),
       ) {
    for (final entry in this.recordsByAbsolutePath.entries) {
      if (entry.key != entry.value.absolutePath) {
        throw ArgumentError.value(
          entry.key,
          'recordsByAbsolutePath',
          'keys must be normalized record absolute paths',
        );
      }
    }
  }

  final String rootPath;
  final Map<String, FileRecord> recordsByAbsolutePath;

  Map<String, Object?> toDto() => <String, Object?>{
    'rootPath': rootPath,
    'records': recordsByAbsolutePath.values
        .map((record) => record.toDto())
        .toList(growable: false),
  };

  factory RootIndexPartition.fromDto(Map<Object?, Object?> dto) {
    final records = <String, FileRecord>{};
    for (final value in _list(dto, 'records')) {
      final record = FileRecord.fromDto(_map(value, 'records[]'));
      records[record.absolutePath] = record;
    }
    return RootIndexPartition(
      rootPath: _string(dto, 'rootPath'),
      recordsByAbsolutePath: records,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RootIndexPartition &&
      rootPath == other.rootPath &&
      _mapsEqual(recordsByAbsolutePath, other.recordsByAbsolutePath);

  @override
  int get hashCode => Object.hash(
    rootPath,
    Object.hashAllUnordered(recordsByAbsolutePath.entries),
  );
}

/// A path that could not be indexed, with a safe message for display.
final class AccessFailure {
  AccessFailure({
    required String path,
    required String message,
    required this.runId,
  }) : path = _required(path, 'path'),
       message = _required(message, 'message') {
    if (runId < 0) {
      throw ArgumentError.value(runId, 'runId', 'must not be negative');
    }
  }

  final String path;
  final String message;
  final int runId;

  Map<String, Object?> toDto() => <String, Object?>{
    'path': path,
    'message': message,
    'runId': runId,
  };

  factory AccessFailure.fromDto(Map<Object?, Object?> dto) => AccessFailure(
    path: _string(dto, 'path'),
    message: _string(dto, 'message'),
    runId: _int(dto, 'runId'),
  );

  @override
  bool operator ==(Object other) =>
      other is AccessFailure &&
      path == other.path &&
      message == other.message &&
      runId == other.runId;

  @override
  int get hashCode => Object.hash(path, message, runId);
}

enum SearchMatchKind {
  namePrefixSubstring,
  nameSubstring,
  directorySubstring,
  fuzzy,
}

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
    matchRank: _int(dto, 'matchRank'),
    fuzzySkippedCharacters: _int(dto, 'fuzzySkippedCharacters'),
    foldedName: _string(dto, 'foldedName'),
    foldedDirectoryPath: _string(dto, 'foldedDirectoryPath'),
    absolutePath: _string(dto, 'absolutePath'),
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

/// A record matched by the worker. No filesystem access occurs when rendering it.
final class SearchResult {
  const SearchResult({
    required this.record,
    required this.matchKind,
    required this.sortKey,
  });

  final FileRecord record;
  final SearchMatchKind matchKind;
  final SearchSortKey sortKey;

  Map<String, Object?> toDto() => <String, Object?>{
    'record': record.toDto(),
    'matchKind': matchKind.name,
    'sortKey': sortKey.toDto(),
  };

  factory SearchResult.fromDto(Map<Object?, Object?> dto) => SearchResult(
    record: FileRecord.fromDto(_map(dto['record'], 'record')),
    matchKind: _enumByName(
      SearchMatchKind.values,
      _string(dto, 'matchKind'),
      'matchKind',
    ),
    sortKey: SearchSortKey.fromDto(_map(dto['sortKey'], 'sortKey')),
  );

  @override
  bool operator ==(Object other) =>
      other is SearchResult &&
      record == other.record &&
      matchKind == other.matchKind &&
      sortKey == other.sortKey;

  @override
  int get hashCode => Object.hash(record, matchKind, sortKey);
}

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
      _listsEqual(results, other.results);

  @override
  int get hashCode =>
      Object.hash(pageIndex, pageCount, totalCount, Object.hashAll(results));
}

enum IndexStatus {
  idle,
  running,
  completed,
  completedWithAccessFailures,
  failed,
}

/// Indexing information that the UI can render without owning index partitions.
final class IndexState {
  IndexState({
    this.status = IndexStatus.idle,
    this.runId = 0,
    this.completedRoots = 0,
    this.totalRoots = 0,
    this.entriesExamined = 0,
    this.recordsCreated = 0,
    this.elapsedMs,
    List<AccessFailure> accessFailures = const <AccessFailure>[],
    this.error,
  }) : accessFailures = List<AccessFailure>.unmodifiable(accessFailures) {
    if (runId < 0 ||
        completedRoots < 0 ||
        totalRoots < 0 ||
        entriesExamined < 0 ||
        recordsCreated < 0 ||
        (elapsedMs != null && elapsedMs! < 0)) {
      throw ArgumentError(
        'Index counts and elapsed time must not be negative.',
      );
    }
    if (completedRoots > totalRoots) {
      throw ArgumentError('completedRoots cannot exceed totalRoots.');
    }
  }

  final IndexStatus status;
  final int runId;
  final int completedRoots;
  final int totalRoots;
  final int entriesExamined;
  final int recordsCreated;
  final int? elapsedMs;
  final List<AccessFailure> accessFailures;
  final String? error;

  factory IndexState.idle() => IndexState();

  @override
  bool operator ==(Object other) =>
      other is IndexState &&
      status == other.status &&
      runId == other.runId &&
      completedRoots == other.completedRoots &&
      totalRoots == other.totalRoots &&
      entriesExamined == other.entriesExamined &&
      recordsCreated == other.recordsCreated &&
      elapsedMs == other.elapsedMs &&
      _listsEqual(accessFailures, other.accessFailures) &&
      error == other.error;

  @override
  int get hashCode => Object.hash(
    status,
    runId,
    completedRoots,
    totalRoots,
    entriesExamined,
    recordsCreated,
    elapsedMs,
    Object.hashAll(accessFailures),
    error,
  );
}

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

enum FileAction { open, reveal, copyPath }

/// The result of a native file action, including safe information for errors.
final class ActionResult {
  ActionResult._({
    required this.action,
    required String absolutePath,
    required this.succeeded,
    String? message,
  }) : absolutePath = _required(absolutePath, 'absolutePath'),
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
    message: _required(message, 'message'),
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
    this.selectedResultId,
    this.locationError,
    this.lastActionResult,
  }) : selectedRootPaths = List<String>.unmodifiable(selectedRootPaths),
       indexState = indexState ?? IndexState.idle(),
       searchState = searchState ?? SearchState.idle(),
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
  final List<SearchResult> orderedResults;
  final int fileRecordCount;
  final int currentPageIndex;
  final String? selectedResultId;
  final String? locationError;
  final ActionResult? lastActionResult;

  FindoraState copyWith({
    List<String>? selectedRootPaths,
    String? query,
    IndexState? indexState,
    SearchState? searchState,
    List<SearchResult>? orderedResults,
    int? fileRecordCount,
    int? currentPageIndex,
    Object? selectedResultId = _unset,
    Object? locationError = _unset,
    Object? lastActionResult = _unset,
  }) => FindoraState(
    selectedRootPaths: selectedRootPaths ?? this.selectedRootPaths,
    query: query ?? this.query,
    indexState: indexState ?? this.indexState,
    searchState: searchState ?? this.searchState,
    orderedResults: orderedResults ?? this.orderedResults,
    fileRecordCount: fileRecordCount ?? this.fileRecordCount,
    currentPageIndex: currentPageIndex ?? this.currentPageIndex,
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
      _listsEqual(selectedRootPaths, other.selectedRootPaths) &&
      query == other.query &&
      indexState == other.indexState &&
      searchState == other.searchState &&
      _listsEqual(orderedResults, other.orderedResults) &&
      fileRecordCount == other.fileRecordCount &&
      currentPageIndex == other.currentPageIndex &&
      selectedResultId == other.selectedResultId &&
      locationError == other.locationError &&
      lastActionResult == other.lastActionResult;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(selectedRootPaths),
    query,
    indexState,
    searchState,
    Object.hashAll(orderedResults),
    fileRecordCount,
    currentPageIndex,
    selectedResultId,
    locationError,
    lastActionResult,
  );
}

const Object _unset = Object();

String _required(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'must not be empty');
  }
  return value;
}

String _string(Map<Object?, Object?> dto, String key) {
  final value = dto[key];
  if (value is! String) {
    throw FormatException('Expected a string for "$key".');
  }
  return value;
}

int _int(Map<Object?, Object?> dto, String key) {
  final value = dto[key];
  if (value is! int) {
    throw FormatException('Expected an integer for "$key".');
  }
  return value;
}

Map<Object?, Object?> _map(Object? value, String field) {
  if (value is! Map) {
    throw FormatException('Expected a map for "$field".');
  }
  return Map<Object?, Object?>.from(value);
}

List<Object?> _list(Map<Object?, Object?> dto, String key) {
  final value = dto[key];
  if (value is! List) {
    throw FormatException('Expected a list for "$key".');
  }
  return List<Object?>.from(value);
}

T _enumByName<T extends Enum>(List<T> values, String name, String field) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  throw FormatException('Unknown $field "$name".');
}

bool _listsEqual<T>(List<T> left, List<T> right) {
  if (identical(left, right)) return true;
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

bool _mapsEqual<K, V>(Map<K, V> left, Map<K, V> right) {
  if (identical(left, right)) return true;
  if (left.length != right.length) return false;
  for (final entry in left.entries) {
    if (entry.value != right[entry.key]) return false;
  }
  return true;
}
