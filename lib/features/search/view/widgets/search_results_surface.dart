import 'package:material_ui/material_ui.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/formatting/result_value_formatter.dart';
import 'package:findora/features/search/view/widgets/results_view.dart';
import 'package:findora/core/theme/findora_theme.dart';

class SearchResultsSurface extends StatelessWidget {
  const SearchResultsSurface({
    required this.state,
    required this.page,
    required this.formatter,
    required this.resultsFocusNode,
    required this.onSelectResult,
    required this.onInvokeFileAction,
    required this.onSort,
    required this.onPageChanged,
    super.key,
  });

  final FindoraState state;
  final ResultsPageViewModel page;
  final ResultValueFormatter formatter;
  final FocusNode resultsFocusNode;
  final ValueChanged<String> onSelectResult;
  final Future<void> Function(FileAction action, SearchResult result)
  onInvokeFileAction;
  final void Function(ResultSortField field, bool descending) onSort;
  final Future<void> Function(int pageIndex) onPageChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0x66271345),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: FindoraColors.line, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: ResultsView(
        page: page,
        formatter: formatter,
        selectedResultId: state.selectedResultId,
        focusNode: resultsFocusNode,
        onSelectResult: onSelectResult,
        onInvokeFileAction: onInvokeFileAction,
        onSort: onSort,
        onPageChanged: onPageChanged,
      ),
    );
  }
}
