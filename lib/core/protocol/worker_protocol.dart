import '../models/domain_models.dart';

/// Version of every command and event exchanged with the worker isolate.
const int workerProtocolVersion = 1;

/// A sendable command for the long-lived index/search worker.
sealed class WorkerCommand {
  const WorkerCommand();

  String get type;

  Map<String, Object?> toDto();

  static WorkerCommand fromDto(Map<Object?, Object?> dto) {
    _validateEnvelope(dto);
    switch (_string(dto, 'type')) {
      case StartIndexCommand.typeName:
        return StartIndexCommand.fromDto(dto);
      case RefreshIndexCommand.typeName:
        return RefreshIndexCommand.fromDto(dto);
      case RestoreIndexCommand.typeName:
        return RestoreIndexCommand.fromDto(dto);
      case CancelIndexCommand.typeName:
        return CancelIndexCommand.fromDto(dto);
      case RemoveRootCommand.typeName:
        return RemoveRootCommand.fromDto(dto);
      case SearchCommand.typeName:
        return SearchCommand.fromDto(dto);
      case ShutdownCommand.typeName:
        return const ShutdownCommand();
      default:
        throw FormatException(
          'Unknown worker command type "${_string(dto, 'type')}".',
        );
    }
  }
}

final class StartIndexCommand extends WorkerCommand {
  StartIndexCommand({
    required this.runId,
    required List<String> roots,
    required Map<String, RootIndexPartition> priorRecordsByRoot,
    required this.settings,
  }) : roots = List<String>.unmodifiable(roots),
       priorRecordsByRoot = Map<String, RootIndexPartition>.unmodifiable(
         Map<String, RootIndexPartition>.from(priorRecordsByRoot),
       ) {
    if (runId < 0) {
      throw ArgumentError.value(runId, 'runId', 'must not be negative');
    }
  }

  static const typeName = 'startIndex';

  final int runId;
  final List<String> roots;
  final Map<String, RootIndexPartition> priorRecordsByRoot;
  final IndexSettings settings;

  @override
  String get type => typeName;

  @override
  Map<String, Object?> toDto() => _envelope(typeName)
    ..addAll(<String, Object?>{
      'runId': runId,
      'roots': roots.toList(growable: false),
      'settings': settings.toDto(),
      'priorRecordsByRoot': priorRecordsByRoot.map(
        (root, partition) => MapEntry<String, Object?>(root, partition.toDto()),
      ),
    });

  factory StartIndexCommand.fromDto(Map<Object?, Object?> dto) {
    final partitionsDto = _map(dto['priorRecordsByRoot'], 'priorRecordsByRoot');
    final partitions = <String, RootIndexPartition>{
      for (final entry in partitionsDto.entries)
        _nonEmptyString(
          entry.key,
          'priorRecordsByRoot key',
        ): RootIndexPartition.fromDto(
          _map(entry.value, 'priorRecordsByRoot value'),
        ),
    };
    return StartIndexCommand(
      runId: _int(dto, 'runId'),
      roots: _stringList(dto, 'roots'),
      settings: dto['settings'] is Map
          ? IndexSettings.fromDto(_map(dto['settings'], 'settings'))
          : IndexSettings(),
      priorRecordsByRoot: partitions,
    );
  }
}

final class RefreshIndexCommand extends WorkerCommand {
  RefreshIndexCommand({
    required this.runId,
    required Iterable<String> changedPaths,
    required this.settings,
  }) : changedPaths = List<String>.unmodifiable(changedPaths.toSet()) {
    if (runId < 0 || changedPaths.any((path) => path.trim().isEmpty)) {
      throw ArgumentError('Refresh paths and run ID must be valid.');
    }
  }

  static const typeName = 'refreshIndex';

  final int runId;
  final List<String> changedPaths;
  final IndexSettings settings;

  @override
  String get type => typeName;

  @override
  Map<String, Object?> toDto() => _envelope(typeName)
    ..addAll(<String, Object?>{
      'runId': runId,
      'changedPaths': changedPaths,
      'settings': settings.toDto(),
    });

