import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/findora_app.dart';
import 'app/providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final launchLocale = PlatformDispatcher.instance.locale;

  runApp(
    ProviderScope(
      overrides: [launchLocaleProvider.overrideWithValue(launchLocale)],
      child: const FindoraApp(),
    ),
  );
}
