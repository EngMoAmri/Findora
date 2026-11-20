import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:findora/core/models/domain_models.dart';
import 'package:findora/core/formatting/result_value_formatter.dart';
import 'package:findora/features/search/view/app_controller.dart';
import 'package:findora/features/locations/view/findora_locations_page.dart';
import 'package:findora/features/search/view/findora_failures_page.dart';
import 'package:findora/features/search/view/findora_index_settings_page.dart';
import 'package:findora/core/di/providers.dart';
import 'package:findora/features/search/view/widgets/companion_panel.dart';
import 'package:findora/features/search/view/widgets/footer.dart';
import 'package:findora/features/search/view/widgets/header.dart';
import 'package:findora/features/search/view/widgets/search_results_surface.dart';
import 'package:findora/features/search/view/widgets/search_toolbar.dart';

/// The desktop shell for Findora's search page.
///
/// Application state remains in [AppController]. This widget owns the focus
/// and text controllers needed by the desktop layout and composes the page
/// widgets directly.
class FindoraSearchPage extends ConsumerStatefulWidget {
  const FindoraSearchPage({super.key});

  @override
  ConsumerState<FindoraSearchPage> createState() => _FindoraSearchPageState();
}

class _FindoraSearchPageState extends ConsumerState<FindoraSearchPage> {
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  late final FocusNode _resultsFocusNode;
  bool _noticeDialogOpen = false;
  String _selectedCategory = 'All files';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode(debugLabel: 'findora-search');
    _resultsFocusNode = FocusNode(debugLabel: 'findora-results');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _resultsFocusNode.dispose();
    super.dispose();
  }

  Future<void> _showNoticeDialog(String message) async {
    if (!mounted || _noticeDialogOpen) return;
    _noticeDialogOpen = true;
    try {
      await showDialog<void>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Row(
              children: <Widget>[
                Icon(Icons.warning_amber_rounded),
                SizedBox(width: 10),
                Text('Findora notice'),
              ],
            ),
            content: SingleChildScrollView(
              child: SelectableText(
                message,
                key: const Key('application-notice-dialog'),
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    } finally {
      _noticeDialogOpen = false;
    }
  }

  void _openLocations(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const FindoraLocationsPage()),
    );
  }

  void _openFailures(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const FindoraFailuresPage()),
    );
  }

  void _openIndexSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const FindoraIndexSettingsPage()),
    );
  }

  KeyEventResult _handleDesktopShortcut(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent || !HardwareKeyboard.instance.isControlPressed) {
      return KeyEventResult.ignored;
    }

    switch (event.logicalKey) {
      case LogicalKeyboardKey.keyF:
        _searchFocusNode.requestFocus();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.keyO:
        _openLocations(context);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.keyR:
        unawaited(ref.read(appControllerProvider.notifier).reindex());
        return KeyEventResult.handled;
      default:
        return KeyEventResult.ignored;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<FindoraState>(appControllerProvider, (previous, next) {
      if (next.query != _searchController.text) {
        _searchController.value = TextEditingValue(
          text: next.query,
          selection: TextSelection.collapsed(offset: next.query.length),
        );
      }

      final previousNotice = previous == null
          ? null
          : _noticeForState(previous);
      final nextNotice = _noticeForState(next);
      if (nextNotice != null && nextNotice != previousNotice) {
        unawaited(_showNoticeDialog(nextNotice));
      }
    });
    final state = ref.watch(appControllerProvider);
    final controller = ref.read(appControllerProvider.notifier);
    final formatter = ResultValueFormatter(ref.watch(launchLocaleProvider));

    return Focus(
      autofocus: true,
      onKeyEvent: _handleDesktopShortcut,
      child: Shortcuts(
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.keyF, control: true):
              _FocusSearchIntent(),
          SingleActivator(LogicalKeyboardKey.keyO, control: true):
              _SelectLocationIntent(),
          SingleActivator(LogicalKeyboardKey.keyR, control: true):
              _ReindexIntent(),
        },
        child: Actions(
          actions: <Type, Action<Intent>>{
            _FocusSearchIntent: CallbackAction<_FocusSearchIntent>(
              onInvoke: (_) {
                _searchFocusNode.requestFocus();
                return null;
              },
            ),
            _SelectLocationIntent: CallbackAction<_SelectLocationIntent>(
              onInvoke: (_) {
                _openLocations(context);
                return null;
              },
            ),
            _ReindexIntent: CallbackAction<_ReindexIntent>(
              onInvoke: (_) {
                unawaited(controller.reindex());
                return null;
              },
            ),
          },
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
                      onLocationsPressed: () => _openLocations(context),
                      onFailuresPressed: () => _openFailures(context),
                      onIndexSettingsPressed: () => _openIndexSettings(context),
                      onReindexPressed: controller.reindex,
                    ),
                    SearchToolbar(
                      controller: controller,
                      searchController: _searchController,
                      searchFocusNode: _searchFocusNode,
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder:
                            (BuildContext context, BoxConstraints constraints) {
                              final showCompanion = constraints.maxWidth >= 700;
                              return Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  2,
                                  14,
                                  13,
                                ),
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    if (showCompanion) ...<Widget>[
                                      CompanionPanel(
                                        selectedCategory: _selectedCategory,
                                        onSelectCategory: (String category) {
                                          setState(
                                            () => _selectedCategory = category,
                                          );
                                        },
                                      ),
                                      const SizedBox(width: 10),
                                    ],
                                    Expanded(
                                      child: SearchResultsSurface(
                                        state: state,
                                        page: controller.firstResultsPage,
                                        formatter: formatter,
                                        resultsFocusNode: _resultsFocusNode,
                                        onSelectResult: controller.selectResult,
                                        onInvokeFileAction:
                                            controller.invokeFileAction,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                      ),
                    ),
                    FindoraFooter(state: state),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String? _noticeForState(FindoraState state) =>
    state.locationError ??
    state.searchState.warning ??
    state.searchState.error ??
    _actionError(state.lastActionResult);

String? _actionError(ActionResult? actionResult) {
  if (actionResult == null) return null;
  return '${actionResult.action.name} failed for ${actionResult.absolutePath}: '
      '${actionResult.message ?? 'Unknown error'}';
}

class _FocusSearchIntent extends Intent {
  const _FocusSearchIntent();
}

class _SelectLocationIntent extends Intent {
  const _SelectLocationIntent();
}

class _ReindexIntent extends Intent {
  const _ReindexIntent();
}
