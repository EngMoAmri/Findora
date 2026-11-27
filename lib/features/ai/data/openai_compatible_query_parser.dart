import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:openai_dart/openai_dart.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/search/file_search_query_normalizer.dart';
import 'package:findora/core/services/application_services.dart';
import 'package:findora/features/ai/domain/ai_services.dart';

final class CloudAiConfiguration {
  const CloudAiConfiguration({
    required this.apiKey,
    required this.baseUrl,
    required this.model,
  });

  final String apiKey;
  final String baseUrl;
  final String model;

  bool get isConfigured => apiKey.isNotEmpty && model.isNotEmpty;
}

typedef StructuredResponseRequester =
    Future<String> Function({
      required CloudAiConfiguration configuration,
      required String prompt,
      required Map<String, Object?> schema,
    });

final class OpenAiCompatibleQueryParser implements NaturalLanguageQueryParser {
  OpenAiCompatibleQueryParser({
    StructuredResponseRequester? requestStructuredResponse,
  }) : _requestStructuredResponse =
           requestStructuredResponse ?? _requestWithOpenAiDart;

  final StructuredResponseRequester _requestStructuredResponse;
  final FileSearchQueryNormalizer _normalizer =
      const FileSearchQueryNormalizer();

  @override
  Future<FileSearchQuery> parse({
    required String query,
    required SearchPreferences preferences,
    required Clock clock,
  }) async {
    final configuration = CloudAiConfiguration(
      apiKey: preferences.cloudApiKey.trim(),
      baseUrl: preferences.cloudBaseUrl.trim(),
      model: preferences.cloudModel.trim(),
    );
    if (!configuration.isConfigured) {
      throw const CloudAiConfigurationException(
        'Cloud AI is not configured. Set the API key and model in Tools → AI settings.',
      );
    }

    final categories = preferences.categories;
    final schema = _schemaFor(categories);
    debugPrint(
      '===> cloud search start model=${configuration.model} '
      'baseUrl=${configuration.baseUrl}',
    );
    final String raw;
    try {
      raw = await _requestStructuredResponse(
        configuration: configuration,
        prompt: '${_promptFor(categories)}\n\nRequest: $query',
        schema: schema,
      );
    } on CloudAiRequestException {
      rethrow;
    } catch (error) {
      throw CloudAiRequestException(_readableCloudError(error));
    }
    debugPrint('===> response text $raw');

    try {
      final decoded = _decodeStructuredJson(raw);
      if (decoded is! Map) {
        throw const FormatException('Expected a JSON object.');
      }
      final fileQuery = FileSearchQuery.fromDto(
        Map<Object?, Object?>.from(decoded),
      );
      return _normalizer.normalize(
        query: fileQuery,
        categories: categories,
        clock: clock,
      );
    } on Object catch (error) {
      debugPrint("===> Cloud AI returned an invalid search response: $error");
      if (error is FormatException &&
          error.message.toLowerCase().contains('unexpected end')) {
        throw const CloudAiResponseException(
          'Cloud AI returned an incomplete JSON response. Try again or use a model with a larger output limit.',
        );
      }
      throw CloudAiResponseException(
        'Cloud AI returned an invalid search response: $error',
      );
    }
  }

  Object? _decodeStructuredJson(String raw) {
    final trimmed = raw.trim();
    try {
      return jsonDecode(trimmed);
    } on FormatException {
      final start = trimmed.indexOf('{');
      final end = trimmed.lastIndexOf('}');
      if (start < 0 || end <= start) rethrow;
      return jsonDecode(trimmed.substring(start, end + 1));
    }
  }

