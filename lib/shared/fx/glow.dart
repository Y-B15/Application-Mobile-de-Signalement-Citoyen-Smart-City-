import 'package:flutter/material.dart';

/// Lueur colorée sous les boutons principaux (Figma : ombre portée primaire
/// 38 % clair / 42 % sombre, décalage Y 6, flou 18, étalement −2).
List<BoxShadow> cityGlow(Color base, {required bool dark}) => [
      BoxShadow(
        color: base.withAlpha(dark ? 107 : 97),
        offset: const Offset(0, 6),
        blurRadius: 18,
        spreadRadius: -2,
      ),
    ];
