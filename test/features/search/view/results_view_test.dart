import 'package:file_icon/file_icon.dart';
import 'package:findora/core/formatting/result_value_formatter.dart';
import 'package:findora/core/models/domain_models.dart';
import 'package:findora/features/search/view/widgets/results_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pluto_grid/pluto_grid.dart';

void main() {
  testWidgets('renders results with PlutoGrid column controls', (
    WidgetTester tester,
  ) async {
    final result = SearchResult(
      record: FileRecord(
        id: '/tmp/report.txt',
        rootPath: '/tmp',
        absolutePath: '/tmp/report.txt',
        name: 'report.txt',
        extension: 'txt',
        fileType: 'Text',
        directoryPath: '/tmp',
        sizeBytes: 128,
        modifiedAtEpochMs: 0,
      ),
      matchKind: SearchMatchKind.nameSubstring,
      sortKey: const SearchSortKey(
        matchRank: 0,
        fuzzySkippedCharacters: 0,
        foldedName: 'report.txt',
        foldedDirectoryPath: '/tmp',
        absolutePath: '/tmp/report.txt',
      ),
    );
    final focusNode = FocusNode();

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 1000,
          height: 500,
          child: ResultsView(
            page: ResultsPageViewModel(
              pageIndex: 0,
              pageCount: 1,
              totalCount: 1,
              results: <SearchResult>[result],
            ),
            formatter: ResultValueFormatter(const Locale('en', 'US')),
            selectedResultId: null,
            focusNode: focusNode,
            onSelectResult: (_) {},
            onInvokeFileAction: (_, __) async {},
            onSort: (_, __) {},
            onPageChanged: (_) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PlutoGrid), findsOneWidget);
    expect(find.text('Filename'), findsOneWidget);
    expect(find.text('report.txt'), findsOneWidget);
    expect(find.byType(FileIcon), findsOneWidget);
    expect(find.byIcon(Icons.code_sharp), findsNWidgets(5));

    await tester.pumpWidget(const SizedBox.shrink());
    focusNode.dispose();
  });
}
