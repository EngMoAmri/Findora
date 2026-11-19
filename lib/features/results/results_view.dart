import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/domain_models.dart';
import 'result_value_formatter.dart';

/// A fixed-header, virtualized table for the results assigned to one page.
///
/// The controller supplies a [ResultsPageViewModel] containing only the
/// selected page. Keeping the complete ordered collection outside this widget
/// prevents a page from accidentally rendering records assigned to another
/// page. [ListView.builder] creates the visible row widgets and keeps only a
/// small, bounded scroll buffer.
class ResultsView extends StatefulWidget {
  const ResultsView({
    required this.page,
    required this.formatter,
    required this.selectedResultId,
    required this.focusNode,
    required this.onSelectPage,
    required this.onSelectResult,
    required this.onInvokeFileAction,
    super.key,
  });

  /// Enough space for roughly five result rows beyond the visible viewport.
  static const double cacheExtent = 240;
  static const double rowExtent = 48;

  final ResultsPageViewModel page;
  final ResultValueFormatter formatter;
  final String? selectedResultId;
  final FocusNode focusNode;
  final ValueChanged<int> onSelectPage;
  final ValueChanged<String> onSelectResult;
  final Future<void> Function(FileAction action, SearchResult result)
  onInvokeFileAction;

  @override
  State<ResultsView> createState() => _ResultsViewState();
}

class _ResultsViewState extends State<ResultsView> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void didUpdateWidget(covariant ResultsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedResultId != oldWidget.selectedResultId) {
      _keepSelectedRowVisible();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _keepSelectedRowVisible() {
    final selectedResultId = widget.selectedResultId;
    if (selectedResultId == null) return;
    final resultIndex = widget.page.results.indexWhere(
      (result) => result.record.id == selectedResultId,
    );
    if (resultIndex < 0) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final offset = (resultIndex * ResultsView.rowExtent)
          .clamp(0.0, _scrollController.position.maxScrollExtent)
          .toDouble();
      _scrollController.animateTo(
        offset,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
      );
    });
  }

  void _selectRelativeResult(int direction) {
    final results = widget.page.results;
    if (results.isEmpty) return;

    final currentIndex = results.indexWhere(
      (result) => result.record.id == widget.selectedResultId,
    );
    final selectedIndex = currentIndex < 0
        ? (direction > 0 ? 0 : results.length - 1)
        : (currentIndex + direction).clamp(0, results.length - 1).toInt();
    final selectedResult = results[selectedIndex];
    if (selectedResult.record.id != widget.selectedResultId) {
      widget.onSelectResult(selectedResult.record.id);
    }
  }

  void _openSelectedResult() {
    final selectedResultId = widget.selectedResultId;
    if (selectedResultId == null) return;
    for (final result in widget.page.results) {
      if (result.record.id == selectedResultId) {
        unawaited(widget.onInvokeFileAction(FileAction.open, result));
        return;
      }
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

  @override
  Widget build(BuildContext context) {
    return FocusableActionDetector(
      key: const Key('results-focus-region'),
      focusNode: widget.focusNode,
      descendantsAreFocusable: false,
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.arrowDown):
            _SelectNextResultIntent(),
        SingleActivator(LogicalKeyboardKey.arrowUp):
            _SelectPreviousResultIntent(),
        SingleActivator(LogicalKeyboardKey.enter): _OpenSelectedResultIntent(),
      },
      actions: <Type, Action<Intent>>{
        _SelectNextResultIntent: CallbackAction<_SelectNextResultIntent>(
          onInvoke: (_) {
            _selectRelativeResult(1);
            return null;
          },
        ),
        _SelectPreviousResultIntent:
            CallbackAction<_SelectPreviousResultIntent>(
              onInvoke: (_) {
                _selectRelativeResult(-1);
                return null;
              },
            ),
        _OpenSelectedResultIntent: CallbackAction<_OpenSelectedResultIntent>(
          onInvoke: (_) {
            _openSelectedResult();
            return null;
          },
        ),
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const _ResultTableHeader(),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              key: const Key('results-list'),
              controller: _scrollController,
              cacheExtent: ResultsView.cacheExtent,
              itemCount: widget.page.results.length,
              itemExtent: ResultsView.rowExtent,
              itemBuilder: (BuildContext context, int index) {
                final result = widget.page.results[index];
                return _ResultTableRow(
                  key: ValueKey<String>('result-row-${result.record.id}'),
                  result: result,
                  formatter: widget.formatter,
                  selected: result.record.id == widget.selectedResultId,
                  onSelect: () {
                    widget.onSelectResult(result.record.id);
                    widget.focusNode.requestFocus();
                  },
                  onOpen: () {
                    widget.onSelectResult(result.record.id);
                    unawaited(
                      widget.onInvokeFileAction(FileAction.open, result),
                    );
                  },
                  onShowContextMenu: (Offset position) {
                    unawaited(_showContextMenu(context, result, position));
                  },
                );
              },
            ),
          ),
          const Divider(height: 1),
          _ResultPageControls(
            page: widget.page,
            onSelectPage: widget.onSelectPage,
          ),
        ],
      ),
    );
  }
}

