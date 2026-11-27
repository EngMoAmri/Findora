/// Provides access to the operating system's secure credential store.
abstract interface class AiCredentialStore {
  Future<String?> readApiKey();

  Future<void> writeApiKey(String apiKey);

  Future<void> deleteApiKey();
}
