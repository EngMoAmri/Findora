import 'package:material_ui/material_ui.dart';

import 'package:findora/core/theme/findora_theme.dart';

class CompanionPanel extends StatelessWidget {
  const CompanionPanel({
    required this.naturalLanguageEnabled,
    required this.onNaturalLanguageChanged,
    super.key,
  });

  final bool naturalLanguageEnabled;
  final ValueChanged<bool> onNaturalLanguageChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: FindoraColors.deepPurple,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: FindoraColors.line, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(height: 8),
              _SpeechBubble(
                naturalLanguageEnabled: naturalLanguageEnabled,
                onNaturalLanguageChanged: onNaturalLanguageChanged,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                child: Image.asset(
                  'assets/images/companion.webp',
                  width: double.infinity,
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({
    required this.naturalLanguageEnabled,
    required this.onNaturalLanguageChanged,
  });

  final bool naturalLanguageEnabled;
  final ValueChanged<bool> onNaturalLanguageChanged;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _SpeechBubblePainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 28, 18, 28),
        child: Column(
          children: <Widget>[
            const Text(
              'What do you want to\nfind in the dark?',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: FindoraColors.deepPurple,
                fontSize: 18,
                height: 1.1,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilterChip(
                key: const Key('natural-language-search-toggle'),
                selected: naturalLanguageEnabled,
                onSelected: onNaturalLanguageChanged,
                showCheckmark: false,
                backgroundColor: FindoraColors.deepPurple,
                selectedColor: FindoraColors.orange,
                side: BorderSide.none,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                avatar: Icon(
                  Icons.auto_awesome_rounded,
                  color: naturalLanguageEnabled
                      ? FindoraColors.deepPurple
                      : FindoraColors.orange,
                  size: 23,
                ),
                label: Text(
                  'Natural language',
                  style: TextStyle(
                    color: naturalLanguageEnabled
                        ? FindoraColors.deepPurple
                        : FindoraColors.cream,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _SpeechBubblePainter extends CustomPainter {
  const _SpeechBubblePainter();

  static const Color bubbleColor = Color(0xFFF3EBFC);
  static const Color borderColor = Color(0xFF8847B8);

  @override
  void paint(Canvas canvas, Size size) {
    const radius = 28.0;
    const tailHeight = 20.0;
    final bodyBottom = size.height - tailHeight;
    final tailLeft = size.width * .18;
    final tailRight = size.width * .36;
    final tailTip = size.width * .35;

    final path = Path()
      ..moveTo(radius, 2)
      ..lineTo(size.width - radius, 2)
      ..quadraticBezierTo(size.width - 2, 2, size.width - 2, radius)
      ..lineTo(size.width - 2, bodyBottom - radius)
      ..quadraticBezierTo(
        size.width - 2,
        bodyBottom,
        size.width - radius,
        bodyBottom,
      )
      ..lineTo(tailRight, bodyBottom)
      ..quadraticBezierTo(
        tailRight - 2,
        bodyBottom + 8,
        tailTip,
        size.height - 2,
      )
      ..quadraticBezierTo(
        tailTip - 3,
        size.height,
        tailTip - 7,
        size.height - 2,
      )
      ..quadraticBezierTo(tailLeft + 8, bodyBottom + 8, tailLeft, bodyBottom)
      ..lineTo(radius, bodyBottom)
      ..quadraticBezierTo(2, bodyBottom, 2, bodyBottom - radius)
      ..lineTo(2, radius)
      ..quadraticBezierTo(2, 2, radius, 2)
      ..close();

    canvas.drawShadow(path, const Color(0x55000000), 8, true);
    canvas.drawPath(path, Paint()..color = bubbleColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SpeechBubblePainter oldDelegate) => false;
}
