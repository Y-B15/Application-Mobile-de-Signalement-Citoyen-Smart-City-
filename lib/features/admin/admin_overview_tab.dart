import 'dart:math' as math;

import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/state/locale_store.dart';
import '../../core/state/profile_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/widgets/user_avatar.dart';
import '../../shared/widgets/surface_card.dart';
import 'admin_data.dart';
import 'admin_widgets.dart';

/// Onglet « Accueil » de l'espace agent : chiffres clés, répartition, tendance,
/// équipes et activité récente, le tout en temps réel.
/// Fichier : lib/features/admin/admin_overview_tab.dart
class AdminOverviewTab extends StatelessWidget {
  const AdminOverviewTab({
    super.key,
    required this.store,
    required this.onOpenReports,
    required this.onOpenTeams,
    required this.onOpenItem,
  });

  final AdminStore store;
  final void Function(AdminFilter) onOpenReports;
  final VoidCallback onOpenTeams;
  final void Function(AdminItem) onOpenItem;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        ValueListenableBuilder<UserProfile>(
          valueListenable: profileNotifier,
          builder: (_, p, __) {
            final parts = p.name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
            return AdminHeader(
              title: parts.isEmpty ? 'Bonjour' : 'Bonjour, ${parts.first}',
              subtitle: 'Espace agent · données en direct',
              trailing: UserAvatar(
                initials: p.initials,
                photoUrl: p.photoUrl,
                size: 40,
                background: c.primary,
                textStyle: AppText.captionStrong(c.onPrimary),
              ),
            );
          },
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              if (store.loading) return Center(child: CircularProgressIndicator(color: c.primary));
              if (store.error && store.reports.isEmpty) {
                return const AdminEmpty(
                  icon: Symbols.cloud_off_rounded,
                  title: 'Impossible de charger les données',
                  text: 'Vérifiez votre connexion et vos droits d’agent.',
                );
              }
              return _body(context, c);
            },
          ),
        ),
      ],
    );
  }

  Widget _body(BuildContext context, CityAlertColors c) {
    final urgent = store.count(AdminFilter.urgent);
    final recent = store.reports.take(5).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        if (urgent > 0) ...[
          _UrgentBanner(count: urgent, onTap: () => onOpenReports(AdminFilter.urgent)),
          const SizedBox(height: 12),
        ],
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.25,
          children: [
            _Kpi(
              icon: Symbols.assignment_late_rounded,
              color: c.reported,
              value: '${store.count(AdminFilter.toAssign)}',
              label: 'À assigner',
              onTap: () => onOpenReports(AdminFilter.toAssign),
            ),
            _Kpi(
              icon: Symbols.engineering_rounded,
              color: c.inProgress,
              value: '${store.count(AdminFilter.inProgress)}',
              label: 'En cours',
              onTap: () => onOpenReports(AdminFilter.inProgress),
            ),
            _Kpi(
              icon: Symbols.task_alt_rounded,
              color: c.resolved,
              value: '${store.resolvedToday}',
              label: 'Résolus aujourd’hui',
              onTap: () => onOpenReports(AdminFilter.resolved),
            ),
            _Kpi(
              icon: Symbols.percent_rounded,
              color: c.primary,
              value: '${store.resolutionRate} %',
              label: 'Taux de résolution',
            ),
          ],
        ),
        const SizedBox(height: 20),
        _Section(title: 'Répartition des signalements', child: _Distribution(store: store)),
        const SizedBox(height: 16),
        _Section(title: 'Nouveaux signalements · 7 jours', child: _Trend(store: store)),
        const SizedBox(height: 20),
        _SectionHeader(title: 'Équipes', action: 'Gérer', onAction: onOpenTeams),
        const SizedBox(height: 10),
        _TeamsStrip(store: store, onTap: onOpenTeams),
        const SizedBox(height: 20),
        _SectionHeader(title: 'Activité récente', action: 'Tout voir', onAction: () => onOpenReports(AdminFilter.all)),
        const SizedBox(height: 10),
        if (recent.isEmpty)
          Text('Aucun signalement pour le moment.', style: AppText.body(c.caption))
        else
          for (final r in recent) ...[
            AdminItemCard(item: r, onTap: () => onOpenItem(r)),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _UrgentBanner extends StatelessWidget {
  const _UrgentBanner({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.urgent,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(Symbols.emergency_rounded, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  count == 1 ? '$count urgent à traiter' : '$count urgents à traiter',
                  style: AppText.cardTitle(Colors.white),
                ),
              ),
              adminDirectionalIcon(context, Symbols.chevron_right_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.icon, required this.color, required this.value, required this.label, this.onTap});

  final IconData icon;
  final Color color;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SurfaceCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: c.tint(color), borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Icon(icon, size: 20, color: color),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: AppText.display(c.text))),
              Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.caption(c.caption)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SurfaceCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.cardTitle(c.text)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.action, required this.onAction});

  final String title;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(child: Text(title, style: AppText.cardTitle(c.text))),
        TextButton(onPressed: onAction, child: Text(action, style: AppText.bodyStrong(c.primary))),
      ],
    );
  }
}

