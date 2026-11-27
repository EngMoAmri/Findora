import 'file_category_definition.dart';
import 'model_helpers.dart';

const String defaultCloudAiBaseUrl = 'https://api.openai.com/v1';
const String defaultCloudAiModel = 'gpt-4o-mini';

final class SearchPreferences {
  SearchPreferences({
    Iterable<FileCategoryDefinition>? categories,
    this.naturalLanguageSearchEnabled = false,
    this.cloudApiKey = '',
    this.cloudBaseUrl = defaultCloudAiBaseUrl,
    this.cloudModel = defaultCloudAiModel,
  }) : categories = normalizeFileCategories(
         categories ?? defaultFileCategoryDefinitions,
       ) {
    if (cloudBaseUrl.trim().isEmpty) {
      throw ArgumentError.value(
        cloudBaseUrl,
        'cloudBaseUrl',
        'must not be empty',
      );
    }
    if (cloudModel.trim().isEmpty) {
      throw ArgumentError.value(cloudModel, 'cloudModel', 'must not be empty');
    }
  }

  final List<FileCategoryDefinition> categories;
  final bool naturalLanguageSearchEnabled;
  final String cloudApiKey;
  final String cloudBaseUrl;
  final String cloudModel;

  SearchPreferences copyWith({
    Iterable<FileCategoryDefinition>? categories,
    bool? naturalLanguageSearchEnabled,
    String? cloudApiKey,
    String? cloudBaseUrl,
    String? cloudModel,
  }) => SearchPreferences(
    categories: categories ?? this.categories,
    naturalLanguageSearchEnabled:
        naturalLanguageSearchEnabled ?? this.naturalLanguageSearchEnabled,
    cloudApiKey: cloudApiKey ?? this.cloudApiKey,
    cloudBaseUrl: cloudBaseUrl ?? this.cloudBaseUrl,
    cloudModel: cloudModel ?? this.cloudModel,
  );

  /// Converts non-secret search preferences to persistence data.
  ///
  /// The API key is accepted when reading legacy data for migration, but is
  /// intentionally excluded from newly written JSON.
  Map<String, Object?> toDto() => <String, Object?>{
    'categories': categories.map((category) => category.toDto()).toList(),
    'naturalLanguageSearchEnabled': naturalLanguageSearchEnabled,
    'cloudBaseUrl': cloudBaseUrl,
    'cloudModel': cloudModel,
  };

  factory SearchPreferences.fromDto(Map<Object?, Object?> dto) {
    final rawCategories = dto['categories'];
    final categories = rawCategories is List
        ? rawCategories.whereType<Map>().map(
            (value) => FileCategoryDefinition.fromDto(
              Map<Object?, Object?>.from(value),
            ),
          )
        : defaultFileCategoryDefinitions;
    return SearchPreferences(
      categories: categories,
      naturalLanguageSearchEnabled: dto['naturalLanguageSearchEnabled'] is bool
          ? dto['naturalLanguageSearchEnabled']! as bool
          : false,
      cloudApiKey: _optionalString(dto['cloudApiKey']) ?? '',
      cloudBaseUrl:
          _optionalString(dto['cloudBaseUrl']) ?? defaultCloudAiBaseUrl,
      cloudModel: _optionalString(dto['cloudModel']) ?? defaultCloudAiModel,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SearchPreferences &&
      modelListsEqual(categories, other.categories) &&
      naturalLanguageSearchEnabled == other.naturalLanguageSearchEnabled &&
      cloudApiKey == other.cloudApiKey &&
      cloudBaseUrl == other.cloudBaseUrl &&
      cloudModel == other.cloudModel;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(categories),
    naturalLanguageSearchEnabled,
    cloudApiKey,
    cloudBaseUrl,
    cloudModel,
  );
}

String? _optionalString(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;
