import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;

/// Avatar rond : photo de profil si elle existe, sinon les initiales.
/// Fichier : lib/shared/widgets/user_avatar.dart
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.initials,
    required this.size,
    required this.background,
    required this.textStyle,
    this.photoUrl,
    this.borderColor,
  });

  final String initials;
  final String? photoUrl;
  final double size;
  final Color background;
  final TextStyle textStyle;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final letters = Text(initials, style: textStyle);
    final url = photoUrl;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: (url == null || url.isEmpty)
          ? letters
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) => progress == null ? child : letters,
              errorBuilder: (_, __, ___) => letters,
            ),
    );
  }
}
