import 'dart:async';
import 'dart:ui' show Color, PlatformDispatcher;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'app.dart';
import 'package:findora/core/database/database_connection.dart';
import 'package:findora/core/database/findora_database.dart';
import 'package:findora/core/di/providers.dart';

Future<FindoraDatabase> _openDatabaseOrFallback() async {
  try {
    return await openFindoraDatabase();
  } on Object {
    // A damaged cache must not prevent the application from launching. The
    // in-memory fallback keeps the session usable without deleting the file.
    return FindoraDatabase(NativeDatabase.memory());
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();

  const windowOptions = WindowOptions(
    size: Size(760, 560),
    minimumSize: Size(760, 560),
    center: true,
    backgroundColor: Color(0xFF150A29),
    title: 'Findora',
    titleBarStyle: TitleBarStyle.hidden,
    windowButtonVisibility: false,
  );

  unawaited(
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.setAsFrameless();
      await windowManager.show();
      await windowManager.focus();
    }),
  );

  final database = await _openDatabaseOrFallback();
  final launchLocale = PlatformDispatcher.instance.locale;
  runApp(
    ProviderScope(
      overrides: [
        launchLocaleProvider.overrideWithValue(launchLocale),
        findoraDatabaseProvider.overrideWithValue(database),
      ],
      child: const FindoraApp(),
    ),
  );
}
