import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:watcher/watcher.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/path/path_policy.dart';
import 'package:findora/core/protocol/worker_protocol.dart';
import 'package:findora/core/services/application_services.dart';
import 'package:findora/core/locations/selected_location_reducers.dart';
import 'package:findora/core/search/search_evaluator.dart';
import 'package:findora/core/search/search_matcher.dart';
import 'package:findora/features/ai/domain/ai_services.dart';
import 'package:findora/features/ai/domain/ai_credential_store.dart';
import 'package:findora/core/di/providers.dart';
import 'package:findora/features/search/domain/index_cache_repository.dart';
import 'package:findora/features/search/domain/persisted_index_snapshot.dart';

/// The sole owner of the immutable UI-facing [FindoraState].
///
/// The worker remains the owner of its mutable index. This controller retains
/// only the latest immutable partition snapshot so it can supply prior records
/// to the next index run, including records preserved below denied paths.
final appControllerProvider = NotifierProvider<AppController, FindoraState>(
  AppController.new,
);

final class AppController extends Notifier<FindoraState> {
  final PathPolicy _pathPolicy = PathPolicy();
  final SelectedLocationReducers _locationReducers = SelectedLocationReducers();
  final Map<String, RootIndexPartition> _acceptedPartitions =
      <String, RootIndexPartition>{};
  final Map<int, int> _rootCountsByRun = <int, int>{};

  late final IndexSearchWorker _worker;
  late final NaturalLanguageQueryParser _naturalLanguageParser;
  late final StreamSubscription<WorkerEvent> _eventSubscription;
  int? _activeIndexRunId;
  int _nextIndexRunId = 0;
  int _indexGeneration = 0;
  int _latestSearchRequestId = 0;
  Timer? _searchDebounce;
  Timer? _fileChangeDebounce;
  final Set<String> _pendingChangedPaths = <String>{};
  final List<StreamSubscription<WatchEvent>> _fileWatchSubscriptions =
      <StreamSubscription<WatchEvent>>[];
  bool _pendingFileRefresh = false;
  Future<void>? _initialization;
  Future<void> _persistenceQueue = Future<void>.value();
  late final IndexCacheRepository _cacheRepository;
  late final AiCredentialStore _aiCredentialStore;
  bool _isDisposed = false;
  FileSearchQuery? _activeSqlQuery;

  @override
  FindoraState build() {
    _worker = ref.watch(indexSearchWorkerProvider);
    _naturalLanguageParser = ref.watch(naturalLanguageQueryParserProvider);
    _cacheRepository = ref.watch(indexCacheRepositoryProvider);
    _aiCredentialStore = ref.watch(aiCredentialStoreProvider);
    _eventSubscription = _worker.events.listen(
      _onWorkerEvent,
      onError: (_, __) =>
          _markWorkerFailure('The indexing worker connection failed.'),
    );
    ref.onDispose(() {
      _isDisposed = true;
      _searchDebounce?.cancel();
      _fileChangeDebounce?.cancel();
      unawaited(_stopFileWatchers());
      unawaited(_eventSubscription.cancel());
      _worker.dispose();
    });
    _initialization = Future<void>.microtask(_initialize);
    unawaited(_initialization!);
    return FindoraState();
  }

  Future<void> _initialize() async {
    var snapshot = PersistedIndexSnapshot.empty();
    try {
      snapshot = await _cacheRepository.load();
    } on Object {
      // A corrupt or unavailable cache must not prevent a fresh session.
    }
    if (_isDisposed) return;

    final preferences = await _loadSearchPreferences(
      snapshot.searchPreferences,
    );
    if (_isDisposed) return;

    _acceptedPartitions
      ..clear()
      ..addAll(snapshot.partitions);
    _indexGeneration = snapshot.metadata.indexGeneration;
    _nextIndexRunId = snapshot.metadata.lastIndexRunId ?? 0;

    final hasCompletedIndex = snapshot.metadata.lastIndexRunId != null;
    state = state.copyWith(
      selectedRootPaths: snapshot.selectedRootPaths,
      fileRecordCount: snapshot.fileRecordCount,
      indexSettings: snapshot.settings,
      preferences: preferences,
      indexState: IndexState(
        status: hasCompletedIndex
            ? snapshot.accessFailures.isEmpty
                  ? IndexStatus.completed
                  : IndexStatus.completedWithAccessFailures
            : IndexStatus.idle,
        runId: snapshot.metadata.lastIndexRunId ?? 0,
        completedRoots: hasCompletedIndex
            ? snapshot.selectedRootPaths.length
            : 0,
        totalRoots: snapshot.selectedRootPaths.length,
        elapsedMs: snapshot.metadata.lastIndexDurationMs,
        lastIndexedAtEpochMs: snapshot.metadata.lastIndexedAtEpochMs,
        accessFailures: snapshot.accessFailures,
      ),
    );

    try {
      await _worker.start();
      if (snapshot.selectedRootPaths.isNotEmpty) {
        await _restoreIndexInChunks(snapshot);
      }
    } on Object catch (_) {
      _markWorkerFailure('Unable to restore the indexing worker.');
    }

    await _restartFileWatchers(snapshot.selectedRootPaths);
    if (!_isDisposed) {
      state = state.copyWith(isInitializing: false);
    }
  }

