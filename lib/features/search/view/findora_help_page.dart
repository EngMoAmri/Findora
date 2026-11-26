import 'package:material_ui/material_ui.dart';

import 'package:findora/core/theme/findora_theme.dart';

/// Instructions for searching and managing Findora's index.
class HelpView extends StatelessWidget {
  const HelpView({this.onBack, super.key});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0x66271345),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FindoraColors.line, width: 1.2),
      ),
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextButton.icon(
            key: const Key('back-to-search-control'),
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
            label: const Text('Back to search'),
            style: TextButton.styleFrom(
              foregroundColor: FindoraColors.lavender,
              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Findora help',
            style: TextStyle(
              color: FindoraColors.cream,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Search local files quickly and keep the index focused on useful content.',
            style: TextStyle(color: FindoraColors.muted),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView(
              key: const Key('help-instructions-list'),
              children: const <Widget>[
                _HelpSection(
                  icon: Icons.search_rounded,
                  title: 'Search files',
                  text:
                      'Type a filename, extension, or folder name in the search box. Results update as you type.',
                ),
                _HelpSection(
                  icon: Icons.folder_open_rounded,
                  title: 'Choose locations',
                  text:
                      'Open Tools → Locations to add or remove folders from the index. Only selected folders and their accessible contents are searched.',
                ),
                _HelpSection(
                  icon: Icons.category_rounded,
                  title: 'Natural-language file categories',
                  text:
                      'Open Tools → File categories to define names such as images, videos, or documents and their extensions. Findora uses these categories when interpreting natural-language searches.',
                ),
                _HelpSection(
                  icon: Icons.cloud_rounded,
                  title: 'Natural-language AI settings',
                  text:
                      'Open Tools → AI settings to configure the OpenAI-compatible provider. Findora uses this provider to interpret natural-language searches when Natural language mode is enabled.',
                ),
                _HelpSection(
                  icon: Icons.tune_rounded,
                  title: 'Speed up indexing',
                  text:
                      'Open Tools → Index settings to skip hidden content, generated directories, caches, temporary files, and compiled artifacts. Saving settings starts a new index run.',
                ),
                _HelpSection(
                  icon: Icons.sync_rounded,
                  title: 'Automatic updates',
                  text:
                      'Findora watches selected locations for file changes. Added, removed, renamed, and modified files are updated in batches without rescanning unrelated roots.',
                ),
                _HelpSection(
                  icon: Icons.touch_app_rounded,
                  title: 'Work with a result',
                  text:
                      'Click a result to select it, double-click to open it, or right-click for Open, Reveal, and Copy path actions. The File menu contains the same actions for the selected result.',
                ),
                _HelpSection(
                  icon: Icons.warning_amber_rounded,
                  title: 'Index failures',
                  text:
                      'Open Tools → Failures to view paths that could not be read during the last index run. Fix the access problem and reindex to try again.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpSection extends StatelessWidget {
  const _HelpSection({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
        decoration: BoxDecoration(
          color: FindoraColors.panel,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: FindoraColors.line),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: FindoraColors.orangeSoft, size: 21),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: const TextStyle(
                      color: FindoraColors.cream,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    text,
                    style: const TextStyle(
                      color: FindoraColors.muted,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
