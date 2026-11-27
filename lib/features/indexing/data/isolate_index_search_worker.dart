import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:findora/core/models/domain_models.dart';
import 'package:path/path.dart' as p;
import 'package:findora/core/path/path_policy.dart';
import 'package:findora/core/protocol/worker_protocol.dart';
import 'package:findora/core/services/application_services.dart';
import 'package:findora/core/search/file_fingerprint.dart';
import 'package:findora/core/search/search_evaluator.dart';

const String _bootstrapType = 'workerBootstrap';
const String _readyType = 'workerReady';

/// A long-lived, isolate-backed transport for index and search commands.
///
/// The UI isolate exchanges only versioned DTO maps with the worker. The worker
/// owns its mutable partition map; no collection of indexed records crosses
/// back to the UI except an accepted indexing snapshot or search result event.
final class IsolateIndexSearchWorker implements IndexSearchWorker {
  IsolateIndexSearchWorker()
    : _events = StreamController<WorkerEvent>.broadcast(sync: true);

  final StreamController<WorkerEvent> _events;
  final Completer<void> _exited = Completer<void>();

  ReceivePort? _eventPort;
  ReceivePort? _errorPort;
  ReceivePort? _exitPort;
  SendPort? _commandPort;
  Future<void>? _starting;
  bool _isShutdown = false;

  @override
  Stream<WorkerEvent> get events => _events.stream;

  @override
  Future<void> start() {
    if (_isShutdown) {
      return Future<void>.error(
        StateError('A shut down IndexSearchWorker cannot be restarted.'),
      );
    }
    if (_commandPort != null) return Future<void>.value();
    return _starting ??= _spawn();
  }

  Future<void> _spawn() async {
    final ready = Completer<void>();
    final eventPort = ReceivePort();
    final errorPort = ReceivePort();
    final exitPort = ReceivePort();
    _eventPort = eventPort;
    _errorPort = errorPort;
    _exitPort = exitPort;

    eventPort.listen((Object? message) {
      _handleWorkerMessage(message, ready);
    });
    errorPort.listen(_handleWorkerError);
    exitPort.listen((Object? _) {
      if (!ready.isCompleted) {
        ready.completeError(
          StateError('The index worker exited during startup.'),
        );
      }
      if (!_exited.isCompleted) _exited.complete();
    });

    try {
      await Isolate.spawn<Map<String, Object?>>(
        workerIsolateBootstrap,
        <String, Object?>{
          'version': workerProtocolVersion,
          'type': _bootstrapType,
          'eventPort': eventPort.sendPort,
        },
        onError: errorPort.sendPort,
        onExit: exitPort.sendPort,
        errorsAreFatal: true,
        debugName: 'findora-index-search-worker',
      );
      await ready.future;
    } catch (_) {
      _closePorts();
      rethrow;
    }
  }

  void _handleWorkerMessage(Object? message, Completer<void> ready) {
    if (message is! Map) {
      _emitTransportFailure('The worker sent a non-map message.');
      return;
    }
    final dto = Map<Object?, Object?>.from(message);
    final type = dto['type'];
    if (type == _readyType) {
      try {
        _validateReadyMessage(dto);
        _commandPort = dto['commandPort']! as SendPort;
        if (!ready.isCompleted) ready.complete();
      } on Object catch (error) {
        if (!ready.isCompleted) ready.completeError(error);
        _emitTransportFailure('The worker bootstrap response was invalid.');
      }
      return;
    }

    try {
      _events.add(WorkerEvent.fromDto(dto));
    } on Object catch (_) {
      _emitTransportFailure('The worker sent an invalid protocol event.');
    }
  }

  void _handleWorkerError(Object? error) {
    final message = error is List && error.isNotEmpty
        ? error.first.toString()
        : error.toString();
    _emitTransportFailure('The worker failed: $message');
  }

  void _emitTransportFailure(String message) {
    if (!_events.isClosed) {
      _events.add(
        OperationFailedEvent(
          operation: 'workerLifecycle',
          errorKind: 'transport',
          affectedPath: '<worker>',
          message: message,
        ),
      );
    }
  }

