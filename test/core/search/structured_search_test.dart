import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/search/structured_search_normalizer.dart';
import 'package:findora/core/services/application_services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes last week to the previous local calendar week', () {
    final intent = const NaturalLanguageQueryIntent(
      understood: true,
      nameTerms: <String>['Homework'],
      categoryKey: null,
      modifiedPeriod: 'last_week',
      sort: 'relevance',
      confidence: .9,
    );
    final query = const StructuredSearchNormalizer().normalize(
      intent: intent,
      categories: defaultFileCategoryDefinitions,
      clock: _FixedClock(DateTime(2026, 11, 18, 10)),
    );

    expect(query.nameTerms, <String>['homework']);
    expect(
      DateTime.fromMillisecondsSinceEpoch(query.modifiedFromEpochMs!),
      DateTime(2026, 11, 9),
    );
    expect(
      DateTime.fromMillisecondsSinceEpoch(query.modifiedUntilEpochMs!),
      DateTime(2026, 11, 16),
    );
  });

  test('maps a configured video category to extensions and size sorting', () {
    final intent = const NaturalLanguageQueryIntent(
      understood: true,
      nameTerms: <String>[],
      categoryKey: 'video',
      modifiedPeriod: 'none',
      sort: 'size_desc',
      confidence: 1,
    );
    final query = const StructuredSearchNormalizer().normalize(
      intent: intent,
      categories: defaultFileCategoryDefinitions,
      clock: _FixedClock(DateTime(2026, 11, 18)),
    );

    expect(query.extensions, contains('mp4'));
    expect(query.sort, StructuredSearchSort.sizeDescending);
  });
}

final class _FixedClock implements Clock {
  const _FixedClock(this.value);

  final DateTime value;

  @override
  DateTime now() => value;
}
