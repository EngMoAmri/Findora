import 'package:findora/app.dart';
import 'package:findora/features/search/view/findora_search_page.dart';
import 'package:findora/features/search/view/findora_failures_page.dart';
import 'package:findora/features/search/view/findora_help_page.dart';
import 'package:findora/core/di/providers.dart';
import 'package:findora/core/protocol/worker_protocol.dart';
import 'package:findora/core/services/application_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Findora app renders its compact desktop search shell', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [indexSearchWorkerProvider.overrideWithValue(_IdleWorker())],
        child: const FindoraApp(),
      ),
    );
    await tester.pump();

    expect(find.byType(FindoraSearchPage), findsOneWidget);
    expect(find.byKey(const Key('search-input')), findsOneWidget);
    expect(find.byKey(const Key('tools-navigation-control')), findsOneWidget);
    await tester.tap(find.byKey(const Key('file-navigation-control')));
    await tester.pump();
    expect(find.byKey(const Key('file-open-selected-control')), findsOneWidget);
    expect(find.byKey(const Key('file-clear-search-control')), findsOneWidget);
    expect(find.byKey(const Key('file-exit-control')), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.tap(find.byKey(const Key('tools-navigation-control')));
    await tester.pump();
    expect(find.byKey(const Key('tools-locations-control')), findsOneWidget);
    expect(find.byKey(const Key('tools-failures-control')), findsOneWidget);
    expect(
      find.byKey(const Key('tools-index-settings-control')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('tools-reindex-control')), findsOneWidget);
    expect(find.text('Locations'), findsOneWidget);
    expect(find.text('Failures'), findsOneWidget);
    expect(find.text('Reindex'), findsOneWidget);
    expect(find.byKey(const Key('last-index-time')), findsOneWidget);
    expect(find.text('Search: 0 results in —'), findsOneWidget);
    expect(find.text('Page 0 of 0'), findsOneWidget);
  });

  testWidgets('AI mode shows an explicit Search button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [indexSearchWorkerProvider.overrideWithValue(_IdleWorker())],
        child: const FindoraApp(),
      ),
    );
    await tester.pump();

    expect(
      find.byKey(const Key('submit-natural-language-search')),
      findsNothing,
    );
    await tester.tap(find.byKey(const Key('natural-language-search-toggle')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('submit-natural-language-search')),
      findsOneWidget,
    );
  });

  testWidgets('Ctrl+F returns focus to the search input', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [indexSearchWorkerProvider.overrideWithValue(_IdleWorker())],
        child: const FindoraApp(),
      ),
    );
    await tester.pump();

    final searchInput = find.byKey(const Key('search-input'));
    final searchFocusNode = tester.widget<TextField>(searchInput).focusNode!;
    await tester.pump();
    expect(searchFocusNode.hasFocus, isTrue);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();

    expect(searchFocusNode.hasFocus, isTrue);
  });

  testWidgets('locations page returns to search with its back button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [indexSearchWorkerProvider.overrideWithValue(_IdleWorker())],
        child: const FindoraApp(),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('tools-navigation-control')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tools-locations-control')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('back-to-search-control')), findsOneWidget);
    await tester.tap(find.byKey(const Key('back-to-search-control')));
    await tester.pumpAndSettle();
    expect(find.byType(FindoraSearchPage), findsOneWidget);
  });

  testWidgets('index settings opens from the tools menu', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [indexSearchWorkerProvider.overrideWithValue(_IdleWorker())],
        child: const FindoraApp(),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('tools-navigation-control')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tools-index-settings-control')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('save-index-settings-control')),
      findsOneWidget,
    );
  });

  testWidgets('help instructions open from the Help navigation item', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [indexSearchWorkerProvider.overrideWithValue(_IdleWorker())],
        child: const FindoraApp(),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('help-navigation-control')));
    await tester.pumpAndSettle();

    expect(find.byType(HelpView), findsOneWidget);
    expect(find.byKey(const Key('help-instructions-list')), findsOneWidget);
  });

  testWidgets('Findora app renders the failures page', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [indexSearchWorkerProvider.overrideWithValue(_IdleWorker())],
        child: const MaterialApp(home: FindoraFailuresPage()),
      ),
    );
    await tester.pump();

    expect(find.byType(FindoraFailuresPage), findsOneWidget);
    expect(find.text('Index failures'), findsOneWidget);
  });
}

class _IdleWorker implements IndexSearchWorker {
  @override
  void dispose() {}

  @override
  Stream<WorkerEvent> get events => const Stream<WorkerEvent>.empty();

  @override
  Future<void> send(WorkerCommand command) async {}

  @override
  Future<void> shutdown() async {}

  @override
  Future<void> start() async {}
}