  @override
  Future<void> send(WorkerCommand command) async {
    await start();
    final commandPort = _commandPort;
    if (commandPort == null) {
      throw StateError('The index worker did not provide a command port.');
    }
    commandPort.send(command.toDto());
  }

  @override
  Future<void> shutdown() async {
    if (_isShutdown) return;
    _isShutdown = true;

    try {
      if (_commandPort != null) {
        _commandPort!.send(const ShutdownCommand().toDto());
        await _exited.future;
      } else if (_starting != null) {
        try {
          await _starting;
          if (_commandPort != null) {
            _commandPort!.send(const ShutdownCommand().toDto());
            await _exited.future;
          }
        } on Object {
          // Startup failures already produce an operation-failure event.
        }
      }
    } finally {
      _closePorts();
      if (!_events.isClosed) await _events.close();
    }
  }

  void _closePorts() {
    _eventPort?.close();
    _errorPort?.close();
    _exitPort?.close();
    _eventPort = null;
    _errorPort = null;
    _exitPort = null;
    _commandPort = null;
  }

  @override
  void dispose() {
    unawaited(shutdown());
  }
}

void _validateReadyMessage(Map<Object?, Object?> message) {
  if (message['version'] != workerProtocolVersion ||
      message['type'] != _readyType ||
      message['commandPort'] is! SendPort) {
    throw const FormatException('Invalid worker-ready message.');
  }
}

/// Entry point for the worker isolate. Its argument is deliberately a sendable
/// protocol map containing only a version, message type, and event [SendPort].
void workerIsolateBootstrap(Map<String, Object?> bootstrap) {
  if (bootstrap['version'] != workerProtocolVersion ||
      bootstrap['type'] != _bootstrapType ||
      bootstrap['eventPort'] is! SendPort) {
    return;
  }

  final runtime = _WorkerRuntime(bootstrap['eventPort']! as SendPort);
  runtime.start();
}

final class _WorkerRuntime {
  _WorkerRuntime(this._eventPort);

  final SendPort _eventPort;
  final ReceivePort _commandReceiver = ReceivePort();
  final Map<String, RootIndexPartition> _partitions =
      <String, RootIndexPartition>{};
  final Map<String, Map<String, FileRecord>> _restoringRecordsByRoot =
      <String, Map<String, FileRecord>>{};
  final Map<int, _PendingIndexRun> _pendingIndexRuns =
      <int, _PendingIndexRun>{};
  _PendingRefreshRun? _pendingRefreshRun;
  final PathPolicy _pathPolicy = PathPolicy();
  int _indexGeneration = 0;
  bool _isShuttingDown = false;

  void start() {
    _commandReceiver.listen(_acceptCommand);
    _eventPort.send(<String, Object?>{
      'version': workerProtocolVersion,
      'type': _readyType,
      'commandPort': _commandReceiver.sendPort,
    });
  }

  void _acceptCommand(Object? message) {
    if (message is! Map) {
      _sendProtocolFailure('A command must be a versioned map.');
      return;
    }

    try {
      final command = WorkerCommand.fromDto(
        Map<Object?, Object?>.from(message),
      );
      switch (command) {
        case StartIndexCommand():
          _startIndex(command);
        case RefreshIndexCommand():
          _startRefresh(command);
        case RestoreIndexCommand():
          _restoreIndex(command);
        case CancelIndexCommand():
          _cancelIndex(command);
        case RemoveRootCommand():
          _removeRoot(command);
        case SearchCommand():
          _search(command);
        case ShutdownCommand():
          _shutdown();
      }
    } on FormatException catch (error) {
      _sendProtocolFailure(error.message);
    } on ArgumentError catch (error) {
      _sendProtocolFailure(error.message?.toString() ?? 'Invalid command.');
    }
  }

