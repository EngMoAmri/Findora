import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:watcher/watcher.dart';

import '../models/domain_models.dart';
import '../protocol/worker_protocol.dart';

/// Launches and communicates with the background index/search worker.
///
/// Implementations exchange only versioned DTO maps and ports across the
/// isolate boundary. Keeping this dependency behind an interface lets provider
/// tests substitute a worker without starting a real isolate.
abstract interface class IndexSearchWorker {
  /// Starts the long-lived worker after application initialization.
  Future<void> start();

  /// Emits decoded worker events in the order received from the worker port.
  Stream<WorkerEvent> get events;

  /// Sends a versioned lifecycle command to the worker.
  Future<void> send(WorkerCommand command);

  /// Asks the worker to close its ports and exit cleanly.
  Future<void> shutdown();

  /// Begins asynchronous shutdown when the owning provider scope is disposed.
  void dispose();
}

/// A directory path selected through one of Findora's native location sources.
final class LocationChoice {
  const LocationChoice.directory(this.path) : mountedRoot = null;

  factory LocationChoice.mounted(MountedRoot mountedRoot) =>
      LocationChoice._(path: mountedRoot.path, mountedRoot: mountedRoot);

  const LocationChoice._({required this.path, this.mountedRoot});

  final String path;
  final MountedRoot? mountedRoot;

  bool get isMountedRoot => mountedRoot != null;
}

/// A currently mounted local filesystem root advertised by the host OS.
final class MountedRoot {
  MountedRoot({required this.path, String? label})
    : label = label?.trim().isEmpty ?? true ? null : label!.trim() {
    if (path.trim().isEmpty) {
      throw ArgumentError.value(path, 'path', 'must not be empty');
    }
  }

  final String path;
  final String? label;
}

/// Chooses local folders and lists mounted roots through native desktop APIs.
abstract interface class LocationService {
  /// Opens the native directory picker, returning null when the user cancels.
  Future<LocationChoice?> chooseLocation();

  /// Lists roots mounted and currently reported by the host operating system.
  Future<List<MountedRoot>> listMountedRoots();
}

/// Performs native open, reveal, and clipboard actions for indexed files.
abstract interface class FileActionService {
  Future<ActionResult> open(FileRecord record);

  Future<ActionResult> reveal(FileRecord record);

  Future<ActionResult> copyPath(FileRecord record);
}

/// Supplies the current time to state and service collaborators.
abstract interface class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// Provides host file-system checks without exposing `dart:io` to UI widgets.
abstract interface class FileSystem {
  Future<bool> directoryExists(String path);
}

/// Watches selected roots for filesystem changes.
abstract interface class FileChangeWatcher {
  Stream<WatchEvent> watch(String rootPath);
}

final class NativeFileChangeWatcher implements FileChangeWatcher {
  const NativeFileChangeWatcher();

  @override
  Stream<WatchEvent> watch(String rootPath) {
    final events = StreamController<WatchEvent>();
    Isolate? watcherIsolate;
    ReceivePort? receivePort;
    SendPort? commandPort;
    var cancelled = false;

    Future<void> start() async {
      receivePort = ReceivePort();
      receivePort!.listen((Object? message) {
        if (message is SendPort) {
          commandPort = message;
          if (cancelled) commandPort!.send('stop');
          return;
        }
        if (message is! Map) return;
        final type = message['type'];
        final path = message['path'];
        if (type is String && path is String) {
          final changeType = switch (type) {
            'add' => ChangeType.ADD,
            'remove' => ChangeType.REMOVE,
            'modify' => ChangeType.MODIFY,
            _ => null,
          };
          if (changeType != null && !events.isClosed) {
            events.add(WatchEvent(changeType, path));
          }
        }
        final error = message['error'];
        if (error is String && !events.isClosed) {
          events.addError(StateError(error));
        }
      });

      try {
        watcherIsolate = await Isolate.spawn(
          _watchDirectoryInIsolate,
          <String, Object?>{
            'rootPath': rootPath,
            'eventsPort': receivePort!.sendPort,
          },
        );
        if (cancelled) watcherIsolate!.kill(priority: Isolate.immediate);
      } on Object catch (error, stackTrace) {
        if (!events.isClosed) events.addError(error, stackTrace);
      }
    }

    events.onListen = () => unawaited(start());
    events.onCancel = () {
      cancelled = true;
      commandPort?.send('stop');
      watcherIsolate?.kill(priority: Isolate.immediate);
      receivePort?.close();
    };
    return events.stream;
  }
}

void _watchDirectoryInIsolate(Map<String, Object?> arguments) {
  final rootPath = arguments['rootPath']! as String;
  final eventsPort = arguments['eventsPort']! as SendPort;
  final commands = ReceivePort();
  eventsPort.send(commands.sendPort);

  StreamSubscription<WatchEvent>? subscription;
  var usingFallback = false;
  var stopped = false;

  void emit(WatchEvent event) {
    if (!stopped) {
      eventsPort.send(<String, String>{
        'type': event.type.toString(),
        'path': event.path,
      });
    }
  }

  void startPolling() {
    if (stopped || usingFallback) return;
    usingFallback = true;
    final previous = subscription;
    if (previous != null) unawaited(previous.cancel());
    final pollingWatcher = PollingDirectoryWatcher(
      rootPath,
      pollingDelay: const Duration(seconds: 3),
    );
    subscription = pollingWatcher.events.listen(
      emit,
      onError: (Object error, StackTrace _) {
        eventsPort.send(<String, String>{'error': error.toString()});
      },
    );
  }

  void startNative() {
    try {
      final watcher = DirectoryWatcher(rootPath);
      subscription = watcher.events.listen(
        emit,
        onError: (Object _, StackTrace __) => startPolling(),
        onDone: startPolling,
      );
    } on Object {
      startPolling();
    }
  }

  commands.listen((Object? command) {
    if (command == 'stop') {
      stopped = true;
      unawaited(subscription?.cancel());
      commands.close();
    }
  });
  startNative();
}

class LocalFileSystem implements FileSystem {
  const LocalFileSystem();

  @override
  Future<bool> directoryExists(String path) => Directory(path).exists();
}
