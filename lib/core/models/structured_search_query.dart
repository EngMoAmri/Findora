import 'model_helpers.dart';

/// The only search request shape produced by natural-language interpretation.
final class StructuredSearchQuery {
  StructuredSearchQuery({
    required Iterable<String> nameTerms,
    required Iterable<String> extensions,
    required this.modifiedFromEpochMs,
    required this.modifiedUntilEpochMs,
    required this.sort,
    required this.confidence,
    required this.understood,
    this.categoryKey,
  }) : nameTerms = _normalizeTerms(nameTerms),
       extensions = _normalizeExtensions(extensions) {
    if (confidence < 0 || confidence > 1) {
      throw ArgumentError.value(
        confidence,
        'confidence',
        'must be between 0 and 1',
      );
    }
    if (modifiedFromEpochMs != null &&
        modifiedUntilEpochMs != null &&
        modifiedFromEpochMs! > modifiedUntilEpochMs!) {
      throw ArgumentError('The modified-time range must be ordered.');
    }
    if (understood &&
        nameTerms.isEmpty &&
        extensions.isEmpty &&
        modifiedFromEpochMs == null &&
        sort == StructuredSearchSort.relevance) {
      throw ArgumentError('An understood query must contain a search intent.');
    }
  }

  final List<String> nameTerms;
  final List<String> extensions;
  final String? categoryKey;
  final int? modifiedFromEpochMs;
  final int? modifiedUntilEpochMs;
  final StructuredSearchSort sort;
  final double confidence;
  final bool understood;

  Map<String, Object?> toDto() => <String, Object?>{
    'nameTerms': nameTerms,
    'extensions': extensions,
    'categoryKey': categoryKey,
    'modifiedFromEpochMs': modifiedFromEpochMs,
    'modifiedUntilEpochMs': modifiedUntilEpochMs,
    'sort': sort.name,
    'confidence': confidence,
    'understood': understood,
  };

  factory StructuredSearchQuery.fromDto(Map<Object?, Object?> dto) {
    final rawTerms = dto['nameTerms'];
    final rawExtensions = dto['extensions'];
    final confidence = dto['confidence'];
    if (rawTerms is! List || rawExtensions is! List || confidence is! num) {
      throw FormatException('Invalid structured search query fields.');
    }
    final sort = modelEnumByName(
      StructuredSearchSort.values,
      readModelString(dto, 'sort'),
      'sort',
    );
    return StructuredSearchQuery(
      nameTerms: rawTerms.whereType<String>(),
      extensions: rawExtensions.whereType<String>(),
      categoryKey: dto['categoryKey'] is String
          ? dto['categoryKey']! as String
          : null,
      modifiedFromEpochMs: _optionalInt(dto['modifiedFromEpochMs']),
      modifiedUntilEpochMs: _optionalInt(dto['modifiedUntilEpochMs']),
      sort: sort,
      confidence: confidence.toDouble(),
      understood: dto['understood'] is bool
          ? dto['understood']! as bool
          : false,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is StructuredSearchQuery &&
      modelListsEqual(nameTerms, other.nameTerms) &&
      modelListsEqual(extensions, other.extensions) &&
      categoryKey == other.categoryKey &&
      modifiedFromEpochMs == other.modifiedFromEpochMs &&
      modifiedUntilEpochMs == other.modifiedUntilEpochMs &&
      sort == other.sort &&
      confidence == other.confidence &&
      understood == other.understood;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(nameTerms),
    Object.hashAll(extensions),
    categoryKey,
    modifiedFromEpochMs,
    modifiedUntilEpochMs,
    sort,
    confidence,
    understood,
  );
}

enum StructuredSearchSort {
  relevance,
  sizeDescending,
  sizeAscending,
  modifiedDescending,
  modifiedAscending,
}

final class NaturalLanguageQueryIntent {
  const NaturalLanguageQueryIntent({
    required this.understood,
    required this.nameTerms,
    required this.categoryKey,
    required this.modifiedPeriod,
    required this.sort,
    required this.confidence,
  });

  final bool understood;
  final List<String> nameTerms;
  final String? categoryKey;
  final String modifiedPeriod;
  final String sort;
  final double confidence;

  factory NaturalLanguageQueryIntent.fromDto(Map<Object?, Object?> dto) {
    final rawTerms = dto['nameTerms'];
    final confidence = dto['confidence'];
    if (rawTerms is! List || confidence is! num) {
      throw FormatException('Invalid model query fields.');
    }
    return NaturalLanguageQueryIntent(
      understood: dto['understood'] is bool
          ? dto['understood']! as bool
          : false,
      nameTerms: rawTerms.whereType<String>().toList(growable: false),
      categoryKey: dto['categoryKey'] is String
          ? dto['categoryKey']! as String
          : null,
      modifiedPeriod: readModelString(dto, 'modifiedPeriod'),
      sort: readModelString(dto, 'sort'),
      confidence: confidence.toDouble(),
    );
  }
}

List<String> _normalizeTerms(Iterable<String> values) {
  final terms = values
      .map((value) => value.trim().toLowerCase())
      .where((value) => value.isNotEmpty)
      .toSet()
      .toList(growable: false);
  if (terms.length > 8 || terms.any((term) => term.runes.length > 64)) {
    throw ArgumentError.value(values, 'nameTerms', 'contains too many terms');
  }
  return List<String>.unmodifiable(terms);
}

List<String> _normalizeExtensions(Iterable<String> values) =>
    List<String>.unmodifiable(
      values
          .map(
            (value) =>
                value.trim().replaceFirst(RegExp(r'^\\.'), '').toLowerCase(),
          )
          .where((value) => value.isNotEmpty)
          .toSet(),
    );

int? _optionalInt(Object? value) => value is int ? value : null;