  void _restoreIndex(RestoreIndexCommand command) {
    if (!command.append) {
      if (_pendingIndexRuns.isNotEmpty) {
        for (final run in _pendingIndexRuns.values) {
          run.cancelled = true;
        }
        _pendingIndexRuns.clear();
      }
      _partitions.clear();
      _restoringRecordsByRoot.clear();
      _indexGeneration = command.indexGeneration;
    } else if (_indexGeneration != command.indexGeneration) {
      return;
    }

    for (final entry in command.partitions.entries) {
      final records = _restoringRecordsByRoot.putIfAbsent(
        entry.key,
        () => <String, FileRecord>{},
      );
      records.addAll(entry.value.recordsByAbsolutePath);
    }

    if (!command.isFinal) return;

    _partitions
      ..clear()
      ..addAll(
        _restoringRecordsByRoot.map(
          (rootPath, records) => MapEntry<String, RootIndexPartition>(
            rootPath,
            RootIndexPartition(
              rootPath: rootPath,
              recordsByAbsolutePath: records,
            ),
          ),
        ),
      );
    _restoringRecordsByRoot.clear();
    final recordCount = _partitions.values.fold<int>(
      0,
      (count, partition) => count + partition.recordsByAbsolutePath.length,
    );
    _sendEvent(
      IndexRestoredEvent(
        indexGeneration: _indexGeneration,
        recordCount: recordCount,
      ),
    );
  }

  void _startRefresh(RefreshIndexCommand command) {
    _pendingRefreshRun?.cancelled = true;
    for (final run in _pendingIndexRuns.values) {
      run.cancelled = true;
    }
    _pendingIndexRuns.clear();
    final run = _PendingRefreshRun(command);
    _pendingRefreshRun = run;
    Timer.run(() => unawaited(_executeRefresh(run)));
  }

  Future<void> _executeRefresh(_PendingRefreshRun run) async {
    final stopwatch = Stopwatch()..start();
    final changedPaths = run.command.changedPaths
        .map(_pathPolicy.normalizeRoot)
        .toSet();
    final pathsByRoot = <String, Set<String>>{};
    for (final path in changedPaths) {
      for (final root in _partitions.keys) {
        if (_pathPolicy.isWithin(path, root)) {
          pathsByRoot.putIfAbsent(root, () => <String>{}).add(path);
        }
      }
    }

    final patchedPartitions = <String, RootIndexPartition>{};
    final failures = <AccessFailure>[];
    final reportedFailurePaths = <String>{};
    for (final entry in pathsByRoot.entries) {
      if (_pendingRefreshRun != run || run.cancelled) return;
      final rootPath = entry.key;
      final records = <String, FileRecord>{
        ...?_partitions[rootPath]?.recordsByAbsolutePath,
      };
      final changedForRoot = entry.value.toList(growable: false)
        ..sort((left, right) => left.length.compareTo(right.length));

      for (final changedPath in changedForRoot) {
        if (_pendingRefreshRun != run || run.cancelled) return;
        final previousRecords = Map<String, FileRecord>.from(records);
        final type = await FileSystemEntity.type(
          changedPath,
          followLinks: false,
        );
        if (type == FileSystemEntityType.directory) {
          final traversal = await _traverseRoot(
            runId: run.command.runId,
            isCurrent: () => _pendingRefreshRun == run && !run.cancelled,
            rootPath: changedPath,
            recordRootPath: rootPath,
            settings: run.command.settings,
            priorRecordsByAbsolutePath: previousRecords,
            failures: failures,
            reportedFailurePaths: reportedFailurePaths,
          );
          records.removeWhere(
            (path, _) => _pathPolicy.isWithin(path, changedPath),
          );
          records.addAll(traversal.recordsByAbsolutePath);
          for (final deniedPath in traversal.deniedPaths) {
            for (final record in previousRecords.values) {
              if (_pathPolicy.isWithin(record.absolutePath, deniedPath)) {
                records[record.absolutePath] = record;
              }
            }
          }
        } else if (type == FileSystemEntityType.file) {
          records.remove(changedPath);
          final fileName = p.basename(changedPath);
          final extension = p
              .extension(changedPath)
              .replaceFirst(RegExp(r'^\.'), '')
              .toLowerCase();
          if (run.command.settings.skipHiddenFiles &&
              fileName.startsWith('.')) {
            continue;
          }
          if (run.command.settings.excludedFileExtensions.contains(extension)) {
            continue;
          }
          try {
            final metadata = await File(changedPath).stat();
            records[changedPath] = FileRecord(
              id: changedPath,
              rootPath: rootPath,
              absolutePath: changedPath,
              name: fileName,
              extension: extension,
              fileType: extension.isEmpty ? 'File' : extension.toUpperCase(),
              directoryPath: p.dirname(changedPath),
              sizeBytes: metadata.size,
              modifiedAtEpochMs: metadata.modified.millisecondsSinceEpoch,
            );
          } on FileSystemException catch (error) {
            final failurePath = _failurePath(error, changedPath);
            if (reportedFailurePaths.add(failurePath)) {
              failures.add(
                AccessFailure(
                  path: failurePath,
                  message: 'Unable to read filesystem metadata at this path.',
                  runId: run.command.runId,
                ),
              );
            }
          }
        } else {
          records.removeWhere(
            (path, _) => _pathPolicy.isWithin(path, changedPath),
          );
        }
      }
      patchedPartitions[rootPath] = RootIndexPartition(
        rootPath: rootPath,
        recordsByAbsolutePath: records,
      );
    }

    if (_pendingRefreshRun != run || run.cancelled) return;
    _partitions.addAll(patchedPartitions);
    _pendingRefreshRun = null;
    stopwatch.stop();
    _sendEvent(
      IndexPatchedEvent(
        runId: run.command.runId,
        partitions: patchedPartitions,
        accessFailures: failures,
        affectedRootPaths: patchedPartitions.keys,
        elapsedMs: stopwatch.elapsedMilliseconds,
      ),
    );
  }

