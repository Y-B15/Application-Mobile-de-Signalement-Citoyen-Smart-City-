import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/fx/reveal.dart';
import '../../shared/widgets/city_button.dart';

class _ErrorScaffold extends StatelessWidget {
  const _ErrorScaffold({
    required this.icon,
    required this.title,
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: FxBackdrop(
        preset: FxPreset.emptyNotifications,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: PopIn(
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(color: c.tint(c.primary), shape: BoxShape.circle),
                      child: Icon(icon, size: 56, color: c.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(title, textAlign: TextAlign.center, style: AppText.title(c.text)),
                const SizedBox(height: 8),
                Text(text, textAlign: TextAlign.center, style: AppText.body(c.caption)),
                const SizedBox(height: 28),
                CityButton(label: actionLabel, onPressed: onAction),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Plein écran « Pas de connexion ».
class NoConnectionPage extends StatelessWidget {
  const NoConnectionPage({super.key, this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => _ErrorScaffold(
        icon: Symbols.wifi_off_rounded,
        title: 'Pas de connexion',
        text: 'Vérifiez votre réseau puis réessayez. Vos signalements créés hors ligne seront envoyés automatiquement.',
        actionLabel: 'Réessayer',
        onAction: onRetry ?? () => Navigator.of(context).maybePop(),
      );
}

/// Plein écran « Page introuvable » (route inconnue).
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) => _ErrorScaffold(
        icon: Symbols.explore_off_rounded,
        title: 'Page introuvable',
        text: 'Cette page n’existe pas ou a été déplacée.',
        actionLabel: 'Retour à l’accueil',
        onAction: () => Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false),
      );
}
