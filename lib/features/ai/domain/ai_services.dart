import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/services/application_services.dart';

abstract interface class NaturalLanguageQueryParser {
  Future<FileSearchQuery> parse({
    required String query,
    required SearchPreferences preferences,
    required Clock clock,
  });
}

final class CloudAiConfigurationException implements Exception {
  const CloudAiConfigurationException([
    this.message = 'Cloud AI is not configured.',
  ]);

  final String message;

  @override
  String toString() => message;
}

final class QueryNotUnderstoodException implements Exception {
  const QueryNotUnderstoodException([
    this.message = 'The query was not understood.',
  ]);

  final String message;

  @override
  String toString() => message;
}
