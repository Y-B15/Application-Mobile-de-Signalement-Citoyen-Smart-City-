import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/models/admin.dart';
import '../../core/models/report.dart';
import '../../core/services/reports_events.dart';
import '../../core/services/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/widgets/city_app_bar.dart';
import '../../shared/widgets/city_button.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/surface_card.dart';
import '../dashboard/dashboard_page.dart';
import '../stats/stats_page.dart';
import 'admin_reports_page.dart';
import 'teams_page.dart';

/// Tableau de bord agent adapté au téléphone (sans défilement horizontal).
/// Sur grand écran (tablette, web), on garde le tableau de bord complet.
/// Fichier : lib/features/admin/admin_home_page.dart
class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width >= 900) return const DashboardPage();
    return const _PhoneDashboard();
  }
}

class _PhoneDashboard extends StatefulWidget {
  const _PhoneDashboard();

  @override
  State<_PhoneDashboard> createState() => _PhoneDashboardState();
}

class _PhoneDashboardState extends State<_PhoneDashboard> {
  List<AdminReport> _items = [];
  DashboardKpis? _kpi;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
    reportsChanged.addListener(_onLiveChange);
  }

  @override
  void dispose() {
    reportsChanged.removeListener(_onLiveChange);
    super.dispose();
  }

  void _onLiveChange() => _load(silent: true);

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = false;
      });
    }
    try {
      final results = await Future.wait<Object>([
        Services.admin.fetchReports(),
        Services.admin.fetchKpis(),
      ]);
      if (!mounted) return;
      setState(() {
        _items = results[0] as List<AdminReport>;
        _kpi = results[1] as DashboardKpis;
        _loading = false;
        _error = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = !silent;
      });
    }
  }

  Future<void> _go(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: FxBackdrop(
        preset: FxPreset.dashboard,
        child: SafeArea(
          child: Column(
            children: [
              const CityAppBar(title: 'Tableau de bord'),
              Expanded(child: _body(c)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(CityAlertColors c) {
    if (_loading) return Center(child: CircularProgressIndicator(color: c.primary));
    if (_error || _kpi == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Impossible de charger les données', style: AppText.body(c.text)),
              const SizedBox(height: 12),
              SizedBox(width: 200, child: CityButton(label: 'Réessayer', onPressed: _load)),
            ],
          ),
        ),
      );
    }

    final k = _kpi!;
    final open = _items.where((r) => r.status != ReportStatus.resolved).toList()
      ..sort((a, b) => a.urgency.index.compareTo(b.urgency.index));
    final toAssign = _items.where((r) => r.status == ReportStatus.reported).length;

    return RefreshIndicator(
      color: c.primary,
      onRefresh: () => _load(silent: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Row(
            children: [
              Expanded(child: _KpiTile(label: 'Aujourd’hui', value: '${k.today}', sub: k.todayDelta)),
              const SizedBox(width: 10),
              Expanded(child: _KpiTile(label: 'Délai moyen', value: '${k.avgHours} h', sub: k.avgDelta)),
              const SizedBox(width: 10),
              Expanded(
                  child: _KpiTile(label: 'Résolution', value: '${k.resolutionRate} %', sub: k.resolutionDelta)),
            ],
          ),
          const SizedBox(height: 20),
          Text('Accès rapide', style: AppText.cardTitle(c.text)),
          const SizedBox(height: 10),
          _NavTile(
            icon: Symbols.list_alt_rounded,
            title: 'Signalements',
            subtitle: toAssign == 0 ? 'Tout est assigné' : '$toAssign à assigner',
            onTap: () => _go(const AdminReportsPage()),
          ),
          const SizedBox(height: 10),
          _NavTile(
            icon: Symbols.groups_rounded,
            title: 'Équipes',
            subtitle: 'Disponibilité et interventions',
            onTap: () => _go(const TeamsPage()),
          ),
          const SizedBox(height: 10),
          _NavTile(
            icon: Symbols.bar_chart_rounded,
            title: 'Statistiques',
            subtitle: 'Résolution, catégories, tendance',
            onTap: () => _go(const StatsPage()),
          ),
          const SizedBox(height: 22),
          Text('À traiter en priorité', style: AppText.cardTitle(c.text)),
          const SizedBox(height: 10),
          if (open.isEmpty)
            Text('Aucun signalement en attente 🎉', style: AppText.body(c.caption))
          else
            for (final r in open.take(5)) ...[
              _MiniTile(item: r, onTap: () => _go(const AdminReportsPage())),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.label, required this.value, required this.sub});

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SurfaceCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption(c.caption)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppText.title(c.text)),
          ),
          const SizedBox(height: 4),
          Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.caption(c.primary)),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SurfaceCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: c.tint(c.primary), borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Icon(icon, size: 22, color: c.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.cardTitle(c.text)),
                const SizedBox(height: 2),
                Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption(c.caption)),
              ],
            ),
          ),
          Icon(Symbols.chevron_right_rounded, color: c.caption),
        ],
      ),
    );
  }
}

class _MiniTile extends StatelessWidget {
  const _MiniTile({required this.item, required this.onTap});

  final AdminReport item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hot = item.urgency == Urgency.urgent;
    final tone = hot ? c.urgent : c.primary;
    return SurfaceCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          Icon(item.icon, size: 22, color: tone),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.category, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.cardTitle(c.text)),
                const SizedBox(height: 2),
                Text(item.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption(c.caption)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge(status: item.status),
        ],
      ),
    );
  }
}
