import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Mouvement d'ambiance d'une couche d'effet (boucle lente, très discrète).
///
/// Les couches sont dessinées UNE fois (mises en cache par `RepaintBoundary`) ;
/// seul un `Transform` / `Opacity` est animé, donc le coût est minimal.
@immutable
class FxMotion {
  const FxMotion({
    this.dx = 0,
    this.dy = 0,
    this.period = 10,
    this.phase = 0,
    this.scale = 0,
    this.fadeMin = 1,
    this.spin = 0,
    this.pivot,
  });

  /// Amplitude du déplacement en pixels.
  final double dx;
  final double dy;

  /// Durée d'une boucle, en secondes.
  final double period;

  /// Décalage de phase (0 à 1).
  final double phase;

  /// Amplitude du « souffle » (0.05 = ±5 %).
  final double scale;

  /// Opacité minimale (1 = pas de clignotement).
  final double fadeMin;

  /// Durée d'un tour complet en secondes (0 = pas de rotation).
  final double spin;

  /// Centre de rotation / d'échelle, en pixels depuis le coin haut-gauche.
  final Offset? pivot;

  static const FxMotion none = FxMotion();

  bool get isStatic =>
      dx == 0 && dy == 0 && scale == 0 && fadeMin >= 1 && spin == 0;

  /// Valeurs à l'instant [seconds].
  ({double x, double y, double s, double o, double r}) at(double seconds) {
    final ang = 2 * math.pi * (seconds / period + phase);
    final sine = math.sin(ang);
    return (
      x: dx * sine,
      y: dy * math.cos(ang),
      s: 1 + scale * sine,
      o: fadeMin + (1 - fadeMin) * (0.5 + 0.5 * sine),
      r: spin > 0 ? 2 * math.pi * seconds / spin : 0,
    );
  }
}
