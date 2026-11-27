import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:watcher/watcher.dart';

import 'package:findora/features/search/view/app_controller.dart';
import 'package:findora/features/ai/domain/ai_credential_store.dart';
import 'package:findora/core/di/providers.dart';
import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/protocol/worker_protocol.dart';
import 'package:findora/core/services/application_services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final String _documentsRoot = p.join(p.current, 'documents');
final String _missingRoot = p.join(p.current, 'missing');

void main() {
  group('AppController', () {
    test(
      'accepts only the active index snapshot and retains access failures',
      () async {
        final worker = _FakeWorker();
        final container = _container(
          worker: worker,
          locationService: _FakeLocationService(
            choice: LocationChoice.directory(_documentsRoot),
          ),
        );
        addTearDown(container.dispose);
        final controller = container.read(appControllerProvider.notifier);
        await Future<void>.delayed(Duration.zero);

        await controller.selectLocations();
        await controller.reindex();
        expect(worker.commands.single, isA<StartIndexCommand>());

        worker.emit(
          const IndexProgressEvent(
            runId: 1,
            completedRoots: 1,
            totalRoots: 1,
            entriesExamined: 4,
            recordsCreated: 1,
          ),
        );
        final record = _record(p.join(_documentsRoot, 'report.txt'));
        worker.emit(
          IndexCompletedEvent(
            runId: 1,
            partitions: <String, RootIndexPartition>{
              _documentsRoot: RootIndexPartition(
                rootPath: _documentsRoot,
                recordsByAbsolutePath: <String, FileRecord>{record.id: record},
              ),
            },
            accessFailures: <AccessFailure>[
              AccessFailure(
                path: p.join(_documentsRoot, 'private'),
                message: 'Unable to read filesystem metadata at this path.',
                runId: 1,
              ),
            ],
            elapsedMs: 12,
          ),
        );

        expect(container.read(appControllerProvider).fileRecordCount, 1);
        expect(
          container.read(appControllerProvider).indexState.status,
          IndexStatus.completedWithAccessFailures,
        );
        expect(container.read(appControllerProvider).indexState.elapsedMs, 12);
        expect(
          container
              .read(appControllerProvider)
              .indexState
              .accessFailures
              .single
              .path,
          p.join(_documentsRoot, 'private'),
        );

        worker.emit(
          IndexCompletedEvent(
            runId: 0,
            partitions: const <String, RootIndexPartition>{},
            accessFailures: const <AccessFailure>[],
            elapsedMs: 1,
          ),
        );
        expect(container.read(appControllerProvider).fileRecordCount, 1);
        expect(container.read(appControllerProvider).indexState.elapsedMs, 12);
      },
    );

    test('cancels active work and removes selected-root records before worker acknowledgement', () async {
      final worker = _FakeWorker();
      final container = _container(
        worker: worker,
        locationService: _FakeLocationService(
          choice: LocationChoice.directory(_documentsRoot),
        ),
      );
      addTearDown(container.dispose);
      final controller = container.read(appControllerProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      await controller.selectLocations();
      await controller.reindex();
      final record = _record(p.join(_documentsRoot, 'report.txt'));
      worker.emit(
        IndexCompletedEvent(
          runId: 1,
          partitions: <String, RootIndexPartition>{
            _documentsRoot: RootIndexPartition(
              rootPath: _documentsRoot,
              recordsByAbsolutePath: <String, FileRecord>{record.id: record},
            ),
          },
          accessFailures: const <AccessFailure>[],
          elapsedMs: 1,
        ),
      );
      await controller.reindex();
      await controller.removeLocation(_documentsRoot);

      expect(container.read(appControllerProvider).selectedRootPaths, isEmpty);
      expect(container.read(appControllerProvider).fileRecordCount, 0);
      expect(
        worker.commands.whereType<CancelIndexCommand>().map(
          (command) => command.runId,
        ),
        contains(2),
      );
      expect(
        worker.commands.whereType<RemoveRootCommand>().single.rootPath,
        _documentsRoot,
      );
    });

    test(
      'keeps accepted index when location, worker, and action errors occur',
      () async {
        final worker = _FakeWorker();
        final locationService = _FakeLocationService(
          choice: LocationChoice.directory(_documentsRoot),
        );
        final container = _container(
          worker: worker,
          locationService: locationService,
        );
        addTearDown(container.dispose);
        final controller = container.read(appControllerProvider.notifier);
        await Future<void>.delayed(Duration.zero);

        await controller.selectLocations();
        await controller.reindex();
        final record = _record(p.join(_documentsRoot, 'report.txt'));
        worker.emit(
          IndexCompletedEvent(
            runId: 1,
            partitions: <String, RootIndexPartition>{
              _documentsRoot: RootIndexPartition(
                rootPath: _documentsRoot,
                recordsByAbsolutePath: <String, FileRecord>{record.id: record},
              ),
            },
            accessFailures: const <AccessFailure>[],
            elapsedMs: 1,
          ),
        );

        locationService.choice = LocationChoice.directory(_missingRoot);
        locationService.fileSystemAccessible = false;
        await controller.selectLocations();
        controller.recordFileActionResult(
          ActionResult.failure(
            FileAction.open,
            record.absolutePath,
            'not found',
          ),
        );
        worker.emit(
          OperationFailedEvent(
            operation: 'workerLifecycle',
            errorKind: 'transport',
            affectedPath: '<worker>',
            message: 'connection closed',
          ),
        );

        final state = container.read(appControllerProvider);
        expect(state.fileRecordCount, 1);
        expect(state.selectedRootPaths, <String>[_documentsRoot]);
        expect(state.locationError, contains(_missingRoot));
        expect(state.lastActionResult?.absolutePath, record.absolutePath);
        expect(state.indexState.status, IndexStatus.failed);
      },
    );
    test('coalesces filesystem changes into one automatic reindex', () async {
      final worker = _FakeWorker();
      final watcher = _FakeFileChangeWatcher();
      final container = _container(
        worker: worker,
        locationService: _FakeLocationService(
          choice: LocationChoice.directory(_documentsRoot),
        ),
        fileChangeWatcher: watcher,
      );
      addTearDown(container.dispose);
      addTearDown(watcher.dispose);
      final controller = container.read(appControllerProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      await controller.selectLocations();
      watcher.emit(
        WatchEvent(ChangeType.MODIFY, p.join(_documentsRoot, 'report.txt')),
      );
      watcher.emit(
        WatchEvent(ChangeType.MODIFY, p.join(_documentsRoot, 'report.txt')),
      );
      await Future<void>.delayed(const Duration(milliseconds: 900));

      expect(worker.commands.whereType<RefreshIndexCommand>(), hasLength(1));
    });

    test('stores cloud AI credentials outside SQLite', () async {
      final worker = _FakeWorker();
      final credentialStore = _FakeAiCredentialStore();
      final container = _container(
        worker: worker,
        locationService: _FakeLocationService(),
        aiCredentialStore: credentialStore,
      );
      addTearDown(container.dispose);
      final controller = container.read(appControllerProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      await controller.updateCloudAiSettings(
        apiKey: 'secret-api-key',
        baseUrl: 'https://example.test/v1',
        model: 'test-model',
      );

      expect(credentialStore.apiKey, 'secret-api-key');
      final preferences = await container
          .read(indexCacheRepositoryProvider)
          .load();
      expect(preferences.searchPreferences.cloudApiKey, isEmpty);
      expect(
        preferences.searchPreferences.cloudBaseUrl,
        'https://example.test/v1',
      );
    });
  });
  _task64Tests();
}

ProviderContainer _container({
  required _FakeWorker worker,
  required _FakeLocationService locationService,
  _FakeFileActionService? fileActionService,
  FileChangeWatcher? fileChangeWatcher,
  AiCredentialStore? aiCredentialStore,
}) => ProviderContainer(
  overrides: [
    indexSearchWorkerProvider.overrideWithValue(worker),
    aiCredentialStoreProvider.overrideWithValue(
      aiCredentialStore ?? _FakeAiCredentialStore(),
    ),
    locationServiceProvider.overrideWithValue(locationService),
    fileActionServiceProvider.overrideWithValue(
      fileActionService ?? _FakeFileActionService(),
    ),
    fileSystemProvider.overrideWithValue(locationService),
    fileChangeWatcherProvider.overrideWithValue(
      fileChangeWatcher ?? _FakeFileChangeWatcher(),
    ),
  ],
);

FileRecord _record(String path) => FileRecord(
  id: path,
  rootPath: _documentsRoot,
  absolutePath: path,
  name: p.basename(path),
  extension: p.extension(path).replaceFirst('.', ''),
  fileType: 'TXT',
  directoryPath: p.dirname(path),
  sizeBytes: 5,
  modifiedAtEpochMs: 0,
);

class _FakeAiCredentialStore implements AiCredentialStore {
  String? apiKey;

  @override
  Future<String?> readApiKey() async => apiKey;

  @override
  Future<void> writeApiKey(String apiKey) async {
    this.apiKey = apiKey;
  }

  @override
  Future<void> deleteApiKey() async {
    apiKey = null;
  }
}

class _FakeWorker implements IndexSearchWorker {
  final StreamController<WorkerEvent> _events =
      StreamController<WorkerEvent>.broadcast(sync: true);
  final List<WorkerCommand> commands = <WorkerCommand>[];
  int startCalls = 0;
  bool disposed = false;

  @override
  Stream<WorkerEvent> get events => _events.stream;

  @override
  void dispose() {
    disposed = true;
    unawaited(_events.close());
  }

  void emit(WorkerEvent event) => _events.add(event);

  @override
  Future<void> send(WorkerCommand command) async {
    commands.add(command);
  }

  @override
  Future<void> shutdown() async {}

  @override
  Future<void> start() async {
    startCalls++;
  }
}

class _FakeLocationService implements LocationService, FileSystem {
  _FakeLocationService({this.choice});

  LocationChoice? choice;
  bool fileSystemAccessible = true;

  @override
  Future<LocationChoice?> chooseLocation() async => choice;

  @override
  Future<bool> directoryExists(String path) async => fileSystemAccessible;

  @override
  Future<List<MountedRoot>> listMountedRoots() async => const <MountedRoot>[];
}

class _FakeFileChangeWatcher implements FileChangeWatcher {
  final StreamController<WatchEvent> _events =
      StreamController<WatchEvent>.broadcast(sync: true);

  @override
  Stream<WatchEvent> watch(String rootPath) => _events.stream;

  void emit(WatchEvent event) => _events.add(event);

  void dispose() => unawaited(_events.close());
}

void _task64Tests() {
  test(
    'dispatches only the newest eligible query and ignores stale replies',
    () async {
      final worker = _FakeWorker();
      final container = _container(
        worker: worker,
        locationService: _FakeLocationService(),
      );
      addTearDown(container.dispose);
      final controller = container.read(appControllerProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      controller.setQuery('old');
      controller.setQuery('report');
      await Future<void>.delayed(const Duration(milliseconds: 300));

      final command = worker.commands.whereType<SearchCommand>().single;
      expect(command.requestId, 2);
      expect(command.indexGeneration, 0);
      expect(command.query, 'report');
      expect(
        container.read(appControllerProvider).searchState.status,
        SearchStatus.searching,
      );

      worker.emit(
        SearchCompletedEvent(
          requestId: 1,
          indexGeneration: 0,
          orderedResults: <SearchResult>[
            _result(p.join(_documentsRoot, 'old.txt')),
          ],
          totalCount: 1,
          elapsedMs: 1,
        ),
      );
      expect(container.read(appControllerProvider).orderedResults, isEmpty);

      worker.emit(
        SearchCompletedEvent(
          requestId: command.requestId,
          indexGeneration: command.indexGeneration + 1,
          orderedResults: <SearchResult>[
            _result(p.join(_documentsRoot, 'stale-index.txt')),
          ],
          totalCount: 1,
          elapsedMs: 1,
        ),
      );
      expect(container.read(appControllerProvider).orderedResults, isEmpty);

      final accepted = _result(p.join(_documentsRoot, 'report.txt'));
      worker.emit(
        SearchCompletedEvent(
          requestId: command.requestId,
          indexGeneration: command.indexGeneration,
          orderedResults: <SearchResult>[accepted],
          totalCount: 1,
          elapsedMs: 4,
        ),
      );
      final state = container.read(appControllerProvider);
      expect(state.orderedResults, <SearchResult>[accepted]);
      expect(state.searchState.status, SearchStatus.completed);
      expect(state.searchState.elapsedMs, 4);
      expect(state.searchState.totalCount, 1);
    },
  );

  test(
    'clears empty and oversized queries without changing indexed records',
    () async {
      final worker = _FakeWorker();
      final container = _container(
        worker: worker,
        locationService: _FakeLocationService(
          choice: LocationChoice.directory(_documentsRoot),
        ),
      );
      addTearDown(container.dispose);
      final controller = container.read(appControllerProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      await controller.selectLocations();
      await controller.reindex();
      final indexedRecord = _record(p.join(_documentsRoot, 'report.txt'));
      worker.emit(
        IndexCompletedEvent(
          runId: 1,
          partitions: <String, RootIndexPartition>{
            _documentsRoot: RootIndexPartition(
              rootPath: _documentsRoot,
              recordsByAbsolutePath: <String, FileRecord>{
                indexedRecord.id: indexedRecord,
              },
            ),
          },
          accessFailures: const <AccessFailure>[],
          elapsedMs: 1,
        ),
      );

      controller.setQuery('report');
      await Future<void>.delayed(const Duration(milliseconds: 300));
      controller.setQuery('');
      expect(container.read(appControllerProvider).orderedResults, isEmpty);
      expect(container.read(appControllerProvider).fileRecordCount, 1);

      controller.setQuery('x' * 257);
      final state = container.read(appControllerProvider);
      expect(state.orderedResults, isEmpty);
      expect(state.fileRecordCount, 1);
      expect(state.searchState.status, SearchStatus.warning);
      expect(state.searchState.warning, contains('256'));
      expect(worker.commands.whereType<SearchCommand>(), hasLength(1));
    },
  );

  test('bounds page and result selection to the current page', () async {
    final worker = _FakeWorker();
    final container = _container(
      worker: worker,
      locationService: _FakeLocationService(),
    );
    addTearDown(container.dispose);
    final controller = container.read(appControllerProvider.notifier);
    await Future<void>.delayed(Duration.zero);

    controller.setQuery('r');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final results = List<SearchResult>.generate(
      101,
      (index) => _result(p.join(_documentsRoot, 'report-$index.txt')),
    );
    final firstPage = results.sublist(0, 100);
    final secondPage = results.sublist(100);
    worker.emit(
      SearchCompletedEvent(
        requestId: 1,
        indexGeneration: 0,
        orderedResults: firstPage,
        totalCount: results.length,
        elapsedMs: 1,
        pageIndex: 0,
      ),
    );

    controller.selectResult(firstPage[0].record.id);
    controller.selectResult(secondPage[0].record.id);
    expect(
      container.read(appControllerProvider).selectedResultId,
      firstPage[0].record.id,
    );
    await controller.selectPage(1);
    final pageCommand = worker.commands.whereType<SearchCommand>().last;
    expect(pageCommand.pageIndex, 1);
    worker.emit(
      SearchCompletedEvent(
        requestId: pageCommand.requestId,
        indexGeneration: pageCommand.indexGeneration,
        orderedResults: secondPage,
        totalCount: results.length,
        elapsedMs: 1,
        pageIndex: 1,
      ),
    );
    expect(controller.selectedPage.results, <SearchResult>[secondPage[0]]);
    expect(container.read(appControllerProvider).selectedResultId, isNull);
    controller.selectResult(secondPage[0].record.id);
    await controller.selectPage(2);
    expect(container.read(appControllerProvider).currentPageIndex, 1);
    expect(
      container.read(appControllerProvider).selectedResultId,
      secondPage[0].record.id,
    );
  });

  test(
    'dispatches actions and retains results and selection on failure',
    () async {
      final worker = _FakeWorker();
      final actions = _FakeFileActionService(
        result: ActionResult.failure(
          FileAction.reveal,
          p.join(_documentsRoot, 'report.txt'),
          'not found',
        ),
      );
      final container = _container(
        worker: worker,
        locationService: _FakeLocationService(),
        fileActionService: actions,
      );
      addTearDown(container.dispose);
      final controller = container.read(appControllerProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      controller.setQuery('report');
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final result = _result(p.join(_documentsRoot, 'report.txt'));
      worker.emit(
        SearchCompletedEvent(
          requestId: 1,
          indexGeneration: 0,
          orderedResults: <SearchResult>[result],
          totalCount: 1,
          elapsedMs: 1,
        ),
      );
      controller.selectResult(result.record.id);
      await controller.invokeFileAction(FileAction.reveal, result);

      final state = container.read(appControllerProvider);
      expect(actions.revealCalls, 1);
      expect(state.orderedResults, <SearchResult>[result]);
      expect(state.selectedResultId, result.record.id);
      expect(state.lastActionResult, actions.result);
    },
  );
}

SearchResult _result(String path) {
  final record = FileRecord(
    id: path,
    rootPath: _documentsRoot,
    absolutePath: path,
    name: p.basename(path),
    extension: p.extension(path).replaceFirst('.', ''),
    fileType: 'TXT',
    directoryPath: p.dirname(path),
    sizeBytes: 5,
    modifiedAtEpochMs: 0,
  );
  return SearchResult(
    record: record,
    matchKind: SearchMatchKind.namePrefixSubstring,
    sortKey: SearchSortKey(
      matchRank: 0,
      fuzzySkippedCharacters: 0,
      foldedName: record.name.toLowerCase(),
      foldedDirectoryPath: record.directoryPath.toLowerCase(),
      absolutePath: path,
    ),
  );
}

class _FakeFileActionService implements FileActionService {
  _FakeFileActionService({ActionResult? result})
    : result = result ?? ActionResult.success(FileAction.open, '/unused');

  final ActionResult result;
  int openCalls = 0;
  int revealCalls = 0;
  int copyPathCalls = 0;

  @override
  Future<ActionResult> copyPath(FileRecord record) async {
    copyPathCalls++;
    return result;
  }

  @override
  Future<ActionResult> open(FileRecord record) async {
    openCalls++;
    return result;
  }

  @override
  Future<ActionResult> reveal(FileRecord record) async {
    revealCalls++;
    return result;
  }
}
