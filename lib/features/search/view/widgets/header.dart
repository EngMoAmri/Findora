import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import 'package:findora/core/theme/findora_theme.dart';

class FindoraHeader extends StatelessWidget {
  const FindoraHeader({super.key});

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
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                TextSpan(
                                  text: '  -  [Halloween Edition]',
                                  style: TextStyle(
                                    color: FindoraColors.orangeSoft,
                                    fontSize: 20,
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
                          onPressed: windowManager.minimize,
                          icon: const Icon(Icons.remove, size: 23),
                        ),
                        IconButton(
                          tooltip: 'Maximize',
                          onPressed: () async {
                            if (await windowManager.isMaximized()) {
                              await windowManager.unmaximize();
                            } else {
                              await windowManager.maximize();
                            }
                          },
                          icon: const Icon(Icons.square_outlined, size: 23),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: windowManager.close,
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
                        _NavigationItem(
                          icon: Icons.home_rounded,
                          label: 'File',
                          selected: true,
                        ),
                        _NavigationItem(
                          icon: Icons.build_rounded,
                          label: 'Tools',
                        ),
                        _NavigationItem(
                          icon: Icons.help_outline_rounded,
                          label: 'Help',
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
      padding: const EdgeInsets.only(right: 28),
      child: Row(
        children: <Widget>[
          Icon(icon, color: FindoraColors.orange, size: 23),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              color: selected ? FindoraColors.cream : FindoraColors.lavender,
              fontSize: 16,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
