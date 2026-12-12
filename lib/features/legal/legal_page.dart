import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/widgets/sub_page.dart';

/// Texte juridique en sections (conditions d'utilisation / confidentialité).
///
/// ⚠ Textes modèles : à faire relire et adapter par un juriste (loi 09-08 au
/// Maroc / RGPD selon les utilisateurs) avant la mise en production.
class LegalPage extends StatelessWidget {
  const LegalPage({super.key, required this.title, required this.sections});

  final String title;
  final List<(String, String)> sections;

  factory LegalPage.terms() => const LegalPage(title: 'Conditions d’utilisation', sections: _terms);
  factory LegalPage.privacy() => const LegalPage(title: 'Politique de confidentialité', sections: _privacy);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SubPage(
      title: title,
      preset: FxPreset.settings,
      children: [
        Text('Dernière mise à jour : 1er novembre 2026', style: AppText.caption(c.caption)),
        const SizedBox(height: 16),
        for (final (heading, body) in sections) ...[
          Text(heading, style: AppText.cardTitle(c.text)),
          const SizedBox(height: 6),
          Text(body, style: AppText.body(c.text)),
          const SizedBox(height: 18),
        ],
      ],
    );
  }
}

const List<(String, String)> _terms = [
  ('1. Objet', 'CityAlert permet aux habitants de signaler des anomalies urbaines (nids-de-poule, éclairage défectueux, dépôts sauvages…) aux services de la ville et d’en suivre le traitement.'),
  ('2. Compte', 'Vous êtes responsable de la confidentialité de votre mot de passe. Les informations fournies à l’inscription doivent être exactes.'),
  ('3. Contenus', 'Vos signalements, photos et commentaires doivent être véridiques, respectueux et ne pas porter atteinte aux droits de tiers. Les contenus illicites ou abusifs peuvent être supprimés.'),
  ('4. Signalements urgents', 'Le signalement « urgent » est réservé aux dangers immédiats. En cas de danger vital, appelez aussi les secours (15 – Protection civile). Tout usage abusif peut entraîner la suspension du compte.'),
  ('5. Responsabilité', 'La ville s’efforce de traiter les signalements dans les meilleurs délais, sans garantie de délai d’intervention.'),
  ('6. Modification', 'Ces conditions peuvent évoluer ; vous serez informé des changements importants.'),
];

const List<(String, String)> _privacy = [
  ('Données collectées', 'Nom, adresse e-mail, téléphone (facultatif), position GPS au moment du signalement, photos et description des signalements.'),
  ('Utilisation', 'Ces données servent à créer et traiter vos signalements, à vous informer de leur avancement et à produire des statistiques anonymes pour la ville.'),
  ('Position', 'Votre position n’est utilisée que lorsque vous créez un signalement ou utilisez la carte. Elle n’est pas suivie en arrière-plan.'),
  ('Partage', 'Vos signalements (sans votre nom complet) sont visibles sur la carte publique. Vos données ne sont jamais vendues.'),
  ('Conservation', 'Les données sont conservées tant que votre compte existe. Vous pouvez supprimer votre compte à tout moment depuis les paramètres.'),
  ('Vos droits', 'Vous pouvez accéder à vos données, les corriger ou demander leur suppression en écrivant à privacy@cityalert.example.'),
];
