import 'package:cityalert/core/i18n/text.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/models/report.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/fx/reveal.dart';
import '../../shared/widgets/city_button.dart';
import '../../shared/widgets/city_toast.dart';
import '../../shared/widgets/status_badge.dart';
import '../notifications/notifications_page.dart';
import '../settings/settings_page.dart';
import '../stats/stats_page.dart';
import '../../core/models/admin.dart';
import '../../core/services/services.dart';
import '../../shared/widgets/load_state.dart';
import '../admin/assign_team_sheet.dart';
import '../admin/admin_reports_page.dart';
import '../admin/teams_page.dart';

Color _urgencyColor(Urgency u, CityAlertColors c) => switch (u) {
      Urgency.urgent => c.urgent,
      Urgency.high => c.reported,
      Urgency.normal => c.inProgress,
    };

/// Écran « Dashboard Ville » (Figma : « Dashboard Ville - final ») : centre de
/// gestion de la municipalité. Pensé pour tablette / ordinateur / web : sous
/// 1 200 px de large, la page défile horizontalement.
///
/// Données de démonstration (aucun backend branché).
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<AdminReport> _items = [];
  DashboardKpis? _kpiData;
  bool _loading = true;
  bool _error = false;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final results = await Future.wait<Object>([
        Services.admin.fetchReports(),
        Services.admin.fetchKpis(),
      ]);
      if (!mounted) return;
      setState(() {
        _items = results[0] as List<AdminReport>;
        _kpiData = results[1] as DashboardKpis;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  final TextEditingController _search = TextEditingController();
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<AdminReport> get _visible {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return _items;
    return _items
        .where((i) =>
            i.id.toLowerCase().contains(q) ||
            i.category.toLowerCase().contains(q) ||
            i.location.toLowerCase().contains(q))
        .toList();
  }

  AdminReport? get _current {
    final v = _visible;
    if (v.isEmpty) return null;
    return v[math.min(_selected, v.length - 1)];
  }

  Future<void> _assign(AdminReport item) async {
    if (item.status == ReportStatus.resolved) return;
    final team = await showAssignTeamSheet(context, item);
    if (team == null || !mounted) return;
    await Services.admin.assignTeam(item, team);
    if (!mounted) return;
    setState(() {});
    CityToast.show(context, 'Équipe assignée ✓', icon: Symbols.groups_rounded);
  }

  Future<void> _resolve(AdminReport item) async {
    await Services.admin.markResolved(item);
    if (!mounted) return;
    setState(() {});
    CityToast.show(context, 'Signalement résolu ✓', icon: Symbols.check_circle_rounded);
  }

  void _soon(String what) =>
      CityToast.show(context, '$what bientôt disponible', icon: Symbols.info_rounded);

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      body: FxBackdrop(
        preset: FxPreset.dashboard,
        child: LayoutBuilder(
          builder: (context, cons) {
            final w = math.max(cons.maxWidth, 1200.0);
            final h = math.max(cons.maxHeight, 760.0);
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: SizedBox(
                  width: w,
                  height: h,
                  child: Row(
                    children: [
                      _Sidebar(
                        onStats: () => _push(const StatsPage()),
                        onReports: () => _push(const AdminReportsPage()),
                        onTeams: () => _push(const TeamsPage()),
                        onSettings: () => _push(const SettingsPage()),
                        onSoon: _soon,
                        onExit: () => Navigator.of(context).maybePop(),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            _Header(
                              controller: _search,
                              onBell: () => _push(const NotificationsPage()),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  children: [
                                    Reveal(child: _kpis(c)),
                                    const SizedBox(height: 16),
                                    Expanded(
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              children: [
                                                SizedBox(
                                                  height: 270,
                                                  child: _HeatMap(onPin: () => _soon('Détail du secteur')),
                                                ),
                                                const SizedBox(height: 16),
                                                Expanded(child: _table(c)),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          SizedBox(width: 340, child: _preview(c)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _kpis(CityAlertColors c) => SizedBox(
        height: 96,
        child: Row(
          children: [
            Expanded(
              child: _Kpi(
                icon: Symbols.campaign_rounded,
                tone: c.primary,
                label: 'Signalements aujourd’hui',
                value: _kpiData?.today ?? 0,
                suffix: '',
                delta: _kpiData?.todayDelta ?? '—',
                deltaIcon: Symbols.trending_up_rounded,
                deltaColor: c.reported,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _Kpi(
                icon: Symbols.schedule_rounded,
                tone: c.inProgress,
                label: 'Délai moyen',
                value: _kpiData?.avgHours ?? 0,
                suffix: 'h',
                delta: _kpiData?.avgDelta ?? '—',
                deltaIcon: Symbols.trending_down_rounded,
                deltaColor: c.resolved,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _Kpi(
                icon: Symbols.task_alt_rounded,
                tone: c.resolved,
                label: 'Taux de résolution',
                value: _kpiData?.resolutionRate ?? 0,
                suffix: '%',
                delta: _kpiData?.resolutionDelta ?? '—',
                deltaIcon: Symbols.trending_up_rounded,
                deltaColor: c.resolved,
              ),
            ),
          ],
        ),
      );

  Widget _table(CityAlertColors c) {
    final rows = _visible;
    final urgentCount = _items
        .where((i) => i.urgency == Urgency.urgent && i.status != ReportStatus.resolved)
        .length;

    return LoadStateView(
      loading: _loading,
      hasError: _error,
      onRetry: _load,
      skeletons: 2,
      child: Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Text('File de priorité', style: AppText.cardTitle(c.text)),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: c.tint(c.urgent),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('$urgentCount urgents', style: AppText.captionStrong(c.urgent)),
                ),
                const Spacer(),
                InkWell(
                  onTap: () => _soon('Le tri'),
                  child: Row(
                    children: [
                      Icon(Symbols.sort_rounded, size: 16, color: c.caption),
                      const SizedBox(width: 4),
                      Text('Trier : urgence', style: AppText.captionStrong(c.caption)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: c.background,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                for (final (label, flex) in _cols)
                  Expanded(
                    flex: flex,
                    child: Text(label, style: AppText.captionStrong(c.caption)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: rows.isEmpty
                ? Center(child: Text('Aucun signalement trouvé.', style: AppText.caption(c.caption)))
                : ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (context, i) => _TableRow(
                      item: rows[i],
                      selected: rows[i] == _current,
                      onTap: () => setState(() => _selected = i),
                      onAssign: () => _assign(rows[i]),
                    ),
                  ),
          ),
        ],
      ),
    ),
    );
  }

  static const List<(String, int)> _cols = [
    ('ID', 10),
    ('Catégorie', 16),
    ('Localisation', 22),
    ('Urgence', 11),
    ('Date', 12),
    ('Statut', 13),
    ('Action', 10),
  ];

  Widget _preview(CityAlertColors c) {
    final item = _current;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.line),
      ),
      child: item == null
          ? Center(child: Text('Sélectionnez un signalement.', style: AppText.caption(c.caption)))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Aperçu du signalement', style: AppText.cardTitle(c.text))),
                    Text(item.id, style: AppText.captionStrong(c.caption)),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: SizedBox(
                    height: 140,
                    child: CustomPaint(painter: _PhotoPainter(), child: const SizedBox.expand()),
                  ),
                ),
                const SizedBox(height: 10),
                Text(item.category == 'Nid-de-poule' ? 'Nid-de-poule dangereux' : item.category,
                    style: AppText.cardTitle(c.text)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    UrgencyBadge(urgency: item.urgency),
                    StatusBadge(status: item.status),
                    Text('+${item.supports} soutiens', style: AppText.caption(c.caption)),
                  ],
                ),
                const SizedBox(height: 10),
                _Info(icon: Symbols.location_on_rounded, text: item.location),
                const SizedBox(height: 6),
                _Info(icon: item.icon, text: '${item.service} · ${item.category}'),
                const SizedBox(height: 6),
                _Info(icon: Symbols.schedule_rounded, text: item.date),
                const SizedBox(height: 6),
                _Info(icon: Symbols.person_rounded, text: 'Signalé par ${item.reporter}'),
                const SizedBox(height: 10),
                Expanded(
                  child: SingleChildScrollView(
                    child: Text(item.description, style: AppText.body(c.caption)),
                  ),
                ),
                const SizedBox(height: 10),
                CityButton(
                  label: 'Assigner une équipe',
                  style: CityButtonStyle.secondary,
                  onPressed: item.status == ReportStatus.resolved ? null : () => _assign(item),
                ),
                const SizedBox(height: 8),
                CityButton(
                  label: 'Marquer résolu',
                  onPressed: item.status == ReportStatus.resolved ? null : () => _resolve(item),
                ),
              ],
            ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.onStats,
    required this.onReports,
    required this.onTeams,
    required this.onSettings,
    required this.onSoon,
    required this.onExit,
  });

  final VoidCallback onStats;
  final VoidCallback onReports;
  final VoidCallback onTeams;
  final VoidCallback onSettings;
  final void Function(String) onSoon;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 240,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 20),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: c.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Symbols.location_city_rounded, size: 20, color: c.onPrimary),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CityAlert', style: AppText.cardTitle(c.text)),
                    Text('Espace ville', style: AppText.caption(c.caption)),
                  ],
                ),
              ],
            ),
          ),
          const _NavItem(icon: Symbols.dashboard_rounded, label: 'Tableau de bord', selected: true),
          const SizedBox(height: 4),
          _NavItem(
            icon: Symbols.campaign_rounded,
            label: 'Signalements',
            badge: '12',
            onTap: onReports,
          ),
          const SizedBox(height: 4),
          _NavItem(icon: Symbols.groups_rounded, label: 'Équipes', onTap: onTeams),
          const SizedBox(height: 4),
          _NavItem(icon: Symbols.bar_chart_rounded, label: 'Statistiques', onTap: onStats),
          const SizedBox(height: 4),
          _NavItem(icon: Symbols.settings_rounded, label: 'Paramètres', onTap: onSettings),
          const Spacer(),
          _NavItem(icon: Symbols.logout_rounded, label: 'Retour à l’application', onTap: onExit),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
            child: Row(
              children: [
                const _Avatar(size: 36),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Yassine B.', style: AppText.bodyStrong(c.text)),
                    Text('Agent municipal', style: AppText.caption(c.caption)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    this.selected = false,
    this.badge,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final String? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected ? c.primary : c.text;
    return Material(
      color: selected ? c.tint(c.primary) : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 20, color: selected ? c.primary : c.caption),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label, style: selected ? AppText.bodyStrong(fg) : AppText.body(fg)),
              ),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: c.tint(c.urgent),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(badge!, style: AppText.captionStrong(c.urgent)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.tint(c.primary), shape: BoxShape.circle),
      child: Text('YB', style: AppText.captionStrong(c.primary)),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller, required this.onBell});

  final TextEditingController controller;
  final VoidCallback onBell;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: BorderSide(color: color),
        );

    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text('Centre de gestion — Casablanca', style: AppText.title(c.text)),
          ),
          SizedBox(
            width: 300,
            height: 40,
            child: TextField(
              controller: controller,
              style: AppText.body(c.text),
              decoration: InputDecoration(
                hintText: 'Rechercher un signalement…',
                hintStyle: AppText.body(c.caption),
                prefixIcon: Icon(Symbols.search_rounded, size: 20, color: c.caption),
                filled: true,
                fillColor: c.background,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: border(c.line),
                enabledBorder: border(c.line),
                focusedBorder: border(c.primary),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Tooltip(
            message: 'Notifications',
            child: Material(
              color: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                side: BorderSide(color: c.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onBell,
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(Symbols.notifications_rounded, size: 20, color: c.text),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          const _Avatar(size: 40),
        ],
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.icon,
    required this.tone,
    required this.label,
    required this.value,
    required this.suffix,
    required this.delta,
    required this.deltaIcon,
    required this.deltaColor,
  });

  final IconData icon;
  final Color tone;
  final String label;
  final int value;
  final String suffix;
  final String delta;
  final IconData deltaIcon;
  final Color deltaColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.line),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: c.tint(tone),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, size: 24, color: tone),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption(c.caption)),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    CountUpText(value, style: AppText.display(c.text)),
                    if (suffix.isNotEmpty) Text(suffix, style: AppText.display(c.text)),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(deltaIcon, size: 14, color: deltaColor),
                            const SizedBox(width: 2),
                            Flexible(
                              child: Text(delta,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.captionStrong(deltaColor)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.onAssign,
  });

  final AdminReport item;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onAssign;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hot = item.urgency == Urgency.urgent && item.status != ReportStatus.resolved;
    final resolved = item.status == ReportStatus.resolved;

    return InkWell(
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: hot ? c.tint(c.urgent) : Colors.transparent,
          border: Border(
            bottom: BorderSide(color: c.line),
            left: BorderSide(color: selected ? c.primary : Colors.transparent, width: 3),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 10,
              child: Text(item.id,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.captionStrong(hot ? c.urgent : c.text)),
            ),
            Expanded(
              flex: 16,
              child: Row(
                children: [
                  Icon(item.icon, size: 18, color: hot ? c.urgent : c.caption),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(item.category,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.body(c.text)),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 22,
              child: Text(item.location,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.body(c.text)),
            ),
            Expanded(
              flex: 11,
              child: Align(alignment: Alignment.centerLeft, child: UrgencyBadge(urgency: item.urgency)),
            ),
            Expanded(
              flex: 12,
              child: Text(item.date, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption(c.caption)),
            ),
            Expanded(
              flex: 13,
              child: Align(alignment: Alignment.centerLeft, child: StatusBadge(status: item.status)),
            ),
            Expanded(
              flex: 10,
              child: Align(
                alignment: Alignment.centerLeft,
                child: resolved
                    ? Icon(Symbols.check_circle_rounded, size: 20, color: c.resolved)
                    : Material(
                        color: c.tint(c.primary),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: onAssign,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            child: Text('Assigner', style: AppText.captionStrong(c.primary)),
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class UrgencyBadge extends StatelessWidget {
  const UrgencyBadge({super.key, required this.urgency});

  final Urgency urgency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = _urgencyColor(urgency, c);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.tint(color), borderRadius: BorderRadius.circular(6)),
      child: Text(urgency.label, style: AppText.captionStrong(color)),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Icon(icon, size: 18, color: c.caption),
        const SizedBox(width: 8),
        Expanded(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.body(c.text))),
      ],
    );
  }
}

/// Carte thermique : fond de plan stylisé, zones ambre / rouges qui « respirent »,
/// repères numérotés (nombre de signalements du secteur).
class _HeatMap extends StatefulWidget {
  const _HeatMap({required this.onPin});

  final VoidCallback onPin;

  @override
  State<_HeatMap> createState() => _HeatMapState();
}

class _HeatMapState extends State<_HeatMap> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  bool _started = false;

  static const List<(double, double, String, bool)> _pins = [
    (.28, .33, '14', false),
    (.72, .62, '9', false),
    (.85, .20, '6', false),
    (.16, .25, '5', true),
    (.62, .38, '4', true),
    (.10, .72, '3', true),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!_started && !reduce) {
      _started = true;
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, cons) {
          final w = cons.maxWidth, h = cons.maxHeight;
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _HeatPainter(dark: dark, red: c.urgent, amber: c.reported, pulse: _pulse),
                ),
              ),
              for (final (fx, fy, label, warn) in _pins)
                Positioned(
                  left: fx * w - 15,
                  top: fy * h - 15,
                  child: GestureDetector(
                    onTap: widget.onPin,
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: warn ? c.reported : c.urgent,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Text(label, style: AppText.captionStrong(c.onPrimary)),
                    ),
                  ),
                ),
              Positioned(
                left: 16,
                top: 16,
                child: _Chip(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Symbols.layers_rounded, size: 18, color: c.primary),
                      const SizedBox(width: 8),
                      Text('Carte thermique', style: AppText.bodyStrong(c.text)),
                      const SizedBox(width: 8),
                      Text('24 dernières heures', style: AppText.caption(c.caption)),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                bottom: 16,
                child: _Chip(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Dot(color: c.reported),
                      const SizedBox(width: 6),
                      Text('Modéré', style: AppText.caption(c.text)),
                      const SizedBox(width: 14),
                      _Dot(color: c.urgent),
                      const SizedBox(width: 6),
                      Text('Critique', style: AppText.caption(c.text)),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.line),
      ),
      child: child,
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) =>
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

