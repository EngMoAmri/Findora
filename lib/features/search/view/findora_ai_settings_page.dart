import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/theme/findora_theme.dart';
import 'package:findora/features/search/view/app_controller.dart';

/// Configures the natural-language provider and the file categories it uses.
class CloudAiSettingsView extends ConsumerStatefulWidget {
  const CloudAiSettingsView({this.onBack, super.key});

  final VoidCallback? onBack;

  @override
  ConsumerState<CloudAiSettingsView> createState() =>
      _CloudAiSettingsViewState();
}

class _CloudAiSettingsViewState extends ConsumerState<CloudAiSettingsView> {
  late final TextEditingController _apiKeyController;
  late final TextEditingController _baseUrlController;
  late final TextEditingController _modelController;
  final Map<String, TextEditingController> _nameControllers =
      <String, TextEditingController>{};
  final Map<String, TextEditingController> _extensionControllers =
      <String, TextEditingController>{};
  List<FileCategoryDefinition> _categories = const <FileCategoryDefinition>[];
  bool _loaded = false;
  bool _saving = false;
  bool _savingCategories = false;
  bool _obscureApiKey = true;

  @override
  void initState() {
    super.initState();
    _apiKeyController = TextEditingController();
    _baseUrlController = TextEditingController();
    _modelController = TextEditingController();
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _baseUrlController.dispose();
    _modelController.dispose();
    _disposeCategoryControllers();
    super.dispose();
  }

  void _disposeCategoryControllers() {
    for (final controller in _nameControllers.values) {
      controller.dispose();
    }
    for (final controller in _extensionControllers.values) {
      controller.dispose();
    }
    _nameControllers.clear();
    _extensionControllers.clear();
  }

  void _syncFromPreferences(FindoraState state) {
    if (_loaded || state.isInitializing) return;
    _apiKeyController.text = state.preferences.cloudApiKey;
    _baseUrlController.text = state.preferences.cloudBaseUrl;
    _modelController.text = state.preferences.cloudModel;
    _categories = state.preferences.categories;
    for (final category in _categories) {
      _nameControllers[category.key] = TextEditingController(
        text: category.name,
      );
      _extensionControllers[category.key] = TextEditingController(
        text: category.extensions.join(', '),
      );
    }
    _loaded = true;
  }

  Future<void> _saveAiSettings() async {
    final apiKey = _apiKeyController.text.trim();
    final baseUrl = _baseUrlController.text.trim();
    final model = _modelController.text.trim();
    if (baseUrl.isEmpty || model.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Base URL and model are required.')),
      );
      return;
    }

    setState(() => _saving = true);
    await ref
        .read(appControllerProvider.notifier)
        .updateCloudAiSettings(apiKey: apiKey, baseUrl: baseUrl, model: model);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('AI settings saved.')));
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
          .toList(growable: false);
    });
  }

  Future<void> _saveCategories() async {
    try {
      final categories = _categories
          .map(
            (category) => FileCategoryDefinition(
              key: category.key,
              name: _nameControllers[category.key]!.text,
              extensions: _extensionControllers[category.key]!.text.split(','),
            ),
          )
          .toList(growable: false);
      setState(() => _savingCategories = true);
      await ref
          .read(appControllerProvider.notifier)
          .updateFileCategories(categories);
      if (!mounted) return;
      setState(() => _savingCategories = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('File categories saved.')));
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _savingCategories = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Invalid file category: $error')));
    }
  }

  void _restoreCategoryDefaults() {
    _disposeCategoryControllers();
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
    _syncFromPreferences(state);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0x66271345),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FindoraColors.line, width: 1.2),
      ),
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      child: ListView(
        children: <Widget>[
          TextButton.icon(
            onPressed: widget.onBack,
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
            label: const Text('Back to search'),
          ),
          const Text(
            'AI settings',
            style: TextStyle(
              color: FindoraColors.cream,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Configure the OpenAI-compatible provider used for natural-language search.',
            style: TextStyle(color: FindoraColors.muted),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _apiKeyController,
            obscureText: _obscureApiKey,
            decoration: InputDecoration(
              labelText: 'API key',
              hintText: 'sk-…',
              prefixIcon: const Icon(Icons.key_rounded),
              suffixIcon: IconButton(
                tooltip: _obscureApiKey ? 'Show API key' : 'Hide API key',
                onPressed: () =>
                    setState(() => _obscureApiKey = !_obscureApiKey),
                icon: Icon(
                  _obscureApiKey
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _baseUrlController,
            decoration: const InputDecoration(
              labelText: 'API base URL',
              hintText: 'https://api.openai.com/v1',
              prefixIcon: Icon(Icons.link_rounded),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _modelController,
            decoration: const InputDecoration(
              labelText: 'Model',
              hintText: 'gpt-4o-mini',
              prefixIcon: Icon(Icons.smart_toy_rounded),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'The API key is stored in Findora preferences on this device. Use a provider credential with only the access required for this feature.',
            style: TextStyle(color: FindoraColors.muted),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _saving ? null : _saveAiSettings,
              child: Text(_saving ? 'Saving…' : 'Save AI settings'),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 22),
            child: Divider(color: FindoraColors.line),
          ),
          const Text(
            'File categories',
            style: TextStyle(
              color: FindoraColors.cream,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Define the extensions used by natural-language file categories. These changes do not require reindexing.',
            style: TextStyle(color: FindoraColors.muted),
          ),
          const SizedBox(height: 16),
          for (final category in _categories)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: TextField(
                      key: ValueKey<String>('category-name-${category.key}'),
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
                      key: ValueKey<String>(
                        'category-extensions-${category.key}',
                      ),
                      controller: _extensionControllers[category.key],
                      decoration: const InputDecoration(
                        labelText: 'Extensions',
                        hintText: 'mp4, mov, mkv',
                      ),
                    ),
                  ),
                  IconButton(
                    key: ValueKey<String>('remove-category-${category.key}'),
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
                key: const Key('add-file-category-control'),
                onPressed: _addCategory,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add category'),
              ),
              const SizedBox(width: 10),
              TextButton(
                onPressed: _restoreCategoryDefaults,
                child: const Text('Restore defaults'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              key: const Key('save-file-categories-control'),
              onPressed: _savingCategories ? null : _saveCategories,
              child: Text(_savingCategories ? 'Saving…' : 'Save categories'),
            ),
          ),
        ],
      ),
    );
  }
}
