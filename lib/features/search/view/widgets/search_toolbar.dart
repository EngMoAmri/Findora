import 'package:material_ui/material_ui.dart';

import 'package:findora/features/search/view/app_controller.dart';

class SearchToolbar extends StatelessWidget {
  const SearchToolbar({
    required this.controller,
    required this.searchController,
    required this.searchFocusNode,
    required this.naturalLanguageEnabled,
    super.key,
  });

  final AppController controller;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final bool naturalLanguageEnabled;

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
        ],
      ),
    );
  }

  Widget _searchField() {
    return TextField(
      key: const Key('search-input'),
      controller: searchController,
      focusNode: searchFocusNode,
      onChanged: naturalLanguageEnabled
          ? controller.setQueryDraft
          : controller.setQuery,
      onSubmitted: naturalLanguageEnabled
          ? (_) => controller.submitSearch()
          : null,
      decoration: const InputDecoration(
        hintText: 'Search files',
        prefixIcon: Icon(Icons.search, size: 31),
      ),
    );
  }
}
