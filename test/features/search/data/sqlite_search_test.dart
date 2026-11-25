import 'package:drift/native.dart';
import 'package:findora/core/database/findora_database.dart';
import 'package:findora/core/models/domain_models.dart';
import 'package:findora/features/search/data/drift_index_cache_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'executes nested SQLite conditions with ordering and pagination',
    () async {
      final database = FindoraDatabase(NativeDatabase.memory());
      final repository = DriftIndexCacheRepository(database);
      addTearDown(database.close);

      const root = '/home/user';
      await database
          .into(database.locations)
          .insert(
            LocationsCompanion.insert(
              path: root,
              sortOrder: 0,
              createdAtEpochMs: 1,
            ),
          );
      await database.batch((batch) {
        batch.insertAll(database.fileRecords, [
          FileRecordsCompanion.insert(
            absolutePath: '$root/Documents/annual-financial.pdf',
            rootPath: root,
            name: 'annual-financial.pdf',
            extension: 'pdf',
            fileType: 'PDF',
            directoryPath: '$root/Documents',
            sizeBytes: 6 * 1024 * 1024,
            modifiedAtEpochMs: 10,
            lastSeenRunId: 1,
          ),
          FileRecordsCompanion.insert(
            absolutePath: '$root/Games/annual-financial.pdf',
            rootPath: root,
            name: 'annual-financial.pdf',
            extension: 'pdf',
            fileType: 'PDF',
            directoryPath: '$root/Games',
            sizeBytes: 7 * 1024 * 1024,
            modifiedAtEpochMs: 20,
            lastSeenRunId: 1,
          ),
        ]);
      });

      final result = await repository.searchFiles(
        selectedRootPaths: const <String>[root],
        query: FileSearchQuery(
          query: FileSearchGroup(
            operator: FileSearchLogicalOperator.and,
            conditions: <FileSearchExpression>[
              FileSearchCondition(
                field: FileSearchField.name,
                operator: FileSearchComparison.endsWith,
                value: '.pdf',
              ),
              FileSearchCondition(
                field: FileSearchField.directoryPath,
                operator: FileSearchComparison.notContains,
                value: 'Games',
              ),
            ],
          ),
          sort: const <FileSearchSort>[
            FileSearchSort(field: FileSearchField.sizeBytes, descending: true),
          ],
          limit: 50,
        ),
      );

      expect(result.totalCount, 1);
      expect(
        result.records.single.absolutePath,
        '$root/Documents/annual-financial.pdf',
      );
    },
  );
}