  void _startIndex(StartIndexCommand command) {
    _pendingRefreshRun?.cancelled = true;
    _pendingRefreshRun = null;
    final run = _PendingIndexRun(command);
    _pendingIndexRuns[command.runId] = run;

    // Starting on a later event-loop turn keeps the command receiver available
    // while this run awaits filesystem metadata operations.
    Timer.run(() => unawaited(_executeIndex(run)));
  }

  Future<void> _executeIndex(_PendingIndexRun run) async {
    if (!_isCurrent(run)) return;

    final stopwatch = Stopwatch()..start();
    final totalRoots = run.command.roots.length;
    final nextPartitions = <String, RootIndexPartition>{};
    final accessFailures = <AccessFailure>[];
    final reportedFailurePaths = <String>{};
    var entriesExamined = 0;
    var recordsCreated = 0;
    var traversalElapsedMs = 0;
    var metadataReads = 0;
    var fingerprintComparisons = 0;
    var changedRecordsCreated = 0;

    _sendEvent(
      IndexProgressEvent(
        runId: run.command.runId,
        completedRoots: 0,
        totalRoots: totalRoots,
        entriesExamined: entriesExamined,
        recordsCreated: recordsCreated,
      ),
    );

    for (var index = 0; index < totalRoots; index++) {
      if (!_isCurrent(run) || run.cancelled) {
        _finishCancelled(run);
        return;
      }

      final rootPath = _pathPolicy.normalizeRoot(run.command.roots[index]);
      final priorPartition =
          run.command.priorRecordsByRoot[rootPath] ??
          _partitions[rootPath] ??
          RootIndexPartition(
            rootPath: rootPath,
            recordsByAbsolutePath: const <String, FileRecord>{},
          );
      final traversalStopwatch = Stopwatch()..start();
      final traversal = await _traverseRoot(
        runId: run.command.runId,
        isCurrent: () => _isCurrent(run),
        rootPath: rootPath,
        settings: run.command.settings,
        priorRecordsByAbsolutePath: priorPartition.recordsByAbsolutePath,
        failures: accessFailures,
        reportedFailurePaths: reportedFailurePaths,
      );
      traversalStopwatch.stop();
      traversalElapsedMs += traversalStopwatch.elapsedMilliseconds;

      if (!_isCurrent(run) || run.cancelled) {
        _finishCancelled(run);
        return;
      }

      entriesExamined += traversal.entriesExamined;
      recordsCreated += traversal.recordsByAbsolutePath.length;
      metadataReads += traversal.metadataReads;
      fingerprintComparisons += traversal.fingerprintComparisons;
      changedRecordsCreated += traversal.changedRecordsCreated;
      nextPartitions[rootPath] = _reconcileRoot(
        rootPath: rootPath,
        priorPartition: priorPartition,
        scannedRecords: traversal.recordsByAbsolutePath,
        deniedPaths: traversal.deniedPaths,
      );
      _sendEvent(
        IndexProgressEvent(
          runId: run.command.runId,
          completedRoots: index + 1,
          totalRoots: totalRoots,
          entriesExamined: entriesExamined,
          recordsCreated: recordsCreated,
        ),
      );
    }

    if (!_isCurrent(run) || run.cancelled) {
      _finishCancelled(run);
      return;
    }

    // A completed run publishes its entire replacement only after every root
    // has been scanned and reconciled. A cancelled or superseded run never
    // changes the worker-owned partitions.
    _partitions
      ..clear()
      ..addAll(nextPartitions);
    _pendingIndexRuns.remove(run.command.runId);
    stopwatch.stop();
    _sendEvent(
      IndexCompletedEvent(
        runId: run.command.runId,
        partitions: nextPartitions,
        accessFailures: accessFailures,
        elapsedMs: stopwatch.elapsedMilliseconds,
        traversalElapsedMs: traversalElapsedMs,
        metadataReads: metadataReads,
        fingerprintComparisons: fingerprintComparisons,
        changedRecordsCreated: changedRecordsCreated,
      ),
    );
  }

