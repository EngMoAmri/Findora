import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'package:findora/core/di/providers.dart';
import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/theme/findora_theme.dart';
import 'package:findora/features/locations/view/findora_locations_page.dart';
import 'package:findora/features/search/view/app_controller.dart';
import 'package:findora/features/search/view/findora_ai_settings_page.dart';
import 'package:findora/features/search/view/findora_file_categories_settings_page.dart';
import 'package:findora/features/search/view/findora_failures_page.dart';
import 'package:findora/features/search/view/findora_help_page.dart';
import 'package:findora/features/search/view/findora_index_settings_page.dart';
import 'package:findora/features/search/view/findora_search_page.dart';
import 'package:findora/features/search/view/widgets/footer.dart';
import 'package:findora/features/search/view/widgets/header.dart';

/// The desktop-only Findora application theme and window shell.
class FindoraApp extends ConsumerWidget {
  const FindoraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watching the controller starts exactly one session-lifetime worker and
    // owns its shutdown when the ProviderScope is disposed.
    ref.watch(appControllerProvider);
    final launchLocale = ref.watch(launchLocaleProvider);

    return MaterialApp(
      title: 'Findora',
      debugShowCheckedModeBanner: false,
      locale: launchLocale,
      theme: buildFindoraTheme(),
      home: const FindoraShell(),
    );
  }
}

enum _ShellPage {
  search,
  locations,
  failures,
  indexSettings,
  fileCategories,
  cloudAiSettings,
  help,
}

class FindoraShell extends ConsumerStatefulWidget {
  const FindoraShell({super.key});

  @override
  ConsumerState<FindoraShell> createState() => _FindoraShellState();
}

class _FindoraShellState extends ConsumerState<FindoraShell> {
  _ShellPage _page = _ShellPage.search;

  void _showPage(_ShellPage page) => setState(() => _page = page);

  void _invokeSelectedFileAction(
    FileAction action,
    FindoraState state,
    AppController controller,
  ) {
    final selectedId = state.selectedResultId;
    if (selectedId == null) return;
    for (final result in state.orderedResults) {
      if (result.record.id == selectedId) {
        unawaited(controller.invokeFileAction(action, result));
        return;
      }
    }
  }

  void _closeWindow() {
    WindowManager.instance.getCurrent()?.close();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final controller = ref.read(appControllerProvider.notifier);
    final searchPage = _page == _ShellPage.search;

    return DragToResizeArea(
      resizeEdgeSize: 8,
      child: Scaffold(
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
                  selectedSection: searchPage
                      ? FindoraHeaderSection.file
                      : _page == _ShellPage.help
                      ? FindoraHeaderSection.help
                      : FindoraHeaderSection.tools,
                  onFilePressed: searchPage
                      ? null
                      : () => _showPage(_ShellPage.search),
                  hasSelectedFile: searchPage && state.selectedResultId != null,
                  onOpenSelectedPressed: searchPage
                      ? () => _invokeSelectedFileAction(
                          FileAction.open,
                          state,
                          controller,
                        )
                      : null,
                  onRevealSelectedPressed: searchPage
                      ? () => _invokeSelectedFileAction(
                          FileAction.reveal,
                          state,
                          controller,
                        )
                      : null,
                  onCopySelectedPressed: searchPage
                      ? () => _invokeSelectedFileAction(
                          FileAction.copyPath,
                          state,
                          controller,
                        )
                      : null,
                  onClearSearchPressed: searchPage
                      ? () => controller.setQuery('')
                      : null,
                  onExitPressed: searchPage ? _closeWindow : null,
                  onLocationsPressed: () => _showPage(_ShellPage.locations),
                  onFailuresPressed: () => _showPage(_ShellPage.failures),
                  onIndexSettingsPressed: () =>
                      _showPage(_ShellPage.indexSettings),
                  onFileCategoriesPressed: () =>
                      _showPage(_ShellPage.fileCategories),
                  onCloudAiSettingsPressed: () =>
                      _showPage(_ShellPage.cloudAiSettings),
                  onHelpPressed: () => _showPage(_ShellPage.help),
                  onReindexPressed: controller.reindex,
                ),
                Expanded(child: _buildPage(state)),
                FindoraFooter(state: state),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPage(FindoraState state) {
    final controller = ref.read(appControllerProvider.notifier);
    return switch (_page) {
      _ShellPage.search => FindoraSearchPage(
        onOpenLocations: () => _showPage(_ShellPage.locations),
      ),
      _ShellPage.locations => Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
        child: LocationsView(
          state: state,
          onBack: () => _showPage(_ShellPage.search),
          onAddLocation: controller.selectLocations,
          onRemoveLocation: controller.removeLocation,
        ),
      ),
      _ShellPage.failures => Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
        child: FailuresView(
          state: state,
          onBack: () => _showPage(_ShellPage.search),
        ),
      ),
      _ShellPage.indexSettings => Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
        child: IndexSettingsView(onBack: () => _showPage(_ShellPage.search)),
      ),
      _ShellPage.fileCategories => Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
        child: FileCategoriesSettingsView(
          onBack: () => _showPage(_ShellPage.search),
        ),
      ),
      _ShellPage.cloudAiSettings => Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
        child: CloudAiSettingsView(onBack: () => _showPage(_ShellPage.search)),
      ),
      _ShellPage.help => Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
        child: HelpView(onBack: () => _showPage(_ShellPage.search)),
      ),
    };
  }
}