  factory RefreshIndexCommand.fromDto(Map<Object?, Object?> dto) =>
      RefreshIndexCommand(
        runId: _int(dto, 'runId'),
        changedPaths: _stringList(dto, 'changedPaths'),
        settings: dto['settings'] is Map
            ? IndexSettings.fromDto(_map(dto['settings'], 'settings'))
            : IndexSettings(),
      );
}

final class RestoreIndexCommand extends WorkerCommand {
  RestoreIndexCommand({
    required Map<String, RootIndexPartition> partitions,
    required this.indexGeneration,
    this.append = false,
    this.isFinal = true,
  }) : partitions = Map<String, RootIndexPartition>.unmodifiable(
         Map<String, RootIndexPartition>.from(partitions),
       ) {
    if (indexGeneration < 0) {
      throw ArgumentError.value(
        indexGeneration,
        'indexGeneration',
        'must not be negative',
      );
    }
  }

  static const typeName = 'restoreIndex';

  final Map<String, RootIndexPartition> partitions;
  final int indexGeneration;
  final bool append;
  final bool isFinal;

  @override
  String get type => typeName;

  @override
  Map<String, Object?> toDto() => _envelope(typeName)
    ..addAll(<String, Object?>{
      'indexGeneration': indexGeneration,
      'append': append,
      'isFinal': isFinal,
      'partitions': partitions.map(
        (root, partition) => MapEntry<String, Object?>(root, partition.toDto()),
      ),
    });

  factory RestoreIndexCommand.fromDto(Map<Object?, Object?> dto) {
    final partitionsDto = _map(dto['partitions'], 'partitions');
    return RestoreIndexCommand(
      indexGeneration: _int(dto, 'indexGeneration'),
      append: dto['append'] is bool ? dto['append']! as bool : false,
      isFinal: dto['isFinal'] is bool ? dto['isFinal']! as bool : true,
      partitions: <String, RootIndexPartition>{
        for (final entry in partitionsDto.entries)
          _nonEmptyString(entry.key, 'partitions key'):
              RootIndexPartition.fromDto(_map(entry.value, 'partitions value')),
      },
    );
  }
}

final class CancelIndexCommand extends WorkerCommand {
  const CancelIndexCommand(this.runId) : assert(runId >= 0);

  static const typeName = 'cancelIndex';

  final int runId;

  @override
  String get type => typeName;

  @override
  Map<String, Object?> toDto() => _envelope(typeName)..['runId'] = runId;

  factory CancelIndexCommand.fromDto(Map<Object?, Object?> dto) =>
      CancelIndexCommand(_int(dto, 'runId'));
}

final class RemoveRootCommand extends WorkerCommand {
  RemoveRootCommand({required String rootPath, required this.generation})
    : rootPath = _nonEmptyString(rootPath, 'rootPath') {
    if (generation < 0) {
      throw ArgumentError.value(
        generation,
        'generation',
        'must not be negative',
      );
    }
  }

  static const typeName = 'removeRoot';

  final String rootPath;
  final int generation;

  @override
  String get type => typeName;

  @override
  Map<String, Object?> toDto() => _envelope(typeName)
    ..addAll(<String, Object?>{'rootPath': rootPath, 'generation': generation});

  factory RemoveRootCommand.fromDto(Map<Object?, Object?> dto) =>
      RemoveRootCommand(
        rootPath: _string(dto, 'rootPath'),
        generation: _int(dto, 'generation'),
      );
}

final class SearchCommand extends WorkerCommand {
  SearchCommand({
    required this.requestId,
    required this.indexGeneration,
    required this.query,
    this.pageIndex = 0,
    this.structuredQuery,
  }) {
    if (requestId < 0 || indexGeneration < 0 || pageIndex < 0) {
      throw ArgumentError(
        'Search request, generation, and page index must not be negative.',
      );
    }
  }

  static const typeName = 'search';

  final int requestId;
  final int indexGeneration;
  final String query;
  final int pageIndex;

  /// When present, the worker evaluates this validated request instead of
  /// applying the regular raw-text matcher.
  final StructuredSearchQuery? structuredQuery;

  @override
  String get type => typeName;

