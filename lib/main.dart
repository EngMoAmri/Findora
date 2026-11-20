import 'dart:async';
import 'dart:ui' show Color, PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'app.dart';
import 'package:findora/core/di/providers.dart';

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

  final launchLocale = PlatformDispatcher.instance.locale;
  runApp(
    ProviderScope(
      overrides: [launchLocaleProvider.overrideWithValue(launchLocale)],
      child: const FindoraApp(),
    ),
  );
}