  Future<SearchPreferences> _loadSearchPreferences(
    SearchPreferences persisted,
  ) async {
    final legacyApiKey = persisted.cloudApiKey.trim();
    String? secureApiKey;
    try {
      secureApiKey = await _aiCredentialStore.readApiKey();
    } on Object {
      // Keep legacy data usable if the platform credential service is
      // unavailable. It will be retried during the next application start.
      return persisted;
    }

    if (secureApiKey != null) {
      if (legacyApiKey.isNotEmpty) {
        try {
          await _cacheRepository.saveSearchPreferences(
            persisted.copyWith(cloudApiKey: ''),
          );
        } on Object {
          // The secure value is authoritative even if legacy cleanup fails.
        }
      }
      return persisted.copyWith(cloudApiKey: secureApiKey);
    }

    if (legacyApiKey.isEmpty) {
      return persisted.copyWith(cloudApiKey: '');
    }

    try {
      await _aiCredentialStore.writeApiKey(legacyApiKey);
    } on Object {
      // Keep the legacy value usable if migration cannot reach the keyring.
      return persisted;
    }

    try {
      await _cacheRepository.saveSearchPreferences(
        persisted.copyWith(cloudApiKey: ''),
      );
    } on Object {
      // The next launch can retry removing the legacy database value.
    }
    return persisted.copyWith(cloudApiKey: legacyApiKey);
  }

  Future<void> _restoreIndexInChunks(PersistedIndexSnapshot snapshot) async {
    const chunkSize = 512;
    var sentChunk = false;

    for (final partition in snapshot.partitions.values) {
      var chunk = <String, FileRecord>{};
      for (final entry in partition.recordsByAbsolutePath.entries) {
        chunk[entry.key] = entry.value;
        if (chunk.length < chunkSize) continue;

        await _sendRestoreChunk(partition.rootPath, chunk, append: sentChunk);
        sentChunk = true;
        chunk = <String, FileRecord>{};
        await Future<void>.delayed(Duration.zero);
      }

      if (chunk.isNotEmpty || partition.recordsByAbsolutePath.isEmpty) {
        await _sendRestoreChunk(partition.rootPath, chunk, append: sentChunk);
        sentChunk = true;
        await Future<void>.delayed(Duration.zero);
      }
    }

    await _worker.send(
      RestoreIndexCommand(
        partitions: const <String, RootIndexPartition>{},
        indexGeneration: _indexGeneration,
        append: sentChunk,
        isFinal: true,
      ),
    );
  }

  Future<void> _sendRestoreChunk(
    String rootPath,
    Map<String, FileRecord> records, {
    required bool append,
  }) => _worker.send(
    RestoreIndexCommand(
      partitions: <String, RootIndexPartition>{
        rootPath: RootIndexPartition(
          rootPath: rootPath,
          recordsByAbsolutePath: records,
        ),
      },
      indexGeneration: _indexGeneration,
      append: append,
      isFinal: false,
    ),
  );

  Future<void> _waitUntilInitialized() async {
    final initialization = _initialization;
    if (initialization != null) await initialization;
  }

  Future<void> _restartFileWatchers(Iterable<String> roots) async {
    await _stopFileWatchers();
    if (_isDisposed) return;

    final watcher = ref.read(fileChangeWatcherProvider);
    for (final rootPath in roots) {
      try {
        final subscription = watcher
            .watch(rootPath)
            .listen(_onFileSystemChange, onError: (_, __) {});
        _fileWatchSubscriptions.add(subscription);
      } on Object {
        // A root can disappear after it was selected. The next index run
        // still reports that access problem without interrupting the session.
      }
    }
  }

  Future<void> _stopFileWatchers() async {
    final subscriptions = List<StreamSubscription<WatchEvent>>.from(
      _fileWatchSubscriptions,
    );
    _fileWatchSubscriptions.clear();
    await Future.wait(
      subscriptions.map((subscription) => subscription.cancel()),
    );
  }

  void _onFileSystemChange(WatchEvent event) {
    if (_isDisposed) return;
    try {
      final normalizedPath = _pathPolicy.normalizeRoot(event.path);
      _pendingChangedPaths.add(normalizedPath);
      if (event.type == ChangeType.REMOVE) {
        _removeDisplayedResultsUnder(normalizedPath);
      }
    } on ArgumentError {
      return;
    }

    _fileChangeDebounce?.cancel();
    _fileChangeDebounce = Timer(const Duration(milliseconds: 750), () {
      if (_isDisposed) return;
      if (_activeIndexRunId != null) {
        _pendingFileRefresh = true;
        return;
      }
      unawaited(_dispatchPendingFileChanges());
    });
  }

  Future<void> _dispatchPendingFileChanges() async {
    if (_isDisposed || _activeIndexRunId != null) return;
    final paths = List<String>.from(_pendingChangedPaths);
    _pendingChangedPaths.clear();
    if (paths.isEmpty) return;
    await _refreshChangedPaths(paths);
  }

  Future<void> _refreshChangedPaths(Iterable<String> paths) async {
    await _waitUntilInitialized();
    if (_isDisposed || state.selectedRootPaths.isEmpty) return;

    final runId = ++_nextIndexRunId;
    _activeIndexRunId = runId;
    final previous = state.indexState;
    state = state.copyWith(
      indexState: IndexState(
        status: IndexStatus.running,
        runId: runId,
        completedRoots: 0,
        totalRoots: previous.totalRoots,
        elapsedMs: previous.elapsedMs,
        lastIndexedAtEpochMs: previous.lastIndexedAtEpochMs,
      ),
    );
    try {
      await _worker.send(
        RefreshIndexCommand(
          runId: runId,
          changedPaths: paths,
          settings: state.indexSettings,
        ),
      );
    } on Object catch (_) {
      if (_activeIndexRunId == runId) {
        _activeIndexRunId = null;
        _markWorkerFailure('Unable to update the changed files.');
      }
    }
  }

