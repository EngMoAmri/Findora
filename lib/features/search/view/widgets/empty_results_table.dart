import 'package:material_ui/material_ui.dart';

import 'package:findora/core/theme/findora_theme.dart';

class EmptyResultsTable extends StatelessWidget {
  const EmptyResultsTable({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _EmptyTableHeader(),
        const Divider(height: 1),
        Expanded(
          child: Center(
            child: Text(
              'No search results',
              key: const Key('results-summary'),
              style: TextStyle(
                color: FindoraColors.muted.withValues(alpha: .85),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyTableHeader extends StatelessWidget {
  const _EmptyTableHeader();

  @override
  Widget build(BuildContext context) {
    const labels = <String>[
      'Filename',
      'Type',
      'Directory',
      'Size',
      'Modified',
    ];
    const flexes = <int>[3, 2, 4, 2, 3];
    return SizedBox(
      height: 40,
      child: Row(
        children: <Widget>[
          for (var index = 0; index < labels.length; index++)
            Expanded(
              flex: flexes[index],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  labels[index],
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
