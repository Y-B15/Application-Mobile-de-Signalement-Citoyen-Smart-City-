import 'package:flutter/material.dart';

import '../../core/theme/app_decor.dart';

/// Effet « pression » des boutons principaux (Figma : « While pressing »).
///
/// Pendant l'appui : échelle 95 % et fond assombri de 10 %, avec un léger
/// rebond (≈150 ms). N'intercepte pas le toucher : `onTap` reste sur l'enfant.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.radius = AppRadius.sm,
    this.circle = false,
    this.scale = .95,
    this.darken = .10,
  });

  final Widget child;
  final bool enabled;
  final double radius;
  final bool circle;
  final double scale;
  final double darken;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final d = reduce ? Duration.zero : const Duration(milliseconds: 150);
    final pressed = _down && widget.enabled;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: pressed ? widget.scale : 1,
        duration: d,
        curve: pressed ? Curves.easeOut : Curves.easeOutBack,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child,
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: pressed ? widget.darken : 0,
                  duration: d,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black,
                      shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
                      borderRadius:
                          widget.circle ? null : BorderRadius.circular(widget.radius),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