  void _removeDisplayedResultsUnder(String changedPath) {
    String normalizedPath;
    try {
      normalizedPath = _pathPolicy.normalizeRoot(changedPath);
    } on ArgumentError {
      return;
    }

    final remaining = state.orderedResults
        .where(
          (result) =>
              !_pathPolicy.isWithin(result.record.absolutePath, normalizedPath),
        )
        .toList(growable: false);
    if (remaining.length == state.orderedResults.length) return;

    final previous = state.searchState;
    state = state.copyWith(
      orderedResults: remaining,
      currentPageIndex: 0,
      selectedResultId: null,
      searchState: SearchState(
        requestId: previous.requestId,
        status: previous.status,
        elapsedMs: previous.elapsedMs,
        totalCount: remaining.length,
        warning: previous.warning,
        error: previous.error,
      ),
    );
  }

  void _schedulePendingFileRefresh() {
    if ((!_pendingFileRefresh && _pendingChangedPaths.isEmpty) || _isDisposed) {
      return;
    }
    _pendingFileRefresh = false;
    _fileChangeDebounce?.cancel();
    _fileChangeDebounce = Timer(const Duration(milliseconds: 100), () {
      if (!_isDisposed && _activeIndexRunId == null) {
        unawaited(_dispatchPendingFileChanges());
      }
    });
  }

  Future<void> _enqueuePersistence(Future<void> Function() write) {
    final operation = _persistenceQueue.then<void>((_) => write());
    _persistenceQueue = operation.catchError((Object _) {});
    return operation;
  }

  void _persistSnapshot(PersistedIndexSnapshot snapshot) {
    unawaited(
      _enqueuePersistence(() => _cacheRepository.saveCompletedIndex(snapshot))
          .catchError((Object _) {}),
    );
  }

  /// Saves new index rules and refreshes the selected roots with them.
  Future<void> updateIndexSettings(IndexSettings settings) async {
    await _waitUntilInitialized();
    if (_isDisposed || settings == state.indexSettings) return;

    state = state.copyWith(indexSettings: settings);
    try {
      await _cacheRepository.saveIndexSettings(settings);
    } on Object {
      // The in-memory settings remain usable for this session.
    }
    await reindex();
  }

  Future<void> updateSearchPreferences(SearchPreferences preferences) async {
    await _waitUntilInitialized();
    if (_isDisposed || preferences == state.preferences) return;
    state = state.copyWith(preferences: preferences);
    try {
      await _enqueuePersistence(
        () => _cacheRepository.saveSearchPreferences(preferences),
      );
    } on Object {
      // In-memory preferences remain usable for this session.
    }
  }

  Future<void> setNaturalLanguageSearchEnabled(bool enabled) async {
    await updateSearchPreferences(
      state.preferences.copyWith(naturalLanguageSearchEnabled: enabled),
    );
    if (enabled) {
      _activeSqlQuery = null;
      _searchDebounce?.cancel();
      state = state.copyWith(
        orderedResults: const <SearchResult>[],
        currentPageIndex: 0,
        selectedResultId: null,
        searchState: SearchState(requestId: ++_latestSearchRequestId),
      );
    } else {
      _refreshCurrentSearch();
    }
  }

  Future<void> updateFileCategories(
    Iterable<FileCategoryDefinition> categories,
  ) => updateSearchPreferences(
    state.preferences.copyWith(categories: categories),
  );

  Future<void> updateCloudAiSettings({
    required String apiKey,
    required String baseUrl,
    required String model,
  }) async {
    await _waitUntilInitialized();
    if (_isDisposed) return;

    final normalizedApiKey = apiKey.trim();
    try {
      if (normalizedApiKey.isEmpty) {
        await _aiCredentialStore.deleteApiKey();
      } else {
        await _aiCredentialStore.writeApiKey(normalizedApiKey);
      }
    } on Object {
      // Do not claim the credential was saved when the platform keyring is
      // unavailable. The existing in-memory and persisted state stays intact.
      return;
    }

    await updateSearchPreferences(
      state.preferences.copyWith(
        cloudApiKey: normalizedApiKey,
        cloudBaseUrl: baseUrl.trim(),
        cloudModel: model.trim(),
      ),
    );
  }

  /// Opens the native folder chooser and atomically admits one accessible root.
  ///
  /// A picker cancellation leaves the current state unchanged. Rejections keep
  /// all prior locations and expose an actionable, path-specific error.
  Future<void> selectLocations() async {
    await _waitUntilInitialized();
    if (_isDisposed) return;
    try {
      final choice = await ref.read(locationServiceProvider).chooseLocation();
      if (choice == null || _isDisposed) return;

      final normalizedPath = _pathPolicy.normalizeRoot(choice.path);
      final isAccessible = await ref
          .read(fileSystemProvider)
          .directoryExists(normalizedPath);
      if (_isDisposed) return;

      final admission = _locationReducers.admit(
        selectedRootPaths: state.selectedRootPaths,
        candidates: <LocationCandidate>[
          LocationCandidate(path: normalizedPath, isAccessible: isAccessible),
        ],
      );
      if (!admission.wasAdmitted) {
        state = state.copyWith(locationError: admission.error);
        return;
      }

      _indexGeneration++;
      state = state.copyWith(
        selectedRootPaths: admission.selectedRootPaths,
        locationError: null,
      );
      await _restartFileWatchers(admission.selectedRootPaths);
      await _enqueuePersistence(
        () => _cacheRepository.saveSelectedLocations(
          selectedRootPaths: admission.selectedRootPaths,
          savedAtEpochMs: ref.read(clockProvider).now().millisecondsSinceEpoch,
        ),
      );
    } on Object catch (_) {
      if (!_isDisposed) {
        state = state.copyWith(
          locationError: 'Unable to access the selected location.',
        );
      }
    }
  }

