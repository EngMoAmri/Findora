import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/theme/findora_theme.dart';
import 'package:findora/features/search/view/app_controller.dart';
import 'package:findora/features/search/view/widgets/footer.dart';
import 'package:findora/features/search/view/widgets/header.dart';

/// Keeps locations, indexing rules, and access failures in one place.
class IndexSettingsView extends ConsumerStatefulWidget {
  const IndexSettingsView({this.onBack, super.key});

  final VoidCallback? onBack;

  @override
  ConsumerState<IndexSettingsView> createState() => _IndexSettingsViewState();
}

class _IndexSettingsViewState extends ConsumerState<IndexSettingsView> {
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

    return _SettingsContent(
      state: state,
      directoriesController: _directoriesController,
      extensionsController: _extensionsController,
      skipHiddenFiles: _skipHiddenFiles,
      skipHiddenDirectories: _skipHiddenDirectories,
      saving: _saving,
      onBack: widget.onBack,
      onAddLocation: controller.selectLocations,
      onRemoveLocation: controller.removeLocation,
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
    );
  }
}

class FindoraIndexSettingsPage extends ConsumerWidget {
  const FindoraIndexSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final controller = ref.read(appControllerProvider.notifier);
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
                onIndexSettingsPressed: () {},
                onReindexPressed: controller.reindex,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
                  child: IndexSettingsView(
                    onBack: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
              FindoraFooter(state: state, onReindex: controller.reindex),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsContent extends StatelessWidget {
  const _SettingsContent({
    required this.state,
    required this.directoriesController,
    required this.extensionsController,
    required this.skipHiddenFiles,
    required this.skipHiddenDirectories,
    required this.saving,
    this.onBack,
    required this.onAddLocation,
    required this.onRemoveLocation,
    required this.onSkipHiddenFilesChanged,
    required this.onSkipHiddenDirectoriesChanged,
    required this.onChanged,
    required this.onRestoreDefaults,
    required this.onSave,
  });

  final FindoraState state;
  final TextEditingController directoriesController;
  final TextEditingController extensionsController;
  final bool skipHiddenFiles;
  final bool skipHiddenDirectories;
  final bool saving;
  final VoidCallback? onBack;
  final VoidCallback onAddLocation;
  final Future<void> Function(String path) onRemoveLocation;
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
            onPressed: onBack ?? () => Navigator.of(context).pop(),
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
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Manage locations, indexing rules, and paths that need attention.',
            style: TextStyle(color: FindoraColors.muted),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: ListView(
                children: <Widget>[
                  _SectionHeading(
                    title: 'Locations',
                    description: 'Choose the folders Findora should include when indexing.',
                    trailing: ElevatedButton.icon(
                      key: const Key('add-location-control'),
                      onPressed: onAddLocation,
                      icon: const Icon(Icons.folder_open_rounded),
                      label: const Text('Add location'),
                    ),
                  ),
                  if (state.locationError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0x332A0B18),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: FindoraColors.orange),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: FindoraColors.orange,
                          ),
                          const SizedBox(width: 9),
                          Expanded(child: Text(state.locationError!)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    '${state.selectedRootPaths.length} selected location${state.selectedRootPaths.length == 1 ? '' : 's'}',
                    style: const TextStyle(
                      color: FindoraColors.lavender,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Container(
                    key: const Key('selected-locations-list'),
                    child: state.selectedRootPaths.isEmpty
                        ? const _EmptyLocations()
                        : Column(
                            children: state.selectedRootPaths
                                .map(
                                  (path) => Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: _LocationRow(
                                      path: path,
                                      onRemove: () => onRemoveLocation(path),
                                    ),
                                  ),
                                )
                                .toList(growable: false),
                          ),
                  ),
                  const _SectionDivider(),
                  const _SectionHeading(
                    title: 'Indexing rules',
                    description: 'Skip generated and temporary content to reduce indexing time.',
                  ),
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
                  const _SectionDivider(),
                  _SectionHeading(
                    title: 'Index failures',
                    description: state.indexState.accessFailures.isEmpty
                        ? 'No access failures were reported by the indexer.'
                        : 'These paths could not be read during the last index run.',
                  ),
                  if (state.indexState.accessFailures.isEmpty)
                    const _NoFailures()
                  else
                    ...state.indexState.accessFailures.map(
                      (failure) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _FailureRow(failure: failure),
                      ),
                    ),
                ],
              ),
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

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.description,
    this.trailing,
  });

  final String title;
  final String description;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: const TextStyle(
            color: FindoraColors.cream,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Text(description, style: const TextStyle(color: FindoraColors.muted)),
      ],
    );
    if (trailing == null) return heading;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(child: heading),
        const SizedBox(width: 12),
        trailing!,
      ],
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 18),
    child: Divider(color: FindoraColors.line),
  );
}

class _LocationRow extends StatelessWidget {
  const _LocationRow({required this.path, required this.onRemove});

  final String path;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.only(left: 14, right: 7),
      decoration: BoxDecoration(
        color: FindoraColors.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: FindoraColors.line),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.folder_rounded, color: FindoraColors.orangeSoft),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              path,
              key: ValueKey<String>('location-path-$path'),
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: FindoraColors.cream),
            ),
          ),
          IconButton(
            key: ValueKey<String>('remove-location-$path'),
            tooltip: 'Remove $path',
            onPressed: onRemove,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
    );
  }
}

class _EmptyLocations extends StatelessWidget {
  const _EmptyLocations();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.folder_off_rounded,
            color: FindoraColors.lavender,
            size: 42,
          ),
          SizedBox(height: 10),
          Text(
            'No locations selected',
            style: TextStyle(
              color: FindoraColors.cream,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Add a folder to start indexing.',
            style: TextStyle(color: FindoraColors.muted),
          ),
        ],
      ),
    );
  }
}

class _FailureRow extends StatelessWidget {
  const _FailureRow({required this.failure});

  final AccessFailure failure;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: FindoraColors.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: FindoraColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.warning_amber_rounded,
            color: FindoraColors.orangeSoft,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  failure.path,
                  key: ValueKey<String>('failure-path-${failure.path}'),
                  style: const TextStyle(
                    color: FindoraColors.cream,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  failure.message,
                  style: const TextStyle(color: FindoraColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoFailures extends StatelessWidget {
  const _NoFailures();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 22),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(
            Icons.check_circle_outline_rounded,
            color: FindoraColors.green,
            size: 30,
          ),
          SizedBox(width: 10),
          Text(
            'Everything indexed successfully',
            style: TextStyle(
              color: FindoraColors.cream,
              fontWeight: FontWeight.w600,
            ),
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
