import 'package:cityalert/core/i18n/text.dart';
import 'package:cityalert/core/i18n/translator.dart';
import 'package:flutter/material.dart' hide Text;

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_decor.dart';
import '../../../core/theme/app_text.dart';

/// Champ de saisie d'authentification (Figma : « input-email » / « input-password »).
///
/// Structure : label (12/600 captionStrong, couleur caption) au-dessus d'un
/// champ [width]×40 (radius 8, bg surface, ombre Elevation 1). Gère l'erreur
/// de validation ([errorText]) et un bouton d'icône (afficher / masquer le
/// mot de passe via [onIconTap]).
class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.label,
    required this.hintText,
    required this.icon,
    this.obscureText = false,
    this.controller,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.onIconTap,
    this.errorText,
    this.enabled = true,
    this.autofillHints,
    this.width = 280,
  });

  final String label;
  final String hintText;
  final IconData icon;
  final bool obscureText;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onIconTap;
  final String? errorText;
  final bool enabled;
  final Iterable<String>? autofillHints;
  final double width;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  late final FocusNode _focus;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus = FocusNode()..addListener(_refresh);
  }

  void _refresh() => setState(() => _focused = _focus.hasFocus);

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasError = widget.errorText != null;

    final border = BoxDecoration(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      border: hasError
          ? Border.all(color: c.urgent, width: 1.2)
          : (_focused ? Border.all(color: c.tint(c.primary), width: 1) : null),
      boxShadow: AppShadows.elevation1,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.label, style: AppText.captionStrong(c.caption)),
        const SizedBox(height: 8),
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: widget.width,
          height: 40,
          decoration: border,
          child: Row(
            children: [
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  obscureText: widget.obscureText,
                  obscuringCharacter: '•',
                  style: AppText.body(c.text),
                  cursorColor: c.primary,
                  textInputAction: widget.textInputAction,
                  keyboardType: widget.keyboardType,
                  autofillHints: widget.autofillHints,
                  onSubmitted: widget.onSubmitted,
                  onChanged: widget.onChanged,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    hintText: tr(widget.hintText),
                    hintStyle: AppText.body(c.caption),
                  ),
                ),
              ),
              if (widget.onIconTap != null)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onIconTap,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(widget.icon, size: 24, color: c.caption),
                  ),
                )
              else
                Icon(widget.icon, size: 24, color: hasError ? c.urgent : c.caption),
              const SizedBox(width: 12),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.topLeft,
          child: hasError
              ? Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: SizedBox(
                    width: widget.width.isFinite ? widget.width : null,
                    child: Text(widget.errorText!, style: AppText.captionStrong(c.urgent)),
                  ),
                )
              : const SizedBox(width: 0, height: 0),
        ),
      ],
    );
  }
}
