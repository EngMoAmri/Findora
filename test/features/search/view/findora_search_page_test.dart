import 'package:findora/app.dart';
import 'package:findora/features/search/view/findora_search_page.dart';
import 'package:findora/features/ai/domain/ai_credential_store.dart';
import 'package:findora/features/search/view/findora_failures_page.dart';
import 'package:findora/features/search/view/findora_help_page.dart';
import 'package:findora/core/di/providers.dart';
import 'package:findora/core/protocol/worker_protocol.dart';
import 'package:findora/core/services/application_services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Findora app renders its compact desktop search shell', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          indexSearchWorkerProvider.overrideWithValue(_IdleWorker()),
          aiCredentialStoreProvider.overrideWithValue(_IdleAiCredentialStore()),
        ],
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
    await tester.tapAt(const Offset(1, 1));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tools-navigation-control')));
    await tester.pump();
    expect(
      find.byKey(const Key('tools-index-settings-control')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('tools-reindex-control')), findsOneWidget);
    expect(
      find.byKey(const Key('tools-file-categories-control')),
      findsNothing,
    );
    expect(find.text('Index settings'), findsOneWidget);
    expect(find.text('Reindex'), findsOneWidget);
    expect(find.byKey(const Key('quick-reindex-control')), findsOneWidget);
    expect(find.byKey(const Key('last-index-time')), findsOneWidget);
    expect(find.text('Search: 0 results in —'), findsOneWidget);
    expect(find.text('Page 0 of 0'), findsOneWidget);
  });

  testWidgets('AI mode shows an explicit Search button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          indexSearchWorkerProvider.overrideWithValue(_IdleWorker()),
          aiCredentialStoreProvider.overrideWithValue(_IdleAiCredentialStore()),
        ],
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

  testWidgets('index settings contains locations and failures', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          indexSearchWorkerProvider.overrideWithValue(_IdleWorker()),
          aiCredentialStoreProvider.overrideWithValue(_IdleAiCredentialStore()),
        ],
        child: const FindoraApp(),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('tools-navigation-control')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tools-index-settings-control')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('back-to-search-control')), findsOneWidget);
    expect(find.byKey(const Key('add-location-control')), findsOneWidget);
    expect(find.byKey(const Key('selected-locations-list')), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Index failures'),
      find.byType(ListView),
      const Offset(0, -300),
    );
    expect(find.text('Index failures'), findsOneWidget);
    await tester.tap(find.byKey(const Key('back-to-search-control')));
    await tester.pumpAndSettle();
    expect(find.byType(FindoraSearchPage), findsOneWidget);
  });

  testWidgets('index settings opens from the tools menu', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          indexSearchWorkerProvider.overrideWithValue(_IdleWorker()),
          aiCredentialStoreProvider.overrideWithValue(_IdleAiCredentialStore()),
        ],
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

  testWidgets('AI settings contains file categories', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          indexSearchWorkerProvider.overrideWithValue(_IdleWorker()),
          aiCredentialStoreProvider.overrideWithValue(_IdleAiCredentialStore()),
        ],
        child: const FindoraApp(),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('tools-navigation-control')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tools-ai-settings-control')));
    await tester.pumpAndSettle();

    expect(find.text('AI settings'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('File categories'),
      find.byType(ListView),
      const Offset(0, -300),
    );
    expect(find.text('File categories'), findsOneWidget);
    await tester.dragUntilVisible(
      find.byKey(const Key('add-file-category-control')),
      find.byType(ListView),
      const Offset(0, -300),
    );
    expect(find.byKey(const Key('add-file-category-control')), findsOneWidget);
    await tester.dragUntilVisible(
      find.byKey(const Key('save-file-categories-control')),
      find.byType(ListView),
      const Offset(0, -300),
    );
    expect(
      find.byKey(const Key('save-file-categories-control')),
      findsOneWidget,
    );
  });
  testWidgets('help instructions open from the Help navigation item', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          indexSearchWorkerProvider.overrideWithValue(_IdleWorker()),
          aiCredentialStoreProvider.overrideWithValue(_IdleAiCredentialStore()),
        ],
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
        overrides: [
          indexSearchWorkerProvider.overrideWithValue(_IdleWorker()),
          aiCredentialStoreProvider.overrideWithValue(_IdleAiCredentialStore()),
        ],
        child: const MaterialApp(home: FindoraFailuresPage()),
      ),
    );
    await tester.pump();

    expect(find.byType(FindoraFailuresPage), findsOneWidget);
    expect(find.text('Index failures'), findsOneWidget);
  });
}

class _IdleAiCredentialStore implements AiCredentialStore {
  @override
  Future<String?> readApiKey() async => null;

  @override
  Future<void> writeApiKey(String apiKey) async {}

  @override
  Future<void> deleteApiKey() async {}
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
