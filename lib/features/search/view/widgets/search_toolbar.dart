import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:findora/features/search/view/app_controller.dart';

class SearchToolbar extends StatelessWidget {
  const SearchToolbar({
    required this.controller,
    required this.searchController,
    required this.searchFocusNode,
    required this.naturalLanguageEnabled,
    required this.onNaturalLanguageChanged,
    super.key,
  });

  final AppController controller;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final bool naturalLanguageEnabled;
  final ValueChanged<bool> onNaturalLanguageChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Row(
        children: <Widget>[
          Expanded(child: _searchField()),
          if (naturalLanguageEnabled) ...<Widget>[
            const SizedBox(width: 12),
            FilledButton.icon(
              key: const Key('submit-natural-language-search'),
              onPressed: controller.submitSearch,
              icon: const Icon(Icons.search_rounded, size: 18),
              label: const Text('Search'),
            ),
          ],
          const SizedBox(width: 12),
          Tooltip(
            message: 'Interpret searches with the selected local AI model',
            child: FilterChip(
              key: const Key('natural-language-search-toggle'),
              selected: naturalLanguageEnabled,
              label: const Text('Natural language'),
              avatar: const Icon(Icons.auto_awesome_rounded, size: 18),
              onSelected: onNaturalLanguageChanged,
            ),
          ),
        ],
      ),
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
            onChanged: naturalLanguageEnabled
                ? controller.setQueryDraft
                : controller.setQuery,
            decoration: const InputDecoration(
              hintText: 'Search files',
              prefixIcon: Icon(Icons.search, size: 31),
            ),
          ),
        ),
      ),
    );
  }
}

class _ClearSearchIntent extends Intent {
  const _ClearSearchIntent();
}
