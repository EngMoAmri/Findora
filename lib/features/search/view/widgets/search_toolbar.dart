import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:findora/features/search/view/app_controller.dart';

class SearchToolbar extends StatelessWidget {
  const SearchToolbar({
    required this.controller,
    required this.searchController,
    required this.searchFocusNode,
    super.key,
  });

  final AppController controller;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: _searchField(),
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
