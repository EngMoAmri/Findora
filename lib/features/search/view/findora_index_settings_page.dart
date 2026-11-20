import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/features/locations/view/findora_locations_page.dart';
import 'package:findora/features/search/view/findora_failures_page.dart';
import 'package:findora/core/theme/findora_theme.dart';
import 'package:findora/features/search/view/app_controller.dart';
import 'package:findora/features/search/view/widgets/footer.dart';
import 'package:findora/features/search/view/widgets/header.dart';

/// Allows users to reduce indexing work by excluding known generated content.
class FindoraIndexSettingsPage extends ConsumerStatefulWidget {
  const FindoraIndexSettingsPage({super.key});

  @override
  ConsumerState<FindoraIndexSettingsPage> createState() =>
      _FindoraIndexSettingsPageState();
}

class _FindoraIndexSettingsPageState
    extends ConsumerState<FindoraIndexSettingsPage> {
  late final TextEditingController _directoriesController;
  late final TextEditingController _extensionsController;
  bool _skipHiddenFiles = true;
  bool _skipHiddenDirectories = true;
  bool _hasLoadedSettings = false;
  bool _dirty = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _directoriesController = TextEditingController();
    _extensionsController = TextEditingController();
  }

  @override
  void dispose() {
    _directoriesController.dispose();
    _extensionsController.dispose();
    super.dispose();
  }

  void _syncFromSettings(IndexSettings settings) {
    if (_dirty) return;
    _directoriesController.text = settings.excludedDirectoryNames.join(', ');
    _extensionsController.text = settings.excludedFileExtensions.join(', ');
    _skipHiddenFiles = settings.skipHiddenFiles;
    _skipHiddenDirectories = settings.skipHiddenDirectories;
    _hasLoadedSettings = true;
  }

  Future<void> _save() async {
    final settings = IndexSettings(
      skipHiddenFiles: _skipHiddenFiles,
      skipHiddenDirectories: _skipHiddenDirectories,
      excludedDirectoryNames: _splitValues(_directoriesController.text),
      excludedFileExtensions: _splitValues(_extensionsController.text),
    );
    setState(() => _saving = true);
    await ref
        .read(appControllerProvider.notifier)
        .updateIndexSettings(settings);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _dirty = false;
      _hasLoadedSettings = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Index settings saved. Reindexing started.'),
      ),
    );
  }

  void _restoreDefaults() {
    final defaults = IndexSettings();
    setState(() {
      _directoriesController.text = defaults.excludedDirectoryNames.join(', ');
      _extensionsController.text = defaults.excludedFileExtensions.join(', ');
      _skipHiddenFiles = defaults.skipHiddenFiles;
      _skipHiddenDirectories = defaults.skipHiddenDirectories;
      _dirty = true;
      _hasLoadedSettings = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final controller = ref.read(appControllerProvider.notifier);
    if (!_hasLoadedSettings && !state.isInitializing) {
      _syncFromSettings(state.indexSettings);
    }

    return Scaffold(
      body: SafeArea(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[Color(0xFF25103F), Color(0xFF150A29)],
            ),
          ),
          child: Column(
            children: <Widget>[
              FindoraHeader(
                selectedSection: FindoraHeaderSection.tools,
                onFilePressed: () => Navigator.of(context).pop(),
                onLocationsPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FindoraLocationsPage(),
                    ),
                  );
                },
                onFailuresPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FindoraFailuresPage(),
                    ),
                  );
                },
                onIndexSettingsPressed: () {},
                onReindexPressed: controller.reindex,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
                  child: _SettingsContent(
                    directoriesController: _directoriesController,
                    extensionsController: _extensionsController,
                    skipHiddenFiles: _skipHiddenFiles,
                    skipHiddenDirectories: _skipHiddenDirectories,
                    saving: _saving,
                    onSkipHiddenFilesChanged: (value) => setState(() {
                      _skipHiddenFiles = value;
                      _dirty = true;
                    }),
                    onSkipHiddenDirectoriesChanged: (value) => setState(() {
                      _skipHiddenDirectories = value;
                      _dirty = true;
                    }),
                    onChanged: () => setState(() => _dirty = true),
                    onRestoreDefaults: _restoreDefaults,
                    onSave: _save,
                  ),
                ),
              ),
              FindoraFooter(state: state),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsContent extends StatelessWidget {
  const _SettingsContent({
    required this.directoriesController,
    required this.extensionsController,
    required this.skipHiddenFiles,
    required this.skipHiddenDirectories,
    required this.saving,
    required this.onSkipHiddenFilesChanged,
    required this.onSkipHiddenDirectoriesChanged,
    required this.onChanged,
    required this.onRestoreDefaults,
    required this.onSave,
  });

  final TextEditingController directoriesController;
  final TextEditingController extensionsController;
  final bool skipHiddenFiles;
  final bool skipHiddenDirectories;
  final bool saving;
  final ValueChanged<bool> onSkipHiddenFilesChanged;
  final ValueChanged<bool> onSkipHiddenDirectoriesChanged;
  final VoidCallback onChanged;
  final VoidCallback onRestoreDefaults;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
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
            key: const Key('back-to-search-control'),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
            label: const Text('Back to search'),
            style: TextButton.styleFrom(
              foregroundColor: FindoraColors.lavender,
              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Index settings',
            style: TextStyle(
              color: FindoraColors.cream,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Skip generated and temporary content to reduce indexing time.',
            style: TextStyle(color: FindoraColors.muted),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: <Widget>[
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: skipHiddenDirectories,
                  onChanged: onSkipHiddenDirectoriesChanged,
                  title: const Text('Skip hidden directories'),
                  subtitle: const Text(
                    'Avoid folders such as .git and .dart_tool.',
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: skipHiddenFiles,
                  onChanged: onSkipHiddenFilesChanged,
                  title: const Text('Skip hidden files'),
                  subtitle: const Text(
                    'Ignore files whose names start with a dot.',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: directoriesController,
                  onChanged: (_) => onChanged(),
                  decoration: const InputDecoration(
                    labelText: 'Excluded directory names',
                    hintText: 'node_modules, build, dist',
                    helperText:
                        'Comma-separated names, without path separators.',
                    prefixIcon: Icon(Icons.folder_off_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: extensionsController,
                  onChanged: (_) => onChanged(),
                  decoration: const InputDecoration(
                    labelText: 'Excluded file extensions',
                    hintText: 'log, tmp, cache',
                    helperText: 'Comma-separated extensions, without dots.',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              OutlinedButton(
                key: const Key('restore-index-defaults-control'),
                onPressed: saving ? null : onRestoreDefaults,
                child: const Text('Restore defaults'),
              ),
              const Spacer(),
              ElevatedButton.icon(
                key: const Key('save-index-settings-control'),
                onPressed: saving ? null : onSave,
                icon: saving
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
                label: Text(saving ? 'Applying…' : 'Save and reindex'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

List<String> _splitValues(String value) => value
    .split(RegExp(r'[,\n]'))
    .map((item) => item.trim())
    .where((item) => item.isNotEmpty)
    .toList(growable: false);
