import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:findora/features/ai/domain/ai_credential_store.dart';

/// Stores Findora's cloud AI API key in the host operating system's
/// credential manager rather than the application database.
final class SecureAiCredentialStore implements AiCredentialStore {
  SecureAiCredentialStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _apiKeyName = 'findora.cloud_ai.api_key';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readApiKey() async {
    final value = await _storage.read(key: _apiKeyName);
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Future<void> writeApiKey(String apiKey) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      await deleteApiKey();
      return;
    }
    await _storage.write(key: _apiKeyName, value: trimmed);
  }

  @override
  Future<void> deleteApiKey() => _storage.delete(key: _apiKeyName);
}
