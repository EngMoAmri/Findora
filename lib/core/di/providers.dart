import 'dart:async';
import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:findora/core/database/findora_database.dart';
import 'package:findora/core/services/application_services.dart';
import 'package:findora/features/file_actions/data/native_file_action_service.dart';
import 'package:findora/features/ai/data/openai_compatible_query_parser.dart';
import 'package:findora/features/ai/data/secure_ai_credential_store.dart';
import 'package:findora/features/ai/domain/ai_credential_store.dart';
import 'package:findora/features/ai/domain/ai_services.dart';
import 'package:findora/features/indexing/data/isolate_index_search_worker.dart';
import 'package:findora/features/locations/data/native_location_service.dart';
import 'package:findora/features/search/data/drift_index_cache_repository.dart';
import 'package:findora/features/search/domain/index_cache_repository.dart';

/// The locale captured for the current application session.
///
/// `main` overrides this provider with the locale present when Findora starts.
/// The fallback keeps widget and provider tests self-contained.
final launchLocaleProvider = Provider<Locale>(
  (ref) => PlatformDispatcher.instance.locale,
);

/// The database seam defaults to an in-memory store for tests and local
/// provider scopes. Production overrides it with the file-backed database.
final findoraDatabaseProvider = Provider<FindoraDatabase>((ref) {
  final database = FindoraDatabase(NativeDatabase.memory());
  ref.onDispose(() => unawaited(database.close()));
  return database;
});

final indexCacheRepositoryProvider = Provider<IndexCacheRepository>((ref) {
  return DriftIndexCacheRepository(ref.watch(findoraDatabaseProvider));
});

/// Injection point for the isolate-backed index and search worker.
///
/// [AppController] starts and disposes this worker with the application state
/// lifecycle. Keeping construction here still lets tests inject a fake worker.
final indexSearchWorkerProvider = Provider<IndexSearchWorker>((ref) {
  return IsolateIndexSearchWorker();
});

/// Injection point for native directory selection and mounted-root discovery.
final locationServiceProvider = Provider<LocationService>(
  (ref) => NativeLocationService(),
);

/// Injection point for native file opening, revealing, and clipboard actions.
final fileActionServiceProvider = Provider<FileActionService>(
  (ref) => NativeFileActionService(),
);

/// Injection point for time-dependent state transitions.
final clockProvider = Provider<Clock>((ref) => const SystemClock());

/// Injection point for host-compatible local file-system access.
final fileSystemProvider = Provider<FileSystem>(
  (ref) => const LocalFileSystem(),
);

final fileChangeWatcherProvider = Provider<FileChangeWatcher>(
  (ref) => const NativeFileChangeWatcher(),
);

final aiCredentialStoreProvider = Provider<AiCredentialStore>(
  (ref) => SecureAiCredentialStore(),
);

final naturalLanguageQueryParserProvider = Provider<NaturalLanguageQueryParser>(
  (ref) => OpenAiCompatibleQueryParser(),
);