  @override
  Map<String, Object?> toDto() => _envelope(typeName)
    ..addAll(<String, Object?>{
      'requestId': requestId,
      'indexGeneration': indexGeneration,
      'query': query,
      'pageIndex': pageIndex,
      if (structuredQuery != null) 'structuredQuery': structuredQuery!.toDto(),
    });

  factory SearchCommand.fromDto(Map<Object?, Object?> dto) => SearchCommand(
    requestId: _int(dto, 'requestId'),
    indexGeneration: _int(dto, 'indexGeneration'),
    query: _string(dto, 'query'),
    pageIndex: _optionalInt(dto, 'pageIndex') ?? 0,
    structuredQuery: dto['structuredQuery'] is Map
        ? StructuredSearchQuery.fromDto(
            _map(dto['structuredQuery'], 'structuredQuery'),
          )
        : null,
  );
}

final class ShutdownCommand extends WorkerCommand {
  const ShutdownCommand();

  static const typeName = 'shutdown';

  @override
  String get type => typeName;

  @override
  Map<String, Object?> toDto() => _envelope(typeName);
}

/// A sendable event returned by the long-lived index/search worker.
sealed class WorkerEvent {
  const WorkerEvent();

  String get type;

  Map<String, Object?> toDto();

  static WorkerEvent fromDto(Map<Object?, Object?> dto) {
    _validateEnvelope(dto);
    switch (_string(dto, 'type')) {
      case IndexProgressEvent.typeName:
        return IndexProgressEvent.fromDto(dto);
      case IndexRestoredEvent.typeName:
        return IndexRestoredEvent.fromDto(dto);
      case IndexCompletedEvent.typeName:
        return IndexCompletedEvent.fromDto(dto);
      case IndexPatchedEvent.typeName:
        return IndexPatchedEvent.fromDto(dto);
      case IndexCancelledEvent.typeName:
        return IndexCancelledEvent.fromDto(dto);
      case SearchCompletedEvent.typeName:
        return SearchCompletedEvent.fromDto(dto);
      case OperationFailedEvent.typeName:
        return OperationFailedEvent.fromDto(dto);
      default:
        throw FormatException(
          'Unknown worker event type "${_string(dto, 'type')}".',
        );
    }
  }
}

final class IndexProgressEvent extends WorkerEvent {
  const IndexProgressEvent({
    required this.runId,
    required this.completedRoots,
    required this.totalRoots,
    required this.entriesExamined,
    required this.recordsCreated,
  }) : assert(
         runId >= 0 &&
             completedRoots >= 0 &&
             totalRoots >= 0 &&
             completedRoots <= totalRoots &&
             entriesExamined >= 0 &&
             recordsCreated >= 0,
       );

  static const typeName = 'indexProgress';

  final int runId;
  final int completedRoots;
  final int totalRoots;
  final int entriesExamined;
  final int recordsCreated;

  @override
  String get type => typeName;

  @override
  Map<String, Object?> toDto() => _envelope(typeName)
    ..addAll(<String, Object?>{
      'runId': runId,
      'completedRoots': completedRoots,
      'totalRoots': totalRoots,
      'entriesExamined': entriesExamined,
      'recordsCreated': recordsCreated,
    });

  factory IndexProgressEvent.fromDto(Map<Object?, Object?> dto) =>
      IndexProgressEvent(
        runId: _int(dto, 'runId'),
        completedRoots: _int(dto, 'completedRoots'),
        totalRoots: _int(dto, 'totalRoots'),
        entriesExamined: _int(dto, 'entriesExamined'),
        recordsCreated: _int(dto, 'recordsCreated'),
      );
}

final class IndexRestoredEvent extends WorkerEvent {
  const IndexRestoredEvent({
    required this.indexGeneration,
    required this.recordCount,
  }) : assert(indexGeneration >= 0 && recordCount >= 0);

  static const typeName = 'indexRestored';

  final int indexGeneration;
  final int recordCount;

  @override
  String get type => typeName;

  @override
  Map<String, Object?> toDto() => _envelope(typeName)
    ..addAll(<String, Object?>{
      'indexGeneration': indexGeneration,
      'recordCount': recordCount,
    });

