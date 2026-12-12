import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/models/report.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/date_format.dart';
import '../../shared/widgets/city_button.dart';
import '../../shared/widgets/city_toast.dart';
import '../../shared/widgets/status_badge.dart';
import '../report_detail/photo_viewer_page.dart';
import 'admin_data.dart';
import 'admin_widgets.dart';

/// Fiche d'un signalement pour l'agent (feuille qui monte du bas) :
/// photo, informations, assignation d'une équipe et résolution.
/// Fichier : lib/features/admin/admin_report_sheet.dart
Future<void> showAdminReportSheet(BuildContext context, AdminStore store, String reportId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.55,
      maxChildSize: 0.97,
      expand: false,
      builder: (context, controller) => _ReportSheet(store: store, id: reportId, controller: controller),
    ),
  );
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.store, required this.id, required this.controller});

  final AdminStore store;
  final String id;
  final ScrollController controller;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  String? _teamId;
  bool _busy = false;
  late final Future<int> _supports = AdminLive.supportCount(widget.id);

  TeamItem? get _team {
    for (final t in widget.store.teams) {
      if (t.id == _teamId) return t;
    }
    return null;
  }

  Future<void> _assign(AdminItem item) async {
    final team = _team;
    if (team == null || _busy) return;
    setState(() => _busy = true);
    try {
      await AdminLive.assignTeam(item, team);
      if (!mounted) return;
      CityToast.show(context, 'Équipe assignée ✓', icon: Symbols.groups_rounded);
    } catch (_) {
      if (!mounted) return;
      CityToast.show(context, 'Action impossible', icon: Symbols.error_rounded);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resolve(AdminItem item) async {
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
    if (ok != true || !mounted || _busy) return;
    setState(() => _busy = true);
    try {
      await AdminLive.markResolved(item);
      if (!mounted) return;
      CityToast.show(context, 'Signalement résolu ✓', icon: Symbols.check_circle_rounded);
    } catch (_) {
      if (!mounted) return;
      CityToast.show(context, 'Action impossible', icon: Symbols.error_rounded);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final item = widget.store.byId(widget.id);
        if (item == null) {
          return Center(child: Text('Signalement introuvable', style: AppText.body(c.caption)));
        }
        final teams = widget.store.teams;
        final recommended = teams.where((t) => t.service == item.service).toList();
        final others = teams.where((t) => t.service != item.service).toList();
        final canAssign = item.isOpen;

        return ListView(
          controller: widget.controller,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            if (item.photoUrl != null) ...[
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => PhotoViewerPage(url: item.photoUrl!)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: Image.network(
                      item.photoUrl!,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, progress) => progress == null
                          ? child
                          : ColoredBox(color: c.line, child: const Center(child: CircularProgressIndicator())),
                      errorBuilder: (_, __, ___) => ColoredBox(
                        color: c.line,
                        child: Icon(Symbols.broken_image_rounded, color: c.caption, size: 40),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    item.title.isEmpty ? item.categoryLabel : item.title,
                    style: AppText.title(c.text),
                  ),
                ),
                const SizedBox(width: 10),
                StatusBadge(status: item.status),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Chip(icon: Symbols.tag_rounded, text: item.tracking, color: c.primary),
                _Chip(
                  icon: adminCategoryIcon(item),
                  text: item.categoryLabel,
                  color: item.urgent ? c.urgent : c.primary,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Info(icon: Symbols.location_on_rounded, text: item.address),
            _Info(icon: Symbols.person_rounded, text: 'Signalé par ${item.authorName}'),
            _Info(icon: Symbols.schedule_rounded, text: 'Signalé le ${formatFullDateTime(item.createdAt)}'),
            if (item.teamName != null) _Info(icon: Symbols.groups_rounded, text: 'Équipe : ${item.teamName}'),
            if (item.status == ReportStatus.resolved && item.resolvedAt != null)
              _Info(icon: Symbols.task_alt_rounded, text: 'Résolu le ${formatFullDateTime(item.resolvedAt!)}'),
            FutureBuilder<int>(
              future: _supports,
              builder: (context, snap) {
                final n = snap.data ?? 0;
                if (n == 0) return const SizedBox.shrink();
                return _Info(icon: Symbols.thumb_up_rounded, text: '$n citoyens soutiennent ce signalement');
              },
            ),
            if (item.description.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text('Description', style: AppText.cardTitle(c.text)),
              const SizedBox(height: 6),
              Text(item.description, style: AppText.body(c.text)),
            ],
            if (canAssign) ...[
              const SizedBox(height: 22),
              Text('Assigner une équipe', style: AppText.cardTitle(c.text)),
              const SizedBox(height: 10),
              if (teams.isEmpty)
                Text('Aucune équipe. Ajoutez-en dans l’onglet Équipes.', style: AppText.body(c.caption))
              else ...[
                for (final t in recommended) ...[
                  _TeamTile(
                    team: t,
                    active: widget.store.activeJobs(t),
                    selected: _teamId == t.id,
                    recommended: true,
                    onTap: () => setState(() => _teamId = t.id),
                  ),
                  const SizedBox(height: 8),
                ],
                for (final t in others) ...[
                  _TeamTile(
                    team: t,
                    active: widget.store.activeJobs(t),
                    selected: _teamId == t.id,
                    recommended: false,
                    onTap: () => setState(() => _teamId = t.id),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 6),
                CityButton(
                  label: _team == null ? 'Choisissez une équipe' : 'Assigner à ${_team!.name}',
                  isLoading: _busy,
                  onPressed: (_team == null || _busy) ? null : () => _assign(item),
                ),
              ],
              const SizedBox(height: 10),
              CityButton(
                label: 'Marquer résolu',
                style: CityButtonStyle.secondary,
                onPressed: _busy ? null : () => _resolve(item),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: c.tint(color), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(text, style: AppText.captionStrong(color)),
        ],
      ),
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: c.caption),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppText.body(c.text))),
        ],
      ),
    );
  }
}

class _TeamTile extends StatelessWidget {
  const _TeamTile({
    required this.team,
    required this.active,
    required this.selected,
    required this.recommended,
    required this.onTap,
  });

  final TeamItem team;
  final int active;
  final bool selected;
  final bool recommended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? c.tint(c.primary) : c.background,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: selected ? c.primary : c.line, width: selected ? 2 : 1),
        ),
        child: Row(
          children: [
            Icon(teamServiceIcon(team.service), color: c.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(team.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyStrong(c.text)),
                      ),
                      if (recommended) ...[
                        const SizedBox(width: 6),
                        Text('Recommandée', style: AppText.captionStrong(c.primary)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${team.service} · ${team.members} agents · $active en cours',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption(c.caption),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  team.available ? 'Disponible' : 'Occupée',
                  style: AppText.captionStrong(team.available ? c.resolved : c.urgent),
                ),
                Text('ETA ${team.etaMinutes} min', style: AppText.caption(c.caption)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
