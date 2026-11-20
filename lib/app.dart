import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:findora/features/search/view/app_controller.dart';
import 'package:findora/features/search/view/findora_search_page.dart';
import 'package:findora/core/theme/findora_theme.dart';
import 'package:findora/core/di/providers.dart';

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
      theme: buildFindoraTheme(),
      home: const FindoraSearchPage(),
    );
  }
}