  /// Removes a root, selected descendant roots, and all accepted records below
  /// it before asking the worker to remove its corresponding partitions.
  Future<void> removeLocation(String rootPath) async {
    await _waitUntilInitialized();
    if (_isDisposed) return;
    final normalizedRoot = _pathPolicy.normalizeRoot(rootPath);
    final removal = _locationReducers.remove(
      selectedRootPaths: state.selectedRootPaths,
      records: _acceptedRecords(),
      rootPath: normalizedRoot,
    );
    if (removal.removedRootPaths.isEmpty) return;

    final activeRun = _activeIndexRunId;
    _activeIndexRunId = null;
    _indexGeneration++;
    _removeAcceptedRecordsWithin(normalizedRoot);

    final previousIndex = state.indexState;
    state = state.copyWith(
      selectedRootPaths: removal.selectedRootPaths,
      fileRecordCount: _acceptedRecordCount(),
      indexState: IndexState(
        status: IndexStatus.idle,
        runId: previousIndex.runId,
        elapsedMs: previousIndex.elapsedMs,
        lastIndexedAtEpochMs: previousIndex.lastIndexedAtEpochMs,
        accessFailures: previousIndex.accessFailures,
      ),
      locationError: null,
    );
    await _restartFileWatchers(removal.selectedRootPaths);

    try {
      await _enqueuePersistence(
        () => _cacheRepository.removeRoots(removal.removedRootPaths),
      );
    } on Object {
      // The accepted in-memory removal remains usable when cache cleanup fails.
    }

    try {
      if (activeRun != null) {
        await _worker.send(CancelIndexCommand(activeRun));
      }
      await _worker.send(
        RemoveRootCommand(
          rootPath: normalizedRoot,
          generation: _indexGeneration,
        ),
      );
    } on Object catch (_) {
      _markWorkerFailure(
        'Unable to remove the selected location from the index.',
      );
    }
  }

  /// Starts a new index run, cooperatively cancelling a still-running run.
  ///
  /// The previous accepted index and displayed results remain available until a
  /// completion event for this run is accepted.
  Future<void> reindex() async {
    await _waitUntilInitialized();
    if (_isDisposed) return;
    _pendingFileRefresh = false;
    _pendingChangedPaths.clear();
    final priorRun = _activeIndexRunId;
    if (priorRun != null) {
      try {
        await _worker.send(CancelIndexCommand(priorRun));
      } on Object catch (_) {
        // Starting the newer run is still safe because its run ID rejects
        // late events from the old run.
      }
    }

    final runId = ++_nextIndexRunId;
    final roots = List<String>.from(state.selectedRootPaths);
    _activeIndexRunId = runId;
    _rootCountsByRun[runId] = roots.length;
    final previous = state.indexState;
    state = state.copyWith(
      indexState: IndexState(
        status: IndexStatus.running,
        runId: runId,
        totalRoots: roots.length,
        elapsedMs: previous.elapsedMs,
        lastIndexedAtEpochMs: previous.lastIndexedAtEpochMs,
      ),
    );

    try {
      await _worker.send(
        StartIndexCommand(
          runId: runId,
          roots: roots,
          settings: state.indexSettings,
          priorRecordsByRoot: _acceptedPartitions,
        ),
      );
    } on Object catch (_) {
      if (_activeIndexRunId == runId) {
        _activeIndexRunId = null;
        _markWorkerFailure('Unable to start indexing.');
      }
    }
  }

  /// Updates the AI-mode draft without sending it to the parser or worker.
  void setQueryDraft(String query) {
    if (_isDisposed || query == state.query) return;
    _activeSqlQuery = null;
    _searchDebounce?.cancel();
    final requestId = ++_latestSearchRequestId;
    final validation = validateSearchQuery(query);
    if (validation.kind == QueryValidationKind.empty) {
      state = state.copyWith(
        query: query,
        orderedResults: const <SearchResult>[],
        currentPageIndex: 0,
        selectedResultId: null,
        searchState: SearchState(requestId: requestId),
      );
      return;
    }
    if (validation.kind == QueryValidationKind.tooLong) {
      state = state.copyWith(
        query: query,
        searchState: SearchState(
          requestId: requestId,
          status: SearchStatus.warning,
          warning:
              'Search queries can contain at most '
              '$maximumSearchQueryCodePoints Unicode code points.',
        ),
      );
      return;
    }
    state = state.copyWith(
      query: query,
      searchState: SearchState(requestId: requestId),
    );
  }

  /// Submits the current AI-mode draft for cloud interpretation and search.
  void submitSearch() => _refreshCurrentSearch();

