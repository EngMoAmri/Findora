import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/domain_models.dart';
import '../features/results/result_value_formatter.dart';
import '../features/results/results_view.dart';
import 'app_controller.dart';
import 'providers.dart';

/// The compact desktop shell around Findora's search and indexing state.
///
/// The result table and its controls are intentionally composed separately.
/// This shell owns the single header search field and renders session state
/// that must remain visible regardless of which result page is shown.
class FindoraWindowShell extends ConsumerStatefulWidget {
  const FindoraWindowShell({super.key});

  @override
  ConsumerState<FindoraWindowShell> createState() => _FindoraWindowShellState();
}

class _FindoraWindowShellState extends ConsumerState<FindoraWindowShell> {
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  late final FocusNode _resultsFocusNode;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode(debugLabel: 'findora-search');
    _resultsFocusNode = FocusNode(debugLabel: 'findora-results');
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _resultsFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<FindoraState>(appControllerProvider, (previous, next) {
      if (next.query == _searchController.text) return;
      _searchController.value = TextEditingValue(
        text: next.query,
        selection: TextSelection.collapsed(offset: next.query.length),
      );
    });

    final state = ref.watch(appControllerProvider);
    final controller = ref.read(appControllerProvider.notifier);
    final formatter = ResultValueFormatter(ref.watch(launchLocaleProvider));

    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.keyF, control: true):
            _FocusSearchIntent(),
        SingleActivator(LogicalKeyboardKey.keyO, control: true):
            _SelectLocationIntent(),
        SingleActivator(LogicalKeyboardKey.keyR, control: true):
            _ReindexIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _FocusSearchIntent: CallbackAction<_FocusSearchIntent>(
            onInvoke: (_) {
              _searchFocusNode.requestFocus();
              return null;
            },
          ),
          _SelectLocationIntent: CallbackAction<_SelectLocationIntent>(
            onInvoke: (_) {
              unawaited(controller.selectLocations());
              return null;
            },
          ),
          _ReindexIntent: CallbackAction<_ReindexIntent>(
            onInvoke: (_) {
              unawaited(controller.reindex());
              return null;
            },
          ),
        },
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: <Widget>[
                _SearchHeader(
                  state: state,
                  controller: controller,
                  searchController: _searchController,
                  searchFocusNode: _searchFocusNode,
                ),
                const Divider(height: 1),
                Expanded(
                  child: _ContentArea(
                    state: state,
                    formatter: formatter,
                    page: controller.selectedPage,
                    resultsFocusNode: _resultsFocusNode,
                    onSelectPage: controller.selectPage,
                    onSelectResult: controller.selectResult,
                    onInvokeFileAction: controller.invokeFileAction,
                  ),
                ),
                const Divider(height: 1),
                _StatusFooter(state: state),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchHeader extends StatelessWidget {
  const _SearchHeader({
    required this.state,
    required this.controller,
    required this.searchController,
    required this.searchFocusNode,
  });

  final FindoraState state;
  final AppController controller;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;

  @override
  Widget build(BuildContext context) {
    final duration = state.indexState.elapsedMs;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Shortcuts(
              shortcuts: const <ShortcutActivator, Intent>{
                SingleActivator(LogicalKeyboardKey.escape):
                    _ClearSearchIntent(),
              },
              child: Actions(
                actions: <Type, Action<Intent>>{
                  _ClearSearchIntent: CallbackAction<_ClearSearchIntent>(
                    onInvoke: (_) {
                      controller.setQuery('');
                      return null;
                    },
                  ),
                },
                child: TextField(
                  key: const Key('search-input'),
                  controller: searchController,
                  focusNode: searchFocusNode,
                  onChanged: controller.setQuery,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                    labelText: 'Search files',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            key: const Key('select-location-control'),
            tooltip: 'Select location',
            onPressed: controller.selectLocations,
            icon: const Icon(Icons.folder_open_outlined),
          ),
          IconButton(
            key: const Key('reindex-control'),
            tooltip: 'Reindex selected locations',
            onPressed: controller.reindex,
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 12),
          Semantics(
            label: 'Index status and most recently completed duration',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Index: ${_indexStatusLabel(state.indexState.status)}'),
                Text(
                  duration == null
                      ? 'Last index: —'
                      : 'Last index: $duration ms',
                  key: const Key('last-index-duration'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContentArea extends StatelessWidget {
  const _ContentArea({
    required this.state,
    required this.formatter,
    required this.page,
    required this.resultsFocusNode,
    required this.onSelectPage,
    required this.onSelectResult,
    required this.onInvokeFileAction,
  });

  final FindoraState state;
  final ResultValueFormatter formatter;
  final ResultsPageViewModel page;
  final FocusNode resultsFocusNode;
  final ValueChanged<int> onSelectPage;
  final ValueChanged<String> onSelectResult;
  final Future<void> Function(FileAction action, SearchResult result)
  onInvokeFileAction;

  @override
  Widget build(BuildContext context) {
    final notice =
        state.locationError ??
        state.searchState.warning ??
        state.searchState.error ??
        _actionError(state.lastActionResult);
    if (notice != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Align(
          alignment: Alignment.topLeft,
          child: Text(notice, key: const Key('application-notice')),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: state.orderedResults.isEmpty
          ? const Align(
              alignment: Alignment.topLeft,
              child: Text('No search results', key: Key('results-summary')),
            )
          : ResultsView(
              page: page,
              formatter: formatter,
              selectedResultId: state.selectedResultId,
              focusNode: resultsFocusNode,
              onSelectPage: onSelectPage,
              onSelectResult: onSelectResult,
              onInvokeFileAction: onInvokeFileAction,
            ),
    );
  }
}

class _StatusFooter extends StatelessWidget {
  const _StatusFooter({required this.state});

  final FindoraState state;

  @override
  Widget build(BuildContext context) {
    final indexState = state.indexState;
    final searchState = state.searchState;
    final pageCount = (state.orderedResults.length + 99) ~/ 100;
    final displayedPage = pageCount == 0 ? 0 : state.currentPageIndex + 1;

    return Semantics(
      label: 'Indexing progress, access failures, search summary, and pages',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (indexState.status == IndexStatus.running)
              Text(
                'Indexing: ${indexState.completedRoots} of '
                '${indexState.totalRoots} locations '
                '(${indexState.entriesExamined} entries, '
                '${indexState.recordsCreated} files)',
                key: const Key('index-progress'),
              ),
            if (indexState.accessFailures.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              const Text('Access failures:'),
              for (final failure in indexState.accessFailures)
                Text(
                  failure.path,
                  key: ValueKey<String>('access-failure-${failure.path}'),
                ),
            ],
            const SizedBox(height: 6),
            Text(_searchSummary(searchState), key: const Key('search-summary')),
            Text(
              'Page $displayedPage of $pageCount',
              key: const Key('page-summary'),
            ),
          ],
        ),
      ),
    );
  }
}

String _indexStatusLabel(IndexStatus status) => switch (status) {
  IndexStatus.idle => 'Idle',
  IndexStatus.running => 'Indexing',
  IndexStatus.completed => 'Completed',
  IndexStatus.completedWithAccessFailures => 'Completed with access failures',
  IndexStatus.failed => 'Failed',
};

String _searchSummary(SearchState state) {
  final duration = state.elapsedMs == null ? '—' : '${state.elapsedMs} ms';
  return 'Search: ${state.totalCount} results in $duration';
}

String? _actionError(ActionResult? actionResult) {
  if (actionResult == null) return null;
  return '${actionResult.action.name} failed for ${actionResult.absolutePath}: '
      '${actionResult.message ?? 'Unknown error'}';
}

class _FocusSearchIntent extends Intent {
  const _FocusSearchIntent();
}

class _SelectLocationIntent extends Intent {
  const _SelectLocationIntent();
}

class _ReindexIntent extends Intent {
  const _ReindexIntent();
}

class _ClearSearchIntent extends Intent {
  const _ClearSearchIntent();
}
