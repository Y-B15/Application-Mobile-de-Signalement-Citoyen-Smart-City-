import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Secousse ±5° deux fois (≈300 ms) au toucher — badge verrouillé.
class ShakeOnTap extends StatefulWidget {
  const ShakeOnTap({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<ShakeOnTap> createState() => _ShakeOnTapState();
}

class _ShakeOnTapState extends State<ShakeOnTap> with SingleTickerProviderStateMixin {
  static const List<double> _angles = [0, 5, -5, 5, -5, 0];

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final Animation<double> _a = TweenSequence<double>([
    for (var i = 0; i < _angles.length - 1; i++)
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: _angles[i], end: _angles[i + 1])
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 1,
      ),
  ]).animate(_c);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _tap() {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!reduce) {
      HapticFeedback.lightImpact();
      _c.forward(from: 0);
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      child: AnimatedBuilder(
        animation: _a,
        child: widget.child,
        builder: (context, child) =>
            Transform.rotate(angle: _a.value * math.pi / 180, child: child),
      ),
    );
  }
}
