import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/models/admin.dart';
import '../../core/models/report.dart';
import '../../core/services/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/fx/reveal.dart';
import '../../shared/widgets/city_app_bar.dart';
import '../../shared/widgets/city_button.dart';
import '../../shared/widgets/city_toast.dart';
import '../../shared/widgets/load_state.dart';
import '../../shared/widgets/state_cards.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/surface_card.dart';
import 'assign_team_sheet.dart';
import '../../core/services/reports_events.dart';

enum _Filter {
  all('Tous'),
  urgent('Urgents'),
  toAssign('À assigner'),
  inProgress('En cours'),
  resolved('Résolus');

  const _Filter(this.label);
  final String label;
}

/// Liste complète des signalements pour les agents (recherche, filtres,
/// assignation d'une équipe, résolution).
class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({super.key});

  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends State<AdminReportsPage> {
  List<AdminReport> _all = [];
  bool _loading = true;
  bool _error = false;
  _Filter _filter = _Filter.all;
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    _load();
    reportsChanged.addListener(_onLiveChange);
  }

  @override
  void dispose() {
    reportsChanged.removeListener(_onLiveChange);
    _search.dispose();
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
      final list = await Services.admin.fetchReports();
      if (!mounted) return;
      setState(() {
        _all = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (!silent) _error = true;
      });
    }
  }

  List<AdminReport> get _visible {
    final q = _search.text.trim().toLowerCase();
    return _all.where((r) {
      final okFilter = switch (_filter) {
        _Filter.all => true,
        _Filter.urgent => r.urgency == Urgency.urgent && r.status != ReportStatus.resolved,
        _Filter.toAssign => r.teamName == null && r.status != ReportStatus.resolved,
        _Filter.inProgress => r.status == ReportStatus.inProgress,
        _Filter.resolved => r.status == ReportStatus.resolved,
      };
      final okQuery = q.isEmpty ||
          r.id.toLowerCase().contains(q) ||
          r.category.toLowerCase().contains(q) ||
          r.location.toLowerCase().contains(q);
      return okFilter && okQuery;
    }).toList();
  }

  Future<void> _assign(AdminReport r) async {
    final team = await showAssignTeamSheet(context, r);
    if (team == null || !mounted) return;
    try {
      await Services.admin.assignTeam(r, team);
    } catch (_) {
      if (!mounted) return;
      CityToast.show(context, 'Assignation impossible', icon: Symbols.error_rounded);
      return;
    }
    if (!mounted) return;
    setState(() {});
    CityToast.show(context, 'Équipe assignée ✓', icon: Symbols.groups_rounded);
  }

  Future<void> _resolve(AdminReport r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Marquer comme résolu ?'),
        content: const Text('Le citoyen sera prévenu par notification.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.of(d).pop(true), child: const Text('Confirmer')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await Services.admin.markResolved(r);
    } catch (_) {
      if (!mounted) return;
      CityToast.show(context, 'Action impossible', icon: Symbols.error_rounded);
      return;
    }
    if (!mounted) return;
    setState(() {});
    CityToast.show(context, 'Signalement résolu ✓', icon: Symbols.check_circle_rounded);
  }

  void _open(AdminReport r) {
    final c = context.colors;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(r.category, style: AppText.title(c.text))),
                  Text(r.id, style: AppText.captionStrong(c.caption)),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: [StatusBadge(status: r.status)]),
              const SizedBox(height: 10),
              Text('${r.location} · ${r.date}', style: AppText.body(c.caption)),
              const SizedBox(height: 6),
              Text(r.description, style: AppText.body(c.text)),
              const SizedBox(height: 6),
              Text('Signalé par ${r.reporter} · +${r.supports} soutiens',
                  style: AppText.caption(c.caption)),
              if (r.teamName != null) ...[
                const SizedBox(height: 6),
                Text('Équipe : ${r.teamName}', style: AppText.bodyStrong(c.primary)),
              ],
              const SizedBox(height: 16),
              CityButton(
                label: 'Assigner une équipe',
                style: CityButtonStyle.secondary,
                onPressed: r.status == ReportStatus.resolved
                    ? null
                    : () {
                        Navigator.of(sheet).pop();
                        _assign(r);
                      },
              ),
              const SizedBox(height: 8),
              CityButton(
                label: 'Marquer résolu',
                onPressed: r.status == ReportStatus.resolved
                    ? null
                    : () {
                        Navigator.of(sheet).pop();
                        _resolve(r);
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rows = _visible;

    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: BorderSide(color: color),
        );

    return Scaffold(
      body: FxBackdrop(
        preset: FxPreset.notifications,
        child: SafeArea(
          child: Column(
            children: [
              const CityAppBar(title: 'Signalements'),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  controller: _search,
                  style: AppText.body(c.text),
                  decoration: InputDecoration(
                    hintText: 'Rechercher (n°, catégorie, adresse)…',
                    hintStyle: AppText.body(c.caption),
                    prefixIcon: Icon(Symbols.search_rounded, color: c.caption),
                    filled: true,
                    fillColor: c.surface,
                    isDense: true,
                    border: border(c.line),
                    enabledBorder: border(c.line),
                    focusedBorder: border(c.primary),
                  ),
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _Filter.values.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final f = _Filter.values[i];
                    final sel = f == _filter;
                    return GestureDetector(
                      onTap: () => setState(() => _filter = f),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: sel ? c.primary : c.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: sel ? c.primary : c.line),
                        ),
                        child: Text(f.label,
                            style: sel ? AppText.bodyStrong(c.onPrimary) : AppText.body(c.text)),
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                child: LoadStateView(
                  loading: _loading,
                  hasError: _error,
                  onRetry: _load,
                  child: rows.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            EmptyStateCard(
                              message: 'Aucun signalement ne correspond à vos critères.',
                              actionLabel: 'Réinitialiser les filtres',
                              onAction: () {
                                _search.clear();
                                setState(() => _filter = _Filter.all);
                              },
                            ),
                          ],
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                            itemCount: rows.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, i) => Reveal(
                              key: ValueKey('r-${rows[i].id}'),
                              delay: Reveal.stagger(i),
                              child: _ReportTile(item: rows[i], onTap: () => _open(rows[i])),
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.item, required this.onTap});

  final AdminReport item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hot = item.urgency == Urgency.urgent && item.status != ReportStatus.resolved;
    final tone = hot ? c.urgent : c.primary;

    return SurfaceCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: c.tint(tone), borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Icon(item.icon, size: 22, color: tone),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(item.category,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.cardTitle(c.text)),
                    ),
                    const SizedBox(width: 8),
                    Text(item.id, style: AppText.caption(c.caption)),
                  ],
                ),
                const SizedBox(height: 2),
                Text('${item.location} · ${item.date}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption(c.caption)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    StatusBadge(status: item.status),
                    if (hot) ...[
                      const SizedBox(width: 6),
                      Text('Urgent', style: AppText.captionStrong(c.urgent)),
                    ],
                    if (item.teamName != null) ...[
                      const Spacer(),
                      Icon(Symbols.groups_rounded, size: 14, color: c.caption),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(item.teamName!,
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption(c.caption)),
                      ),
                    ],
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
