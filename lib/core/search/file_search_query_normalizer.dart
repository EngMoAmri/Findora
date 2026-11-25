import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/services/application_services.dart';

final class FileSearchQueryNormalizer {
  const FileSearchQueryNormalizer();

  FileSearchQuery normalize({
    required FileSearchQuery query,
    required Iterable<FileCategoryDefinition> categories,
    required Clock clock,
  }) => FileSearchQuery(
    searchText: query.searchText,
    query: query.query == null
        ? null
        : _expression(query.query!, categories, clock),
    sort: query.sort,
    limit: query.limit,
    offset: query.offset,
  );

  FileSearchExpression _expression(
    FileSearchExpression expression,
    Iterable<FileCategoryDefinition> categories,
    Clock clock,
  ) => switch (expression) {
    FileSearchGroup(:final operator, :final conditions) => FileSearchGroup(
      operator: operator,
      conditions: conditions.map(
        (condition) => _expression(condition, categories, clock),
      ),
    ),
    FileSearchCondition(:final field, :final operator, :final value) =>
      _condition(field, operator, value, categories, clock),
  };

  FileSearchExpression _condition(
    FileSearchField field,
    FileSearchComparison operator,
    Object? value,
    Iterable<FileCategoryDefinition> categories,
    Clock clock,
  ) {
    if (operator == FileSearchComparison.between &&
        value is List &&
        value.length == 2 &&
        value[0] is int &&
        value[1] is int) {
      value = <String, int>{'from': value[0]! as int, 'to': value[1]! as int};
    }

    if (field == FileSearchField.modifiedAtEpochMs) {
      if (value is Map && value['relative'] is String) {
        if (operator != FileSearchComparison.between) {
          throw const FormatException(
            'Relative dates must use the between operator.',
          );
        }
        final range = _relativeRange(value['relative']! as String, clock.now());
        return FileSearchCondition(
          field: field,
          operator: operator,
          value: <String, int>{'from': range.$1, 'to': range.$2},
        );
      }
      if (value is Map && value.isEmpty) {
        throw const FormatException(
          'The date condition did not include a date range.',
        );
      }
    }

    if (field == FileSearchField.fileType &&
        operator == FileSearchComparison.equals &&
        value is String) {
      final category = _category(value, categories);
      if (category != null) {
        return FileSearchCondition(
          field: FileSearchField.extension,
          operator: FileSearchComparison.inList,
          value: category.extensions,
        );
      }
    }
    return FileSearchCondition(
      field: field,
      operator: operator,
      value: _normalizedValue(field, value),
    );
  }

  Object? _normalizedValue(FileSearchField field, Object? value) {
    if (value is String &&
        (field == FileSearchField.extension ||
            field == FileSearchField.fileType)) {
      return value.toLowerCase().replaceFirst(RegExp(r'^\.'), '');
    }
    if (value is List &&
        (field == FileSearchField.extension ||
            field == FileSearchField.fileType)) {
      return value
          .whereType<String>()
          .map((item) => item.toLowerCase().replaceFirst(RegExp(r'^\.'), ''))
          .toList(growable: false);
    }
    return value;
  }

  FileCategoryDefinition? _category(
    String value,
    Iterable<FileCategoryDefinition> categories,
  ) {
    final normalized = value.toLowerCase();
    for (final category in categories) {
      if (category.key == normalized ||
          category.name.toLowerCase() == normalized) {
        return category;
      }
    }
    return null;
  }

  (int, int) _relativeRange(String value, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final range = switch (value) {
      'today' => (today, today.add(const Duration(days: 1))),
      'yesterday' => (today.subtract(const Duration(days: 1)), today),
      'this_week' => (weekStart, weekStart.add(const Duration(days: 7))),
      'last_week' => (weekStart.subtract(const Duration(days: 7)), weekStart),
      'this_month' => (
        DateTime(today.year, today.month),
        DateTime(today.year, today.month + 1),
      ),
      'last_month' => (
        DateTime(today.year, today.month - 1),
        DateTime(today.year, today.month),
      ),
      _ => throw FormatException('Unknown relative date "$value".'),
    };
    return (range.$1.millisecondsSinceEpoch, range.$2.millisecondsSinceEpoch);
  }
}
