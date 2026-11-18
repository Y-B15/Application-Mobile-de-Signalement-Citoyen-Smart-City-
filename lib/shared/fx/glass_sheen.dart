import 'package:flutter/material.dart';

import '../../core/theme/app_decor.dart';

/// Reflet « verre » posé sur une carte : dégradé blanc en haut + liseré
/// dégradé de 1 px. Option [sweep] : un reflet diagonal traverse la carte une
/// seule fois à son apparition (700 ms).
class GlassSheen extends StatefulWidget {
  const GlassSheen({
    super.key,
    required this.child,
    this.radius = AppRadius.md,
    this.sweep = false,
  });

  final Widget child;
  final double radius;
  final bool sweep;

  @override
  State<GlassSheen> createState() => _GlassSheenState();
}

class _GlassSheenState extends State<GlassSheen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (widget.sweep && !reduce && !_started) {
      _started = true;
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.radius),
              child: CustomPaint(
                painter: _SheenPainter(
                  dark: dark,
                  radius: widget.radius,
                  progress: _c,
                  sweep: widget.sweep,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SheenPainter extends CustomPainter {
  _SheenPainter({
    required this.dark,
    required this.radius,
    required this.progress,
    required this.sweep,
  }) : super(repaint: sweep ? progress : null);

  final bool dark;
  final double radius;
  final Animation<double> progress;
  final bool sweep;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    // Reflet du haut.
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withAlpha(dark ? 26 : 140),
            Colors.white.withAlpha(0),
          ],
          stops: const [0, .6],
        ).createShader(rect),
    );

    // Liseré dégradé de 1 px (à l'intérieur).
    canvas.drawRRect(
      rr.deflate(.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withAlpha(dark ? 97 : 242),
            Colors.white.withAlpha(0),
          ],
        ).createShader(rect),
    );

    // Reflet diagonal qui traverse la carte une fois.
    final p = progress.value;
    if (sweep && p > 0 && p < 1) {
      final x = -size.height + (size.width + size.height * 2) * Curves.easeOut.transform(p);
      canvas.save();
      canvas.clipRRect(rr);
      canvas.translate(x, 0);
      final band = Rect.fromLTWH(0, 0, size.height * .8, size.height);
      canvas.drawRect(
        band,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Colors.white.withAlpha(0),
              Colors.white.withAlpha(dark ? 36 : 90),
              Colors.white.withAlpha(0),
            ],
          ).createShader(band),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_SheenPainter old) => old.dark != dark || old.radius != radius;
}
