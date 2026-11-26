import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/theme/findora_theme.dart';
import 'package:findora/features/search/view/app_controller.dart';

class FileCategoriesSettingsView extends ConsumerStatefulWidget {
  const FileCategoriesSettingsView({this.onBack, super.key});

  final VoidCallback? onBack;

  @override
  ConsumerState<FileCategoriesSettingsView> createState() =>
      _FileCategoriesSettingsViewState();
}

class _FileCategoriesSettingsViewState
    extends ConsumerState<FileCategoriesSettingsView> {
  final Map<String, TextEditingController> _nameControllers =
      <String, TextEditingController>{};
  final Map<String, TextEditingController> _extensionControllers =
      <String, TextEditingController>{};
  List<FileCategoryDefinition> _categories = const <FileCategoryDefinition>[];
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final controller in _nameControllers.values) {
      controller.dispose();
    }
    for (final controller in _extensionControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _sync(List<FileCategoryDefinition> categories) {
    if (_loaded) return;
    _categories = categories;
    for (final category in categories) {
      _nameControllers[category.key] = TextEditingController(
        text: category.name,
      );
      _extensionControllers[category.key] = TextEditingController(
        text: category.extensions.join(', '),
      );
    }
    _loaded = true;
  }

  void _addCategory() {
    final key = 'custom_${DateTime.now().microsecondsSinceEpoch}';
    setState(() {
      _categories = <FileCategoryDefinition>[
        ..._categories,
        FileCategoryDefinition(
          key: key,
          name: 'Custom',
          extensions: const ['file'],
        ),
      ];
      _nameControllers[key] = TextEditingController(text: 'Custom');
      _extensionControllers[key] = TextEditingController(text: 'file');
    });
  }

  void _removeCategory(String key) {
    if (_categories.length <= 1) return;
    _nameControllers.remove(key)?.dispose();
    _extensionControllers.remove(key)?.dispose();
    setState(() {
      _categories = _categories
          .where((category) => category.key != key)
          .toList();
    });
  }

  Future<void> _save() async {
    try {
      final categories = _categories
          .map((category) {
            final name = _nameControllers[category.key]!.text;
            final extensions = _extensionControllers[category.key]!.text.split(
              ',',
            );
            return FileCategoryDefinition(
              key: category.key,
              name: name,
              extensions: extensions,
            );
          })
          .toList(growable: false);
      setState(() => _saving = true);
      await ref
          .read(appControllerProvider.notifier)
          .updateFileCategories(categories);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('File categories saved.')));
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Invalid file category: $error')));
    }
  }

  void _restoreDefaults() {
    for (final controller in _nameControllers.values) {
      controller.dispose();
    }
    for (final controller in _extensionControllers.values) {
      controller.dispose();
    }
    _nameControllers.clear();
    _extensionControllers.clear();
    final defaults = defaultFileCategoryDefinitions;
    for (final category in defaults) {
      _nameControllers[category.key] = TextEditingController(
        text: category.name,
      );
      _extensionControllers[category.key] = TextEditingController(
        text: category.extensions.join(', '),
      );
    }
    setState(() {
      _loaded = true;
      _categories = List<FileCategoryDefinition>.from(defaults);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    if (!_loaded && !state.isInitializing) _sync(state.preferences.categories);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0x66271345),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FindoraColors.line, width: 1.2),
      ),
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextButton.icon(
            onPressed: widget.onBack,
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
            label: const Text('Back to search'),
          ),
          const Text(
            'File categories',
            style: TextStyle(
              color: FindoraColors.cream,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Define the extensions used by natural-language file categories. These changes do not require reindexing.',
            style: TextStyle(color: FindoraColors.muted),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: <Widget>[
                for (final category in _categories)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _nameControllers[category.key],
                            decoration: const InputDecoration(
                              labelText: 'Category name',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 4,
                          child: TextField(
                            controller: _extensionControllers[category.key],
                            decoration: const InputDecoration(
                              labelText: 'Extensions',
                              hintText: 'mp4, mov, mkv',
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove category',
                          onPressed: () => _removeCategory(category.key),
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: <Widget>[
                    OutlinedButton.icon(
                      onPressed: _addCategory,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add category'),
                    ),
                    const SizedBox(width: 10),
                    TextButton(
                      onPressed: _restoreDefaults,
                      child: const Text('Restore defaults'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save categories'),
            ),
          ),
        ],
      ),
    );
  }
}
