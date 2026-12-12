import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../shared/widgets/user_avatar.dart';

/// Avatar de 96 px (photo ou initiales) avec la pastille d'édition de 36 px en
/// bas à droite. Zone totale : 104 px. Pendant l'envoi, un cercle de chargement
/// recouvre la photo.
/// Fichier : lib/features/profile_edit/widgets/avatar_editor.dart
class AvatarEditor extends StatelessWidget {
  const AvatarEditor({
    super.key,
    required this.initials,
    required this.onEdit,
    this.photoUrl,
    this.uploading = false,
  });

  final String initials;
  final String? photoUrl;
  final bool uploading;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SizedBox(
      width: 104,
      height: 104,
      child: Stack(
        children: [
          UserAvatar(
            initials: initials,
            photoUrl: photoUrl,
            size: 96,
            background: c.tint(c.primary),
            borderColor: c.primary,
            textStyle: AppText.display(c.primary),
          ),
          if (uploading)
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 8),
                child: DecoratedBox(
                  decoration: const BoxDecoration(color: Colors.black38, shape: BoxShape.circle),
                  child: Center(
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 3, color: c.onPrimary),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Semantics(
              button: true,
              label: 'Changer la photo de profil',
              child: Material(
                color: c.primary,
                clipBehavior: Clip.antiAlias,
                shape: CircleBorder(side: BorderSide(color: c.background, width: 3)),
                child: InkWell(
                  onTap: uploading ? null : onEdit,
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(Symbols.edit_rounded, size: 18, color: c.onPrimary),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