  Map<String, Object?> _schemaFor(Iterable<FileCategoryDefinition> categories) {
    const fields = <String>[
      'name',
      'extension',
      'fileType',
      'absolutePath',
      'directoryPath',
      'sizeBytes',
      'modifiedAtEpochMs',
    ];
    const comparisons = <String>[
      'equals',
      'notEquals',
      'contains',
      'notContains',
      'startsWith',
      'endsWith',
      'in',
      'notIn',
      'greaterThan',
      'greaterThanOrEqual',
      'lessThan',
      'lessThanOrEqual',
      'between',
    ];
    final expression = <String, Object?>{
      'anyOf': <Object?>[
        <String, Object?>{
          'type': 'object',
          'properties': <String, Object?>{
            'operator': <String, Object?>{
              'type': 'string',
              'enum': <String>['and', 'or', 'not'],
            },
            'conditions': <String, Object?>{
              'type': 'array',
              'items': <String, Object?>{r'$ref': r'#/$defs/expression'},
            },
          },
          'required': <String>['operator', 'conditions'],
          'additionalProperties': false,
        },
        <String, Object?>{
          'type': 'object',
          'properties': <String, Object?>{
            'field': <String, Object?>{'type': 'string', 'enum': fields},
            'operator': <String, Object?>{
              'type': 'string',
              'enum': comparisons,
            },
            'value': <String, Object?>{
              'anyOf': <Object?>[
                <String, Object?>{'type': 'string'},
                <String, Object?>{'type': 'number'},
                <String, Object?>{
                  'type': 'array',
                  'items': <String, Object?>{
                    'type': <String>['string', 'number'],
                  },
                },
                <String, Object?>{
                  'type': 'object',
                  'properties': <String, Object?>{
                    'relative': <String, Object?>{'type': 'string'},
                    'from': <String, Object?>{'type': 'integer'},
                    'to': <String, Object?>{'type': 'integer'},
                  },
                  'anyOf': <Object?>[
                    <String, Object?>{
                      'required': <String>['relative'],
                    },
                    <String, Object?>{
                      'required': <String>['from', 'to'],
                    },
                  ],
                  'additionalProperties': false,
                },
              ],
            },
          },
          'required': <String>['field', 'operator', 'value'],
          'additionalProperties': false,
        },
      ],
    };
    return <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'searchText': <String, Object?>{
          'type': <String>['string', 'null'],
        },
        'query': <String, Object?>{
          'anyOf': <Object?>[
            <String, Object?>{'type': 'null'},
            <String, Object?>{r'$ref': r'#/$defs/expression'},
          ],
        },
        'sort': <String, Object?>{
          'type': 'array',
          'items': <String, Object?>{
            'type': 'object',
            'properties': <String, Object?>{
              'field': <String, Object?>{'type': 'string', 'enum': fields},
              'order': <String, Object?>{
                'type': 'string',
                'enum': <String>['asc', 'desc'],
              },
            },
            'required': <String>['field', 'order'],
            'additionalProperties': false,
          },
        },
        'limit': <String, Object?>{
          'type': <String>['integer', 'null'],
          'minimum': 1,
          'maximum': 500,
        },
      },
      'required': <String>['searchText', 'query', 'sort', 'limit'],
      'additionalProperties': false,
      r'$defs': <String, Object?>{'expression': expression},
    };
  }

  String _promptFor(Iterable<FileCategoryDefinition> categories) {
    final categoryDescription = categories
        .map(
          (category) =>
              '${category.key}: ${category.name} (${category.extensions.join(', ')})',
        )
        .join('; ');
    return '''Translate the request into the recursive JSON query schema.

Available configured categories: $categoryDescription
Allowed fields are name, extension, fileType, absolutePath, directoryPath,
sizeBytes, and modifiedAtEpochMs. Allowed comparison operators include equals,
notEquals, contains, notContains, startsWith, endsWith, in, notIn, greaterThan,
greaterThanOrEqual, lessThan, lessThanOrEqual, and between. Use and, or, and not
groups for arbitrary nested logic.

Use a top-level limit only when the user explicitly asks for a number of results; otherwise set limit to null. There is no pagination object and no offset in the response.
Use a relative date object such as {"relative":"this_month"} only with
modifiedAtEpochMs and the between operator. Never use equals with an empty
object for a date. Do not generate SQL. Do not invent fields or operators.
Return JSON only.''';
  }
}

