import 'package:findora/core/models/domain_models.dart';
import 'package:findora/features/search/domain/persisted_index_snapshot.dart';

abstract interface class IndexCacheRepository {
  Future<PersistedIndexSnapshot> load();

  Future<void> saveSelectedLocations({
    required List<String> selectedRootPaths,
    required int savedAtEpochMs,
  });

  Future<void> saveIndexSettings(IndexSettings settings);

  Future<void> saveSearchPreferences(SearchPreferences preferences);

  Future<FileSearchResults> searchFiles({
    required FileSearchQuery query,
    required Iterable<String> selectedRootPaths,
  });

  Future<void> removeRoots(Iterable<String> rootPaths);

  Future<void> saveCompletedIndex(PersistedIndexSnapshot snapshot);

  Future<void> close();
}
