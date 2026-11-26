// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'findora_database.dart';

// ignore_for_file: type=lint
class $LocationsTable extends Locations
    with TableInfo<$LocationsTable, Location> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtEpochMsMeta = const VerificationMeta(
    'createdAtEpochMs',
  );
  @override
  late final GeneratedColumn<int> createdAtEpochMs = GeneratedColumn<int>(
    'created_at_epoch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastIndexedAtEpochMsMeta =
      const VerificationMeta('lastIndexedAtEpochMs');
  @override
  late final GeneratedColumn<int> lastIndexedAtEpochMs = GeneratedColumn<int>(
    'last_indexed_at_epoch_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastIndexDurationMsMeta =
      const VerificationMeta('lastIndexDurationMs');
  @override
  late final GeneratedColumn<int> lastIndexDurationMs = GeneratedColumn<int>(
    'last_index_duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastIndexRunIdMeta = const VerificationMeta(
    'lastIndexRunId',
  );
  @override
  late final GeneratedColumn<int> lastIndexRunId = GeneratedColumn<int>(
    'last_index_run_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    path,
    sortOrder,
    createdAtEpochMs,
    lastIndexedAtEpochMs,
    lastIndexDurationMs,
    lastIndexRunId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'locations';
  @override
  VerificationContext validateIntegrity(
    Insertable<Location> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('created_at_epoch_ms')) {
      context.handle(
        _createdAtEpochMsMeta,
        createdAtEpochMs.isAcceptableOrUnknown(
          data['created_at_epoch_ms']!,
          _createdAtEpochMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtEpochMsMeta);
    }
    if (data.containsKey('last_indexed_at_epoch_ms')) {
      context.handle(
        _lastIndexedAtEpochMsMeta,
        lastIndexedAtEpochMs.isAcceptableOrUnknown(
          data['last_indexed_at_epoch_ms']!,
          _lastIndexedAtEpochMsMeta,
        ),
      );
    }
    if (data.containsKey('last_index_duration_ms')) {
      context.handle(
        _lastIndexDurationMsMeta,
        lastIndexDurationMs.isAcceptableOrUnknown(
          data['last_index_duration_ms']!,
          _lastIndexDurationMsMeta,
        ),
      );
    }
    if (data.containsKey('last_index_run_id')) {
      context.handle(
        _lastIndexRunIdMeta,
        lastIndexRunId.isAcceptableOrUnknown(
          data['last_index_run_id']!,
          _lastIndexRunIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {path};
  @override
  Location map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Location(
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_epoch_ms'],
      )!,
      lastIndexedAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_indexed_at_epoch_ms'],
      ),
      lastIndexDurationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_index_duration_ms'],
      ),
      lastIndexRunId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_index_run_id'],
      ),
    );
  }

  @override
  $LocationsTable createAlias(String alias) {
    return $LocationsTable(attachedDatabase, alias);
  }
}

class Location extends DataClass implements Insertable<Location> {
  final String path;
  final int sortOrder;
  final int createdAtEpochMs;
  final int? lastIndexedAtEpochMs;
  final int? lastIndexDurationMs;
  final int? lastIndexRunId;
  const Location({
    required this.path,
    required this.sortOrder,
    required this.createdAtEpochMs,
    this.lastIndexedAtEpochMs,
    this.lastIndexDurationMs,
    this.lastIndexRunId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['path'] = Variable<String>(path);
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_at_epoch_ms'] = Variable<int>(createdAtEpochMs);
    if (!nullToAbsent || lastIndexedAtEpochMs != null) {
      map['last_indexed_at_epoch_ms'] = Variable<int>(lastIndexedAtEpochMs);
    }
    if (!nullToAbsent || lastIndexDurationMs != null) {
      map['last_index_duration_ms'] = Variable<int>(lastIndexDurationMs);
    }
    if (!nullToAbsent || lastIndexRunId != null) {
      map['last_index_run_id'] = Variable<int>(lastIndexRunId);
    }
    return map;
  }

  LocationsCompanion toCompanion(bool nullToAbsent) {
    return LocationsCompanion(
      path: Value(path),
      sortOrder: Value(sortOrder),
      createdAtEpochMs: Value(createdAtEpochMs),
      lastIndexedAtEpochMs: lastIndexedAtEpochMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastIndexedAtEpochMs),
      lastIndexDurationMs: lastIndexDurationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastIndexDurationMs),
      lastIndexRunId: lastIndexRunId == null && nullToAbsent
          ? const Value.absent()
          : Value(lastIndexRunId),
    );
  }

  factory Location.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Location(
      path: serializer.fromJson<String>(json['path']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAtEpochMs: serializer.fromJson<int>(json['createdAtEpochMs']),
      lastIndexedAtEpochMs: serializer.fromJson<int?>(
        json['lastIndexedAtEpochMs'],
      ),
      lastIndexDurationMs: serializer.fromJson<int?>(
        json['lastIndexDurationMs'],
      ),
      lastIndexRunId: serializer.fromJson<int?>(json['lastIndexRunId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'path': serializer.toJson<String>(path),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAtEpochMs': serializer.toJson<int>(createdAtEpochMs),
      'lastIndexedAtEpochMs': serializer.toJson<int?>(lastIndexedAtEpochMs),
      'lastIndexDurationMs': serializer.toJson<int?>(lastIndexDurationMs),
      'lastIndexRunId': serializer.toJson<int?>(lastIndexRunId),
    };
  }

  Location copyWith({
    String? path,
    int? sortOrder,
    int? createdAtEpochMs,
    Value<int?> lastIndexedAtEpochMs = const Value.absent(),
    Value<int?> lastIndexDurationMs = const Value.absent(),
    Value<int?> lastIndexRunId = const Value.absent(),
  }) => Location(
    path: path ?? this.path,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAtEpochMs: createdAtEpochMs ?? this.createdAtEpochMs,
    lastIndexedAtEpochMs: lastIndexedAtEpochMs.present
        ? lastIndexedAtEpochMs.value
        : this.lastIndexedAtEpochMs,
    lastIndexDurationMs: lastIndexDurationMs.present
        ? lastIndexDurationMs.value
        : this.lastIndexDurationMs,
    lastIndexRunId: lastIndexRunId.present
        ? lastIndexRunId.value
        : this.lastIndexRunId,
  );
  Location copyWithCompanion(LocationsCompanion data) {
    return Location(
      path: data.path.present ? data.path.value : this.path,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAtEpochMs: data.createdAtEpochMs.present
          ? data.createdAtEpochMs.value
          : this.createdAtEpochMs,
      lastIndexedAtEpochMs: data.lastIndexedAtEpochMs.present
          ? data.lastIndexedAtEpochMs.value
          : this.lastIndexedAtEpochMs,
      lastIndexDurationMs: data.lastIndexDurationMs.present
          ? data.lastIndexDurationMs.value
          : this.lastIndexDurationMs,
      lastIndexRunId: data.lastIndexRunId.present
          ? data.lastIndexRunId.value
          : this.lastIndexRunId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Location(')
          ..write('path: $path, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAtEpochMs: $createdAtEpochMs, ')
          ..write('lastIndexedAtEpochMs: $lastIndexedAtEpochMs, ')
          ..write('lastIndexDurationMs: $lastIndexDurationMs, ')
          ..write('lastIndexRunId: $lastIndexRunId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    path,
    sortOrder,
    createdAtEpochMs,
    lastIndexedAtEpochMs,
    lastIndexDurationMs,
    lastIndexRunId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Location &&
          other.path == this.path &&
          other.sortOrder == this.sortOrder &&
          other.createdAtEpochMs == this.createdAtEpochMs &&
          other.lastIndexedAtEpochMs == this.lastIndexedAtEpochMs &&
          other.lastIndexDurationMs == this.lastIndexDurationMs &&
          other.lastIndexRunId == this.lastIndexRunId);
}

class LocationsCompanion extends UpdateCompanion<Location> {
  final Value<String> path;
  final Value<int> sortOrder;
  final Value<int> createdAtEpochMs;
  final Value<int?> lastIndexedAtEpochMs;
  final Value<int?> lastIndexDurationMs;
  final Value<int?> lastIndexRunId;
  final Value<int> rowid;
  const LocationsCompanion({
    this.path = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAtEpochMs = const Value.absent(),
    this.lastIndexedAtEpochMs = const Value.absent(),
    this.lastIndexDurationMs = const Value.absent(),
    this.lastIndexRunId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocationsCompanion.insert({
    required String path,
    required int sortOrder,
    required int createdAtEpochMs,
    this.lastIndexedAtEpochMs = const Value.absent(),
    this.lastIndexDurationMs = const Value.absent(),
    this.lastIndexRunId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : path = Value(path),
       sortOrder = Value(sortOrder),
       createdAtEpochMs = Value(createdAtEpochMs);
  static Insertable<Location> custom({
    Expression<String>? path,
    Expression<int>? sortOrder,
    Expression<int>? createdAtEpochMs,
    Expression<int>? lastIndexedAtEpochMs,
    Expression<int>? lastIndexDurationMs,
    Expression<int>? lastIndexRunId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (path != null) 'path': path,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAtEpochMs != null) 'created_at_epoch_ms': createdAtEpochMs,
      if (lastIndexedAtEpochMs != null)
        'last_indexed_at_epoch_ms': lastIndexedAtEpochMs,
      if (lastIndexDurationMs != null)
        'last_index_duration_ms': lastIndexDurationMs,
      if (lastIndexRunId != null) 'last_index_run_id': lastIndexRunId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocationsCompanion copyWith({
    Value<String>? path,
    Value<int>? sortOrder,
    Value<int>? createdAtEpochMs,
    Value<int?>? lastIndexedAtEpochMs,
    Value<int?>? lastIndexDurationMs,
    Value<int?>? lastIndexRunId,
    Value<int>? rowid,
  }) {
    return LocationsCompanion(
      path: path ?? this.path,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAtEpochMs: createdAtEpochMs ?? this.createdAtEpochMs,
      lastIndexedAtEpochMs: lastIndexedAtEpochMs ?? this.lastIndexedAtEpochMs,
      lastIndexDurationMs: lastIndexDurationMs ?? this.lastIndexDurationMs,
      lastIndexRunId: lastIndexRunId ?? this.lastIndexRunId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAtEpochMs.present) {
      map['created_at_epoch_ms'] = Variable<int>(createdAtEpochMs.value);
    }
    if (lastIndexedAtEpochMs.present) {
      map['last_indexed_at_epoch_ms'] = Variable<int>(
        lastIndexedAtEpochMs.value,
      );
    }
    if (lastIndexDurationMs.present) {
      map['last_index_duration_ms'] = Variable<int>(lastIndexDurationMs.value);
    }
    if (lastIndexRunId.present) {
      map['last_index_run_id'] = Variable<int>(lastIndexRunId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocationsCompanion(')
          ..write('path: $path, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAtEpochMs: $createdAtEpochMs, ')
          ..write('lastIndexedAtEpochMs: $lastIndexedAtEpochMs, ')
          ..write('lastIndexDurationMs: $lastIndexDurationMs, ')
          ..write('lastIndexRunId: $lastIndexRunId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FileRecordsTable extends FileRecords
    with TableInfo<$FileRecordsTable, FileRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FileRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _absolutePathMeta = const VerificationMeta(
    'absolutePath',
  );
  @override
  late final GeneratedColumn<String> absolutePath = GeneratedColumn<String>(
    'absolute_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rootPathMeta = const VerificationMeta(
    'rootPath',
  );
  @override
  late final GeneratedColumn<String> rootPath = GeneratedColumn<String>(
    'root_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _extensionMeta = const VerificationMeta(
    'extension',
  );
  @override
  late final GeneratedColumn<String> extension = GeneratedColumn<String>(
    'extension',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileTypeMeta = const VerificationMeta(
    'fileType',
  );
  @override
  late final GeneratedColumn<String> fileType = GeneratedColumn<String>(
    'file_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _directoryPathMeta = const VerificationMeta(
    'directoryPath',
  );
  @override
  late final GeneratedColumn<String> directoryPath = GeneratedColumn<String>(
    'directory_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modifiedAtEpochMsMeta = const VerificationMeta(
    'modifiedAtEpochMs',
  );
  @override
  late final GeneratedColumn<int> modifiedAtEpochMs = GeneratedColumn<int>(
    'modified_at_epoch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDirectoryMeta = const VerificationMeta(
    'isDirectory',
  );
  @override
  late final GeneratedColumn<bool> isDirectory = GeneratedColumn<bool>(
    'is_directory',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_directory" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastSeenRunIdMeta = const VerificationMeta(
    'lastSeenRunId',
  );
  @override
  late final GeneratedColumn<int> lastSeenRunId = GeneratedColumn<int>(
    'last_seen_run_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    absolutePath,
    rootPath,
    name,
    extension,
    fileType,
    directoryPath,
    sizeBytes,
    modifiedAtEpochMs,
    isDirectory,
    lastSeenRunId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'file_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<FileRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('absolute_path')) {
      context.handle(
        _absolutePathMeta,
        absolutePath.isAcceptableOrUnknown(
          data['absolute_path']!,
          _absolutePathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_absolutePathMeta);
    }
    if (data.containsKey('root_path')) {
      context.handle(
        _rootPathMeta,
        rootPath.isAcceptableOrUnknown(data['root_path']!, _rootPathMeta),
      );
    } else if (isInserting) {
      context.missing(_rootPathMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('extension')) {
      context.handle(
        _extensionMeta,
        extension.isAcceptableOrUnknown(data['extension']!, _extensionMeta),
      );
    } else if (isInserting) {
      context.missing(_extensionMeta);
    }
    if (data.containsKey('file_type')) {
      context.handle(
        _fileTypeMeta,
        fileType.isAcceptableOrUnknown(data['file_type']!, _fileTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_fileTypeMeta);
    }
    if (data.containsKey('directory_path')) {
      context.handle(
        _directoryPathMeta,
        directoryPath.isAcceptableOrUnknown(
          data['directory_path']!,
          _directoryPathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_directoryPathMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('modified_at_epoch_ms')) {
      context.handle(
        _modifiedAtEpochMsMeta,
        modifiedAtEpochMs.isAcceptableOrUnknown(
          data['modified_at_epoch_ms']!,
          _modifiedAtEpochMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_modifiedAtEpochMsMeta);
    }
    if (data.containsKey('is_directory')) {
      context.handle(
        _isDirectoryMeta,
        isDirectory.isAcceptableOrUnknown(
          data['is_directory']!,
          _isDirectoryMeta,
        ),
      );
    }
    if (data.containsKey('last_seen_run_id')) {
      context.handle(
        _lastSeenRunIdMeta,
        lastSeenRunId.isAcceptableOrUnknown(
          data['last_seen_run_id']!,
          _lastSeenRunIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastSeenRunIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {absolutePath};
  @override
  FileRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FileRecord(
      absolutePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}absolute_path'],
      )!,
      rootPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}root_path'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      extension: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extension'],
      )!,
      fileType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_type'],
      )!,
      directoryPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}directory_path'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      modifiedAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}modified_at_epoch_ms'],
      )!,
      isDirectory: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_directory'],
      )!,
      lastSeenRunId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_seen_run_id'],
      )!,
    );
  }

  @override
  $FileRecordsTable createAlias(String alias) {
    return $FileRecordsTable(attachedDatabase, alias);
  }
}

class FileRecord extends DataClass implements Insertable<FileRecord> {
  final String absolutePath;
  final String rootPath;
  final String name;
  final String extension;
  final String fileType;
  final String directoryPath;
  final int sizeBytes;
  final int modifiedAtEpochMs;
  final bool isDirectory;
  final int lastSeenRunId;
  const FileRecord({
    required this.absolutePath,
    required this.rootPath,
    required this.name,
    required this.extension,
    required this.fileType,
    required this.directoryPath,
    required this.sizeBytes,
    required this.modifiedAtEpochMs,
    required this.isDirectory,
    required this.lastSeenRunId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['absolute_path'] = Variable<String>(absolutePath);
    map['root_path'] = Variable<String>(rootPath);
    map['name'] = Variable<String>(name);
    map['extension'] = Variable<String>(extension);
    map['file_type'] = Variable<String>(fileType);
    map['directory_path'] = Variable<String>(directoryPath);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['modified_at_epoch_ms'] = Variable<int>(modifiedAtEpochMs);
    map['is_directory'] = Variable<bool>(isDirectory);
    map['last_seen_run_id'] = Variable<int>(lastSeenRunId);
    return map;
  }

  FileRecordsCompanion toCompanion(bool nullToAbsent) {
    return FileRecordsCompanion(
      absolutePath: Value(absolutePath),
      rootPath: Value(rootPath),
      name: Value(name),
      extension: Value(extension),
      fileType: Value(fileType),
      directoryPath: Value(directoryPath),
      sizeBytes: Value(sizeBytes),
      modifiedAtEpochMs: Value(modifiedAtEpochMs),
      isDirectory: Value(isDirectory),
      lastSeenRunId: Value(lastSeenRunId),
    );
  }

  factory FileRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FileRecord(
      absolutePath: serializer.fromJson<String>(json['absolutePath']),
      rootPath: serializer.fromJson<String>(json['rootPath']),
      name: serializer.fromJson<String>(json['name']),
      extension: serializer.fromJson<String>(json['extension']),
      fileType: serializer.fromJson<String>(json['fileType']),
      directoryPath: serializer.fromJson<String>(json['directoryPath']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      modifiedAtEpochMs: serializer.fromJson<int>(json['modifiedAtEpochMs']),
      isDirectory: serializer.fromJson<bool>(json['isDirectory']),
      lastSeenRunId: serializer.fromJson<int>(json['lastSeenRunId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'absolutePath': serializer.toJson<String>(absolutePath),
      'rootPath': serializer.toJson<String>(rootPath),
      'name': serializer.toJson<String>(name),
      'extension': serializer.toJson<String>(extension),
      'fileType': serializer.toJson<String>(fileType),
      'directoryPath': serializer.toJson<String>(directoryPath),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'modifiedAtEpochMs': serializer.toJson<int>(modifiedAtEpochMs),
      'isDirectory': serializer.toJson<bool>(isDirectory),
      'lastSeenRunId': serializer.toJson<int>(lastSeenRunId),
    };
  }

  FileRecord copyWith({
    String? absolutePath,
    String? rootPath,
    String? name,
    String? extension,
    String? fileType,
    String? directoryPath,
    int? sizeBytes,
    int? modifiedAtEpochMs,
    bool? isDirectory,
    int? lastSeenRunId,
  }) => FileRecord(
    absolutePath: absolutePath ?? this.absolutePath,
    rootPath: rootPath ?? this.rootPath,
    name: name ?? this.name,
    extension: extension ?? this.extension,
    fileType: fileType ?? this.fileType,
    directoryPath: directoryPath ?? this.directoryPath,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    modifiedAtEpochMs: modifiedAtEpochMs ?? this.modifiedAtEpochMs,
    isDirectory: isDirectory ?? this.isDirectory,
    lastSeenRunId: lastSeenRunId ?? this.lastSeenRunId,
  );
  FileRecord copyWithCompanion(FileRecordsCompanion data) {
    return FileRecord(
      absolutePath: data.absolutePath.present
          ? data.absolutePath.value
          : this.absolutePath,
      rootPath: data.rootPath.present ? data.rootPath.value : this.rootPath,
      name: data.name.present ? data.name.value : this.name,
      extension: data.extension.present ? data.extension.value : this.extension,
      fileType: data.fileType.present ? data.fileType.value : this.fileType,
      directoryPath: data.directoryPath.present
          ? data.directoryPath.value
          : this.directoryPath,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      modifiedAtEpochMs: data.modifiedAtEpochMs.present
          ? data.modifiedAtEpochMs.value
          : this.modifiedAtEpochMs,
      isDirectory: data.isDirectory.present
          ? data.isDirectory.value
          : this.isDirectory,
      lastSeenRunId: data.lastSeenRunId.present
          ? data.lastSeenRunId.value
          : this.lastSeenRunId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FileRecord(')
          ..write('absolutePath: $absolutePath, ')
          ..write('rootPath: $rootPath, ')
          ..write('name: $name, ')
          ..write('extension: $extension, ')
          ..write('fileType: $fileType, ')
          ..write('directoryPath: $directoryPath, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('modifiedAtEpochMs: $modifiedAtEpochMs, ')
          ..write('isDirectory: $isDirectory, ')
          ..write('lastSeenRunId: $lastSeenRunId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    absolutePath,
    rootPath,
    name,
    extension,
    fileType,
    directoryPath,
    sizeBytes,
    modifiedAtEpochMs,
    isDirectory,
    lastSeenRunId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FileRecord &&
          other.absolutePath == this.absolutePath &&
          other.rootPath == this.rootPath &&
          other.name == this.name &&
          other.extension == this.extension &&
          other.fileType == this.fileType &&
          other.directoryPath == this.directoryPath &&
          other.sizeBytes == this.sizeBytes &&
          other.modifiedAtEpochMs == this.modifiedAtEpochMs &&
          other.isDirectory == this.isDirectory &&
          other.lastSeenRunId == this.lastSeenRunId);
}

class FileRecordsCompanion extends UpdateCompanion<FileRecord> {
  final Value<String> absolutePath;
  final Value<String> rootPath;
  final Value<String> name;
  final Value<String> extension;
  final Value<String> fileType;
  final Value<String> directoryPath;
  final Value<int> sizeBytes;
  final Value<int> modifiedAtEpochMs;
  final Value<bool> isDirectory;
  final Value<int> lastSeenRunId;
  final Value<int> rowid;
  const FileRecordsCompanion({
    this.absolutePath = const Value.absent(),
    this.rootPath = const Value.absent(),
    this.name = const Value.absent(),
    this.extension = const Value.absent(),
    this.fileType = const Value.absent(),
    this.directoryPath = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.modifiedAtEpochMs = const Value.absent(),
    this.isDirectory = const Value.absent(),
    this.lastSeenRunId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FileRecordsCompanion.insert({
    required String absolutePath,
    required String rootPath,
    required String name,
    required String extension,
    required String fileType,
    required String directoryPath,
    required int sizeBytes,
    required int modifiedAtEpochMs,
    this.isDirectory = const Value.absent(),
    required int lastSeenRunId,
    this.rowid = const Value.absent(),
  }) : absolutePath = Value(absolutePath),
       rootPath = Value(rootPath),
       name = Value(name),
       extension = Value(extension),
       fileType = Value(fileType),
       directoryPath = Value(directoryPath),
       sizeBytes = Value(sizeBytes),
       modifiedAtEpochMs = Value(modifiedAtEpochMs),
       lastSeenRunId = Value(lastSeenRunId);
  static Insertable<FileRecord> custom({
    Expression<String>? absolutePath,
    Expression<String>? rootPath,
    Expression<String>? name,
    Expression<String>? extension,
    Expression<String>? fileType,
    Expression<String>? directoryPath,
    Expression<int>? sizeBytes,
    Expression<int>? modifiedAtEpochMs,
    Expression<bool>? isDirectory,
    Expression<int>? lastSeenRunId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (absolutePath != null) 'absolute_path': absolutePath,
      if (rootPath != null) 'root_path': rootPath,
      if (name != null) 'name': name,
      if (extension != null) 'extension': extension,
      if (fileType != null) 'file_type': fileType,
      if (directoryPath != null) 'directory_path': directoryPath,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (modifiedAtEpochMs != null) 'modified_at_epoch_ms': modifiedAtEpochMs,
      if (isDirectory != null) 'is_directory': isDirectory,
      if (lastSeenRunId != null) 'last_seen_run_id': lastSeenRunId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FileRecordsCompanion copyWith({
    Value<String>? absolutePath,
    Value<String>? rootPath,
    Value<String>? name,
    Value<String>? extension,
    Value<String>? fileType,
    Value<String>? directoryPath,
    Value<int>? sizeBytes,
    Value<int>? modifiedAtEpochMs,
    Value<bool>? isDirectory,
    Value<int>? lastSeenRunId,
    Value<int>? rowid,
  }) {
    return FileRecordsCompanion(
      absolutePath: absolutePath ?? this.absolutePath,
      rootPath: rootPath ?? this.rootPath,
      name: name ?? this.name,
      extension: extension ?? this.extension,
      fileType: fileType ?? this.fileType,
      directoryPath: directoryPath ?? this.directoryPath,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      modifiedAtEpochMs: modifiedAtEpochMs ?? this.modifiedAtEpochMs,
      isDirectory: isDirectory ?? this.isDirectory,
      lastSeenRunId: lastSeenRunId ?? this.lastSeenRunId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (absolutePath.present) {
      map['absolute_path'] = Variable<String>(absolutePath.value);
    }
    if (rootPath.present) {
      map['root_path'] = Variable<String>(rootPath.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (extension.present) {
      map['extension'] = Variable<String>(extension.value);
    }
    if (fileType.present) {
      map['file_type'] = Variable<String>(fileType.value);
    }
    if (directoryPath.present) {
      map['directory_path'] = Variable<String>(directoryPath.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (modifiedAtEpochMs.present) {
      map['modified_at_epoch_ms'] = Variable<int>(modifiedAtEpochMs.value);
    }
    if (isDirectory.present) {
      map['is_directory'] = Variable<bool>(isDirectory.value);
    }
    if (lastSeenRunId.present) {
      map['last_seen_run_id'] = Variable<int>(lastSeenRunId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FileRecordsCompanion(')
          ..write('absolutePath: $absolutePath, ')
          ..write('rootPath: $rootPath, ')
          ..write('name: $name, ')
          ..write('extension: $extension, ')
          ..write('fileType: $fileType, ')
          ..write('directoryPath: $directoryPath, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('modifiedAtEpochMs: $modifiedAtEpochMs, ')
          ..write('isDirectory: $isDirectory, ')
          ..write('lastSeenRunId: $lastSeenRunId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AccessFailuresTable extends AccessFailures
    with TableInfo<$AccessFailuresTable, AccessFailure> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccessFailuresTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _rootPathMeta = const VerificationMeta(
    'rootPath',
  );
  @override
  late final GeneratedColumn<String> rootPath = GeneratedColumn<String>(
    'root_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _runIdMeta = const VerificationMeta('runId');
  @override
  late final GeneratedColumn<int> runId = GeneratedColumn<int>(
    'run_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtEpochMsMeta = const VerificationMeta(
    'recordedAtEpochMs',
  );
  @override
  late final GeneratedColumn<int> recordedAtEpochMs = GeneratedColumn<int>(
    'recorded_at_epoch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    rootPath,
    path,
    message,
    runId,
    recordedAtEpochMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'access_failures';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccessFailure> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('root_path')) {
      context.handle(
        _rootPathMeta,
        rootPath.isAcceptableOrUnknown(data['root_path']!, _rootPathMeta),
      );
    } else if (isInserting) {
      context.missing(_rootPathMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    } else if (isInserting) {
      context.missing(_messageMeta);
    }
    if (data.containsKey('run_id')) {
      context.handle(
        _runIdMeta,
        runId.isAcceptableOrUnknown(data['run_id']!, _runIdMeta),
      );
    } else if (isInserting) {
      context.missing(_runIdMeta);
    }
    if (data.containsKey('recorded_at_epoch_ms')) {
      context.handle(
        _recordedAtEpochMsMeta,
        recordedAtEpochMs.isAcceptableOrUnknown(
          data['recorded_at_epoch_ms']!,
          _recordedAtEpochMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtEpochMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccessFailure map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccessFailure(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      rootPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}root_path'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      )!,
      runId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}run_id'],
      )!,
      recordedAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_epoch_ms'],
      )!,
    );
  }

  @override
  $AccessFailuresTable createAlias(String alias) {
    return $AccessFailuresTable(attachedDatabase, alias);
  }
}

class AccessFailure extends DataClass implements Insertable<AccessFailure> {
  final int id;
  final String rootPath;
  final String path;
  final String message;
  final int runId;
  final int recordedAtEpochMs;
  const AccessFailure({
    required this.id,
    required this.rootPath,
    required this.path,
    required this.message,
    required this.runId,
    required this.recordedAtEpochMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['root_path'] = Variable<String>(rootPath);
    map['path'] = Variable<String>(path);
    map['message'] = Variable<String>(message);
    map['run_id'] = Variable<int>(runId);
    map['recorded_at_epoch_ms'] = Variable<int>(recordedAtEpochMs);
    return map;
  }

  AccessFailuresCompanion toCompanion(bool nullToAbsent) {
    return AccessFailuresCompanion(
      id: Value(id),
      rootPath: Value(rootPath),
      path: Value(path),
      message: Value(message),
      runId: Value(runId),
      recordedAtEpochMs: Value(recordedAtEpochMs),
    );
  }

  factory AccessFailure.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccessFailure(
      id: serializer.fromJson<int>(json['id']),
      rootPath: serializer.fromJson<String>(json['rootPath']),
      path: serializer.fromJson<String>(json['path']),
      message: serializer.fromJson<String>(json['message']),
      runId: serializer.fromJson<int>(json['runId']),
      recordedAtEpochMs: serializer.fromJson<int>(json['recordedAtEpochMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'rootPath': serializer.toJson<String>(rootPath),
      'path': serializer.toJson<String>(path),
      'message': serializer.toJson<String>(message),
      'runId': serializer.toJson<int>(runId),
      'recordedAtEpochMs': serializer.toJson<int>(recordedAtEpochMs),
    };
  }

  AccessFailure copyWith({
    int? id,
    String? rootPath,
    String? path,
    String? message,
    int? runId,
    int? recordedAtEpochMs,
  }) => AccessFailure(
    id: id ?? this.id,
    rootPath: rootPath ?? this.rootPath,
    path: path ?? this.path,
    message: message ?? this.message,
    runId: runId ?? this.runId,
    recordedAtEpochMs: recordedAtEpochMs ?? this.recordedAtEpochMs,
  );
  AccessFailure copyWithCompanion(AccessFailuresCompanion data) {
    return AccessFailure(
      id: data.id.present ? data.id.value : this.id,
      rootPath: data.rootPath.present ? data.rootPath.value : this.rootPath,
      path: data.path.present ? data.path.value : this.path,
      message: data.message.present ? data.message.value : this.message,
      runId: data.runId.present ? data.runId.value : this.runId,
      recordedAtEpochMs: data.recordedAtEpochMs.present
          ? data.recordedAtEpochMs.value
          : this.recordedAtEpochMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccessFailure(')
          ..write('id: $id, ')
          ..write('rootPath: $rootPath, ')
          ..write('path: $path, ')
          ..write('message: $message, ')
          ..write('runId: $runId, ')
          ..write('recordedAtEpochMs: $recordedAtEpochMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, rootPath, path, message, runId, recordedAtEpochMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccessFailure &&
          other.id == this.id &&
          other.rootPath == this.rootPath &&
          other.path == this.path &&
          other.message == this.message &&
          other.runId == this.runId &&
          other.recordedAtEpochMs == this.recordedAtEpochMs);
}

class AccessFailuresCompanion extends UpdateCompanion<AccessFailure> {
  final Value<int> id;
  final Value<String> rootPath;
  final Value<String> path;
  final Value<String> message;
  final Value<int> runId;
  final Value<int> recordedAtEpochMs;
  const AccessFailuresCompanion({
    this.id = const Value.absent(),
    this.rootPath = const Value.absent(),
    this.path = const Value.absent(),
    this.message = const Value.absent(),
    this.runId = const Value.absent(),
    this.recordedAtEpochMs = const Value.absent(),
  });
  AccessFailuresCompanion.insert({
    this.id = const Value.absent(),
    required String rootPath,
    required String path,
    required String message,
    required int runId,
    required int recordedAtEpochMs,
  }) : rootPath = Value(rootPath),
       path = Value(path),
       message = Value(message),
       runId = Value(runId),
       recordedAtEpochMs = Value(recordedAtEpochMs);
  static Insertable<AccessFailure> custom({
    Expression<int>? id,
    Expression<String>? rootPath,
    Expression<String>? path,
    Expression<String>? message,
    Expression<int>? runId,
    Expression<int>? recordedAtEpochMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (rootPath != null) 'root_path': rootPath,
      if (path != null) 'path': path,
      if (message != null) 'message': message,
      if (runId != null) 'run_id': runId,
      if (recordedAtEpochMs != null) 'recorded_at_epoch_ms': recordedAtEpochMs,
    });
  }

  AccessFailuresCompanion copyWith({
    Value<int>? id,
    Value<String>? rootPath,
    Value<String>? path,
    Value<String>? message,
    Value<int>? runId,
    Value<int>? recordedAtEpochMs,
  }) {
    return AccessFailuresCompanion(
      id: id ?? this.id,
      rootPath: rootPath ?? this.rootPath,
      path: path ?? this.path,
      message: message ?? this.message,
      runId: runId ?? this.runId,
      recordedAtEpochMs: recordedAtEpochMs ?? this.recordedAtEpochMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (rootPath.present) {
      map['root_path'] = Variable<String>(rootPath.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (runId.present) {
      map['run_id'] = Variable<int>(runId.value);
    }
    if (recordedAtEpochMs.present) {
      map['recorded_at_epoch_ms'] = Variable<int>(recordedAtEpochMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccessFailuresCompanion(')
          ..write('id: $id, ')
          ..write('rootPath: $rootPath, ')
          ..write('path: $path, ')
          ..write('message: $message, ')
          ..write('runId: $runId, ')
          ..write('recordedAtEpochMs: $recordedAtEpochMs')
          ..write(')'))
        .toString();
  }
}

class $IndexMetadataTable extends IndexMetadata
    with TableInfo<$IndexMetadataTable, IndexMetadataData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IndexMetadataTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'index_metadata';
  @override
  VerificationContext validateIntegrity(
    Insertable<IndexMetadataData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  IndexMetadataData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IndexMetadataData(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $IndexMetadataTable createAlias(String alias) {
    return $IndexMetadataTable(attachedDatabase, alias);
  }
}

class IndexMetadataData extends DataClass
    implements Insertable<IndexMetadataData> {
  final String key;
  final String value;
  const IndexMetadataData({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  IndexMetadataCompanion toCompanion(bool nullToAbsent) {
    return IndexMetadataCompanion(key: Value(key), value: Value(value));
  }

  factory IndexMetadataData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IndexMetadataData(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  IndexMetadataData copyWith({String? key, String? value}) =>
      IndexMetadataData(key: key ?? this.key, value: value ?? this.value);
  IndexMetadataData copyWithCompanion(IndexMetadataCompanion data) {
    return IndexMetadataData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IndexMetadataData(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IndexMetadataData &&
          other.key == this.key &&
          other.value == this.value);
}

class IndexMetadataCompanion extends UpdateCompanion<IndexMetadataData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const IndexMetadataCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IndexMetadataCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<IndexMetadataData> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IndexMetadataCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return IndexMetadataCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IndexMetadataCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$FindoraDatabase extends GeneratedDatabase {
  _$FindoraDatabase(QueryExecutor e) : super(e);
  $FindoraDatabaseManager get managers => $FindoraDatabaseManager(this);
  late final $LocationsTable locations = $LocationsTable(this);
  late final $FileRecordsTable fileRecords = $FileRecordsTable(this);
  late final $AccessFailuresTable accessFailures = $AccessFailuresTable(this);
  late final $IndexMetadataTable indexMetadata = $IndexMetadataTable(this);
  late final Index fileRecordsRootIdx = Index(
    'file_records_root_idx',
    'CREATE INDEX file_records_root_idx ON file_records (root_path)',
  );
  late final Index fileRecordsFingerprintIdx = Index(
    'file_records_fingerprint_idx',
    'CREATE INDEX file_records_fingerprint_idx ON file_records (root_path, modified_at_epoch_ms, size_bytes)',
  );
  late final Index accessFailuresRootRunIdx = Index(
    'access_failures_root_run_idx',
    'CREATE INDEX access_failures_root_run_idx ON access_failures (root_path, run_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    locations,
    fileRecords,
    accessFailures,
    indexMetadata,
    fileRecordsRootIdx,
    fileRecordsFingerprintIdx,
    accessFailuresRootRunIdx,
  ];
}

typedef $$LocationsTableCreateCompanionBuilder =
    LocationsCompanion Function({
      required String path,
      required int sortOrder,
      required int createdAtEpochMs,
      Value<int?> lastIndexedAtEpochMs,
      Value<int?> lastIndexDurationMs,
      Value<int?> lastIndexRunId,
      Value<int> rowid,
    });
typedef $$LocationsTableUpdateCompanionBuilder =
    LocationsCompanion Function({
      Value<String> path,
      Value<int> sortOrder,
      Value<int> createdAtEpochMs,
      Value<int?> lastIndexedAtEpochMs,
      Value<int?> lastIndexDurationMs,
      Value<int?> lastIndexRunId,
      Value<int> rowid,
    });

class $$LocationsTableFilterComposer
    extends Composer<_$FindoraDatabase, $LocationsTable> {
  $$LocationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastIndexedAtEpochMs => $composableBuilder(
    column: $table.lastIndexedAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastIndexDurationMs => $composableBuilder(
    column: $table.lastIndexDurationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastIndexRunId => $composableBuilder(
    column: $table.lastIndexRunId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocationsTableOrderingComposer
    extends Composer<_$FindoraDatabase, $LocationsTable> {
  $$LocationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastIndexedAtEpochMs => $composableBuilder(
    column: $table.lastIndexedAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastIndexDurationMs => $composableBuilder(
    column: $table.lastIndexDurationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastIndexRunId => $composableBuilder(
    column: $table.lastIndexRunId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocationsTableAnnotationComposer
    extends Composer<_$FindoraDatabase, $LocationsTable> {
  $$LocationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastIndexedAtEpochMs => $composableBuilder(
    column: $table.lastIndexedAtEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastIndexDurationMs => $composableBuilder(
    column: $table.lastIndexDurationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastIndexRunId => $composableBuilder(
    column: $table.lastIndexRunId,
    builder: (column) => column,
  );
}

class $$LocationsTableTableManager
    extends
        RootTableManager<
          _$FindoraDatabase,
          $LocationsTable,
          Location,
          $$LocationsTableFilterComposer,
          $$LocationsTableOrderingComposer,
          $$LocationsTableAnnotationComposer,
          $$LocationsTableCreateCompanionBuilder,
          $$LocationsTableUpdateCompanionBuilder,
          (
            Location,
            BaseReferences<_$FindoraDatabase, $LocationsTable, Location>,
          ),
          Location,
          PrefetchHooks Function()
        > {
  $$LocationsTableTableManager(_$FindoraDatabase db, $LocationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> path = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> createdAtEpochMs = const Value.absent(),
                Value<int?> lastIndexedAtEpochMs = const Value.absent(),
                Value<int?> lastIndexDurationMs = const Value.absent(),
                Value<int?> lastIndexRunId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocationsCompanion(
                path: path,
                sortOrder: sortOrder,
                createdAtEpochMs: createdAtEpochMs,
                lastIndexedAtEpochMs: lastIndexedAtEpochMs,
                lastIndexDurationMs: lastIndexDurationMs,
                lastIndexRunId: lastIndexRunId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String path,
                required int sortOrder,
                required int createdAtEpochMs,
                Value<int?> lastIndexedAtEpochMs = const Value.absent(),
                Value<int?> lastIndexDurationMs = const Value.absent(),
                Value<int?> lastIndexRunId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocationsCompanion.insert(
                path: path,
                sortOrder: sortOrder,
                createdAtEpochMs: createdAtEpochMs,
                lastIndexedAtEpochMs: lastIndexedAtEpochMs,
                lastIndexDurationMs: lastIndexDurationMs,
                lastIndexRunId: lastIndexRunId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocationsTable, Location>(table),
                  BaseReferences<_$FindoraDatabase, $LocationsTable, Location>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocationsTableProcessedTableManager =
    ProcessedTableManager<
      _$FindoraDatabase,
      $LocationsTable,
      Location,
      $$LocationsTableFilterComposer,
      $$LocationsTableOrderingComposer,
      $$LocationsTableAnnotationComposer,
      $$LocationsTableCreateCompanionBuilder,
      $$LocationsTableUpdateCompanionBuilder,
      (Location, BaseReferences<_$FindoraDatabase, $LocationsTable, Location>),
      Location,
      PrefetchHooks Function()
    >;
typedef $$FileRecordsTableCreateCompanionBuilder =
    FileRecordsCompanion Function({
      required String absolutePath,
      required String rootPath,
      required String name,
      required String extension,
      required String fileType,
      required String directoryPath,
      required int sizeBytes,
      required int modifiedAtEpochMs,
      Value<bool> isDirectory,
      required int lastSeenRunId,
      Value<int> rowid,
    });
typedef $$FileRecordsTableUpdateCompanionBuilder =
    FileRecordsCompanion Function({
      Value<String> absolutePath,
      Value<String> rootPath,
      Value<String> name,
      Value<String> extension,
      Value<String> fileType,
      Value<String> directoryPath,
      Value<int> sizeBytes,
      Value<int> modifiedAtEpochMs,
      Value<bool> isDirectory,
      Value<int> lastSeenRunId,
      Value<int> rowid,
    });

class $$FileRecordsTableFilterComposer
    extends Composer<_$FindoraDatabase, $FileRecordsTable> {
  $$FileRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get absolutePath => $composableBuilder(
    column: $table.absolutePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rootPath => $composableBuilder(
    column: $table.rootPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get extension => $composableBuilder(
    column: $table.extension,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileType => $composableBuilder(
    column: $table.fileType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get directoryPath => $composableBuilder(
    column: $table.directoryPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get modifiedAtEpochMs => $composableBuilder(
    column: $table.modifiedAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDirectory => $composableBuilder(
    column: $table.isDirectory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSeenRunId => $composableBuilder(
    column: $table.lastSeenRunId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FileRecordsTableOrderingComposer
    extends Composer<_$FindoraDatabase, $FileRecordsTable> {
  $$FileRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get absolutePath => $composableBuilder(
    column: $table.absolutePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rootPath => $composableBuilder(
    column: $table.rootPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extension => $composableBuilder(
    column: $table.extension,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileType => $composableBuilder(
    column: $table.fileType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get directoryPath => $composableBuilder(
    column: $table.directoryPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get modifiedAtEpochMs => $composableBuilder(
    column: $table.modifiedAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDirectory => $composableBuilder(
    column: $table.isDirectory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSeenRunId => $composableBuilder(
    column: $table.lastSeenRunId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FileRecordsTableAnnotationComposer
    extends Composer<_$FindoraDatabase, $FileRecordsTable> {
  $$FileRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get absolutePath => $composableBuilder(
    column: $table.absolutePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rootPath =>
      $composableBuilder(column: $table.rootPath, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get extension =>
      $composableBuilder(column: $table.extension, builder: (column) => column);

  GeneratedColumn<String> get fileType =>
      $composableBuilder(column: $table.fileType, builder: (column) => column);

  GeneratedColumn<String> get directoryPath => $composableBuilder(
    column: $table.directoryPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get modifiedAtEpochMs => $composableBuilder(
    column: $table.modifiedAtEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDirectory => $composableBuilder(
    column: $table.isDirectory,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastSeenRunId => $composableBuilder(
    column: $table.lastSeenRunId,
    builder: (column) => column,
  );
}

class $$FileRecordsTableTableManager
    extends
        RootTableManager<
          _$FindoraDatabase,
          $FileRecordsTable,
          FileRecord,
          $$FileRecordsTableFilterComposer,
          $$FileRecordsTableOrderingComposer,
          $$FileRecordsTableAnnotationComposer,
          $$FileRecordsTableCreateCompanionBuilder,
          $$FileRecordsTableUpdateCompanionBuilder,
          (
            FileRecord,
            BaseReferences<_$FindoraDatabase, $FileRecordsTable, FileRecord>,
          ),
          FileRecord,
          PrefetchHooks Function()
        > {
  $$FileRecordsTableTableManager(_$FindoraDatabase db, $FileRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FileRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FileRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FileRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> absolutePath = const Value.absent(),
                Value<String> rootPath = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> extension = const Value.absent(),
                Value<String> fileType = const Value.absent(),
                Value<String> directoryPath = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> modifiedAtEpochMs = const Value.absent(),
                Value<bool> isDirectory = const Value.absent(),
                Value<int> lastSeenRunId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FileRecordsCompanion(
                absolutePath: absolutePath,
                rootPath: rootPath,
                name: name,
                extension: extension,
                fileType: fileType,
                directoryPath: directoryPath,
                sizeBytes: sizeBytes,
                modifiedAtEpochMs: modifiedAtEpochMs,
                isDirectory: isDirectory,
                lastSeenRunId: lastSeenRunId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String absolutePath,
                required String rootPath,
                required String name,
                required String extension,
                required String fileType,
                required String directoryPath,
                required int sizeBytes,
                required int modifiedAtEpochMs,
                Value<bool> isDirectory = const Value.absent(),
                required int lastSeenRunId,
                Value<int> rowid = const Value.absent(),
              }) => FileRecordsCompanion.insert(
                absolutePath: absolutePath,
                rootPath: rootPath,
                name: name,
                extension: extension,
                fileType: fileType,
                directoryPath: directoryPath,
                sizeBytes: sizeBytes,
                modifiedAtEpochMs: modifiedAtEpochMs,
                isDirectory: isDirectory,
                lastSeenRunId: lastSeenRunId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FileRecordsTable, FileRecord>(table),
                  BaseReferences<
                    _$FindoraDatabase,
                    $FileRecordsTable,
                    FileRecord
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FileRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$FindoraDatabase,
      $FileRecordsTable,
      FileRecord,
      $$FileRecordsTableFilterComposer,
      $$FileRecordsTableOrderingComposer,
      $$FileRecordsTableAnnotationComposer,
      $$FileRecordsTableCreateCompanionBuilder,
      $$FileRecordsTableUpdateCompanionBuilder,
      (
        FileRecord,
        BaseReferences<_$FindoraDatabase, $FileRecordsTable, FileRecord>,
      ),
      FileRecord,
      PrefetchHooks Function()
    >;
typedef $$AccessFailuresTableCreateCompanionBuilder =
    AccessFailuresCompanion Function({
      Value<int> id,
      required String rootPath,
      required String path,
      required String message,
      required int runId,
      required int recordedAtEpochMs,
    });
typedef $$AccessFailuresTableUpdateCompanionBuilder =
    AccessFailuresCompanion Function({
      Value<int> id,
      Value<String> rootPath,
      Value<String> path,
      Value<String> message,
      Value<int> runId,
      Value<int> recordedAtEpochMs,
    });

class $$AccessFailuresTableFilterComposer
    extends Composer<_$FindoraDatabase, $AccessFailuresTable> {
  $$AccessFailuresTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rootPath => $composableBuilder(
    column: $table.rootPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get runId => $composableBuilder(
    column: $table.runId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtEpochMs => $composableBuilder(
    column: $table.recordedAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AccessFailuresTableOrderingComposer
    extends Composer<_$FindoraDatabase, $AccessFailuresTable> {
  $$AccessFailuresTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rootPath => $composableBuilder(
    column: $table.rootPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get runId => $composableBuilder(
    column: $table.runId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtEpochMs => $composableBuilder(
    column: $table.recordedAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccessFailuresTableAnnotationComposer
    extends Composer<_$FindoraDatabase, $AccessFailuresTable> {
  $$AccessFailuresTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get rootPath =>
      $composableBuilder(column: $table.rootPath, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<int> get runId =>
      $composableBuilder(column: $table.runId, builder: (column) => column);

  GeneratedColumn<int> get recordedAtEpochMs => $composableBuilder(
    column: $table.recordedAtEpochMs,
    builder: (column) => column,
  );
}

class $$AccessFailuresTableTableManager
    extends
        RootTableManager<
          _$FindoraDatabase,
          $AccessFailuresTable,
          AccessFailure,
          $$AccessFailuresTableFilterComposer,
          $$AccessFailuresTableOrderingComposer,
          $$AccessFailuresTableAnnotationComposer,
          $$AccessFailuresTableCreateCompanionBuilder,
          $$AccessFailuresTableUpdateCompanionBuilder,
          (
            AccessFailure,
            BaseReferences<
              _$FindoraDatabase,
              $AccessFailuresTable,
              AccessFailure
            >,
          ),
          AccessFailure,
          PrefetchHooks Function()
        > {
  $$AccessFailuresTableTableManager(
    _$FindoraDatabase db,
    $AccessFailuresTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccessFailuresTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccessFailuresTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccessFailuresTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> rootPath = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String> message = const Value.absent(),
                Value<int> runId = const Value.absent(),
                Value<int> recordedAtEpochMs = const Value.absent(),
              }) => AccessFailuresCompanion(
                id: id,
                rootPath: rootPath,
                path: path,
                message: message,
                runId: runId,
                recordedAtEpochMs: recordedAtEpochMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String rootPath,
                required String path,
                required String message,
                required int runId,
                required int recordedAtEpochMs,
              }) => AccessFailuresCompanion.insert(
                id: id,
                rootPath: rootPath,
                path: path,
                message: message,
                runId: runId,
                recordedAtEpochMs: recordedAtEpochMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccessFailuresTable, AccessFailure>(table),
                  BaseReferences<
                    _$FindoraDatabase,
                    $AccessFailuresTable,
                    AccessFailure
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AccessFailuresTableProcessedTableManager =
    ProcessedTableManager<
      _$FindoraDatabase,
      $AccessFailuresTable,
      AccessFailure,
      $$AccessFailuresTableFilterComposer,
      $$AccessFailuresTableOrderingComposer,
      $$AccessFailuresTableAnnotationComposer,
      $$AccessFailuresTableCreateCompanionBuilder,
      $$AccessFailuresTableUpdateCompanionBuilder,
      (
        AccessFailure,
        BaseReferences<_$FindoraDatabase, $AccessFailuresTable, AccessFailure>,
      ),
      AccessFailure,
      PrefetchHooks Function()
    >;
typedef $$IndexMetadataTableCreateCompanionBuilder =
    IndexMetadataCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$IndexMetadataTableUpdateCompanionBuilder =
    IndexMetadataCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$IndexMetadataTableFilterComposer
    extends Composer<_$FindoraDatabase, $IndexMetadataTable> {
  $$IndexMetadataTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IndexMetadataTableOrderingComposer
    extends Composer<_$FindoraDatabase, $IndexMetadataTable> {
  $$IndexMetadataTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IndexMetadataTableAnnotationComposer
    extends Composer<_$FindoraDatabase, $IndexMetadataTable> {
  $$IndexMetadataTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$IndexMetadataTableTableManager
    extends
        RootTableManager<
          _$FindoraDatabase,
          $IndexMetadataTable,
          IndexMetadataData,
          $$IndexMetadataTableFilterComposer,
          $$IndexMetadataTableOrderingComposer,
          $$IndexMetadataTableAnnotationComposer,
          $$IndexMetadataTableCreateCompanionBuilder,
          $$IndexMetadataTableUpdateCompanionBuilder,
          (
            IndexMetadataData,
            BaseReferences<
              _$FindoraDatabase,
              $IndexMetadataTable,
              IndexMetadataData
            >,
          ),
          IndexMetadataData,
          PrefetchHooks Function()
        > {
  $$IndexMetadataTableTableManager(
    _$FindoraDatabase db,
    $IndexMetadataTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IndexMetadataTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IndexMetadataTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IndexMetadataTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) =>
                  IndexMetadataCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => IndexMetadataCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IndexMetadataTable, IndexMetadataData>(table),
                  BaseReferences<
                    _$FindoraDatabase,
                    $IndexMetadataTable,
                    IndexMetadataData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IndexMetadataTableProcessedTableManager =
    ProcessedTableManager<
      _$FindoraDatabase,
      $IndexMetadataTable,
      IndexMetadataData,
      $$IndexMetadataTableFilterComposer,
      $$IndexMetadataTableOrderingComposer,
      $$IndexMetadataTableAnnotationComposer,
      $$IndexMetadataTableCreateCompanionBuilder,
      $$IndexMetadataTableUpdateCompanionBuilder,
      (
        IndexMetadataData,
        BaseReferences<
          _$FindoraDatabase,
          $IndexMetadataTable,
          IndexMetadataData
        >,
      ),
      IndexMetadataData,
      PrefetchHooks Function()
    >;

class $FindoraDatabaseManager {
  final _$FindoraDatabase _db;
  $FindoraDatabaseManager(this._db);
  $$LocationsTableTableManager get locations =>
      $$LocationsTableTableManager(_db, _db.locations);
  $$FileRecordsTableTableManager get fileRecords =>
      $$FileRecordsTableTableManager(_db, _db.fileRecords);
  $$AccessFailuresTableTableManager get accessFailures =>
      $$AccessFailuresTableTableManager(_db, _db.accessFailures);
  $$IndexMetadataTableTableManager get indexMetadata =>
      $$IndexMetadataTableTableManager(_db, _db.indexMetadata);
}