  factory IndexRestoredEvent.fromDto(Map<Object?, Object?> dto) =>
      IndexRestoredEvent(
        indexGeneration: _int(dto, 'indexGeneration'),
        recordCount: _int(dto, 'recordCount'),
      );
}

final class IndexCompletedEvent extends WorkerEvent {
  IndexCompletedEvent({
    required this.runId,
    required Map<String, RootIndexPartition> partitions,
    required List<AccessFailure> accessFailures,
    required this.elapsedMs,
    this.traversalElapsedMs = 0,
    this.metadataReads = 0,
    this.fingerprintComparisons = 0,
    this.changedRecordsCreated = 0,
  }) : partitions = Map<String, RootIndexPartition>.unmodifiable(
         Map<String, RootIndexPartition>.from(partitions),
       ),
       accessFailures = List<AccessFailure>.unmodifiable(accessFailures) {
    if (runId < 0 ||
        elapsedMs < 0 ||
        traversalElapsedMs < 0 ||
        metadataReads < 0 ||
        fingerprintComparisons < 0 ||
        changedRecordsCreated < 0) {
      throw ArgumentError(
        'Run identifiers and elapsed time must not be negative.',
      );
    }
  }

  static const typeName = 'indexCompleted';

  final int runId;
  final Map<String, RootIndexPartition> partitions;
  final List<AccessFailure> accessFailures;
  final int elapsedMs;
  final int traversalElapsedMs;
  final int metadataReads;
  final int fingerprintComparisons;
  final int changedRecordsCreated;

  @override
  String get type => typeName;

  @override
  Map<String, Object?> toDto() => _envelope(typeName)
    ..addAll(<String, Object?>{
      'runId': runId,
      'partitions': partitions.map(
        (root, partition) => MapEntry<String, Object?>(root, partition.toDto()),
      ),
      'accessFailures': accessFailures
          .map((failure) => failure.toDto())
          .toList(growable: false),
      'elapsedMs': elapsedMs,
      'traversalElapsedMs': traversalElapsedMs,
      'metadataReads': metadataReads,
      'fingerprintComparisons': fingerprintComparisons,
      'changedRecordsCreated': changedRecordsCreated,
    });

  factory IndexCompletedEvent.fromDto(Map<Object?, Object?> dto) {
    final partitionsDto = _map(dto['partitions'], 'partitions');
    final failures = _list(dto, 'accessFailures')
        .map((value) => AccessFailure.fromDto(_map(value, 'accessFailures[]')))
        .toList(growable: false);
    return IndexCompletedEvent(
      runId: _int(dto, 'runId'),
      partitions: <String, RootIndexPartition>{
        for (final entry in partitionsDto.entries)
          _nonEmptyString(entry.key, 'partitions key'):
              RootIndexPartition.fromDto(_map(entry.value, 'partitions value')),
      },
      accessFailures: failures,
      elapsedMs: _int(dto, 'elapsedMs'),
      traversalElapsedMs: _optionalInt(dto, 'traversalElapsedMs') ?? 0,
      metadataReads: _optionalInt(dto, 'metadataReads') ?? 0,
      fingerprintComparisons: _optionalInt(dto, 'fingerprintComparisons') ?? 0,
      changedRecordsCreated: _optionalInt(dto, 'changedRecordsCreated') ?? 0,
    );
  }
}

final class IndexPatchedEvent extends WorkerEvent {
  IndexPatchedEvent({
    required this.runId,
    required Map<String, RootIndexPartition> partitions,
    required List<AccessFailure> accessFailures,
    required Iterable<String> affectedRootPaths,
    required this.elapsedMs,
  }) : partitions = Map<String, RootIndexPartition>.unmodifiable(
         Map<String, RootIndexPartition>.from(partitions),
       ),
       accessFailures = List<AccessFailure>.unmodifiable(accessFailures),
       affectedRootPaths = List<String>.unmodifiable(
         affectedRootPaths.toSet(),
       ) {
    if (runId < 0 || elapsedMs < 0) {
      throw ArgumentError(
        'Patch run identifiers and elapsed time must be valid.',
      );
    }
  }

  static const typeName = 'indexPatched';