class _HeatPainter extends CustomPainter {
  _HeatPainter({
    required this.dark,
    required this.red,
    required this.amber,
    required this.pulse,
  }) : super(repaint: pulse);

  final bool dark;
  final Color red;
  final Color amber;
  final Animation<double> pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    Paint fill(Color col) => Paint()..color = col;

    canvas.drawRect(Offset.zero & size, fill(dark ? const Color(0xFF1D232C) : const Color(0xFFE8EBEF)));

    // Blocs (îlots) et espaces verts / eau.
    final block = fill(dark ? const Color(0xFF232A34) : const Color(0xFFDDE2E8));
    for (var r = 0; r < 2; r++) {
      for (var i = 0; i < 6; i++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * (.03 + i * .16), h * (.30 + r * .30), w * .13, h * .18),
            const Radius.circular(4),
          ),
          block,
        );
      }
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * .02, h * .02, w * .11, h * .15), const Radius.circular(8)),
      fill(dark ? const Color(0xFF1B2D25) : const Color(0xFFCFE6D2)),
    );
    canvas.drawOval(
      Rect.fromLTWH(w * .75, h * .70, w * .30, h * .50),
      fill(dark ? const Color(0xFF15293A) : const Color(0xFFCCE1F2)),
    );

    // Routes.
    final road = fill(dark ? const Color(0xFF2D3541) : Colors.white);
    for (final y in [.24, .52, .80]) {
      canvas.drawRect(Rect.fromLTWH(0, h * y, w, 7), road);
    }
    for (final x in [.15, .33, .52, .70, .88]) {
      canvas.drawRect(Rect.fromLTWH(w * x, 0, 7, h), road);
    }

    // Zones de chaleur (elles « respirent »).
    final k = 1 + .06 * pulse.value;
    void blob(double fx, double fy, double bw, double bh, Color col, double alpha, double sigma) {
      final cx = w * fx, cy = h * fy;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: bw * k, height: bh * k),
        Paint()
          ..color = col.withAlpha((alpha * 255).round())
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
      );
    }

    blob(.25, .35, w * .30, h * .60, amber, .5, 22);
    blob(.65, .50, w * .32, h * .55, amber, .45, 22);
    blob(.85, .22, w * .18, h * .40, amber, .4, 18);
    blob(.10, .72, w * .20, h * .35, amber, .35, 18);
    blob(.28, .33, w * .13, h * .32, red, .8, 14);
    blob(.72, .62, w * .12, h * .30, red, .75, 14);
    blob(.85, .20, w * .08, h * .20, red, .55, 10);
  }

  @override
  bool shouldRepaint(_HeatPainter old) => old.dark != dark || old.red != red || old.amber != amber;
}

/// Photo de substitution (chaussée + nid-de-poule) — la vraie photo viendra du
/// stockage Firebase.
class _PhotoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF434A55));
    canvas.drawRect(Rect.fromLTWH(0, h * .66, w, h * .34), Paint()..color = const Color(0xFF2E333B));
    canvas.drawRect(
      Rect.fromLTWH(0, h * .63, w, 4),
      Paint()..color = const Color(0xFFC9CDD3).withAlpha(150),
    );
    final hole = Rect.fromCenter(center: Offset(w * .5, h * .62), width: w * .42, height: h * .38);
    canvas.drawOval(hole, Paint()..color = const Color(0xFF14171C));
    canvas.drawOval(
      hole,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = const Color(0xFF22262D),
    );
  }

  @override
  bool shouldRepaint(_PhotoPainter old) => false;
}
