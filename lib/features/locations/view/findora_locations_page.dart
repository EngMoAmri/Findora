import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/theme/findora_theme.dart';
import 'package:findora/features/search/view/app_controller.dart';
import 'package:findora/features/search/view/findora_failures_page.dart';
import 'package:findora/features/search/view/findora_index_settings_page.dart';
import 'package:findora/features/search/view/widgets/footer.dart';
import 'package:findora/features/search/view/widgets/header.dart';

/// A page for adding and removing the roots included in the index.
class FindoraLocationsPage extends ConsumerWidget {
  const FindoraLocationsPage({super.key});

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
                onLocationsPressed: () {},
                onFailuresPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FindoraFailuresPage(),
                    ),
                  );
                },
                onIndexSettingsPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FindoraIndexSettingsPage(),
                    ),
                  );
                },
                onReindexPressed: controller.reindex,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
                  child: LocationsView(
                    state: state,
                    onAddLocation: controller.selectLocations,
                    onRemoveLocation: controller.removeLocation,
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

class LocationsView extends StatelessWidget {
  const LocationsView({
    required this.state,
    required this.onAddLocation,
    required this.onRemoveLocation,
    this.onBack,
    super.key,
  });

  final FindoraState state;
  final VoidCallback onAddLocation;
  final Future<void> Function(String path) onRemoveLocation;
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Locations',
                      style: TextStyle(
                        color: FindoraColors.cream,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Choose the folders Findora should include when indexing.',
                      style: TextStyle(color: FindoraColors.muted),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                key: Key('add-location-control'),
                onPressed: onAddLocation,
                icon: Icon(Icons.folder_open_rounded),
                label: Text('Add location'),
                style: ButtonStyle(
                  backgroundColor: WidgetStatePropertyAll(FindoraColors.orange),
                  foregroundColor: WidgetStatePropertyAll(FindoraColors.plum),
                  padding: WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  ),
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(9)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (state.locationError != null) ...[
            const SizedBox(height: 16),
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
          const SizedBox(height: 22),
          Text(
            '${state.selectedRootPaths.length} selected location${state.selectedRootPaths.length == 1 ? '' : 's'}',
            style: const TextStyle(
              color: FindoraColors.lavender,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 9),
          Expanded(
            child: state.selectedRootPaths.isEmpty
                ? const _EmptyLocations()
                : ListView.separated(
                    key: const Key('selected-locations-list'),
                    itemCount: state.selectedRootPaths.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (BuildContext context, int index) {
                      final path = state.selectedRootPaths[index];
                      return _LocationRow(
                        path: path,
                        onRemove: () => onRemoveLocation(path),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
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
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.folder_off_rounded,
            color: FindoraColors.lavender,
            size: 42,
          ),
          const SizedBox(height: 10),
          const Text(
            'No locations selected',
            style: TextStyle(
              color: FindoraColors.cream,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Add a folder to start indexing.',
            style: TextStyle(color: FindoraColors.muted),
          ),
        ],
      ),
    );
  }
}