  Future<_RootTraversal> _traverseRoot({
    required int runId,
    required bool Function() isCurrent,
    required String rootPath,
    String? recordRootPath,
    required IndexSettings settings,
    required Map<String, FileRecord> priorRecordsByAbsolutePath,
    required List<AccessFailure> failures,
    required Set<String> reportedFailurePaths,
  }) async {
    final recordsByAbsolutePath = <String, FileRecord>{};
    final deniedPaths = <String>{};
    var entriesExamined = 0;
    var metadataReads = 0;
    var fingerprintComparisons = 0;
    var changedRecordsCreated = 0;

    void recordFailure(Object error, [String? fallbackPath]) {
      final failurePath = _failurePath(error, fallbackPath ?? rootPath);
      deniedPaths.add(failurePath);
      if (reportedFailurePaths.add(failurePath)) {
        failures.add(
          AccessFailure(
            path: failurePath,
            message: 'Unable to read filesystem metadata at this path.',
            runId: runId,
          ),
        );
      }
    }

    try {
      final pendingDirectories = <String>[rootPath];
      try {
        final metadata = await Directory(rootPath).stat();
        metadataReads++;
        recordsByAbsolutePath[rootPath] = _directoryRecord(
          absolutePath: rootPath,
          recordRootPath: recordRootPath ?? rootPath,
          metadata: metadata,
        );
      } on FileSystemException catch (error) {
        recordFailure(error, rootPath);
      }
      while (pendingDirectories.isNotEmpty) {
        if (!isCurrent()) break;
        final directoryPath = pendingDirectories.removeLast();
        try {
          await for (final entity in Directory(
            directoryPath,
          ).list(recursive: false, followLinks: false)) {
            if (!isCurrent()) break;
            entriesExamined++;

            final entityPath = _pathPolicy.normalizeRoot(entity.path);
            if (deniedPaths.any(
              (deniedPath) => _pathPolicy.isWithin(entityPath, deniedPath),
            )) {
              continue;
            }

            try {
              final type = await FileSystemEntity.type(
                entityPath,
                followLinks: false,
              );
              if (type == FileSystemEntityType.directory) {
                final directoryName = p.basename(entityPath).toLowerCase();
                if (settings.skipHiddenDirectories &&
                    directoryName.startsWith('.')) {
                  continue;
                }
                if (settings.excludedDirectoryNames.contains(directoryName)) {
                  continue;
                }
                try {
                  final metadata = await Directory(entityPath).stat();
                  metadataReads++;
                  recordsByAbsolutePath[entityPath] = _directoryRecord(
                    absolutePath: entityPath,
                    recordRootPath: recordRootPath ?? rootPath,
                    metadata: metadata,
                  );
                  pendingDirectories.add(entityPath);
                } on FileSystemException catch (error) {
                  recordFailure(error, entityPath);
                }
                continue;
              }
              if (type != FileSystemEntityType.file) continue;

              final fileName = p.basename(entityPath);
              if (settings.skipHiddenFiles && fileName.startsWith('.')) {
                continue;
              }
              final extension = p
                  .extension(entityPath)
                  .replaceFirst(RegExp(r'^\.'), '')
                  .toLowerCase();
              if (settings.excludedFileExtensions.contains(extension)) {
                continue;
              }

              final metadata = await File(entityPath).stat();
              metadataReads++;
              final priorRecord = priorRecordsByAbsolutePath[entityPath];
              final fingerprint = FileFingerprint(
                sizeBytes: metadata.size,
                modifiedAtEpochMs: metadata.modified.millisecondsSinceEpoch,
              );
              if (priorRecord != null) {
                fingerprintComparisons++;
                if (fingerprint.matches(priorRecord)) {
                  recordsByAbsolutePath[entityPath] = priorRecord;
                  continue;
                }
              }
              changedRecordsCreated++;

              final name = p.basename(entityPath);
              recordsByAbsolutePath[entityPath] = FileRecord(
                id: entityPath,
                rootPath: recordRootPath ?? rootPath,
                absolutePath: entityPath,
                name: name,
                extension: extension,
                fileType: extension.isEmpty ? 'File' : extension.toUpperCase(),
                directoryPath: p.dirname(entityPath),
                sizeBytes: metadata.size,
                modifiedAtEpochMs: metadata.modified.millisecondsSinceEpoch,
              );
            } on FileSystemException catch (error) {
              recordFailure(error, entityPath);
            }
          }
        } on FileSystemException catch (error) {
          recordFailure(error, directoryPath);
        }
      }
    } on FileSystemException catch (error) {
      recordFailure(error, rootPath);
    }

    return _RootTraversal(
      recordsByAbsolutePath: recordsByAbsolutePath,
      deniedPaths: deniedPaths,
      entriesExamined: entriesExamined,
      metadataReads: metadataReads,
      fingerprintComparisons: fingerprintComparisons,
      changedRecordsCreated: changedRecordsCreated,
    );
  }

