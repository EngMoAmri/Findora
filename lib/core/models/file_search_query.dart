import 'file_record.dart';
import 'model_helpers.dart';

final class FileSearchResults {
  const FileSearchResults({required this.records, required this.totalCount});

  final List<FileRecord> records;
  final int totalCount;
}

final class FileSearchQuery {
  FileSearchQuery({
    this.searchText,
    required this.query,
    Iterable<FileSearchSort>? sort,
    this.limit = 100,
    this.offset = 0,
    this.limitSpecified = false,
  }) : sort = List<FileSearchSort>.unmodifiable(
         sort ?? const <FileSearchSort>[],
       ) {
    if (searchText != null && searchText!.trim().isEmpty) {
      throw ArgumentError.value(searchText, 'searchText', 'must not be empty');
    }
    if (limit < 1 || limit > 500) {
      throw ArgumentError.value(limit, 'limit', 'must be between 1 and 500');
    }
    if (offset < 0) throw ArgumentError.value(offset, 'offset');
  }

  final String? searchText;
  final FileSearchExpression? query;
  final List<FileSearchSort> sort;
  final int limit;
  final int offset;
  final bool limitSpecified;

  FileSearchQuery copyWith({int? limit, int? offset, bool? limitSpecified}) =>
      FileSearchQuery(
        searchText: searchText,
        query: query,
        sort: sort,
        limit: limit ?? this.limit,
        offset: offset ?? this.offset,
        limitSpecified: limitSpecified ?? this.limitSpecified,
      );

  factory FileSearchQuery.fromDto(Map<Object?, Object?> dto) {
    final rawQuery = dto['query'];
    final rawSort = dto['sort'];
    return FileSearchQuery(
      searchText: dto['searchText'] is String
          ? dto['searchText']! as String
          : null,
      query: rawQuery is Map
          ? FileSearchExpression.fromDto(Map<Object?, Object?>.from(rawQuery))
          : null,
      sort: rawSort is List
          ? rawSort.whereType<Map>().map(
              (value) =>
                  FileSearchSort.fromDto(Map<Object?, Object?>.from(value)),
            )
          : const <FileSearchSort>[],
      limit: dto['limit'] is int ? dto['limit']! as int : 100,
      offset: 0,
      limitSpecified: dto['limit'] is int,
    );
  }
}

sealed class FileSearchExpression {
  const FileSearchExpression();

  factory FileSearchExpression.fromDto(Map<Object?, Object?> dto) {
    final conditions = dto['conditions'];
    final operator = readModelString(dto, 'operator');
    if (conditions is List) {
      final logical = FileSearchLogicalOperator.values.firstWhere(
        (value) => value.name.toUpperCase() == operator.toUpperCase(),
        orElse: () =>
            throw FormatException('Unknown logical operator "$operator".'),
      );
      return FileSearchGroup(
        operator: logical,
        conditions: conditions.whereType<Map>().map(
          (value) =>
              FileSearchExpression.fromDto(Map<Object?, Object?>.from(value)),
        ),
      );
    }
    return FileSearchCondition(
      field: FileSearchField.values.firstWhere(
        (value) => value.name == readModelString(dto, 'field'),
        orElse: () => throw FormatException('Unknown search field.'),
      ),
      operator: FileSearchComparison.values.firstWhere(
        (value) => value.name == _comparisonName(operator),
        orElse: () => throw FormatException('Unknown comparison operator.'),
      ),
      value: dto['value'],
    );
  }
}

final class FileSearchGroup extends FileSearchExpression {
  FileSearchGroup({
    required this.operator,
    required Iterable<FileSearchExpression> conditions,
  }) : conditions = List<FileSearchExpression>.unmodifiable(conditions) {
    if (this.conditions.isEmpty) {
      throw ArgumentError('conditions must not be empty');
    }
  }

  final FileSearchLogicalOperator operator;
  final List<FileSearchExpression> conditions;
}

final class FileSearchCondition extends FileSearchExpression {
  const FileSearchCondition({
    required this.field,
    required this.operator,
    required this.value,
  });

  final FileSearchField field;
  final FileSearchComparison operator;
  final Object? value;
}

enum FileSearchLogicalOperator { and, or, not }

enum FileSearchField {
  name,
  extension,
  fileType,
  absolutePath,
  directoryPath,
  sizeBytes,
  modifiedAtEpochMs,
}

enum FileSearchComparison {
  equals,
  notEquals,
  contains,
  notContains,
  startsWith,
  endsWith,
  inList,
  notIn,
  greaterThan,
  greaterThanOrEqual,
  lessThan,
  lessThanOrEqual,
  between,
}

String _comparisonName(String value) => value == 'in' ? 'inList' : value;

final class FileSearchSort {
  const FileSearchSort({required this.field, required this.descending});

  final FileSearchField field;
  final bool descending;

  factory FileSearchSort.fromDto(Map<Object?, Object?> dto) => FileSearchSort(
    field: FileSearchField.values.firstWhere(
      (value) => value.name == readModelString(dto, 'field'),
      orElse: () => throw FormatException('Unknown sort field.'),
    ),
    descending: readModelString(dto, 'order').toLowerCase() == 'desc',
  );
}
