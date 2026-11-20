import 'package:flutter/material.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/formatting/result_value_formatter.dart';
import 'package:findora/features/search/view/widgets/results_view.dart';
import 'package:findora/core/theme/findora_theme.dart';
import 'package:findora/features/search/view/widgets/empty_results_table.dart';

class SearchResultsSurface extends StatelessWidget {
  const SearchResultsSurface({
    required this.state,
    required this.page,
    required this.formatter,
    required this.notice,
    required this.resultsFocusNode,
    required this.onSelectResult,
    required this.onInvokeFileAction,
    super.key,
  });

  final FindoraState state;
  final ResultsPageViewModel page;
  final ResultValueFormatter formatter;
  final String? notice;
  final FocusNode resultsFocusNode;
  final ValueChanged<String> onSelectResult;
  final Future<void> Function(FileAction action, SearchResult result)
  onInvokeFileAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0x66271345),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: FindoraColors.line, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: notice != null
          ? Padding(
              padding: const EdgeInsets.all(18),
              child: Align(
                alignment: Alignment.topLeft,
                child: Text(notice!, key: const Key('application-notice')),
              ),
            )
          : state.orderedResults.isEmpty
          ? const EmptyResultsTable()
          : ResultsView(
              page: page,
              formatter: formatter,
              selectedResultId: state.selectedResultId,
              focusNode: resultsFocusNode,
              onSelectResult: onSelectResult,
              onInvokeFileAction: onInvokeFileAction,
            ),
    );
  }
}
