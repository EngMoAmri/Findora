import 'dart:async';
import 'dart:ui' show Color, PlatformDispatcher;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/legacy.dart';

import 'app.dart';
import 'package:findora/core/database/database_connection.dart';
import 'package:findora/core/database/findora_database.dart';
import 'package:findora/core/di/providers.dart';
import 'package:findora/core/theme/findora_theme.dart';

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
    size: Size(800, 600),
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
      await windowManager.setResizable(true);
      await windowManager.show();
      await windowManager.focus();
    }),
  );

  final launchLocale = PlatformDispatcher.instance.locale;
  runApp(_DatabaseBootstrap(launchLocale: launchLocale));
}

class _DatabaseBootstrap extends StatefulWidget {
  const _DatabaseBootstrap({required this.launchLocale});

  final Locale launchLocale;

  @override
  State<_DatabaseBootstrap> createState() => _DatabaseBootstrapState();
}

class _DatabaseBootstrapState extends State<_DatabaseBootstrap> {
  late final Future<FindoraDatabase> _database;

  @override
  void initState() {
    super.initState();
    _database = _openDatabaseOrFallback();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<FindoraDatabase>(
      future: _database,
      builder: (BuildContext context, AsyncSnapshot<FindoraDatabase> snapshot) {
        final database = snapshot.data;
        if (!snapshot.hasData || database == null) {
          return MaterialApp(
            title: 'Findora',
            debugShowCheckedModeBanner: false,
            locale: widget.launchLocale,
            theme: buildFindoraTheme(),
            home: const _StartupLoadingScreen(),
          );
        }

        return ProviderScope(
          overrides: [
            launchLocaleProvider.overrideWithValue(widget.launchLocale),
            findoraDatabaseProvider.overrideWithValue(database),
          ],
          child: const FindoraApp(),
        );
      },
    );
  }
}

class _StartupLoadingScreen extends StatelessWidget {
  const _StartupLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0xFF25103F), Color(0xFF150A29)],
          ),
        ),
        child: const Center(
          child: SizedBox(
            width: 260,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Loading Findora data…',
                  style: TextStyle(color: FindoraColors.cream, fontSize: 16),
                ),
                SizedBox(height: 14),
                LinearProgressIndicator(minHeight: 3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
