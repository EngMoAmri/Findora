import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/path/path_policy.dart';

/// A location candidate after the caller has attempted an accessibility check.
final class LocationCandidate {
  const LocationCandidate({required this.path, required this.isAccessible});

  final String path;
  final bool isAccessible;
}

/// The immutable outcome of attempting to add selected locations.
final class LocationAdmissionResult {
  LocationAdmissionResult({
    required List<String> selectedRootPaths,
    this.rejectedPath,
    this.error,
  }) : selectedRootPaths = List<String>.unmodifiable(selectedRootPaths) {
    if ((rejectedPath == null) != (error == null)) {
      throw ArgumentError(
        'A rejected location must include both its path and an error message.',
      );
    }
  }

  final List<String> selectedRootPaths;
  final String? rejectedPath;
  final String? error;

  bool get wasAdmitted => error == null;
}

/// The immutable outcome of removing a selected root and its contained data.
final class LocationRemovalResult {
  LocationRemovalResult({
    required List<String> selectedRootPaths,
    required List<FileRecord> retainedRecords,
    required List<String> removedRootPaths,
    required List<FileRecord> removedRecords,
  }) : selectedRootPaths = List<String>.unmodifiable(selectedRootPaths),
       retainedRecords = List<FileRecord>.unmodifiable(retainedRecords),
       removedRootPaths = List<String>.unmodifiable(removedRootPaths),
       removedRecords = List<FileRecord>.unmodifiable(removedRecords);

  final List<String> selectedRootPaths;
  final List<FileRecord> retainedRecords;
  final List<String> removedRootPaths;
  final List<FileRecord> removedRecords;
}

/// Pure selected-location admission and removal transitions.
///
/// The caller performs filesystem I/O before constructing [LocationCandidate].
/// Reducers then remain deterministic and preserve existing choices if any
/// submitted candidate cannot be admitted.
final class SelectedLocationReducers {
  SelectedLocationReducers({PathPolicy? pathPolicy})
    : _pathPolicy = pathPolicy ?? PathPolicy();

  static const int maximumSelectedRoots = 100;

  final PathPolicy _pathPolicy;

  /// Atomically adds [candidates] when every candidate is accessible, unique,
  /// and the resulting selection contains no more than 100 roots.
  LocationAdmissionResult admit({
    required Iterable<String> selectedRootPaths,
    required Iterable<LocationCandidate> candidates,
  }) {
    final existing = List<String>.unmodifiable(selectedRootPaths);
    final normalizedExisting = existing.map(_pathPolicy.normalizeRoot).toSet();
    final normalizedCandidates = <String>[];
    final submitted = candidates.toList(growable: false);

    for (final candidate in submitted) {
      final normalizedPath = _pathPolicy.normalizeRoot(candidate.path);
      if (!candidate.isAccessible) {
        return _rejected(
          existing,
          normalizedPath,
          'Cannot access selected location: $normalizedPath',
        );
      }
      if (normalizedExisting.contains(normalizedPath) ||
          normalizedCandidates.contains(normalizedPath)) {
        return _rejected(
          existing,
          normalizedPath,
          'Location is already selected: $normalizedPath',
        );
      }
      normalizedCandidates.add(normalizedPath);
    }

    if (existing.length + normalizedCandidates.length > maximumSelectedRoots) {
      final rejectedPath = normalizedCandidates.isEmpty
          ? null
          : normalizedCandidates.first;
      return _rejected(
        existing,
        rejectedPath ?? '',
        'A maximum of $maximumSelectedRoots locations may be selected'
        '${rejectedPath == null ? '.' : ': $rejectedPath'}',
      );
    }

    return LocationAdmissionResult(
      selectedRootPaths: <String>[...existing, ...normalizedCandidates],
    );
  }

  /// Removes [rootPath], separately selected descendants, and every record
  /// whose absolute path is contained by the removed root.
  LocationRemovalResult remove({
    required Iterable<String> selectedRootPaths,
    required Iterable<FileRecord> records,
    required String rootPath,
  }) {
    final normalizedRoot = _pathPolicy.normalizeRoot(rootPath);
    final currentRoots = selectedRootPaths.toList(growable: false);
    final currentRecords = records.toList(growable: false);
    final removedRoots = <String>[];
    final retainedRoots = <String>[];

    for (final selectedRoot in currentRoots) {
      if (_pathPolicy.isWithin(selectedRoot, normalizedRoot)) {
        removedRoots.add(selectedRoot);
      } else {
        retainedRoots.add(selectedRoot);
      }
    }

    final removedRecords = <FileRecord>[];
    final retainedRecords = <FileRecord>[];
    for (final record in currentRecords) {
      if (_pathPolicy.isWithin(record.absolutePath, normalizedRoot)) {
        removedRecords.add(record);
      } else {
        retainedRecords.add(record);
      }
    }

    return LocationRemovalResult(
      selectedRootPaths: retainedRoots,
      retainedRecords: retainedRecords,
      removedRootPaths: removedRoots,
      removedRecords: removedRecords,
    );
  }

  LocationAdmissionResult _rejected(
    List<String> existing,
    String rejectedPath,
    String error,
  ) => LocationAdmissionResult(
    selectedRootPaths: existing,
    rejectedPath: rejectedPath,
    error: error,
  );
}
