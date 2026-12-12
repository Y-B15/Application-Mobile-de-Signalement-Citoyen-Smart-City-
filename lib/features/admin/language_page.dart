import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/state/locale_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/widgets/sub_page.dart';
import '../../shared/widgets/surface_card.dart';

/// Écran « Langue » : français, English, العربية. Le choix est appliqué tout de
/// suite (textes et sens d'écriture) et mémorisé sur le téléphone.
/// Fichier : lib/features/language/language_page.dart
class LanguagePage extends StatelessWidget {
  const LanguagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ValueListenableBuilder<String>(
      valueListenable: localeNotifier,
      builder: (context, current, _) => SubPage(
        title: 'Langue',
        preset: FxPreset.settings,
        children: [
          Text('Choisissez la langue de l’application.', style: AppText.body(c.caption)),
          const SizedBox(height: 16),
          SurfaceCard(
            outlined: true,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < supportedLangCodes.length; i++) ...[
                  InkWell(
                    onTap: () => setAppLocale(supportedLangCodes[i]),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Icon(Symbols.language_rounded, color: c.caption),
                          const SizedBox(width: 12),
                          Expanded(
                            // Le nom d'une langue reste dans sa propre langue.
                            child: m.Text(
                              localeLabel(supportedLangCodes[i]),
                              style: AppText.body(c.text),
                            ),
                          ),
                          if (current == supportedLangCodes[i]) Icon(Symbols.check_circle_rounded, color: c.primary),
                        ],
                      ),
                    ),
                  ),
                  if (i < supportedLangCodes.length - 1) Divider(height: 1, color: c.line),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
