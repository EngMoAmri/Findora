import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/services/application_services.dart';
import 'package:findora/features/ai/data/openai_compatible_query_parser.dart';
import 'package:findora/features/ai/domain/ai_services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'parses a structured response from an OpenAI-compatible endpoint',
    () async {
      final parser = OpenAiCompatibleQueryParser(
        requestStructuredResponse:
            ({
              required CloudAiConfiguration configuration,
              required String prompt,
              required Map<String, Object?> schema,
            }) async {
              expect(configuration.apiKey, 'test-key');
              expect(configuration.baseUrl, 'https://example.test/v1');
              expect(configuration.model, 'test-model');
              expect(prompt, contains('large video files'));
              expect(schema['type'], 'object');
              return 'Here is the JSON requested:\n{"searchText":null,"query":{"operator":"and","conditions":[{"field":"fileType","operator":"equals","value":"video"}]},"sort":[],"limit":50}';
            },
      );

      final result = await parser.parse(
        query: 'large video files',
        preferences: SearchPreferences(
          cloudApiKey: 'test-key',
          cloudBaseUrl: 'https://example.test/v1',
          cloudModel: 'test-model',
        ),
        clock: _FixedClock(DateTime(2026, 11, 24)),
      );

      expect(result.query, isNotNull);
    },
  );

  test('rejects missing cloud configuration before making a request', () {
    final parser = OpenAiCompatibleQueryParser(
      requestStructuredResponse:
          ({
            required CloudAiConfiguration configuration,
            required String prompt,
            required Map<String, Object?> schema,
          }) async => '{}',
    );

    expect(
      () => parser.parse(
        query: 'homework',
        preferences: SearchPreferences(),
        clock: _FixedClock(DateTime(2026, 11, 24)),
      ),
      throwsA(isA<CloudAiConfigurationException>()),
    );
  });

  test('turns provider outage details into a readable error', () async {
    final parser = OpenAiCompatibleQueryParser(
      requestStructuredResponse:
          ({
            required CloudAiConfiguration configuration,
            required String prompt,
            required Map<String, Object?> schema,
          }) async {
            throw Exception(
              'InternalServerException: [{"error":{"code":503,"message":"This model is currently experiencing high demand.","status":"UNAVAILABLE"}}] (status: 503)',
            );
          },
    );

    await expectLater(
      parser.parse(
        query: 'homework',
        preferences: SearchPreferences(
          cloudApiKey: 'test-key',
          cloudBaseUrl: 'https://example.test/v1',
          cloudModel: 'test-model',
        ),
        clock: _FixedClock(DateTime(2026, 11, 24)),
      ),
      throwsA(
        isA<CloudAiRequestException>().having(
          (error) => error.toString(),
          'message',
          contains('Cloud provider is temporarily unavailable'),
        ),
      ),
    );
  });
}

final class _FixedClock implements Clock {
  const _FixedClock(this.value);

  final DateTime value;

  @override
  DateTime now() => value;
}
