import 'package:flutter/material.dart';

import '../fx/fx_backdrop.dart';
import 'city_app_bar.dart';

/// Gabarit commun des écrans secondaires : fond d'effets + barre de titre +
/// liste défilante (+ zone fixe en bas pour le bouton principal).
class SubPage extends StatelessWidget {
  const SubPage({
    super.key,
    required this.title,
    required this.preset,
    required this.children,
    this.bottom,
    this.trailingIcon,
    this.onTrailingTap,
    this.trailingLabel,
  });

  final String title;
  final FxPreset preset;
  final List<Widget> children;

  /// Zone fixe sous la liste (bouton « Enregistrer »...).
  final Widget? bottom;
  final IconData? trailingIcon;
  final VoidCallback? onTrailingTap;
  final String? trailingLabel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FxBackdrop(
        preset: preset,
        child: SafeArea(
          child: Column(
            children: [
              CityAppBar(
                title: title,
                trailingIcon: trailingIcon,
                onTrailingTap: onTrailingTap,
                trailingLabel: trailingLabel,
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: children,
                ),
              ),
              if (bottom != null)
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: bottom),
            ],
          ),
        ),
      ),
    );
  }
}
