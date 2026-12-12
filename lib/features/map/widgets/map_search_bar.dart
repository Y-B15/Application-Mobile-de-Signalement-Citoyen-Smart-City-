import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_decor.dart';
import '../../../core/theme/app_text.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../../shared/widgets/user_avatar.dart';

/// Barre de recherche flottante (Figma : « Search », rayon 8). Toucher la barre
/// ouvre l'écran de recherche. À droite : la photo de profil ou les initiales.
/// Fichier : lib/features/map/widgets/map_search_bar.dart
class MapSearchBar extends StatelessWidget {
  const MapSearchBar({super.key, required this.initials, required this.onTap, this.photoUrl});

  final String initials;
  final String? photoUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SurfaceCard(
      radius: AppRadius.sm,
      padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
      onTap: onTap,
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            Icon(Symbols.search_rounded, size: 20, color: c.caption),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Rechercher un signalement ou une adresse…',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(c.caption),
              ),
            ),
            const SizedBox(width: 12),
            UserAvatar(
              initials: initials,
              photoUrl: photoUrl,
              size: 34,
              background: c.primary,
              textStyle: AppText.captionStrong(c.surface),
            ),
          ],
        ),
      ),
    );
  }
}
