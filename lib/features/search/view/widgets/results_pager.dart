import 'package:material_ui/material_ui.dart';

import 'package:findora/core/theme/findora_theme.dart';

class ResultsPager extends StatelessWidget {
  const ResultsPager({
    required this.pageIndex,
    required this.pageCount,
    required this.isChangingPage,
    required this.onPageChanged,
    super.key,
  });

  final int pageIndex;
  final int pageCount;
  final bool isChangingPage;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final firstPage = pageIndex == 0;
    final lastPage = pageIndex == pageCount - 1;
    return SizedBox(
      height: 48,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0x66271345),
          border: Border(top: BorderSide(color: FindoraColors.line)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            IconButton(
              key: const Key('first-results-page'),
              tooltip: 'First page',
              onPressed: isChangingPage || firstPage
                  ? null
                  : () => onPageChanged(0),
              icon: const Icon(Icons.first_page_rounded),
            ),
            IconButton(
              key: const Key('previous-results-page'),
              tooltip: 'Previous page',
              onPressed: isChangingPage || firstPage
                  ? null
                  : () => onPageChanged(pageIndex - 1),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            SizedBox(
              width: 110,
              child: Center(
                child: isChangingPage
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        'Page ${pageIndex + 1} of $pageCount',
                        key: const Key('results-page-indicator'),
                        style: const TextStyle(
                          color: FindoraColors.cream,
                          fontSize: 12,
                        ),
                      ),
              ),
            ),
            IconButton(
              key: const Key('next-results-page'),
              tooltip: 'Next page',
              onPressed: isChangingPage || lastPage
                  ? null
                  : () => onPageChanged(pageIndex + 1),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
            IconButton(
              key: const Key('last-results-page'),
              tooltip: 'Last page',
              onPressed: isChangingPage || lastPage
                  ? null
                  : () => onPageChanged(pageCount - 1),
              icon: const Icon(Icons.last_page_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
