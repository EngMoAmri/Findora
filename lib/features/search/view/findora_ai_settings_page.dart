import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/theme/findora_theme.dart';
import 'package:findora/features/search/view/app_controller.dart';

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
  bool _loaded = false;
  bool _saving = false;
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
    super.dispose();
  }

  void _syncFromPreferences(FindoraState state) {
    if (_loaded || state.isInitializing) return;
    _apiKeyController.text = state.preferences.cloudApiKey;
    _baseUrlController.text = state.preferences.cloudBaseUrl;
    _modelController.text = state.preferences.cloudModel;
    _loaded = true;
  }

  Future<void> _save() async {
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
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('AI settings saved.')));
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
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save AI settings'),
            ),
          ),
        ],
      ),
    );
  }
}
