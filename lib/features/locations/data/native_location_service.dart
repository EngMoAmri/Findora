import 'dart:io';

import 'package:disks_desktop/disks_desktop.dart' as disks;
import 'package:file_selector/file_selector.dart' as file_selector;

import 'package:findora/core/path/path_policy.dart';
import 'package:findora/core/services/application_services.dart';
import 'package:findora/core/locations/selected_location_reducers.dart';

/// Native directory-picker boundary, injectable without a platform channel.
abstract interface class DirectoryPicker {
  Future<String?> selectDirectory();
}

/// Native mounted-root discovery boundary, injectable without a platform call.
abstract interface class MountedRootDiscovery {
  Future<List<MountedRoot>> discoverMountedRoots();
}

/// Tests whether a candidate root can be enumerated without reading contents.
abstract interface class DirectoryAccessibility {
  Future<bool> canEnumerate(String path);
}

/// `file_selector` adapter for the platform directory-selection dialog.
final class FileSelectorDirectoryPicker implements DirectoryPicker {
  const FileSelectorDirectoryPicker();

  @override
  Future<String?> selectDirectory() => file_selector.getDirectoryPath();
}

/// `disks_desktop` adapter for host-reported mounted filesystem roots.
final class DisksDesktopMountedRootDiscovery implements MountedRootDiscovery {
  const DisksDesktopMountedRootDiscovery();

  @override
  Future<List<MountedRoot>> discoverMountedRoots() async {
    final disksByHost = await disks.DisksRepository().query;
    return List<MountedRoot>.unmodifiable([
      for (final disk in disksByHost)
        for (final mountpoint in disk.mountpoints)
          MountedRoot(path: mountpoint.path, label: mountpoint.label),
    ]);
  }
}

/// Performs the minimal metadata-only check needed before admitting a root.
final class LocalDirectoryAccessibility implements DirectoryAccessibility {
  const LocalDirectoryAccessibility();

  @override
  Future<bool> canEnumerate(String path) async {
    final directory = Directory(path);
    if (!await directory.exists()) {
      return false;
    }

    try {
      // Starting this non-recursive stream verifies directory enumeration and
      // observes metadata only. `isEmpty` cancels after the first entry.
      await directory.list(followLinks: false).isEmpty;
      return true;
    } on FileSystemException {
      return false;
    }
  }
}

/// Production [LocationService] composed from native-platform boundaries.
///
/// The service deliberately reports a picker cancellation as `null`; callers
/// can then leave their immutable selection state untouched.
final class NativeLocationService implements LocationService {
  NativeLocationService({
    DirectoryPicker? directoryPicker,
    MountedRootDiscovery? mountedRootDiscovery,
    PathPolicy? pathPolicy,
  }) : _directoryPicker =
           directoryPicker ?? const FileSelectorDirectoryPicker(),
       _mountedRootDiscovery =
           mountedRootDiscovery ?? const DisksDesktopMountedRootDiscovery(),
       _pathPolicy = pathPolicy ?? PathPolicy();

  final DirectoryPicker _directoryPicker;
  final MountedRootDiscovery _mountedRootDiscovery;
  final PathPolicy _pathPolicy;

  @override
  Future<LocationChoice?> chooseLocation() async {
    final path = await _directoryPicker.selectDirectory();
    return path == null ? null : LocationChoice.directory(path);
  }

  @override
  Future<List<MountedRoot>> listMountedRoots() async {
    final roots = await _mountedRootDiscovery.discoverMountedRoots();
    final uniqueRootsByPath = <String, MountedRoot>{};
    for (final root in roots) {
      final normalizedPath = _pathPolicy.normalizeRoot(root.path);
      uniqueRootsByPath.putIfAbsent(
        normalizedPath,
        () => MountedRoot(path: normalizedPath, label: root.label),
      );
    }
    return List<MountedRoot>.unmodifiable(uniqueRootsByPath.values);
  }
}

/// Coordinates native location choices with accessibility checks and pure
/// admission rules. It never changes caller-owned application state directly.
final class LocationChooser {
  LocationChooser({
    required LocationService locationService,
    DirectoryAccessibility? directoryAccessibility,
    SelectedLocationReducers? reducers,
    PathPolicy? pathPolicy,
  }) : _locationService = locationService,
       _directoryAccessibility =
           directoryAccessibility ?? const LocalDirectoryAccessibility(),
       _reducers = reducers ?? SelectedLocationReducers(pathPolicy: pathPolicy),
       _pathPolicy = pathPolicy ?? PathPolicy();

  final LocationService _locationService;
  final DirectoryAccessibility _directoryAccessibility;
  final SelectedLocationReducers _reducers;
  final PathPolicy _pathPolicy;

  /// Opens the directory picker and admits its candidate when it is confirmed.
  ///
  /// A `null` return is a cancellation and therefore cannot alter selections.
  Future<LocationAdmissionResult?> chooseDirectory({
    required Iterable<String> selectedRootPaths,
  }) async {
    final choice = await _locationService.chooseLocation();
    if (choice == null) {
      return null;
    }
    return admit(choice: choice, selectedRootPaths: selectedRootPaths);
  }

  /// Lists the currently available mounted roots for an explicit UI chooser.
  Future<List<MountedRoot>> listMountedRoots() =>
      _locationService.listMountedRoots();

  /// Admits a root selected from the mounted-root chooser.
  Future<LocationAdmissionResult> chooseMountedRoot({
    required MountedRoot mountedRoot,
    required Iterable<String> selectedRootPaths,
  }) => admit(
    choice: LocationChoice.mounted(mountedRoot),
    selectedRootPaths: selectedRootPaths,
  );

  /// Checks existence/enumerability before applying the all-or-nothing reducer.
  Future<LocationAdmissionResult> admit({
    required LocationChoice choice,
    required Iterable<String> selectedRootPaths,
  }) async {
    final normalizedPath = _pathPolicy.normalizeRoot(choice.path);
    final accessible = await _directoryAccessibility.canEnumerate(
      normalizedPath,
    );
    return _reducers.admit(
      selectedRootPaths: selectedRootPaths,
      candidates: [
        LocationCandidate(path: normalizedPath, isAccessible: accessible),
      ],
    );
  }
}
