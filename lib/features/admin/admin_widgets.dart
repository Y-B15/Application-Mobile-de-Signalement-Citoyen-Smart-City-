import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/models/report.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/date_format.dart';
import '../../shared/widgets/city_button.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/surface_card.dart';
import 'admin_data.dart';

/// Éléments communs de l'espace agent. Fichier : lib/features/admin/admin_widgets.dart

/// Icône qui se retourne en arabe (flèches, chevrons).
Widget adminDirectionalIcon(BuildContext context, IconData icon,
    {Color? color, double? size}) {
  final rtl = Directionality.of(context) == TextDirection.rtl;
  return Transform.flip(
      flipX: rtl, child: Icon(icon, color: color, size: size));
}

IconData adminCategoryIcon(AdminItem r) {
  if (r.urgent) return Symbols.emergency_rounded;
  return switch (r.category) {
    ReportCategory.pothole => Symbols.construction_rounded,
    ReportCategory.streetLight => Symbols.lightbulb_rounded,
    ReportCategory.illegalDump => Symbols.delete_rounded,
  };
}

IconData teamServiceIcon(String service) => switch (service) {
      'Voirie' => Symbols.construction_rounded,
      'Éclairage public' => Symbols.lightbulb_rounded,
      'Propreté' => Symbols.delete_rounded,
      'Urgence' => Symbols.emergency_rounded,
      _ => Symbols.groups_rounded,
    };

Color adminStatusColor(CityAlertColors c, ReportStatus s) => switch (s) {
      ReportStatus.reported => c.reported,
      ReportStatus.inProgress => c.inProgress,
      ReportStatus.resolved => c.resolved,
    };

/// En-tête d'un onglet : retour, titre, sous-titre et action à droite.
class AdminHeader extends StatelessWidget {
  const AdminHeader(
      {super.key, required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Retour',
            icon: adminDirectionalIcon(context, Symbols.arrow_back_rounded,
                color: c.text),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title(c.text)),
                if (subtitle != null)
                  Text(subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption(c.caption)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// État vide : icône, titre, texte et bouton facultatif.
class AdminEmpty extends StatelessWidget {
  const AdminEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                  color: c.tint(c.primary), shape: BoxShape.circle),
              child: Icon(icon, size: 34, color: c.primary),
            ),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center, style: AppText.cardTitle(c.text)),
            const SizedBox(height: 6),
            Text(text,
                textAlign: TextAlign.center, style: AppText.body(c.caption)),
            if (actionLabel != null) ...[
              const SizedBox(height: 18),
              SizedBox(
                  width: 240,
                  child: CityButton(label: actionLabel!, onPressed: onAction)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Carte d'un signalement (liste de l'espace agent).
class AdminItemCard extends StatelessWidget {
  const AdminItemCard({super.key, required this.item, required this.onTap});

  final AdminItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bar = item.urgent
        ? c.urgent
        : (item.priority == 1 ? c.inProgress : c.primary);
    final tone = item.urgent ? c.urgent : c.primary;

    return SurfaceCard(
      radius: AppRadius.lg,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: bar,
                borderRadius: const BorderRadiusDirectional.only(
                  topStart: Radius.circular(AppRadius.lg),
                  bottomStart: Radius.circular(AppRadius.lg),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: SizedBox(
                        width: 54,
                        height: 54,
                        child: item.photoUrl == null
                            ? ColoredBox(
                                color: c.tint(tone),
                                child: Icon(adminCategoryIcon(item),
                                    color: tone, size: 26),
                              )
                            : Image.network(
                                item.photoUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => ColoredBox(
                                  color: c.tint(tone),
                                  child: Icon(adminCategoryIcon(item),
                                      color: tone, size: 26),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title.isEmpty
                                ? item.categoryLabel
                                : item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.cardTitle(c.text),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.address,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption(c.caption),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.teamName == null
                                ? '${item.tracking} · ${formatReportDate(item.createdAt)}'
                                : '${item.teamName} · ${formatReportDate(item.createdAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.captionStrong(c.caption),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(status: item.status),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
