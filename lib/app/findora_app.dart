import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_controller.dart';
import 'findora_window_shell.dart';
import 'providers.dart';

/// The desktop-only Findora application theme and window shell.
class FindoraApp extends ConsumerWidget {
  const FindoraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watching the controller starts exactly one session-lifetime worker and
    // owns its shutdown when the ProviderScope is disposed.
    ref.watch(appControllerProvider);
    final launchLocale = ref.watch(launchLocaleProvider);

    return MaterialApp(
      title: 'Findora',
      debugShowCheckedModeBanner: false,
      locale: launchLocale,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF275D8C)),
        useMaterial3: true,
      ),
      home: const FindoraWindowShell(),
    );
  }
}
