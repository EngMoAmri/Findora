import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:findora/core/services/application_services.dart';
import 'package:findora/features/file_actions/data/native_file_action_service.dart';
import 'package:findora/features/indexing/data/isolate_index_search_worker.dart';
import 'package:findora/features/locations/data/native_location_service.dart';

/// The locale captured for the current application session.
///
/// `main` overrides this provider with the locale present when Findora starts.
/// The fallback keeps widget and provider tests self-contained.
final launchLocaleProvider = Provider<Locale>(
  (ref) => PlatformDispatcher.instance.locale,
);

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
