import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/features/search/view/app_controller.dart';
import 'package:findora/core/theme/findora_theme.dart';

class SearchToolbar extends StatelessWidget {
  const SearchToolbar({
    required this.state,
    required this.controller,
    required this.searchController,
    required this.searchFocusNode,
    super.key,
  });

  final FindoraState state;
  final AppController controller;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final compact = constraints.maxWidth < 780;
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: compact
              ? Column(
                  children: <Widget>[
                    _searchField(),
                    const SizedBox(height: 9),
                    _actions(expand: true),
                  ],
                )
              : Row(
                  children: <Widget>[
                    Expanded(child: _searchField()),
                    const SizedBox(width: 16),
                    _actions(),
                  ],
                ),
        );
      },
    );
  }

  Widget _searchField() {
    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.escape): _ClearSearchIntent(),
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
        child: Tooltip(
          message: 'Focus search (Ctrl+F). Press Escape to clear.',
          child: TextField(
            key: const Key('search-input'),
            controller: searchController,
            focusNode: searchFocusNode,
            onChanged: controller.setQuery,
            decoration: InputDecoration(
              hintText: 'Search files',
              prefixIcon: const Icon(Icons.search, size: 31),
            ),
          ),
        ),
      ),
    );
  }

  Widget _actions({bool expand = false}) {
    final actionWidth = expand ? null : 162.0;
    return Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: <Widget>[
        Tooltip(
          message: 'Select locations (Ctrl+O)',
          child: SizedBox(
            width: actionWidth,
            child: ElevatedButton.icon(
              key: const Key('select-location-control'),
              onPressed: controller.selectLocations,
              icon: const Icon(Icons.folder_open_rounded),
              label: const Text(
                'Select locations',
                textAlign: TextAlign.center,
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: FindoraColors.orange,
                foregroundColor: FindoraColors.plum,
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Tooltip(
          message: 'Reindex selected locations (Ctrl+R)',
          child: SizedBox(
            width: actionWidth,
            child: OutlinedButton.icon(
              key: const Key('reindex-control'),
              onPressed: controller.reindex,
              icon: const Icon(Icons.sync_rounded, size: 29),
              label: const Text('Reindex', textAlign: TextAlign.center),
              style: OutlinedButton.styleFrom(
                foregroundColor: FindoraColors.cream,
                backgroundColor: FindoraColors.panel,
                side: const BorderSide(color: FindoraColors.line),
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 17),
        _IndexStatus(state: state),
      ],
    );
  }
}

class _IndexStatus extends StatelessWidget {
  const _IndexStatus({required this.state});

  final FindoraState state;

  @override
  Widget build(BuildContext context) {
    final duration = state.indexState.elapsedMs;
    final running = state.indexState.status == IndexStatus.running;
    return Container(
      constraints: const BoxConstraints(minWidth: 144),
      padding: const EdgeInsets.only(left: 16),
      decoration: const BoxDecoration(
        border: Border(
          left: BorderSide(color: FindoraColors.lavender, width: 2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            running ? Icons.sync_rounded : Icons.check_circle,
            color: running ? FindoraColors.orangeSoft : FindoraColors.green,
            size: 25,
          ),
          const SizedBox(width: 9),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                _indexStatusLabel(state.indexState.status),
                style: TextStyle(
                  color: running
                      ? FindoraColors.orangeSoft
                      : FindoraColors.green,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Index: ${_indexStatusLabel(state.indexState.status)}',
                style: const TextStyle(fontSize: 0, height: 0),
              ),
              Text(
                duration == null ? 'Last index: —' : 'Last index: $duration ms',
                key: const Key('last-index-duration'),
                style: const TextStyle(
                  color: FindoraColors.muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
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

class _ClearSearchIntent extends Intent {
  const _ClearSearchIntent();
}
