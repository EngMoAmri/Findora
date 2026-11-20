import 'package:findora/core/path/path_policy.dart';
import 'package:findora/core/services/application_services.dart';
import 'package:findora/features/locations/data/native_location_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  final pathPolicy = PathPolicy(
    context: p.Context(style: p.Style.posix, current: '/'),
  );

  group('NativeLocationService', () {
    test(
      'returns a directory choice from the injected native picker',
      () async {
        final service = NativeLocationService(
          directoryPicker: _FakeDirectoryPicker('/projects/findora'),
          mountedRootDiscovery: _FakeMountedRootDiscovery(const []),
          pathPolicy: pathPolicy,
        );

        final choice = await service.chooseLocation();

        expect(choice?.path, '/projects/findora');
        expect(choice?.isMountedRoot, isFalse);
      },
    );

    test(
      'reports picker cancellation as null without modifying selections',
      () async {
        final selections = <String>['/existing'];
        final service = NativeLocationService(
          directoryPicker: _FakeDirectoryPicker(null),
          mountedRootDiscovery: _FakeMountedRootDiscovery(const []),
          pathPolicy: pathPolicy,
        );
        final chooser = LocationChooser(
          locationService: service,
          directoryAccessibility: _FakeDirectoryAccessibility(true),
          pathPolicy: pathPolicy,
        );

        final result = await chooser.chooseDirectory(
          selectedRootPaths: selections,
        );

        expect(result, isNull);
        expect(selections, ['/existing']);
      },
    );

    test('normalizes and de-duplicates mounted roots from discovery', () async {
      final service = NativeLocationService(
        directoryPicker: _FakeDirectoryPicker(null),
        mountedRootDiscovery: _FakeMountedRootDiscovery([
          MountedRoot(path: '/media/drive/../drive', label: 'External'),
          MountedRoot(path: '/media/drive', label: 'Duplicate'),
          MountedRoot(path: '/media/backup', label: 'Backup'),
        ]),
        pathPolicy: pathPolicy,
      );

      final roots = await service.listMountedRoots();

      expect(roots.map((root) => root.path), ['/media/drive', '/media/backup']);
      expect(roots.first.label, 'External');
    });
  });

  group('LocationChooser', () {
    test('checks enumerability before admitting a normalized folder', () async {
      final accessibility = _FakeDirectoryAccessibility(true);
      final chooser = LocationChooser(
        locationService: _FakeLocationService(
          const LocationChoice.directory('/data/new/../files'),
        ),
        directoryAccessibility: accessibility,
        pathPolicy: pathPolicy,
      );

      final result = await chooser.chooseDirectory(
        selectedRootPaths: const ['/data/existing'],
      );

      expect(accessibility.checkedPaths, ['/data/files']);
      expect(result?.wasAdmitted, isTrue);
      expect(result?.selectedRootPaths, ['/data/existing', '/data/files']);
    });

    test('keeps selections and includes inaccessible path in error', () async {
      final chooser = LocationChooser(
        locationService: _FakeLocationService(
          const LocationChoice.directory('/data/denied'),
        ),
        directoryAccessibility: _FakeDirectoryAccessibility(false),
        pathPolicy: pathPolicy,
      );

      final result = await chooser.chooseDirectory(
        selectedRootPaths: const ['/data/keep'],
      );

      expect(result?.selectedRootPaths, ['/data/keep']);
      expect(result?.rejectedPath, '/data/denied');
      expect(result?.error, contains('/data/denied'));
    });

    test('keeps selections and identifies a duplicate mounted root', () async {
      final chooser = LocationChooser(
        locationService: _FakeLocationService(null),
        directoryAccessibility: _FakeDirectoryAccessibility(true),
        pathPolicy: pathPolicy,
      );

      final result = await chooser.chooseMountedRoot(
        mountedRoot: MountedRoot(path: '/media/drive'),
        selectedRootPaths: const ['/media/drive'],
      );

      expect(result.selectedRootPaths, ['/media/drive']);
      expect(result.rejectedPath, '/media/drive');
      expect(result.error, contains('/media/drive'));
    });

    test(
      'keeps selections and identifies the rejected path at root limit',
      () async {
        final chooser = LocationChooser(
          locationService: _FakeLocationService(null),
          directoryAccessibility: _FakeDirectoryAccessibility(true),
          pathPolicy: pathPolicy,
        );
        final selectedRoots = List<String>.generate(
          100,
          (index) => '/roots/$index',
        );

        final result = await chooser.chooseMountedRoot(
          mountedRoot: MountedRoot(path: '/roots/extra'),
          selectedRootPaths: selectedRoots,
        );

        expect(result.selectedRootPaths, selectedRoots);
        expect(result.rejectedPath, '/roots/extra');
        expect(result.error, allOf(contains('100'), contains('/roots/extra')));
      },
    );
  });
}

final class _FakeDirectoryPicker implements DirectoryPicker {
  const _FakeDirectoryPicker(this.result);

  final String? result;

  @override
  Future<String?> selectDirectory() async => result;
}

final class _FakeMountedRootDiscovery implements MountedRootDiscovery {
  const _FakeMountedRootDiscovery(this.roots);

  final List<MountedRoot> roots;

  @override
  Future<List<MountedRoot>> discoverMountedRoots() async => roots;
}

final class _FakeLocationService implements LocationService {
  const _FakeLocationService(this.choice);

  final LocationChoice? choice;
  final List<MountedRoot> mountedRoots = const [];

  @override
  Future<LocationChoice?> chooseLocation() async => choice;

  @override
  Future<List<MountedRoot>> listMountedRoots() async => mountedRoots;
}

final class _FakeDirectoryAccessibility implements DirectoryAccessibility {
  _FakeDirectoryAccessibility(this.result);

  final bool result;
  final List<String> checkedPaths = <String>[];

  @override
  Future<bool> canEnumerate(String path) async {
    checkedPaths.add(path);
    return result;
  }
}