  RootIndexPartition _reconcileRoot({
    required String rootPath,
    required RootIndexPartition priorPartition,
    required Map<String, FileRecord> scannedRecords,
    required Set<String> deniedPaths,
  }) {
    if (deniedPaths.isEmpty) {
      // With no access failure, this is an exact root snapshot replacement.
      return RootIndexPartition(
        rootPath: rootPath,
        recordsByAbsolutePath: scannedRecords,
      );
    }

    final reconciledRecords = <String, FileRecord>{
      for (final entry in scannedRecords.entries)
        if (!deniedPaths.any(
          (deniedPath) => _pathPolicy.isWithin(entry.key, deniedPath),
        ))
          entry.key: entry.value,
    };
    for (final record in priorPartition.recordsByAbsolutePath.values) {
      if (deniedPaths.any(
        (deniedPath) => _pathPolicy.isWithin(record.absolutePath, deniedPath),
      )) {
        reconciledRecords[record.absolutePath] = record;
      }
    }
    return RootIndexPartition(
      rootPath: rootPath,
      recordsByAbsolutePath: reconciledRecords,
    );
  }

  FileRecord _directoryRecord({
    required String absolutePath,
    required String recordRootPath,
    required FileStat metadata,
  }) {
    final name = p.basename(absolutePath);
    return FileRecord(
      id: absolutePath,
      rootPath: recordRootPath,
      absolutePath: absolutePath,
      name: name.isEmpty ? absolutePath : name,
      extension: '',
      fileType: 'Directory',
      directoryPath: p.dirname(absolutePath),
      sizeBytes: metadata.size,
      modifiedAtEpochMs: metadata.modified.millisecondsSinceEpoch,
      isDirectory: true,
    );
  }

  String _failurePath(Object error, String fallbackPath) {
    final candidate = switch (error) {
      FileSystemException(:final path?) when path.trim().isNotEmpty => path,
      _ => fallbackPath,
    };
    try {
      return _pathPolicy.normalizeRoot(candidate);
    } on ArgumentError {
      return _pathPolicy.normalizeRoot(fallbackPath);
    }
  }

  bool _isCurrent(_PendingIndexRun run) =>
      !_isShuttingDown && _pendingIndexRuns[run.command.runId] == run;

  void _finishCancelled(_PendingIndexRun run) {
    if (_pendingIndexRuns[run.command.runId] != run) return;
    _pendingIndexRuns.remove(run.command.runId);
    _sendEvent(IndexCancelledEvent(run.command.runId));
  }

