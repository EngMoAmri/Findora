import 'package:flutter/material.dart';

import 'package:findora/core/theme/findora_theme.dart';

class CompanionPanel extends StatelessWidget {
  const CompanionPanel({
    required this.selectedCategory,
    required this.onSelectCategory,
    super.key,
  });

  final String selectedCategory;
  final ValueChanged<String> onSelectCategory;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 228,
      decoration: BoxDecoration(
        color: FindoraColors.cream,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: FindoraColors.line, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
            child: SingleChildScrollView(
              primary: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.star,
                        color: FindoraColors.orange,
                        size: 21,
                      ),
                      const SizedBox(width: 9),
                      const Expanded(
                        child: Text(
                          'Search Companion',
                          style: TextStyle(
                            color: FindoraColors.deepPurple,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close companion',
                        onPressed: () {},
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 26,
                          height: 26,
                        ),
                        color: FindoraColors.deepPurple,
                        icon: const Icon(Icons.close, size: 22),
                      ),
                    ],
                  ),
                  const Divider(color: Color(0xFFD6B6A9), height: 11),
                  Center(
                    child: Image.asset(
                      'assets/images/companion.png',
                      width: 116,
                      height: 116,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'What do you want to\nfind in the dark?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: FindoraColors.deepPurple,
                      fontSize: 13,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _CategoryButton(
                    icon: Icons.image_rounded,
                    label: 'Pictures & media',
                    selected: selectedCategory == 'Pictures & media',
                    onTap: () => onSelectCategory('Pictures & media'),
                  ),
                  _CategoryButton(
                    icon: Icons.description_rounded,
                    label: 'Documents',
                    selected: selectedCategory == 'Documents',
                    onTap: () => onSelectCategory('Documents'),
                  ),
                  _CategoryButton(
                    icon: Icons.folder_rounded,
                    label: 'All files',
                    selected: selectedCategory == 'All files',
                    onTap: () => onSelectCategory('All files'),
                  ),
                  _CategoryButton(
                    icon: Icons.sentiment_very_dissatisfied_rounded,
                    label: 'Lost souls',
                    selected: selectedCategory == 'Lost souls',
                    onTap: () => onSelectCategory('Lost souls'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryButton extends StatelessWidget {
  const _CategoryButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: selected ? FindoraColors.orange : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
            child: Row(
              children: <Widget>[
                Icon(icon, color: FindoraColors.deepPurple, size: 27),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: FindoraColors.deepPurple,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
