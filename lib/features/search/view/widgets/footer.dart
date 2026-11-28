import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/theme/findora_theme.dart';

class FindoraFooter extends StatelessWidget {
  const FindoraFooter({
    required this.state,
    required this.onReindex,
    super.key,
  });

  final FindoraState state;
  final VoidCallback onReindex;

  @override
  Widget build(BuildContext context) {
    final indexState = state.indexState;
    final searchState = state.searchState;
    final running = indexState.status == IndexStatus.running;
    final pageCount = (state.searchState.totalCount + 99) ~/ 100;
    final displayedPage = pageCount == 0 ? 0 : state.currentPageIndex + 1;

    final processing =
        state.isInitializing ||
        indexState.status == IndexStatus.running ||
        searchState.status == SearchStatus.waiting ||
        searchState.status == SearchStatus.searching;

    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (processing)
            _FooterProcessIndicator(
              initializing: state.isInitializing,
              indexing: indexState.status == IndexStatus.running,
              searching:
                  searchState.status == SearchStatus.waiting ||
                  searchState.status == SearchStatus.searching,
            ),
          Semantics(
            label:
                'Indexing progress, access failures, search summary, and pages',
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 9, 16, 12),
              decoration: const BoxDecoration(
                color: Color(0x66140A27),
                border: Border(top: BorderSide(color: FindoraColors.line)),
              ),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final compact = constraints.maxWidth < 900;
                  final content = <Widget>[
                    _FooterItem(
                      icon: running ? Icons.more_horiz : Icons.blur_on_rounded,
                      iconColor: FindoraColors.lavender,
                      child: Text(
                        running
                            ? 'Indexing: ${indexState.completedRoots} of ${indexState.totalRoots} locations · '
                                  '${_compactCount(indexState.recordsCreated)} files'
                            : '${_compactCount(state.fileRecordCount)} file records',
                        key: const Key('index-progress'),
                      ),
                    ),
                    const _FooterDivider(),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        _IndexSummary(indexState: indexState),
                        IconButton(
                          key: const Key('quick-reindex-control'),
                          tooltip: 'Reindex now',
                          onPressed: onReindex,
                          icon: const Icon(Icons.sync_rounded),
                          iconSize: 19,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                        ),
                      ],
                    ),
                    const _FooterDivider(),
                    _FooterItem(
                      icon: Icons.manage_search_rounded,
                      iconColor: FindoraColors.lavender,
                      child: Text(
                        _searchSummary(searchState),
                        key: const Key('search-summary'),
                      ),
                    ),
                    Text(
                      'Page $displayedPage of $pageCount',
                      key: const Key('page-summary'),
                      style: const TextStyle(fontSize: 0, height: 0),
                    ),
                  ];
                  return compact
                      ? Wrap(
                          spacing: 13,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: content,
                        )
                      : Row(
                          children: <Widget>[
                            Expanded(child: content.first),
                            ...content.skip(1),
                          ],
                        );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterProcessIndicator extends StatelessWidget {
  const _FooterProcessIndicator({
    required this.initializing,
    required this.indexing,
    required this.searching,
  });

  final bool initializing;
  final bool indexing;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    final label = initializing
        ? 'Loading Findora data'
        : indexing && searching
        ? 'Indexing and searching in progress'
        : indexing
        ? 'Indexing in progress'
        : 'Searching in progress';
    return Semantics(
      label: label,
      liveRegion: true,
      child: const SizedBox(
        width: double.infinity,
        height: 3,
        child: LinearProgressIndicator(
          backgroundColor: FindoraColors.panel,
          color: FindoraColors.orange,
          minHeight: 3,
        ),
      ),
    );
  }
}

class _IndexSummary extends StatelessWidget {
  const _IndexSummary({required this.indexState});

  final IndexState indexState;

  @override
  Widget build(BuildContext context) {
    final status = indexState.status;
    final icon = switch (status) {
      IndexStatus.running => Icons.sync_rounded,
      IndexStatus.failed => Icons.error_outline_rounded,
      IndexStatus.completedWithAccessFailures => Icons.warning_amber_rounded,
      IndexStatus.idle || IndexStatus.completed => Icons.check_circle,
    };
    final iconColor = switch (status) {
      IndexStatus.running || IndexStatus.failed => FindoraColors.orangeSoft,
      IndexStatus.completedWithAccessFailures => FindoraColors.orange,
      IndexStatus.idle || IndexStatus.completed => FindoraColors.green,
    };

    return Tooltip(
      message: 'Index status: ${_indexStatusLabel(status)}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 7),
          Text(
            _lastIndexTimeLabel(indexState.lastIndexedAtEpochMs),
            key: const Key('last-index-time'),
            style: const TextStyle(color: FindoraColors.muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _FooterItem extends StatelessWidget {
  const _FooterItem({
    required this.icon,
    required this.iconColor,
    required this.child,
  });

  final IconData icon;
  final Color iconColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(width: 7),
        DefaultTextStyle.merge(
          style: const TextStyle(color: FindoraColors.cream, fontSize: 10),
          child: child,
        ),
      ],
    );
  }
}

class _FooterDivider extends StatelessWidget {
  const _FooterDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      color: FindoraColors.line,
    );
  }
}

String _lastIndexTimeLabel(int? epochMs) {
  if (epochMs == null) return 'Last index: —';
  final date = DateTime.fromMillisecondsSinceEpoch(epochMs).toLocal();
  return 'Last index: ${DateFormat('M/d/yy h:mm a').format(date)}';
}

String _formatElapsed(int milliseconds) {
  if (milliseconds < 1000) return '$milliseconds ms';
  if (milliseconds < 60000) return '${milliseconds ~/ 1000} sec';
  if (milliseconds < 3600000) return '${milliseconds ~/ 60000} min';
  return '${milliseconds ~/ 3600000} hr';
}

String _compactCount(int count) {
  if (count < 1000) return '$count';
  if (count < 1000000) return '${(count / 1000).toStringAsFixed(0)}K';
  return '${(count / 1000000).toStringAsFixed(count < 10000000 ? 1 : 0)}M';
}

String _indexStatusLabel(IndexStatus status) => switch (status) {
  IndexStatus.idle => 'Idle',
  IndexStatus.running => 'Indexing',
  IndexStatus.completed => 'Completed',
  IndexStatus.completedWithAccessFailures => 'Completed with access failures',
  IndexStatus.failed => 'Failed',
};

String _searchSummary(SearchState state) {
  final duration = state.elapsedMs == null
      ? '—'
      : _formatElapsed(state.elapsedMs!);
  return 'Search: ${_compactCount(state.totalCount)} results in $duration';
}
