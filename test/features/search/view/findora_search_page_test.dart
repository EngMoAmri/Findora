import 'package:findora/app.dart';
import 'package:findora/features/search/view/findora_search_page.dart';
import 'package:findora/core/di/providers.dart';
import 'package:findora/core/protocol/worker_protocol.dart';
import 'package:findora/core/services/application_services.dart';
import 'package:flutter/widgets.dart';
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
    expect(find.byKey(const Key('select-location-control')), findsOneWidget);
    expect(find.byKey(const Key('reindex-control')), findsOneWidget);
    expect(find.text('Index: Idle'), findsOneWidget);
    expect(find.text('Search: 0 results in —'), findsOneWidget);
    expect(find.text('Page 0 of 0'), findsOneWidget);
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
