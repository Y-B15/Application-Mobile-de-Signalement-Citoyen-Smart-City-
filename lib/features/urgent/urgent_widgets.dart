import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/glow.dart';
import '../../shared/fx/pressable_scale.dart';

/// Liseré rouge de 4 px en haut des écrans « Signalement urgent ».
class UrgentAccent extends StatelessWidget {
  const UrgentAccent({super.key});

  @override
  Widget build(BuildContext context) =>
      Container(height: 4, color: context.colors.urgent);
}

/// Barre de titre rouge : bouton retour/fermer + titre.
class UrgentAppBar extends StatelessWidget {
  const UrgentAppBar({super.key, required this.title, this.icon = Symbols.arrow_back_rounded});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Tooltip(
            message: 'Retour',
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(context).maybePop(),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(icon, size: 24, color: c.text),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(child: Text(title, style: AppText.title(c.urgent))),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

/// Bouton rouge plein (52 px) avec lueur rouge et effet « pressé ».
class UrgentButton extends StatelessWidget {
  const UrgentButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null && !isLoading;
    final shape = BorderRadius.circular(AppRadius.md);

    return PressableScale(
      enabled: enabled,
      radius: AppRadius.md,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          boxShadow: enabled ? cityGlow(c.urgent, dark: context.isDark) : null,
        ),
        child: Material(
          color: enabled ? c.urgent : c.urgent.withAlpha(120),
          borderRadius: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: SizedBox(
              height: 52,
              child: Center(
                child: isLoading
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: c.onPrimary),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 20, color: c.onPrimary),
                          const SizedBox(width: 8),
                          Text(label, style: AppText.cardTitle(c.onPrimary)),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lien discret « Danger immédiat ? » affiché en haut de « Nouveau signalement ».
class UrgentLink extends StatelessWidget {
  const UrgentLink({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.tint(c.urgent),
      borderRadius: BorderRadius.circular(AppRadius.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(Symbols.warning_rounded, size: 20, color: c.urgent),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Danger immédiat ? Signalement urgent',
                    style: AppText.bodyStrong(c.urgent)),
              ),
              Icon(Symbols.chevron_right_rounded, size: 20, color: c.urgent),
            ],
          ),
        ),
      ),
    );
  }
}
