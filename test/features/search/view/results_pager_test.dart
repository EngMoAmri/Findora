import 'package:findora/features/search/view/widgets/results_pager.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('navigates between result pages', (WidgetTester tester) async {
    var selectedPage = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: ResultsPager(
          pageIndex: 0,
          pageCount: 3,
          isChangingPage: false,
          onPageChanged: (page) => selectedPage = page,
        ),
      ),
    );

    expect(find.text('Page 1 of 3'), findsOneWidget);
    expect(find.byKey(const Key('previous-results-page')), findsOneWidget);
    expect(find.byKey(const Key('next-results-page')), findsOneWidget);

    await tester.tap(find.byKey(const Key('next-results-page')));
    expect(selectedPage, 1);
  });
}