  /// the required quiet interval. Invalid queries never reach the worker.
  void setQuery(String query) {
    if (_isDisposed || query == state.query) return;

    _activeSqlQuery = null;

    _searchDebounce?.cancel();
    final requestId = ++_latestSearchRequestId;
    final validation = validateSearchQuery(query);
    if (validation.kind == QueryValidationKind.empty) {
      state = state.copyWith(
        query: query,
        orderedResults: const <SearchResult>[],
        currentPageIndex: 0,
        selectedResultId: null,
        searchState: SearchState(requestId: requestId),
      );
      return;
    }
    if (validation.kind == QueryValidationKind.tooLong) {
      state = state.copyWith(
        query: query,
        orderedResults: const <SearchResult>[],
        currentPageIndex: 0,
        selectedResultId: null,
        searchState: SearchState(
          requestId: requestId,
          status: SearchStatus.warning,
          warning:
              'Search queries can contain at most '
              '$maximumSearchQueryCodePoints Unicode code points.',
        ),
      );
      return;
    }

    final previous = state.searchState;
    state = state.copyWith(
      query: query,
      searchState: SearchState(
        requestId: requestId,
        status: SearchStatus.waiting,
        elapsedMs: previous.elapsedMs,
        totalCount: previous.totalCount,
      ),
    );
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      unawaited(_dispatchSearch(requestId, query));
    });
  }

  /// Returns the complete result slice for the selected page.
  ResultsPageViewModel get selectedPage {
    final totalCount = state.searchState.totalCount;
    final pageCount =
        (totalCount + SearchEvaluator.resultsPerPage - 1) ~/
        SearchEvaluator.resultsPerPage;
    if (pageCount == 0) {
      return ResultsPageViewModel(
        pageIndex: 0,
        pageCount: 0,
        totalCount: 0,
        results: const <SearchResult>[],
      );
    }

    final pageIndex = state.currentPageIndex.clamp(0, pageCount - 1).toInt();
    return ResultsPageViewModel(
      pageIndex: pageIndex,
      pageCount: pageCount,
      totalCount: totalCount,
      results: state.orderedResults,
    );
  }

  /// Requests a new page from the worker without retaining every match in UI
  /// state. A new request ID prevents an older page response from winning.
  void _requestWorkerPage(int pageIndex) {
    final requestId = ++_latestSearchRequestId;
    final previous = state.searchState;
    state = state.copyWith(
      currentPageIndex: pageIndex,
      selectedResultId: null,
      searchState: SearchState(
        requestId: requestId,
        status: SearchStatus.waiting,
        elapsedMs: previous.elapsedMs,
        totalCount: previous.totalCount,
      ),
    );
    unawaited(_dispatchSearch(requestId, state.query, pageIndex: pageIndex));
  }

  /// Selects an existing page. Structured searches fetch only the requested
  /// page from SQLite; worker searches ask the isolate for one page at a time.
  Future<void> selectPage(int pageIndex) async {
    final currentPage = selectedPage;
    if (currentPage.pageCount == 0 ||
        pageIndex < 0 ||
        pageIndex >= currentPage.pageCount ||
        pageIndex == state.currentPageIndex) {
      return;
    }

    final sqlQuery = _activeSqlQuery;
    if (sqlQuery == null) {
      _requestWorkerPage(pageIndex);
      return;
    }
    if (sqlQuery.limitSpecified) {
      _setSelectedPage(pageIndex);
      return;
    }

    try {
      await _persistenceQueue;
      final nextPage = await _cacheRepository.searchFiles(
        query: sqlQuery.copyWith(
          limit: SearchEvaluator.resultsPerPage,
          offset: pageIndex * SearchEvaluator.resultsPerPage,
          limitSpecified: false,
        ),
        selectedRootPaths: state.selectedRootPaths,
      );
      if (_isDisposed || !identical(_activeSqlQuery, sqlQuery)) return;
      state = state.copyWith(
        orderedResults: nextPage.records.map(_sqlSearchResult).toList(),
        currentPageIndex: pageIndex,
        selectedResultId: null,
        searchState: SearchState(
          requestId: state.searchState.requestId,
          status: SearchStatus.completed,
          totalCount: state.searchState.totalCount,
        ),
      );
    } on Object catch (error) {
      if (!_isDisposed) {
        state = state.copyWith(
          searchState: SearchState(
            requestId: state.searchState.requestId,
            status: SearchStatus.warning,
            totalCount: state.searchState.totalCount,
            warning: 'Unable to load results page: $error',
          ),
        );
      }
    }
  }

  void _setSelectedPage(int pageIndex) {
    final firstResultIndex = pageIndex * SearchEvaluator.resultsPerPage;
    final lastResultIndex = (firstResultIndex + SearchEvaluator.resultsPerPage)
        .clamp(firstResultIndex, state.orderedResults.length)
        .toInt();
    final pageResultIds = state.orderedResults
        .sublist(firstResultIndex, lastResultIndex)
        .map((result) => result.record.id)
        .toSet();
    state = state.copyWith(
      currentPageIndex: pageIndex,
      selectedResultId: pageResultIds.contains(state.selectedResultId)
          ? state.selectedResultId
          : null,
    );
  }

  /// Selects an existing result on the visible page. Invalid or off-page IDs
  /// leave state unchanged so keyboard and pointer reducers remain bounded.
  void selectResult(String resultId) {
    final isVisible = selectedPage.results.any(
      (result) => result.record.id == resultId,
    );
    if (!isVisible || resultId == state.selectedResultId) return;
    state = state.copyWith(selectedResultId: resultId);
  }

  void sortResults(ResultSortField field, bool descending) {
    if (state.orderedResults.length < 2) return;
    final sorted = List<SearchResult>.from(state.orderedResults)
      ..sort((left, right) {
        final comparison = _compareRecordsForSort(
          left.record,
          right.record,
          field,
        );
        if (comparison != 0) return descending ? -comparison : comparison;
        return left.record.absolutePath.compareTo(right.record.absolutePath);
      });
    state = state.copyWith(
      orderedResults: sorted,
      currentPageIndex: 0,
      selectedResultId: null,
    );
  }

  int _compareRecordsForSort(
    FileRecord left,
    FileRecord right,
    ResultSortField field,
  ) {
    int compareStrings(String a, String b) =>
        caseFold(a).compareTo(caseFold(b));
    return switch (field) {
      ResultSortField.filename => compareStrings(left.name, right.name),
      ResultSortField.type => compareStrings(left.fileType, right.fileType),
      ResultSortField.directory => compareStrings(
        left.directoryPath,
        right.directoryPath,
      ),
      ResultSortField.size => left.sizeBytes.compareTo(right.sizeBytes),
      ResultSortField.modified => left.modifiedAtEpochMs.compareTo(
        right.modifiedAtEpochMs,
      ),
    };
  }

  /// Dispatches a native action for a current search result. Failures are
  Future<void> invokeFileAction(FileAction action, SearchResult result) async {
    SearchResult? currentResult;
    for (final candidate in state.orderedResults) {
      if (candidate.record.id == result.record.id) {
        currentResult = candidate;
        break;
      }
    }
    if (currentResult == null) return;

    ActionResult actionResult;
    try {
      final service = ref.read(fileActionServiceProvider);
      actionResult = switch (action) {
        FileAction.open => await service.open(currentResult.record),
        FileAction.reveal => await service.reveal(currentResult.record),
        FileAction.copyPath => await service.copyPath(currentResult.record),
      };
    } on Object catch (error) {
      actionResult = ActionResult.failure(
        action,
        currentResult.record.absolutePath,
        '${action.name} action error: ${error.runtimeType}',
      );
    }
    if (_isDisposed) return;
    recordFileActionResult(actionResult);
  }

  /// Records a native action result without changing the displayed results or
  /// selection.
  void recordFileActionResult(ActionResult result) {
    state = state.copyWith(lastActionResult: result.succeeded ? null : result);
  }

  void _refreshCurrentSearch() {
    final query = state.query;
    final validation = validateSearchQuery(query);
    if (validation.kind != QueryValidationKind.valid) {
      if (validation.kind == QueryValidationKind.empty &&
          state.orderedResults.isNotEmpty) {
        state = state.copyWith(
          orderedResults: const <SearchResult>[],
          currentPageIndex: 0,
          selectedResultId: null,
          searchState: SearchState(requestId: ++_latestSearchRequestId),
        );
      }
      return;
    }

    _searchDebounce?.cancel();
    final requestId = ++_latestSearchRequestId;
    final previous = state.searchState;
    state = state.copyWith(
      searchState: SearchState(
        requestId: requestId,
        status: SearchStatus.waiting,
        elapsedMs: previous.elapsedMs,
        totalCount: previous.totalCount,
      ),
    );
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      unawaited(_dispatchSearch(requestId, query));
    });
  }

  Future<void> _dispatchSearch(
    int requestId,
    String query, {
    int pageIndex = 0,
  }) async {
    if (_isDisposed ||
        requestId != _latestSearchRequestId ||
        query != state.query) {
      return;
    }
    await _waitUntilInitialized();
    if (_isDisposed ||
        requestId != _latestSearchRequestId ||
        query != state.query) {
      return;
    }
    final previous = state.searchState;
    state = state.copyWith(
      searchState: SearchState(
        requestId: requestId,
        status: SearchStatus.searching,
        elapsedMs: previous.elapsedMs,
        totalCount: previous.totalCount,
      ),
    );
    FileSearchQuery? structuredQuery;
    if (state.preferences.naturalLanguageSearchEnabled) {
      try {
        structuredQuery = await _naturalLanguageParser.parse(
          query: query,
          preferences: state.preferences,
          clock: ref.read(clockProvider),
        );
      } on QueryNotUnderstoodException catch (error) {
        _rejectNaturalLanguageSearch(requestId, error.message);
        return;
      } on CloudAiConfigurationException catch (error) {
        _rejectNaturalLanguageSearch(requestId, error.message);
        return;
      } on Object catch (error) {
        _rejectNaturalLanguageSearch(
          requestId,
          'Unable to interpret the search with the cloud provider: $error',
        );
        return;
      }
      if (_isDisposed ||
          requestId != _latestSearchRequestId ||
          query != state.query ||
          !state.preferences.naturalLanguageSearchEnabled) {
        return;
      }
    }
    if (structuredQuery != null) {
      _activeSqlQuery = structuredQuery;
      await _dispatchSqlSearch(requestId, structuredQuery);
      return;
    }
    try {
      await _worker.send(
        SearchCommand(
          requestId: requestId,
          indexGeneration: _indexGeneration,
          query: query,
          pageIndex: pageIndex,
        ),
      );
    } on Object catch (_) {
      if (_isDisposed || requestId != _latestSearchRequestId) return;
      final current = state.searchState;
      state = state.copyWith(
        searchState: SearchState(
          requestId: requestId,
          status: SearchStatus.failed,
          elapsedMs: current.elapsedMs,
          totalCount: current.totalCount,
          error: 'Unable to start search.',
        ),
      );
    }
  }

  Future<void> _dispatchSqlSearch(int requestId, FileSearchQuery query) async {
    try {
      await _persistenceQueue;
      final evaluation = await _cacheRepository.searchFiles(
        query: query,
        selectedRootPaths: state.selectedRootPaths,
      );
      if (_isDisposed || requestId != _latestSearchRequestId) return;
      final results = evaluation.records
          .map(_sqlSearchResult)
          .toList(growable: false);
      final totalCount =
          query.limitSpecified && evaluation.totalCount > query.limit
          ? query.limit
          : evaluation.totalCount;
      state = state.copyWith(
        orderedResults: results,
        currentPageIndex: 0,
        selectedResultId: null,
        searchState: SearchState(
          requestId: requestId,
          status: SearchStatus.completed,
          totalCount: totalCount,
        ),
      );
    } on Object catch (error) {
      if (_isDisposed || requestId != _latestSearchRequestId) return;
      _rejectNaturalLanguageSearch(
        requestId,
        'Unable to run the structured SQLite search: $error',
      );
    }
  }

  SearchResult _sqlSearchResult(FileRecord record) => SearchResult(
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

  void _rejectNaturalLanguageSearch(int requestId, String warning) {
    if (_isDisposed || requestId != _latestSearchRequestId) return;
    state = state.copyWith(
      orderedResults: const <SearchResult>[],
      currentPageIndex: 0,
      selectedResultId: null,
      searchState: SearchState(
        requestId: requestId,
        status: SearchStatus.warning,
        warning: warning,
      ),
    );
  }

  void _onWorkerEvent(WorkerEvent event) {
    if (_isDisposed) return;
    switch (event) {
      case IndexProgressEvent():
        _acceptProgress(event);
      case IndexRestoredEvent():
        _acceptRestoredIndex(event);
      case IndexCompletedEvent():
        _acceptCompletedIndex(event);
      case IndexPatchedEvent():
        _acceptPatchedIndex(event);
      case IndexCancelledEvent():
        _acceptCancellation(event);
      case SearchCompletedEvent():
        _acceptCompletedSearch(event);
      case OperationFailedEvent():
        _acceptOperationFailure(event);
    }
  }

  void _acceptRestoredIndex(IndexRestoredEvent event) {
    if (event.indexGeneration != _indexGeneration) return;
    if (event.recordCount != _acceptedRecordCount()) return;
  }

  void _acceptProgress(IndexProgressEvent event) {
    if (_activeIndexRunId != event.runId) return;
    final expectedRoots = _rootCountsByRun[event.runId];
    if (expectedRoots == null || event.totalRoots != expectedRoots) return;

    final previous = state.indexState;
    state = state.copyWith(
      indexState: IndexState(
        status: IndexStatus.running,
        runId: event.runId,
        completedRoots: event.completedRoots,
        totalRoots: event.totalRoots,
        entriesExamined: event.entriesExamined,
        recordsCreated: event.recordsCreated,
        elapsedMs: previous.elapsedMs,
        lastIndexedAtEpochMs: previous.lastIndexedAtEpochMs,
        accessFailures: previous.accessFailures,
      ),
    );
  }

  void _acceptCompletedIndex(IndexCompletedEvent event) {
    if (_activeIndexRunId != event.runId) return;
    _activeIndexRunId = null;
    _rootCountsByRun.remove(event.runId);
    _acceptedPartitions
      ..clear()
      ..addAll(event.partitions);
    _indexGeneration++;

    final previous = state.indexState;
    final indexedAtEpochMs = ref
        .read(clockProvider)
        .now()
        .millisecondsSinceEpoch;
    state = state.copyWith(
      fileRecordCount: _acceptedRecordCount(),
      indexState: IndexState(
        status: event.accessFailures.isEmpty
            ? IndexStatus.completed
            : IndexStatus.completedWithAccessFailures,
        runId: event.runId,
        completedRoots: previous.totalRoots,
        totalRoots: previous.totalRoots,
        entriesExamined: previous.entriesExamined,
        recordsCreated: previous.recordsCreated,
        elapsedMs: event.elapsedMs,
        lastIndexedAtEpochMs: indexedAtEpochMs,
        accessFailures: event.accessFailures,
      ),
    );
    _persistSnapshot(
      PersistedIndexSnapshot(
        selectedRootPaths: state.selectedRootPaths,
        partitions: _acceptedPartitions,
        accessFailures: event.accessFailures,
        settings: state.indexSettings,
        searchPreferences: state.preferences,
        metadata: PersistedIndexMetadata(
          lastIndexedAtEpochMs: indexedAtEpochMs,
          lastIndexDurationMs: event.elapsedMs,
          lastIndexRunId: event.runId,
          indexGeneration: _indexGeneration,
          traversalElapsedMs: event.traversalElapsedMs,
          metadataReads: event.metadataReads,
          fingerprintComparisons: event.fingerprintComparisons,
          changedRecordsCreated: event.changedRecordsCreated,
        ),
      ),
    );
    _refreshCurrentSearch();
    _schedulePendingFileRefresh();
  }

  void _acceptPatchedIndex(IndexPatchedEvent event) {
    if (_activeIndexRunId != event.runId) return;
    _activeIndexRunId = null;
    _acceptedPartitions.addAll(event.partitions);
    _indexGeneration++;

    final previous = state.indexState;
    final retainedFailures = previous.accessFailures.where(
      (failure) => !event.affectedRootPaths.any(
        (root) => _pathPolicy.isWithin(failure.path, root),
      ),
    );
    final accessFailures = <AccessFailure>[
      ...retainedFailures,
      ...event.accessFailures,
    ];
    final indexedAtEpochMs = ref
        .read(clockProvider)
        .now()
        .millisecondsSinceEpoch;
    state = state.copyWith(
      fileRecordCount: _acceptedRecordCount(),
      indexState: IndexState(
        status: accessFailures.isEmpty
            ? IndexStatus.completed
            : IndexStatus.completedWithAccessFailures,
        runId: event.runId,
        completedRoots: previous.totalRoots,
        totalRoots: previous.totalRoots,
        entriesExamined: previous.entriesExamined,
        recordsCreated: previous.recordsCreated,
        elapsedMs: event.elapsedMs,
        lastIndexedAtEpochMs: indexedAtEpochMs,
        accessFailures: accessFailures,
      ),
    );
    _persistSnapshot(
      PersistedIndexSnapshot(
        selectedRootPaths: state.selectedRootPaths,
        partitions: _acceptedPartitions,
        accessFailures: accessFailures,
        settings: state.indexSettings,
        searchPreferences: state.preferences,
        metadata: PersistedIndexMetadata(
          lastIndexedAtEpochMs: indexedAtEpochMs,
          lastIndexDurationMs: event.elapsedMs,
          lastIndexRunId: event.runId,
          indexGeneration: _indexGeneration,
        ),
      ),
    );
    _refreshCurrentSearch();
    _schedulePendingFileRefresh();
  }

  void _acceptCancellation(IndexCancelledEvent event) {
    if (_activeIndexRunId != event.runId) return;
    _activeIndexRunId = null;
    _rootCountsByRun.remove(event.runId);
    final previous = state.indexState;
    state = state.copyWith(
      indexState: IndexState(
        status: IndexStatus.idle,
        runId: event.runId,
        elapsedMs: previous.elapsedMs,
        lastIndexedAtEpochMs: previous.lastIndexedAtEpochMs,
        accessFailures: previous.accessFailures,
      ),
    );
  }

  void _acceptCompletedSearch(SearchCompletedEvent event) {
    if (event.requestId != _latestSearchRequestId ||
        event.indexGeneration != _indexGeneration) {
      return;
    }
    state = state.copyWith(
      orderedResults: event.orderedResults,
      currentPageIndex: event.pageIndex,
      selectedResultId: null,
      searchState: SearchState(
        requestId: event.requestId,
        status: SearchStatus.completed,
        elapsedMs: event.elapsedMs,
        totalCount: event.totalCount,
      ),
    );
  }

  void _acceptOperationFailure(OperationFailedEvent event) {
    if (event.runId != null && event.runId != _activeIndexRunId) return;
    if (event.indexGeneration != null &&
        event.indexGeneration != _indexGeneration) {
      return;
    }
    if (event.requestId != null && event.requestId != _latestSearchRequestId) {
      return;
    }

    final error =
        '${event.operation} failed for ${event.affectedPath}: '
        '${event.message}';
    if (event.operation == SearchCommand.typeName || event.requestId != null) {
      final previous = state.searchState;
      state = state.copyWith(
        searchState: SearchState(
          requestId: previous.requestId,
          status: SearchStatus.failed,
          elapsedMs: previous.elapsedMs,
          totalCount: previous.totalCount,
          error: error,
        ),
      );
      return;
    }
    _markWorkerFailure(error);
  }

  void _markWorkerFailure(String message) {
    if (_isDisposed) return;
    final previous = state.indexState;
    state = state.copyWith(
      indexState: IndexState(
        status: IndexStatus.failed,
        runId: previous.runId,
        completedRoots: previous.completedRoots,
        totalRoots: previous.totalRoots,
        entriesExamined: previous.entriesExamined,
        recordsCreated: previous.recordsCreated,
        elapsedMs: previous.elapsedMs,
        lastIndexedAtEpochMs: previous.lastIndexedAtEpochMs,
        accessFailures: previous.accessFailures,
        error: message,
      ),
    );
  }

  Iterable<FileRecord> _acceptedRecords() => _acceptedPartitions.values.expand(
    (partition) => partition.recordsByAbsolutePath.values,
  );

  int _acceptedRecordCount() =>
      _acceptedRecords().map((record) => record.absolutePath).toSet().length;

  void _removeAcceptedRecordsWithin(String rootPath) {
    final retained = <String, RootIndexPartition>{};
    for (final entry in _acceptedPartitions.entries) {
      if (_pathPolicy.isWithin(entry.key, rootPath)) continue;
      retained[entry.key] = RootIndexPartition(
        rootPath: entry.value.rootPath,
        recordsByAbsolutePath: <String, FileRecord>{
          for (final record in entry.value.recordsByAbsolutePath.values)
            if (!_pathPolicy.isWithin(record.absolutePath, rootPath))
              record.absolutePath: record,
        },
      );
    }
    _acceptedPartitions
      ..clear()
      ..addAll(retained);
  }
}
