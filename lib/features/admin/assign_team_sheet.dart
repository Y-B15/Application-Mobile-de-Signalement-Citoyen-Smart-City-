import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/models/admin.dart';
import '../../core/services/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/widgets/city_button.dart';
import '../../shared/widgets/state_cards.dart';

/// Feuille « Assigner une équipe » : liste des équipes (celles du bon service
/// en premier) ; retourne l'équipe choisie, ou null si on annule.
Future<Team?> showAssignTeamSheet(BuildContext context, AdminReport report) {
  final c = context.colors;
  return showModalBottomSheet<Team>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (_) => _AssignSheet(report: report),
  );
}

class _AssignSheet extends StatefulWidget {
  const _AssignSheet({required this.report});

  final AdminReport report;

  @override
  State<_AssignSheet> createState() => _AssignSheetState();
}

class _AssignSheetState extends State<_AssignSheet> {
  List<Team>? _teams;
  bool _error = false;
  Team? _selected;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = false);
    try {
      final teams = await Services.admin.fetchTeams();
      final service = widget.report.service;
      final sorted = [...teams]..sort((a, b) {
          final sa = a.service == service ? 0 : 1;
          final sb = b.service == service ? 0 : 1;
          if (sa != sb) return sa - sb;
          if (a.available != b.available) return a.available ? -1 : 1;
          return a.etaMinutes - b.etaMinutes;
        });
      if (!mounted) return;
      setState(() {
        _teams = sorted;
        final first = sorted.where((t) => t.available && t.service == service);
        _selected = first.isEmpty ? null : first.first;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final maxH = MediaQuery.sizeOf(context).height * .85;
    final teams = _teams;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 14),
              Text('Assigner une équipe', style: AppText.title(c.text)),
              const SizedBox(height: 2),
              Text('${widget.report.id} · ${widget.report.category} · ${widget.report.service}',
                  style: AppText.caption(c.caption)),
              const SizedBox(height: 12),
              Flexible(
                child: _error
                    ? ErrorStateCard(onRetry: _load)
                    : teams == null
                        ? const Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: teams.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, i) => _TeamTile(
                              team: teams[i],
                              recommended: teams[i].service == widget.report.service,
                              selected: _selected == teams[i],
                              onTap: teams[i].available
                                  ? () => setState(() => _selected = teams[i])
                                  : null,
                            ),
                          ),
              ),
              const SizedBox(height: 12),
              CityButton(
                label: 'Confirmer l’assignation',
                onPressed: _selected == null ? null : () => Navigator.of(context).pop(_selected),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamTile extends StatelessWidget {
  const _TeamTile({
    required this.team,
    required this.recommended,
    required this.selected,
    required this.onTap,
  });

  final Team team;
  final bool recommended;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onTap != null;
    final status = team.available ? c.resolved : c.caption;

    return Opacity(
      opacity: enabled ? 1 : .55,
      child: Material(
        color: selected ? c.tint(c.primary) : c.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: selected ? c.primary : c.line, width: selected ? 1.5 : 1),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? c.primary : Colors.transparent,
                    border: Border.all(color: selected ? c.primary : c.caption, width: 1.5),
                  ),
                  child: selected ? Icon(Symbols.check_rounded, size: 16, color: c.onPrimary) : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(team.name,
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyStrong(c.text)),
                          ),
                          if (recommended) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: c.tint(c.primary),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text('Recommandée', style: AppText.captionStrong(c.primary)),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text('${team.service} · ${team.members} agents · ${team.activeJobs} en cours',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption(c.caption)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(color: status, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 4),
                        Text(team.available ? 'Disponible' : 'Occupée',
                            style: AppText.captionStrong(status)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('ETA ${team.etaMinutes} min', style: AppText.caption(c.caption)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