  final int runId;
  final Map<String, RootIndexPartition> partitions;
  final List<AccessFailure> accessFailures;
  final List<String> affectedRootPaths;
  final int elapsedMs;

  @override
  String get type => typeName;

  @override
  Map<String, Object?> toDto() => _envelope(typeName)
    ..addAll(<String, Object?>{
      'runId': runId,
      'partitions': partitions.map(
        (root, partition) => MapEntry<String, Object?>(root, partition.toDto()),
      ),
      'accessFailures': accessFailures
          .map((failure) => failure.toDto())
          .toList(growable: false),
      'affectedRootPaths': affectedRootPaths,
      'elapsedMs': elapsedMs,
    });

  factory IndexPatchedEvent.fromDto(Map<Object?, Object?> dto) {
    final partitionsDto = _map(dto['partitions'], 'partitions');
    return IndexPatchedEvent(
      runId: _int(dto, 'runId'),
      partitions: <String, RootIndexPartition>{
        for (final entry in partitionsDto.entries)
          _nonEmptyString(entry.key, 'partitions key'):
              RootIndexPartition.fromDto(_map(entry.value, 'partitions value')),
      },
      accessFailures: _list(dto, 'accessFailures')
          .map(
            (value) => AccessFailure.fromDto(_map(value, 'accessFailures[]')),
          )
          .toList(growable: false),
      affectedRootPaths: _stringList(dto, 'affectedRootPaths'),
      elapsedMs: _int(dto, 'elapsedMs'),
    );
  }
}

final class IndexCancelledEvent extends WorkerEvent {
  const IndexCancelledEvent(this.runId) : assert(runId >= 0);

  static const typeName = 'indexCancelled';

  final int runId;

  @override
  String get type => typeName;

  @override
  Map<String, Object?> toDto() => _envelope(typeName)..['runId'] = runId;

  factory IndexCancelledEvent.fromDto(Map<Object?, Object?> dto) =>
      IndexCancelledEvent(_int(dto, 'runId'));
}

final class SearchCompletedEvent extends WorkerEvent {
  SearchCompletedEvent({
    required this.requestId,
    required this.indexGeneration,
    required List<SearchResult> orderedResults,
    required this.totalCount,
    required this.elapsedMs,
    this.pageIndex = 0,
  }) : orderedResults = List<SearchResult>.unmodifiable(orderedResults) {
    if (requestId < 0 ||
        indexGeneration < 0 ||
        pageIndex < 0 ||
        totalCount < 0 ||
        elapsedMs < 0) {
      throw ArgumentError(
        'Search identifiers, page index, count, and elapsed time must not be negative.',
      );
    }
    if (this.orderedResults.length > totalCount) {
      throw ArgumentError.value(
        orderedResults.length,
        'orderedResults',
        'must not contain more rows than totalCount',
      );
    }
    if (pageIndex >= pageCount && totalCount > 0) {
      throw ArgumentError.value(
        pageIndex,
        'pageIndex',
        'is outside the result pages',
      );
    }
    if (totalCount == 0 && pageIndex != 0) {
      throw ArgumentError.value(
        pageIndex,
        'pageIndex',
        'must be zero for empty results',
      );
    }
  }

  static const typeName = 'searchCompleted';

  final int requestId;
  final int indexGeneration;
  final List<SearchResult> orderedResults;
  final int totalCount;
  final int elapsedMs;
  final int pageIndex;

  int get pageCount => (totalCount + 99) ~/ 100;

  @override
  String get type => typeName;

  @override
  Map<String, Object?> toDto() => _envelope(typeName)
    ..addAll(<String, Object?>{
      'requestId': requestId,
      'indexGeneration': indexGeneration,
      'orderedResults': orderedResults
          .map((result) => result.toDto())
          .toList(growable: false),
      'totalCount': totalCount,
      'elapsedMs': elapsedMs,
      'pageIndex': pageIndex,
      'pageCount': pageCount,
    });

