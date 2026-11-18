import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Couleurs utilisées par les effets visuels (tirées du thème courant).
@immutable
class FxPalette {
  const FxPalette({
    required this.isDark,
    required this.bg,
    required this.prim,
    required this.mint,
    required this.amber,
    required this.red,
    required this.blue,
    required this.ink,
    required this.urgent,
  });

  final bool isDark;
  final Color bg;
  final Color prim;
  final Color mint;
  final Color amber;
  final Color red;
  final Color blue;
  final Color ink;
  final Color urgent;

  factory FxPalette.of(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    return FxPalette(
      isDark: dark,
      bg: c.background,
      prim: c.primary,
      mint: const Color(0xFF5EEAD4),
      amber: dark ? const Color(0xFFE5B53A) : const Color(0xFFF5B83D),
      red: const Color(0xFFF87171),
      blue: const Color(0xFF6FA7EB),
      ink: c.primary,
      urgent: c.urgent,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FxPalette &&
      other.isDark == isDark &&
      other.bg == bg &&
      other.prim == prim;

  @override
  int get hashCode => Object.hash(isDark, bg, prim);
}
