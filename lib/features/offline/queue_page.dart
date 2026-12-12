import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/services/connectivity_service.dart';
import '../../core/services/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/widgets/city_button.dart';
import '../../shared/widgets/city_toast.dart';
import '../../shared/widgets/report_icons.dart';
import '../../shared/widgets/state_cards.dart';
import '../../shared/widgets/sub_page.dart';
import '../../shared/widgets/surface_card.dart';

/// Écran « En attente d'envoi » : signalements créés hors ligne, avec
/// « Envoyer maintenant » et suppression individuelle.
class QueuePage extends StatelessWidget {
  const QueuePage({super.key});

  String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'à l’instant';
    if (d.inHours < 1) return 'il y a ${d.inMinutes} min';
    return 'il y a ${d.inHours} h';
  }

  Future<void> _sendNow(BuildContext context) async {
    final svc = Services.connectivity;
    if (!svc.online.value) {
      CityToast.show(context, 'Toujours hors ligne', icon: Symbols.wifi_off_rounded);
      return;
    }
    final sent = await svc.flush(Services.reports);
    if (!context.mounted) return;
    CityToast.show(
      context,
      sent > 0 ? '$sent signalement(s) envoyé(s) ✓' : 'Aucun envoi effectué',
      icon: Symbols.check_circle_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final svc = Services.connectivity;

    return ListenableBuilder(
      listenable: Listenable.merge([svc.queue, svc.online, svc.flushing]),
      builder: (context, _) {
        final items = svc.queue.value;
        return SubPage(
          title: 'En attente d’envoi',
          preset: FxPreset.notifications,
          bottom: items.isEmpty
              ? null
              : CityButton(
                  label: 'Envoyer maintenant',
                  isLoading: svc.flushing.value,
                  onPressed: svc.flushing.value ? null : () => _sendNow(context),
                ),
          children: [
            if (items.isEmpty)
              EmptyStateCard(
                message: 'Aucun signalement en attente. Tout est envoyé !',
                actionLabel: 'Retour',
                onAction: () => Navigator.of(context).maybePop(),
              )
            else
              for (final q in items) ...[
                _QueueTile(item: q, ago: _ago(q.queuedAt)),
                const SizedBox(height: 10),
              ],
            if (!svc.online.value) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Symbols.wifi_off_rounded, size: 16, color: c.reported),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('Vous êtes hors ligne : l’envoi reprendra tout seul au retour du réseau.',
                        style: AppText.caption(c.caption)),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _QueueTile extends StatelessWidget {
  const _QueueTile({required this.item, required this.ago});

  final QueuedReport item;
  final String ago;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final r = item.report;
    return SurfaceCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.tint(c.reported),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(r.category.icon, size: 22, color: c.reported),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.category.label, style: AppText.cardTitle(c.text)),
                const SizedBox(height: 2),
                Text(r.address, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption(c.caption)),
                const SizedBox(height: 2),
                Text('Créé $ago · en attente', style: AppText.caption(c.reported)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Supprimer',
            icon: Icon(Symbols.delete_rounded, color: c.caption),
            onPressed: () => Services.connectivity.remove(item),
          ),
        ],
      ),
    );
  }
}
