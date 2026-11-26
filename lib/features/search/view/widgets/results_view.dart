import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:findora/core/formatting/result_value_formatter.dart';
import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/theme/findora_theme.dart';
import 'package:findora/features/search/view/widgets/results_pager.dart';
import 'package:file_icon/file_icon.dart';
import 'package:pluto_grid/pluto_grid.dart';

/// A desktop data grid for the current search results.
///
/// PlutoGrid owns column resizing, sorting, keyboard navigation, and row
/// virtualization. Findora keeps ownership of the result actions and search
/// pagination, so the grid remains a view over the current page of results.
class ResultsView extends StatefulWidget {
  const ResultsView({
    required this.page,
    required this.formatter,
    required this.selectedResultId,
    required this.focusNode,
    required this.onSelectResult,
    required this.onInvokeFileAction,
    required this.onSort,
    required this.onPageChanged,
    super.key,
  });

  static const double rowExtent = 48;

  final ResultsPageViewModel page;
  final ResultValueFormatter formatter;
  final String? selectedResultId;
  final FocusNode focusNode;
  final ValueChanged<String> onSelectResult;
  final Future<void> Function(FileAction action, SearchResult result)
  onInvokeFileAction;
  final void Function(ResultSortField field, bool descending) onSort;
  final Future<void> Function(int pageIndex) onPageChanged;

  @override
  State<ResultsView> createState() => _ResultsViewState();
}

class _ResultsViewState extends State<ResultsView> {
  late final List<PlutoColumn> _columns;
  PlutoGridStateManager? _stateManager;
  String? _selectedResultId;
  bool _isChangingPage = false;

  @override
  void initState() {
    super.initState();
    _selectedResultId = widget.selectedResultId;
    _columns = _buildColumns();
  }

  @override
  void didUpdateWidget(covariant ResultsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selectionChanged =
        oldWidget.selectedResultId != widget.selectedResultId;
    final rowsChanged = !_sameResultOrder(oldWidget.page, widget.page);
    _selectedResultId = widget.selectedResultId;

    final stateManager = _stateManager;
    if (stateManager == null) return;
    if (rowsChanged) {
      stateManager.removeAllRows(notify: false);
      stateManager.appendRows(_buildRows());
    } else if (selectionChanged) {
      stateManager.notifyListeners();
    }
  }

  @override
  void dispose() {
    _stateManager = null;
    super.dispose();
  }

  bool _sameResultOrder(ResultsPageViewModel left, ResultsPageViewModel right) {
    if (left.results.length != right.results.length) return false;
    for (var index = 0; index < left.results.length; index++) {
      if (left.results[index].record.id != right.results[index].record.id) {
        return false;
      }
    }
    return true;
  }

