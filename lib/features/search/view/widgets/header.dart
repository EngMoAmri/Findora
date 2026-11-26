import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

import 'package:findora/core/theme/findora_theme.dart';

void _toggleWindowMaximize() {
  try {
    final window = WindowManager.instance.getCurrent();
    if (window == null) return;
    if (window.isMaximized) {
      window.unmaximize();
    } else {
      window.maximize();
    }
  } on Object catch (error, stackTrace) {
    debugPrint('Unable to toggle window maximize: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

void _minimizeWindow() {
  WindowManager.instance.getCurrent()?.minimize();
}

void _closeWindow() {
  WindowManager.instance.getCurrent()?.close();
}

enum FindoraHeaderSection { file, tools, help }

enum _FileMenuAction { open, reveal, copyPath, clearSearch, exit }

enum _ToolMenuAction {
  locations,
  failures,
  indexSettings,
  fileCategories,
  cloudAiSettings,
  reindex,
}

class FindoraHeader extends StatelessWidget {
  const FindoraHeader({
    this.selectedSection = FindoraHeaderSection.file,
    this.onFilePressed,
    this.onOpenSelectedPressed,
    this.onRevealSelectedPressed,
    this.onCopySelectedPressed,
    this.onClearSearchPressed,
    this.onExitPressed,
    this.hasSelectedFile = false,
    this.onLocationsPressed,
    this.onFailuresPressed,
    this.onIndexSettingsPressed,
    this.onFileCategoriesPressed,
    this.onCloudAiSettingsPressed,
    this.onReindexPressed,
    this.onHelpPressed,
    super.key,
  });

  final FindoraHeaderSection selectedSection;
  final VoidCallback? onFilePressed;
  final VoidCallback? onOpenSelectedPressed;
  final VoidCallback? onRevealSelectedPressed;
  final VoidCallback? onCopySelectedPressed;
  final VoidCallback? onClearSearchPressed;
  final VoidCallback? onExitPressed;
  final bool hasSelectedFile;
  final VoidCallback? onLocationsPressed;
  final VoidCallback? onFailuresPressed;
  final VoidCallback? onIndexSettingsPressed;
  final VoidCallback? onFileCategoriesPressed;
  final VoidCallback? onCloudAiSettingsPressed;
  final VoidCallback? onReindexPressed;
  final VoidCallback? onHelpPressed;

  Widget _fileNavigation() {
    final hasMenu =
        onOpenSelectedPressed != null ||
        onRevealSelectedPressed != null ||
        onCopySelectedPressed != null ||
        onClearSearchPressed != null ||
        onExitPressed != null;
    if (!hasMenu) {
      return _NavigationButton(
        key: const Key('file-navigation-control'),
        icon: Icons.home_rounded,
        label: 'File',
        selected: selectedSection == FindoraHeaderSection.file,
        onPressed: onFilePressed,
      );
    }

    return PopupMenuButton<_FileMenuAction>(
      key: const Key('file-navigation-control'),
      tooltip: 'File',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      elevation: 12,
      surfaceTintColor: FindoraColors.panelLight,
      menuPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: FindoraColors.line),
      ),
      onSelected: (action) {
        switch (action) {
          case _FileMenuAction.open:
            onOpenSelectedPressed?.call();
          case _FileMenuAction.reveal:
            onRevealSelectedPressed?.call();
          case _FileMenuAction.copyPath:
            onCopySelectedPressed?.call();
          case _FileMenuAction.clearSearch:
            onClearSearchPressed?.call();
          case _FileMenuAction.exit:
            onExitPressed?.call();
        }
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<_FileMenuAction>>[
        PopupMenuItem<_FileMenuAction>(
          key: const Key('file-open-selected-control'),
          value: _FileMenuAction.open,
          enabled: hasSelectedFile,
          child: const _ToolMenuEntry(
            icon: Icons.open_in_new_rounded,
            label: 'Open selected file',
          ),
        ),
        PopupMenuItem<_FileMenuAction>(
          key: const Key('file-reveal-selected-control'),
          value: _FileMenuAction.reveal,
          enabled: hasSelectedFile,
          child: const _ToolMenuEntry(
            icon: Icons.folder_rounded,
            label: 'Reveal selected file',
          ),
        ),
        PopupMenuItem<_FileMenuAction>(
          key: const Key('file-copy-selected-control'),
          value: _FileMenuAction.copyPath,
          enabled: hasSelectedFile,
          child: const _ToolMenuEntry(
            icon: Icons.copy_rounded,
            label: 'Copy selected path',
          ),
        ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<_FileMenuAction>(
          key: const Key('file-clear-search-control'),
          value: _FileMenuAction.clearSearch,
          child: const _ToolMenuEntry(
            icon: Icons.clear_rounded,
            label: 'Clear search',
          ),
        ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<_FileMenuAction>(
          key: const Key('file-exit-control'),
          value: _FileMenuAction.exit,
          child: const _ToolMenuEntry(
            icon: Icons.exit_to_app_rounded,
            label: 'Exit Findora',
          ),
        ),
      ],
      child: _NavigationItem(
        icon: Icons.home_rounded,
        label: 'File',
        selected: selectedSection == FindoraHeaderSection.file,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          const DecoratedBox(
            decoration: BoxDecoration(color: FindoraColors.deepPurple),
          ),
          Positioned(
            top: 0,
            right: 0,
            width: 720,
            height: 100,
            child: IgnorePointer(
              child: ShaderMask(
                blendMode: BlendMode.modulate,
                shaderCallback: (Rect bounds) {
                  return const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: <Color>[Colors.transparent, Colors.white],
                    stops: <double>[0, .4],
                  ).createShader(bounds);
                },
                child: Image.asset(
                  'assets/images/haunted-castle.png',
                  width: 360,
                  height: 100,
                  fit: BoxFit.fill,
                  alignment: Alignment.center,
                ),
              ),
            ),
          ),
          Column(
            children: <Widget>[
              DragToMoveArea(
                child: SizedBox(
                  height: 52,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: <Widget>[
                        Image.asset(
                          'assets/images/pumpkin.png',
                          width: 25,
                          height: 25,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: RichText(
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            text: const TextSpan(
                              children: <InlineSpan>[
                                TextSpan(
                                  text: 'Findora v1.0',
                                  style: TextStyle(
                                    color: FindoraColors.lavender,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                TextSpan(
                                  text: '  -  [Halloween Edition]',
                                  style: TextStyle(
                                    color: FindoraColors.orangeSoft,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Minimize',
                          onPressed: _minimizeWindow,
                          icon: const Icon(Icons.remove, size: 23),
                        ),
                        IconButton(
                          tooltip: 'Maximize',
                          onPressed: _toggleWindowMaximize,
                          icon: const Icon(Icons.square_outlined, size: 23),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: _closeWindow,
                          icon: Image.asset(
                            'assets/images/skull.png',
                            width: 25,
                            height: 25,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: <Color>[Color(0xE6160B28), Color(0x50160B28)],
                      ),
                      borderRadius: BorderRadius.only(
                        topRight: Radius.circular(34),
                      ),
                      border: Border(
                        bottom: BorderSide(color: FindoraColors.line),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        _fileNavigation(),
                        PopupMenuButton<_ToolMenuAction>(
                          key: const Key('tools-navigation-control'),
                          tooltip: 'Tools',
                          position: PopupMenuPosition.under,
                          offset: const Offset(0, 8),
                          elevation: 12,
                          surfaceTintColor: FindoraColors.panelLight,
                          menuPadding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 4,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: FindoraColors.line),
                          ),
                          onSelected: (action) {
                            switch (action) {
                              case _ToolMenuAction.locations:
                                onLocationsPressed?.call();
                              case _ToolMenuAction.failures:
                                onFailuresPressed?.call();
                              case _ToolMenuAction.indexSettings:
                                onIndexSettingsPressed?.call();
                              case _ToolMenuAction.fileCategories:
                                onFileCategoriesPressed?.call();
                              case _ToolMenuAction.cloudAiSettings:
                                onCloudAiSettingsPressed?.call();
                              case _ToolMenuAction.reindex:
                                onReindexPressed?.call();
                            }
                          },
                          itemBuilder: (BuildContext context) =>
                              <PopupMenuEntry<_ToolMenuAction>>[
                                PopupMenuItem<_ToolMenuAction>(
                                  key: const Key('tools-locations-control'),
                                  value: _ToolMenuAction.locations,
                                  child: const _ToolMenuEntry(
                                    icon: Icons.folder_open_rounded,
                                    label: 'Locations',
                                  ),
                                ),
                                PopupMenuItem<_ToolMenuAction>(
                                  key: const Key('tools-failures-control'),
                                  value: _ToolMenuAction.failures,
                                  child: const _ToolMenuEntry(
                                    icon: Icons.warning_amber_rounded,
                                    label: 'Failures',
                                  ),
                                ),
                                PopupMenuItem<_ToolMenuAction>(
                                  key: const Key(
                                    'tools-index-settings-control',
                                  ),
                                  value: _ToolMenuAction.indexSettings,
                                  child: const _ToolMenuEntry(
                                    icon: Icons.tune_rounded,
                                    label: 'Index settings',
                                  ),
                                ),
                                PopupMenuItem<_ToolMenuAction>(
                                  key: const Key(
                                    'tools-file-categories-control',
                                  ),
                                  value: _ToolMenuAction.fileCategories,
                                  child: const _ToolMenuEntry(
                                    icon: Icons.category_rounded,
                                    label: 'File categories',
                                  ),
                                ),
                                PopupMenuItem<_ToolMenuAction>(
                                  key: const Key('tools-ai-settings-control'),
                                  value: _ToolMenuAction.cloudAiSettings,
                                  child: const _ToolMenuEntry(
                                    icon: Icons.cloud_rounded,
                                    label: 'AI settings',
                                  ),
                                ),
                                const PopupMenuDivider(height: 8),
                                PopupMenuItem<_ToolMenuAction>(
                                  key: const Key('tools-reindex-control'),
                                  value: _ToolMenuAction.reindex,
                                  child: const _ToolMenuEntry(
                                    icon: Icons.sync_rounded,
                                    label: 'Reindex',
                                  ),
                                ),
                              ],
                          child: _NavigationItem(
                            icon: Icons.build_rounded,
                            label: 'Tools',
                            selected:
                                selectedSection == FindoraHeaderSection.tools,
                          ),
                        ),
                        _NavigationButton(
                          key: const Key('help-navigation-control'),
                          icon: Icons.help_outline_rounded,
                          label: 'Help',
                          selected:
                              selectedSection == FindoraHeaderSection.help,
                          onPressed: onHelpPressed,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToolMenuEntry extends StatelessWidget {
  const _ToolMenuEntry({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, color: FindoraColors.orangeSoft, size: 21),
        const SizedBox(width: 12),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class _NavigationButton extends StatelessWidget {
  const _NavigationButton({
    required this.icon,
    required this.label,
    required this.selected,
    this.onPressed,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onPressed != null,
      label: label,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: _NavigationItem(icon: icon, label: label, selected: selected),
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.icon,
    required this.label,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 28, top: 8, bottom: 8),
      child: Row(
        children: <Widget>[
          Icon(icon, color: FindoraColors.orange, size: 23),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              color: selected ? FindoraColors.cream : FindoraColors.lavender,
              fontSize: 14,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
