import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../../shared/widgets/user_avatar.dart';

/// Carte de profil : avatar rond de 52 px avec initiales, nom et ville.
/// Figma : « Profile Header » (padding 8, espace 12, hauteur 68).
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.name,
    required this.subtitle,
    this.photoUrl,
  });

  final String name;
  final String subtitle;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SurfaceCard(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          UserAvatar(
            initials: _initials(name),
            photoUrl: photoUrl,
            size: 52,
            background: c.primary,
            textStyle: AppText.cardTitle(c.onPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.cardTitle(c.text)),
                const SizedBox(height: 4),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(c.caption)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// « Yassine B. » devient « YB ».
  static String _initials(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
