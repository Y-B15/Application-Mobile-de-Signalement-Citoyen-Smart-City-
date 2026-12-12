import 'package:cityalert/core/i18n/text.dart';
import 'package:cityalert/core/i18n/translator.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/widgets/city_button.dart';
import '../../shared/widgets/city_toast.dart';
import '../../shared/widgets/sub_page.dart';
import '../../shared/widgets/surface_card.dart';

/// Écran « Aide et contact » : questions fréquentes (accordéon) + formulaire
/// de contact du support.
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  static const List<(String, String)> _faq = [
    ('Comment faire un signalement ?', 'Touchez « Signaler », prenez une photo, choisissez la catégorie, vérifiez la position puis envoyez. Vous recevez un numéro de suivi.'),
    ('Combien de temps pour une intervention ?', 'Le délai dépend de la catégorie et de l’urgence. Vous êtes prévenu à chaque changement de statut : Signalé, En cours, Résolu.'),
    ('Qu’est-ce qu’un signalement urgent ?', 'Il est réservé aux dangers immédiats (incendie, fuite de gaz, câble tombé, effondrement). En cas de danger vital, appelez aussi le 15.'),
    ('Puis-je modifier ou supprimer un signalement ?', 'Oui, tant qu’il n’est pas résolu : ouvrez-le puis touchez le menu ⋮ en haut à droite.'),
    ('Mes données sont-elles protégées ?', 'Votre nom complet n’apparaît jamais sur la carte publique. Consultez la politique de confidentialité dans « À propos ».'),
    ('Pourquoi mon signalement est « hors ligne » ?', 'Sans réseau, le signalement est mis en file d’attente et envoyé automatiquement au retour de la connexion.'),
  ];

  void _contact(BuildContext context) {
    final c = context.colors;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (_) => const _ContactSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SubPage(
      title: 'Aide et contact',
      preset: FxPreset.settings,
      bottom: CityButton(
        label: 'Contacter le support',
        onPressed: () => _contact(context),
      ),
      children: [
        Text('Questions fréquentes', style: AppText.title(c.text)),
        const SizedBox(height: 12),
        SurfaceCard(
          outlined: true,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < _faq.length; i++) ...[
                Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    iconColor: c.primary,
                    collapsedIconColor: c.caption,
                    title: Text(_faq[i].$1, style: AppText.bodyStrong(c.text)),
                    children: [Text(_faq[i].$2, style: AppText.body(c.caption))],
                  ),
                ),
                if (i < _faq.length - 1) Divider(height: 1, color: c.line),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ContactSheet extends StatefulWidget {
  const _ContactSheet();

  @override
  State<_ContactSheet> createState() => _ContactSheetState();
}

class _ContactSheetState extends State<_ContactSheet> {
  static const List<String> _subjects = ['Problème technique', 'Question', 'Suggestion', 'Autre'];
  final TextEditingController _message = TextEditingController();
  int _subject = 0;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_message.text.trim().length < 10) {
      setState(() => _error = 'Décrivez votre demande en quelques mots (10 caractères minimum).');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    // TODO(backend): écrire dans Firestore `support_tickets` (ou appeler une Cloud Function).
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    Navigator.of(context).pop();
    CityToast.show(context, 'Message envoyé ✓', icon: Symbols.check_circle_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Contacter le support', style: AppText.title(c.text)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _subjects.length; i++)
                  GestureDetector(
                    onTap: () => setState(() => _subject = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: i == _subject ? c.primary : c.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: i == _subject ? c.primary : c.line),
                      ),
                      child: Text(_subjects[i],
                          style: i == _subject ? AppText.bodyStrong(c.onPrimary) : AppText.body(c.text)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _message,
              minLines: 4,
              maxLines: 6,
              maxLength: 500,
              style: AppText.body(c.text),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              decoration: InputDecoration(
                hintText: tr('Votre message…'),
                hintStyle: AppText.body(c.caption),
                filled: true,
                fillColor: c.background,
                errorText: _error,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  borderSide: BorderSide(color: c.line),
                ),
              ),
            ),
            const SizedBox(height: 12),
            CityButton(label: 'Envoyer', isLoading: _sending, onPressed: _sending ? null : _send),
          ],
        ),
      ),
    );
  }
}
