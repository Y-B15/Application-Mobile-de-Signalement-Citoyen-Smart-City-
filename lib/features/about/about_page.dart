import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/services/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/widgets/city_toast.dart';
import '../../shared/widgets/sub_page.dart';
import '../help/help_page.dart';
import '../legal/legal_page.dart';
import '../settings/widgets/settings_group.dart';

/// Écran « À propos » : version, liens légaux, licences et contact.
///
/// Astuce de démonstration : un appui long sur « Version » simule la perte /
/// le retour du réseau (bannière « Hors ligne »).
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const String version = '1.0.0';
  static const String buildNumber = '1';

  void _toggleOffline(BuildContext context) {
    final online = Services.connectivity.online.value;
    Services.connectivity.setOnline(!online);
    CityToast.show(
      context,
      online ? 'Mode hors ligne activé (démo)' : 'Connexion rétablie (démo)',
      icon: online ? Symbols.wifi_off_rounded : Symbols.wifi_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SubPage(
      title: 'À propos',
      preset: FxPreset.onboarding2,
      children: [
        const SizedBox(height: 12),
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: c.primary,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Icon(Symbols.location_city_rounded, size: 48, color: c.onPrimary),
          ),
        ),
        const SizedBox(height: 14),
        Center(child: Text('CityAlert', style: AppText.display(c.text))),
        const SizedBox(height: 4),
        Center(
          child: Text('Signalez. Suivez. Améliorez votre quartier.', style: AppText.body(c.caption)),
        ),
        const SizedBox(height: 24),
        SettingsGroup(
          title: 'Informations',
          children: [
            GestureDetector(
              onLongPress: () => _toggleOffline(context),
              child: const SettingsRow(
                icon: Symbols.verified_rounded,
                label: 'Version',
                value: '$version ($buildNumber)',
              ),
            ),
            SettingsRow(
              icon: Symbols.description_rounded,
              label: 'Conditions d’utilisation',
              showChevron: true,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => LegalPage.terms()),
              ),
            ),
            SettingsRow(
              icon: Symbols.shield_rounded,
              label: 'Politique de confidentialité',
              showChevron: true,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => LegalPage.privacy()),
              ),
            ),
            SettingsRow(
              icon: Symbols.gavel_rounded,
              label: 'Licences open source',
              showChevron: true,
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'CityAlert',
                applicationVersion: version,
              ),
            ),
            SettingsRow(
              icon: Symbols.help_rounded,
              label: 'Aide et contact',
              showChevron: true,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const HelpPage()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Center(
          child: Text('© 2026 Ville de Casablanca', style: AppText.caption(c.caption)),
        ),
      ],
    );
  }
}
