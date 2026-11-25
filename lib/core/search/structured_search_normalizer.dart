import 'package:findora/core/models/file_category_definition.dart';
import 'package:findora/core/models/structured_search_query.dart';
import 'package:findora/core/services/application_services.dart';

final class StructuredSearchNormalizer {
  const StructuredSearchNormalizer();

  StructuredSearchQuery normalize({
    required NaturalLanguageQueryIntent intent,
    required Iterable<FileCategoryDefinition> categories,
    required Clock clock,
  }) {
    final categoryList = List<FileCategoryDefinition>.from(categories);
    final category = intent.categoryKey == null
        ? null
        : categoryList
              .where((value) => value.key == intent.categoryKey)
              .firstOrNull;
    if (intent.categoryKey != null && category == null) {
      throw FormatException('Unknown configured file category.');
    }

    final dateRange = _resolveModifiedPeriod(
      intent.modifiedPeriod,
      clock.now(),
    );
    final sort = _sortFromName(intent.sort);
    final query = StructuredSearchQuery(
      nameTerms: intent.nameTerms,
      extensions: category?.extensions ?? const <String>[],
      categoryKey: category?.key,
      modifiedFromEpochMs: dateRange?.$1,
      modifiedUntilEpochMs: dateRange?.$2,
      sort: sort,
      confidence: intent.confidence,
      understood: intent.understood,
    );
    if (!query.understood) {
      throw const FormatException('The model did not understand the query.');
    }
    return query;
  }

  (int, int)? _resolveModifiedPeriod(String value, DateTime now) {
    final localNow = now.toLocal();
    final today = DateTime(localNow.year, localNow.month, localNow.day);
    final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
    final range = switch (value) {
      'none' => null,
      'today' => (today, today.add(const Duration(days: 1))),
      'yesterday' => (today.subtract(const Duration(days: 1)), today),
      'this_week' => (startOfWeek, startOfWeek.add(const Duration(days: 7))),
      'last_week' => (
        startOfWeek.subtract(const Duration(days: 7)),
        startOfWeek,
      ),
      'this_month' => (
        DateTime(today.year, today.month),
        DateTime(today.year, today.month + 1),
      ),
      'last_month' => (
        DateTime(today.year, today.month - 1),
        DateTime(today.year, today.month),
      ),
      _ => throw FormatException('Unknown modified period "$value".'),
    };
    return range == null
        ? null
        : (range.$1.millisecondsSinceEpoch, range.$2.millisecondsSinceEpoch);
  }

  StructuredSearchSort _sortFromName(String value) => switch (value) {
    'relevance' => StructuredSearchSort.relevance,
    'size_desc' => StructuredSearchSort.sizeDescending,
    'size_asc' => StructuredSearchSort.sizeAscending,
    'modified_desc' => StructuredSearchSort.modifiedDescending,
    'modified_asc' => StructuredSearchSort.modifiedAscending,
    _ => throw FormatException('Unknown search sort "$value".'),
  };
}