Future<String> _requestWithOpenAiDart({
  required CloudAiConfiguration configuration,
  required String prompt,
  required Map<String, Object?> schema,
}) async {
  final client = OpenAIClient(
    config: OpenAIConfig(
      authProvider: ApiKeyProvider(configuration.apiKey),
      baseUrl: configuration.baseUrl,
    ),
  );
  try {
    final response = await client.chat.completions.create(
      ChatCompletionCreateRequest(
        model: configuration.model,
        messages: <ChatMessage>[
          ChatMessage.system(
            'You are a strict JSON parser. Output ONLY a single valid JSON '
            'object matching the schema. Do not include markdown fences, '
            'explanations, or extra text.',
          ),
          ChatMessage.user(prompt),
        ],
        temperature: 0,
        responseFormat: ResponseFormat.jsonSchema(
          name: 'findora_search_intent',
          strict: true,
          schema: schema,
        ),
      ),
    );
    final output = response.text ?? '';
    debugPrint('===> response $output');
    if (output.trim().isEmpty) {
      throw const CloudAiResponseException(
        'Cloud AI did not complete a structured response.',
      );
    }
    return output;
  } on CloudAiResponseException {
    rethrow;
  } catch (error) {
    debugPrint('===> cloud request error $error');
    throw CloudAiRequestException(_readableCloudError(error));
  } finally {
    client.close();
  }
}

String _readableCloudError(Object error) {
  final raw = error.toString();
  Object? decoded;
  final jsonStart = [raw.indexOf('['), raw.indexOf('{')]
      .where((index) => index >= 0)
      .fold<int?>(null, (current, index) {
        if (current == null || index < current) return index;
        return current;
      });
  if (jsonStart != null) {
    try {
      decoded = jsonDecode(raw.substring(jsonStart));
    } on Object {
      decoded = null;
    }
  }

  final message = _errorMessage(decoded) ?? _messageFromRaw(raw);
  final status =
      _errorStatus(decoded) ??
      RegExp(r'\bstatus:\s*(\d{3})\b').firstMatch(raw)?.group(1);
  if (message == null) {
    return status == null
        ? 'Cloud provider request failed. Check AI settings and try again.'
        : 'Cloud provider request failed with HTTP $status. Try again later.';
  }
  if (status == '429' ||
      status == '500' ||
      status == '502' ||
      status == '503' ||
      status == '504') {
    return 'Cloud provider is temporarily unavailable: $message';
  }
  return status == null ? message : '$message (HTTP $status).';
}

String? _messageFromRaw(String raw) {
  final match = RegExp(r'"message"\s*:\s*"([^"]*)"').firstMatch(raw);
  if (match == null) return null;
  try {
    final decoded = jsonDecode('"${match.group(1)}"');
    return decoded is String && decoded.trim().isNotEmpty
        ? decoded.trim()
        : null;
  } on Object {
    return match.group(1);
  }
}

String? _errorMessage(Object? value) {
  if (value is List) {
    for (final item in value) {
      final message = _errorMessage(item);
      if (message != null) return message;
    }
  }
  if (value is Map) {
    final message = value['message'];
    if (message is String && message.trim().isNotEmpty) return message.trim();
    return _errorMessage(value['error']);
  }
  return null;
}

String? _errorStatus(Object? value) {
  if (value is List) {
    for (final item in value) {
      final status = _errorStatus(item);
      if (status != null) return status;
    }
  }
  if (value is Map) {
    final code = value['code'];
    if (code is int || code is String) return code.toString();
    return _errorStatus(value['error']);
  }
  return null;
}

final class CloudAiRequestException implements Exception {
  const CloudAiRequestException(this.message);

  final String message;

  @override
  String toString() => message;
}

final class CloudAiResponseException implements Exception {
  const CloudAiResponseException(this.message);

  final String message;

  @override
  String toString() => message;
}
