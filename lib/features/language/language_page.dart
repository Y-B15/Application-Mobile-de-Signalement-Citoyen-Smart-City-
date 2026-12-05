import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/state/locale_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/widgets/city_toast.dart';
import '../../shared/widgets/sub_page.dart';
import '../../shared/widgets/surface_card.dart';

/// Écran « Langue ». Seul le français est disponible pour l'instant ; les
/// autres langues sont déjà listées (le choix est mémorisé dans `localeNotifier`).
class LanguagePage extends StatelessWidget {
  const LanguagePage({super.key});

  static const List<(String, String, bool)> _languages = [
    ('fr', 'Français', true),
    ('ar', 'العربية', false),
    ('en', 'English', false),
  ];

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
                for (var i = 0; i < _languages.length; i++) ...[
                  InkWell(
                    onTap: () {
                      final (code, name, ready) = _languages[i];
                      if (!ready) {
                        CityToast.show(context, '$name : traduction bientôt disponible',
                            icon: Symbols.language_rounded);
                        return;
                      }
                      localeNotifier.value = code;
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Icon(Symbols.language_rounded, color: c.caption),
                          const SizedBox(width: 12),
                          Expanded(child: Text(_languages[i].$2, style: AppText.body(c.text))),
                          if (!_languages[i].$3)
                            Text('Bientôt', style: AppText.caption(c.caption))
                          else if (current == _languages[i].$1)
                            Icon(Symbols.check_circle_rounded, color: c.primary),
                        ],
                      ),
                    ),
                  ),
                  if (i < _languages.length - 1) Divider(height: 1, color: c.line),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
