import 'package:flutter/material.dart';

import 'state_cards.dart';

/// Affiche, selon l'état : des cartes « squelette » (chargement), la carte
/// d'erreur avec « Réessayer », ou le contenu.
class LoadStateView extends StatelessWidget {
  const LoadStateView({
    super.key,
    required this.loading,
    required this.hasError,
    required this.onRetry,
    required this.child,
    this.skeletons = 3,
  });

  final bool loading;
  final bool hasError;
  final VoidCallback onRetry;
  final Widget child;
  final int skeletons;

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (hasError) {
      content = ListView(
        key: const ValueKey('error'),
        padding: const EdgeInsets.all(16),
        children: [ErrorStateCard(onRetry: onRetry)],
      );
    } else if (loading) {
      content = ListView(
        key: const ValueKey('loading'),
        padding: const EdgeInsets.all(16),
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < skeletons; i++) ...[
            const SkeletonCard(),
            const SizedBox(height: 12),
          ],
        ],
      );
    } else {
      content = KeyedSubtree(key: const ValueKey('content'), child: child);
    }
    return AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: content);
  }
}