class _ResultTableHeader extends StatelessWidget {
  const _ResultTableHeader();

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.labelLarge;
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      height: ResultsView.rowExtent,
      alignment: Alignment.centerLeft,
      child: _ResultTableCells(
        filename: Text('Filename', style: labelStyle),
        type: Text('Type', style: labelStyle),
        directory: Text('Directory', style: labelStyle),
        size: Text('Size', style: labelStyle),
        modified: Text('Modified', style: labelStyle),
      ),
    );
  }
}

class _ResultTableRow extends StatelessWidget {
  const _ResultTableRow({
    required this.result,
    required this.formatter,
    required this.selected,
    required this.onSelect,
    required this.onOpen,
    required this.onShowContextMenu,
    super.key,
  });

  final SearchResult result;
  final ResultValueFormatter formatter;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onOpen;
  final ValueChanged<Offset> onShowContextMenu;

  @override
  Widget build(BuildContext context) {
    final record = result.record;
    final selectedColor = Theme.of(context).colorScheme.secondaryContainer;
    return Semantics(
      label: '${record.name}, ${record.fileType}, ${record.directoryPath}',
      selected: selected,
      child: Material(
        color: selected ? selectedColor : Colors.transparent,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onSelect,
          onDoubleTap: onOpen,
          onSecondaryTapDown: (details) =>
              onShowContextMenu(details.globalPosition),
          child: _ResultTableCells(
            filename: _ResultText(record.name),
            type: _ResultText(record.fileType),
            directory: _ResultText(record.directoryPath),
            size: _ResultText(formatter.formatSizeBytes(record.sizeBytes)),
            modified: _ResultText(
              formatter.formatModifiedAt(record.modifiedAtEpochMs),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultTableCells extends StatelessWidget {
  const _ResultTableCells({
    required this.filename,
    required this.type,
    required this.directory,
    required this.size,
    required this.modified,
  });

  final Widget filename;
  final Widget type;
  final Widget directory;
  final Widget size;
  final Widget modified;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        _ResultCell(flex: 3, child: filename),
        _ResultCell(flex: 2, child: type),
        _ResultCell(flex: 4, child: directory),
        _ResultCell(flex: 2, child: size),
        _ResultCell(flex: 3, child: modified),
      ],
    );
  }
}

class _ResultCell extends StatelessWidget {
  const _ResultCell({required this.flex, required this.child});

  final int flex;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: child,
      ),
    );
  }
}

class _ResultText extends StatelessWidget {
  const _ResultText(this.value);

  final String value;

  @override
  Widget build(BuildContext context) {
    return Text(value, maxLines: 1, overflow: TextOverflow.ellipsis);
  }
}

class _ResultPageControls extends StatelessWidget {
  const _ResultPageControls({required this.page, required this.onSelectPage});

  final ResultsPageViewModel page;
  final ValueChanged<int> onSelectPage;

  @override
  Widget build(BuildContext context) {
    final canGoToPreviousPage = page.pageIndex > 0;
    final canGoToNextPage = page.pageIndex + 1 < page.pageCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          if (canGoToPreviousPage)
            IconButton(
              key: const Key('previous-page-control'),
              tooltip: 'Previous page',
              onPressed: () => onSelectPage(page.pageIndex - 1),
              icon: const Icon(Icons.chevron_left),
            ),
          Semantics(
            label: 'Select results page',
            child: DropdownButton<int>(
              key: const Key('direct-page-control'),
              value: page.pageIndex,
              items: List<DropdownMenuItem<int>>.generate(
                page.pageCount,
                (int index) => DropdownMenuItem<int>(
                  value: index,
                  child: Text('Page ${index + 1}'),
                ),
              ),
              onChanged: (int? pageIndex) {
                if (pageIndex != null) onSelectPage(pageIndex);
              },
            ),
          ),
          if (canGoToNextPage)
            IconButton(
              key: const Key('next-page-control'),
              tooltip: 'Next page',
              onPressed: () => onSelectPage(page.pageIndex + 1),
              icon: const Icon(Icons.chevron_right),
            ),
        ],
      ),
    );
  }
}

class _SelectNextResultIntent extends Intent {
  const _SelectNextResultIntent();
}

class _SelectPreviousResultIntent extends Intent {
  const _SelectPreviousResultIntent();
}

class _OpenSelectedResultIntent extends Intent {
  const _OpenSelectedResultIntent();
}