  List<PlutoColumn> _buildColumns() {
    return <PlutoColumn>[
      PlutoColumn(
        title: 'Filename',
        field: 'filename',
        type: PlutoColumnType.text(),
        width: 220,
        minWidth: 120,
        suppressedAutoSize: true,
        readOnly: true,
        enableEditingMode: false,
        enableColumnDrag: false,
        enableSorting: true,
        enableContextMenu: false,
        enableDropToResize: true,
        backgroundColor: const Color(0xFF321551),
        renderer: _renderFilenameCell,
      ),
      PlutoColumn(
        title: 'Type',
        field: 'type',
        type: PlutoColumnType.text(),
        width: 140,
        minWidth: 80,
        suppressedAutoSize: true,
        readOnly: true,
        enableEditingMode: false,
        enableColumnDrag: false,
        enableSorting: true,
        enableContextMenu: false,
        enableDropToResize: true,
        backgroundColor: const Color(0xFF321551),
        renderer: (context) => _renderCell(context, context.cell.value),
      ),
      PlutoColumn(
        title: 'Directory',
        field: 'directory',
        type: PlutoColumnType.text(),
        width: 320,
        minWidth: 160,
        readOnly: true,
        enableEditingMode: false,
        enableColumnDrag: false,
        enableSorting: true,
        enableContextMenu: false,
        enableDropToResize: true,
        backgroundColor: const Color(0xFF321551),
        renderer: (context) => _renderCell(context, context.cell.value),
      ),
      PlutoColumn(
        title: 'Size',
        field: 'size',
        type: PlutoColumnType.number(),
        width: 130,
        minWidth: 90,
        suppressedAutoSize: true,
        readOnly: true,
        enableEditingMode: false,
        enableColumnDrag: false,
        enableSorting: true,
        enableContextMenu: false,
        enableDropToResize: true,
        backgroundColor: const Color(0xFF321551),
        renderer: (context) => _renderCell(
          context,
          widget.formatter.formatSizeBytes(context.cell.value as int),
        ),
      ),
      PlutoColumn(
        title: 'Modified',
        field: 'modified',
        type: PlutoColumnType.number(),
        width: 190,
        minWidth: 130,
        suppressedAutoSize: true,
        readOnly: true,
        enableEditingMode: false,
        enableColumnDrag: false,
        enableSorting: true,
        enableContextMenu: false,
        enableDropToResize: true,
        backgroundColor: const Color(0xFF321551),
        renderer: (context) => _renderCell(
          context,
          widget.formatter.formatModifiedAt(context.cell.value as int),
        ),
      ),
    ];
  }

