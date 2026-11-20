import 'package:flutter/material.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/theme/findora_theme.dart';

class FindoraFooter extends StatelessWidget {
  const FindoraFooter({required this.state, super.key});

  final FindoraState state;

  @override
  Widget build(BuildContext context) {
    final indexState = state.indexState;
    final searchState = state.searchState;
    final running = indexState.status == IndexStatus.running;
    final pageCount = (state.orderedResults.length + 99) ~/ 100;
    final displayedPage = pageCount == 0 ? 0 : state.currentPageIndex + 1;

    return Semantics(
      label: 'Indexing progress, access failures, search summary, and pages',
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
                            '${indexState.entriesExamined} entries · ${indexState.recordsCreated} files'
                      : '${indexState.entriesExamined} entries examined · ${state.fileRecordCount} file records',
                  key: const Key('index-progress'),
                ),
              ),
              if (indexState.accessFailures.isNotEmpty) ...[
                const _FooterDivider(),
                _FooterItem(
                  icon: Icons.warning_amber_rounded,
                  iconColor: FindoraColors.orange,
                  child: Text(
                    'Access failures: ${indexState.accessFailures.length}',
                  ),
                ),
              ],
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
          style: const TextStyle(color: FindoraColors.cream, fontSize: 12),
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

String _searchSummary(SearchState state) {
  final duration = state.elapsedMs == null ? '—' : '${state.elapsedMs} ms';
  return 'Search: ${state.totalCount} results in $duration';
}
