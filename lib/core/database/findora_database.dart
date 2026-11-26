import 'package:drift/drift.dart';

part 'findora_database.g.dart';

class Locations extends Table {
  TextColumn get path => text()();
  IntColumn get sortOrder => integer()();
  IntColumn get createdAtEpochMs => integer()();
  IntColumn get lastIndexedAtEpochMs => integer().nullable()();
  IntColumn get lastIndexDurationMs => integer().nullable()();
  IntColumn get lastIndexRunId => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {path};
}

@TableIndex(name: 'file_records_root_idx', columns: {#rootPath})
@TableIndex(
  name: 'file_records_fingerprint_idx',
  columns: {#rootPath, #modifiedAtEpochMs, #sizeBytes},
)
class FileRecords extends Table {
  TextColumn get absolutePath => text()();
  TextColumn get rootPath => text()();
  TextColumn get name => text()();
  TextColumn get extension => text()();
  TextColumn get fileType => text()();
  TextColumn get directoryPath => text()();
  IntColumn get sizeBytes => integer()();
  IntColumn get modifiedAtEpochMs => integer()();
  BoolColumn get isDirectory => boolean().withDefault(const Constant(false))();
  IntColumn get lastSeenRunId => integer()();

  @override
  Set<Column<Object>> get primaryKey => {absolutePath};
}

@TableIndex(name: 'access_failures_root_run_idx', columns: {#rootPath, #runId})
class AccessFailures extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get rootPath => text()();
  TextColumn get path => text()();
  TextColumn get message => text()();
  IntColumn get runId => integer()();
  IntColumn get recordedAtEpochMs => integer()();
}

class IndexMetadata extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(tables: [Locations, FileRecords, AccessFailures, IndexMetadata])
class FindoraDatabase extends _$FindoraDatabase {
  FindoraDatabase(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator migrator) async {
      await migrator.createAll();
    },
    onUpgrade: (Migrator migrator, int from, int to) async {
      if (from < 2) {
        await migrator.addColumn(fileRecords, fileRecords.isDirectory);
      }
    },
  );
}