class _Distribution extends StatelessWidget {
  const _Distribution({required this.store});

  final AdminStore store;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final a = store.count(AdminFilter.toAssign);
    final b = store.count(AdminFilter.inProgress);
    final d = store.count(AdminFilter.resolved);
    final rows = [
      ('Signalés', a, c.reported),
      ('En cours', b, c.inProgress),
      ('Résolus', d, c.resolved),
    ];
    return Row(
      children: [
        SizedBox(
          width: 112,
          height: 112,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(112, 112),
                painter: _DonutPainter(values: [a, b, d], colors: [c.reported, c.inProgress, c.resolved], track: c.line),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${a + b + d}', style: AppText.title(c.text)),
                  Text('Total', style: AppText.caption(c.caption)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            children: [
              for (final r in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Container(width: 10, height: 10, decoration: BoxDecoration(color: r.$3, shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(r.$1, style: AppText.body(c.text))),
                      Text('${r.$2}', style: AppText.bodyStrong(c.text)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.values, required this.colors, required this.track});

  final List<int> values;
  final List<Color> colors;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    final total = values.fold<int>(0, (sum, v) => sum + v);
    if (total == 0) return;
    final parts = values.where((v) => v > 0).length;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      if (values[i] == 0) continue;
      final sweep = values[i] / total * math.pi * 2;
      canvas.drawArc(
        rect,
        start,
        math.max(0.02, sweep - (parts > 1 ? 0.06 : 0)),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = colors[i],
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.values.join(',') != values.join(',') || old.track != track;
}

class _Trend extends StatelessWidget {
  const _Trend({required this.store});

  final AdminStore store;

  static const _fr = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
  static const _en = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _ar = ['ن', 'ث', 'ع', 'خ', 'ج', 'س', 'ح'];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final data = store.last7Days;
    final maxV = math.max(1, data.fold<int>(0, (m, e) => math.max(m, e.$2)));
    final lang = localeNotifier.value;
    final labels = lang == 'ar' ? _ar : (lang == 'en' ? _en : _fr);

    return SizedBox(
      height: 130,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final e in data)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('${e.$2}', style: AppText.captionStrong(e.$2 == 0 ? c.caption : c.text)),
                  const SizedBox(height: 4),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    width: 18,
                    height: 6 + 70 * e.$2 / maxV,
                    decoration: BoxDecoration(
                      color: e.$2 == 0 ? c.line : c.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(labels[e.$1.weekday - 1], style: AppText.caption(c.caption)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TeamsStrip extends StatelessWidget {
  const _TeamsStrip({required this.store, required this.onTap});

  final AdminStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (store.teams.isEmpty) {
      return SurfaceCard(
        radius: AppRadius.lg,
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Row(
          children: [
            Icon(Symbols.group_add_rounded, color: c.primary),
            const SizedBox(width: 12),
            Expanded(child: Text('Aucune équipe. Touchez pour en ajouter.', style: AppText.body(c.text))),
          ],
        ),
      );
    }
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: store.teams.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final t = store.teams[i];
          final busy = store.activeJobs(t);
          return SizedBox(
            width: 160,
            child: SurfaceCard(
              radius: AppRadius.lg,
              padding: const EdgeInsets.all(12),
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(teamServiceIcon(t.service), size: 18, color: c.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyStrong(c.text)),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(color: t.available ? c.resolved : c.urgent, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          t.available ? 'Disponible' : 'Occupée',
                          style: AppText.caption(c.caption),
                        ),
                      ),
                      Text('$busy', style: AppText.captionStrong(c.text)),
                      const SizedBox(width: 2),
                      Icon(Symbols.engineering_rounded, size: 14, color: c.caption),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
