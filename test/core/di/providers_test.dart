import 'package:findora/core/di/providers.dart';
import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/protocol/worker_protocol.dart';
import 'package:findora/core/services/application_services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'application dependencies can be injected through one ProviderScope',
    () {
      final worker = _FakeWorker();
      final locationService = _FakeLocationService();
      final fileActionService = _FakeFileActionService();
      final clock = _FakeClock();
      final fileSystem = _FakeFileSystem();
      final locale = const Locale('de', 'DE');
      final container = ProviderContainer(
        overrides: [
          indexSearchWorkerProvider.overrideWithValue(worker),
          locationServiceProvider.overrideWithValue(locationService),
          fileActionServiceProvider.overrideWithValue(fileActionService),
          clockProvider.overrideWithValue(clock),
          fileSystemProvider.overrideWithValue(fileSystem),
          launchLocaleProvider.overrideWithValue(locale),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(indexSearchWorkerProvider), same(worker));
      expect(container.read(locationServiceProvider), same(locationService));
      expect(
        container.read(fileActionServiceProvider),
        same(fileActionService),
      );
      expect(container.read(clockProvider), same(clock));
      expect(container.read(fileSystemProvider), same(fileSystem));
      expect(container.read(launchLocaleProvider), same(locale));
    },
  );
}

class _FakeWorker implements IndexSearchWorker {
  @override
  Stream<WorkerEvent> get events => const Stream<WorkerEvent>.empty();

  @override
  void dispose() {}

  @override
  Future<void> send(WorkerCommand command) async {}

  @override
  Future<void> shutdown() async {}

  @override
  Future<void> start() async {}
}

class _FakeLocationService implements LocationService {
  @override
  Future<LocationChoice?> chooseLocation() async => null;

  @override
  Future<List<MountedRoot>> listMountedRoots() async => const [];
}

class _FakeFileActionService implements FileActionService {
  @override
  Future<ActionResult> copyPath(FileRecord record) async =>
      ActionResult.success(FileAction.copyPath, record.absolutePath);

  @override
  Future<ActionResult> open(FileRecord record) async =>
      ActionResult.success(FileAction.open, record.absolutePath);

  @override
  Future<ActionResult> reveal(FileRecord record) async =>
      ActionResult.success(FileAction.reveal, record.absolutePath);
}

class _FakeClock implements Clock {
  @override
  DateTime now() => DateTime.utc(2026);
}

class _FakeFileSystem implements FileSystem {
  @override
  Future<bool> directoryExists(String path) async => true;
}
