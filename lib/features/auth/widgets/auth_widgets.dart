import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_decor.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/fx/glass_sheen.dart';

/// Carte blanche des formulaires d'authentification (ombre + reflet verre).
class AuthCard extends StatelessWidget {
  const AuthCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GlassSheen(
      radius: 12,
      sweep: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Color(0x14000000), offset: Offset(0, 1), blurRadius: 3)],
        ),
        child: child,
      ),
    );
  }
}

/// Bandeau d'erreur rouge qui apparaît en douceur.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({super.key, required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: message == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.tint(c.urgent),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: c.urgent),
                ),
                child: Row(
                  children: [
                    Icon(Symbols.error_rounded, size: 20, color: c.urgent),
                    const SizedBox(width: 10),
                    Expanded(child: Text(message!, style: AppText.bodyStrong(c.urgent))),
                  ],
                ),
              ),
            ),
    );
  }
}

/// Jauge de force du mot de passe (4 segments + libellé).
class PasswordStrength extends StatelessWidget {
  const PasswordStrength({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (password.isEmpty) return const SizedBox.shrink();
    final score = Validators.passwordScore(password);
    final color = switch (score) {
      <= 1 => c.urgent,
      2 => c.reported,
      3 => c.inProgress,
      _ => c.resolved,
    };
    final label = switch (score) {
      <= 1 => 'Faible',
      2 => 'Moyen',
      3 => 'Bon',
      _ => 'Excellent',
    };
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          for (var i = 0; i < 4; i++) ...[
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 4,
                decoration: BoxDecoration(
                  color: i < score ? color : c.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            if (i < 3) const SizedBox(width: 4),
          ],
          const SizedBox(width: 10),
          SizedBox(
            width: 64,
            child: Text(label, style: AppText.captionStrong(color)),
          ),
        ],
      ),
    );
  }
}