  factory SearchCompletedEvent.fromDto(Map<Object?, Object?> dto) {
    final results = _list(dto, 'orderedResults')
        .map((value) => SearchResult.fromDto(_map(value, 'orderedResults[]')))
        .toList(growable: false);
    final event = SearchCompletedEvent(
      requestId: _int(dto, 'requestId'),
      indexGeneration: _int(dto, 'indexGeneration'),
      orderedResults: results,
      totalCount: _int(dto, 'totalCount'),
      elapsedMs: _int(dto, 'elapsedMs'),
      pageIndex: _optionalInt(dto, 'pageIndex') ?? 0,
    );
    final pageCount = _int(dto, 'pageCount');
    if (pageCount != event.pageCount) {
      throw FormatException('pageCount does not match totalCount.');
    }
    return event;
  }
}

/// A non-destructive protocol failure associated with a path and operation.
final class OperationFailedEvent extends WorkerEvent {
  OperationFailedEvent({
    required String operation,
    required String errorKind,
    required String affectedPath,
    required String message,
    this.runId,
    this.requestId,
    this.indexGeneration,
  }) : operation = _nonEmptyString(operation, 'operation'),
       errorKind = _nonEmptyString(errorKind, 'errorKind'),
       affectedPath = _nonEmptyString(affectedPath, 'affectedPath'),
       message = _nonEmptyString(message, 'message') {
    if ((runId != null && runId! < 0) ||
        (requestId != null && requestId! < 0) ||
        (indexGeneration != null && indexGeneration! < 0)) {
      throw ArgumentError(
        'Optional operation identifiers must not be negative.',
      );
    }
  }

  static const typeName = 'operationFailed';

  final String operation;
  final String errorKind;
  final String affectedPath;
  final String message;
  final int? runId;
  final int? requestId;
  final int? indexGeneration;

  @override
  String get type => typeName;

  @override
  Map<String, Object?> toDto() => _envelope(typeName)
    ..addAll(<String, Object?>{
      'operation': operation,
      'errorKind': errorKind,
      'affectedPath': affectedPath,
      'message': message,
      if (runId != null) 'runId': runId,
      if (requestId != null) 'requestId': requestId,
      if (indexGeneration != null) 'indexGeneration': indexGeneration,
    });

  factory OperationFailedEvent.fromDto(Map<Object?, Object?> dto) =>
      OperationFailedEvent(
        operation: _string(dto, 'operation'),
        errorKind: _string(dto, 'errorKind'),
        affectedPath: _string(dto, 'affectedPath'),
        message: _string(dto, 'message'),
        runId: _optionalInt(dto, 'runId'),
        requestId: _optionalInt(dto, 'requestId'),
        indexGeneration: _optionalInt(dto, 'indexGeneration'),
      );
}

Map<String, Object?> _envelope(String type) => <String, Object?>{
  'version': workerProtocolVersion,
  'type': type,
};

void _validateEnvelope(Map<Object?, Object?> dto) {
  final version = _int(dto, 'version');
  if (version != workerProtocolVersion) {
    throw FormatException('Unsupported worker protocol version $version.');
  }
  _string(dto, 'type');
}

String _string(Map<Object?, Object?> dto, String key) {
  final value = dto[key];
  if (value is! String) throw FormatException('Expected a string for "$key".');
  return value;
}

String _nonEmptyString(Object? value, String field) {
  if (value is! String || value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'must be a non-empty string');
  }
  return value;
}

int _int(Map<Object?, Object?> dto, String key) {
  final value = dto[key];
  if (value is! int) throw FormatException('Expected an integer for "$key".');
  return value;
}

int? _optionalInt(Map<Object?, Object?> dto, String key) {
  final value = dto[key];
  if (value == null) return null;
  if (value is! int) {
    throw FormatException('Expected an integer or null for "$key".');
  }
  return value;
}

Map<Object?, Object?> _map(Object? value, String field) {
  if (value is! Map) throw FormatException('Expected a map for "$field".');
  return Map<Object?, Object?>.from(value);
}

List<Object?> _list(Map<Object?, Object?> dto, String key) {
  final value = dto[key];
  if (value is! List) throw FormatException('Expected a list for "$key".');
  return List<Object?>.from(value);
}

List<String> _stringList(Map<Object?, Object?> dto, String key) => _list(
  dto,
  key,
).map((value) => _nonEmptyString(value, '$key[]')).toList(growable: false);