  void _cancelIndex(CancelIndexCommand command) {
    final run = _pendingIndexRuns[command.runId];
    if (run != null) run.cancelled = true;
  }

  void _removeRoot(RemoveRootCommand command) {
    try {
      for (final run in _pendingIndexRuns.values) {
        run.cancelled = true;
      }
      _partitions.removeWhere(
        (rootPath, _) => _pathPolicy.isWithin(rootPath, command.rootPath),
      );
      final updatedPartitions = <String, RootIndexPartition>{};
      for (final entry in _partitions.entries) {
        final retainedRecords = <String, FileRecord>{
          for (final record in entry.value.recordsByAbsolutePath.values)
            if (!_pathPolicy.isWithin(record.absolutePath, command.rootPath))
              record.absolutePath: record,
        };
        updatedPartitions[entry.key] = RootIndexPartition(
          rootPath: entry.value.rootPath,
          recordsByAbsolutePath: retainedRecords,
        );
      }
      _partitions
        ..clear()
        ..addAll(updatedPartitions);
      _indexGeneration = command.generation;
      _sendEvent(
        IndexRestoredEvent(
          indexGeneration: _indexGeneration,
          recordCount: _partitions.values.fold<int>(
            0,
            (count, partition) =>
                count + partition.recordsByAbsolutePath.length,
          ),
        ),
      );
    } on Object catch (error) {
      _sendEvent(
        OperationFailedEvent(
          operation: RemoveRootCommand.typeName,
          errorKind: 'removeRootFailed',
          affectedPath: command.rootPath,
          message: 'Unable to remove the selected location: $error',
          indexGeneration: command.generation,
        ),
      );
    }
  }

  void _search(SearchCommand command) {
    // The index remains entirely in this isolate. Only the ordered result DTOs
    // and aggregate page metadata cross back to the UI isolate.
    final stopwatch = Stopwatch()..start();
    final evaluation = command.structuredQuery == null
        ? const SearchEvaluator().evaluate(
            _partitions.values.expand(
              (partition) => partition.recordsByAbsolutePath.values,
            ),
            command.query,
          )
        : const SearchEvaluator().evaluateStructured(
            _partitions.values.expand(
              (partition) => partition.recordsByAbsolutePath.values,
            ),
            command.structuredQuery!,
          );
    final page = evaluation.page(command.pageIndex);
    stopwatch.stop();

    _sendEvent(
      SearchCompletedEvent(
        requestId: command.requestId,
        indexGeneration: command.indexGeneration,
        orderedResults: page.results,
        totalCount: evaluation.totalCount,
        pageIndex: command.pageIndex,
        elapsedMs: stopwatch.elapsedMilliseconds,
      ),
    );
  }

  void _shutdown() {
    if (_isShuttingDown) return;
    _isShuttingDown = true;
    _pendingRefreshRun?.cancelled = true;
    _pendingIndexRuns.clear();
    _commandReceiver.close();
  }

  void _sendProtocolFailure(String message) {
    _sendEvent(
      OperationFailedEvent(
        operation: 'protocol',
        errorKind: 'invalidCommand',
        affectedPath: '<protocol>',
        message: message,
      ),
    );
  }

  void _sendEvent(WorkerEvent event) {
    if (!_isShuttingDown) _eventPort.send(event.toDto());
  }
}

final class _PendingIndexRun {
  _PendingIndexRun(this.command);

  final StartIndexCommand command;
  bool cancelled = false;
}

final class _PendingRefreshRun {
  _PendingRefreshRun(this.command);

  final RefreshIndexCommand command;
  bool cancelled = false;
}

final class _RootTraversal {
  _RootTraversal({
    required this.recordsByAbsolutePath,
    required this.deniedPaths,
    required this.entriesExamined,
    required this.metadataReads,
    required this.fingerprintComparisons,
    required this.changedRecordsCreated,
  });

  final Map<String, FileRecord> recordsByAbsolutePath;
  final Set<String> deniedPaths;
  final int entriesExamined;
  final int metadataReads;
  final int fingerprintComparisons;
  final int changedRecordsCreated;
}
