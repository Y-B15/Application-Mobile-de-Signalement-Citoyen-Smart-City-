import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../shared/fx/fx_backdrop.dart';

/// État vide (Figma : « État vide - Notifications ») : disque de 168 px
/// (primaire à 10 %) avec une cloche dessinée en traits de 3 px, puis le titre
/// et la phrase d'aide. Marges 32 / 0 / 32 / 40, espace 14, contenu centré.
class EmptyNotifications extends StatelessWidget {
  const EmptyNotifications({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return FxBackdrop(preset: FxPreset.emptyNotifications, vignette: false, child: Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 168,
              height: 168,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.tint(c.primary), shape: BoxShape.circle),
              child: SizedBox(
                width: 120,
                height: 120,
                child: CustomPaint(painter: _BellPainter(color: c.primary)),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Aucune notification',
              textAlign: TextAlign.center,
              style: AppText.title(c.text),
            ),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Text(
                'Vous serez averti ici dès qu’un signalement change de statut.',
                textAlign: TextAlign.center,
                style: AppText.body(c.caption),
              ),
            ),
          ],
        ),
      ),
    ));
  }
}

/// Cloche de 120 × 120 : corps, battant, et quatre petits traits « sonnerie ».
/// Les tracés sont ceux de Figma (traits de 3 px, extrémités arrondies).
class _BellPainter extends CustomPainter {
  const _BellPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Corps (placé en 25, 24).
    final body = Path()
      ..moveTo(25 + 35, 24 + 0)
      ..cubicTo(25 + 20, 24 + 0, 25 + 9, 24 + 12, 25 + 9, 24 + 27)
      ..lineTo(25 + 9, 24 + 44)
      ..lineTo(25 + 0, 24 + 59)
      ..lineTo(25 + 70, 24 + 59)
      ..lineTo(25 + 61, 24 + 44)
      ..lineTo(25 + 61, 24 + 27)
      ..cubicTo(25 + 61, 24 + 12, 25 + 50, 24 + 0, 25 + 35, 24 + 0)
      ..close();
    canvas.drawPath(body, paint);

    // Battant (placé en 50, 91) : petit arc sous la cloche.
    final clapper = Path()
      ..moveTo(50 + 0, 91 + 0)
      ..cubicTo(50 + 0, 91 + 2.652, 50 + 1.054, 91 + 5.196, 50 + 2.929, 91 + 7.071)
      ..cubicTo(50 + 4.804, 91 + 8.946, 50 + 7.348, 91 + 10, 50 + 10, 91 + 10)
      ..cubicTo(50 + 12.652, 91 + 10, 50 + 15.196, 91 + 8.946, 50 + 17.071, 91 + 7.071)
      ..cubicTo(50 + 18.946, 91 + 5.196, 50 + 20, 91 + 2.652, 50 + 20, 91 + 0);
    canvas.drawPath(clapper, paint);

    // Quatre traits de sonnerie.
    canvas.drawLine(const Offset(60, 14), const Offset(60, 24), paint);
    canvas.drawLine(const Offset(92, 32), const Offset(99, 25), paint);
    canvas.drawLine(const Offset(98, 50), const Offset(108, 50), paint);
    canvas.drawLine(const Offset(28, 32), const Offset(21, 25), paint);
  }

  @override
  bool shouldRepaint(covariant _BellPainter oldDelegate) => oldDelegate.color != color;
}