  Widget _renderFilenameCell(PlutoColumnRendererContext context) {
    final filename = context.cell.value?.toString() ?? '';
    final isDirectory = _resultForRow(context.row)?.record.isDirectory == true;
    final textColor = _textColorForRow(context.row);
    return Row(
      children: <Widget>[
        isDirectory
            ? Icon(
                Icons.folder_rounded,
                size: 18,
                color: FindoraColors.orangeSoft,
              )
            : FileIcon(filename, size: 18),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            filename,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: textColor, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _renderCell(PlutoColumnRendererContext context, Object? value) {
    return Text(
      value?.toString() ?? '',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: _textColorForRow(context.row), fontSize: 12),
    );
  }

  Color _textColorForRow(PlutoRow row) {
    return _resultIdForRow(row) == _selectedResultId
        ? FindoraColors.plum
        : FindoraColors.cream;
  }

  List<PlutoRow> _buildRows() {
    return widget.page.results
        .map(
          (result) => PlutoRow(
            key: ValueKey<String>(result.record.id),
            cells: <String, PlutoCell>{
              'filename': PlutoCell(value: result.record.name),
              'type': PlutoCell(value: result.record.fileType),
              'directory': PlutoCell(value: result.record.directoryPath),
              'size': PlutoCell(value: result.record.sizeBytes),
              'modified': PlutoCell(value: result.record.modifiedAtEpochMs),
            },
          ),
        )
        .toList();
  }

  String? _resultIdForRow(PlutoRow row) {
    final key = row.key;
    return key is ValueKey<String> ? key.value : null;
  }

  SearchResult? _resultForRow(PlutoRow row) {
    final id = _resultIdForRow(row);
    if (id == null) return null;
    for (final result in widget.page.results) {
      if (result.record.id == id) return result;
    }
    return null;
  }

  void _handleSelected(PlutoGridOnSelectedEvent event) {
    final row = event.row;
    if (row == null) return;
    final result = _resultForRow(row);
    if (result != null) widget.onSelectResult(result.record.id);
  }

  void _handleSorted(PlutoGridOnSortedEvent event) {
    final field = switch (event.column.field) {
      'filename' => ResultSortField.filename,
      'type' => ResultSortField.type,
      'directory' => ResultSortField.directory,
      'size' => ResultSortField.size,
      'modified' => ResultSortField.modified,
      _ => null,
    };
    if (field == null) return;
    widget.onSort(field, event.column.sort == PlutoColumnSort.descending);
  }

  void _handleDoubleTap(PlutoGridOnRowDoubleTapEvent event) {
    final result = _resultForRow(event.row);
    if (result != null) {
      widget.onSelectResult(result.record.id);
      unawaited(widget.onInvokeFileAction(FileAction.open, result));
    }
  }

  void _handleSecondaryTap(PlutoGridOnRowSecondaryTapEvent event) {
    final result = _resultForRow(event.row);
    if (result != null) {
      unawaited(_showContextMenu(context, result, event.offset));
    }
  }

  Future<void> _showContextMenu(
    BuildContext context,
    SearchResult result,
    Offset globalPosition,
  ) async {
    widget.onSelectResult(result.record.id);
    widget.focusNode.requestFocus();

    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final action = await showMenu<FileAction>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(globalPosition.dx, globalPosition.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: const <PopupMenuEntry<FileAction>>[
        PopupMenuItem<FileAction>(
          key: Key('context-action-open'),
          value: FileAction.open,
          child: Text('Open'),
        ),
        PopupMenuItem<FileAction>(
          key: Key('context-action-reveal'),
          value: FileAction.reveal,
          child: Text('Reveal'),
        ),
        PopupMenuItem<FileAction>(
          key: Key('context-action-copy-path'),
          value: FileAction.copyPath,
          child: Text('Copy path'),
        ),
      ],
    );
    if (action != null && mounted) {
      unawaited(widget.onInvokeFileAction(action, result));
    }
  }

  Future<void> _changePage(int pageIndex) async {
    if (_isChangingPage ||
        pageIndex < 0 ||
        pageIndex >= widget.page.pageCount ||
        pageIndex == widget.page.pageIndex) {
      return;
    }
    setState(() => _isChangingPage = true);
    try {
      await widget.onPageChanged(pageIndex);
    } finally {
      if (mounted) setState(() => _isChangingPage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      key: const Key('results-focus-region'),
      focusNode: widget.focusNode,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: PlutoGrid(
              key: const Key('results-grid'),
              columns: _columns,
              rows: _buildRows(),
              mode: widget.page.results.isEmpty
                  ? PlutoGridMode.normal
                  : PlutoGridMode.selectWithOneTap,
              onLoaded: (event) => _stateManager = event.stateManager,
              onSelected: _handleSelected,
              onSorted: _handleSorted,
              onRowDoubleTap: _handleDoubleTap,
              onRowSecondaryTap: _handleSecondaryTap,
              noRowsWidget: const Center(
                child: Text(
                  'No search results',
                  key: Key('results-summary'),
                  style: TextStyle(color: FindoraColors.muted),
                ),
              ),
              rowColorCallback: (context) =>
                  _resultIdForRow(context.row) == _selectedResultId
                  ? FindoraColors.orange
                  : const Color(0x993A1C60),
              configuration: const PlutoGridConfiguration(
                columnSize: PlutoGridColumnSizeConfig(
                  autoSizeMode: PlutoAutoSizeMode.equal,
                ),
                style: PlutoGridStyleConfig(
                  enableGridBorderShadow: false,
                  gridBackgroundColor: Color(0x00271345),
                  rowColor: Color(0x993A1C60),
                  activatedColor: FindoraColors.orange,
                  cellColorInReadOnlyState: Color(0x00271345),
                  gridBorderColor: FindoraColors.line,
                  borderColor: FindoraColors.line,
                  activatedBorderColor: FindoraColors.orange,
                  columnTextStyle: TextStyle(
                    color: FindoraColors.cream,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  cellTextStyle: TextStyle(
                    color: FindoraColors.cream,
                    fontSize: 12,
                  ),
                  columnHeight: ResultsView.rowExtent,
                  rowHeight: ResultsView.rowExtent,
                  defaultColumnTitlePadding: EdgeInsets.symmetric(
                    horizontal: 8,
                  ),
                  defaultCellPadding: EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            ),
          ),
          if (widget.page.pageCount > 1)
            ResultsPager(
              pageIndex: widget.page.pageIndex,
              pageCount: widget.page.pageCount,
              isChangingPage: _isChangingPage,
              onPageChanged: _changePage,
            ),
        ],
      ),
    );
  }
}
