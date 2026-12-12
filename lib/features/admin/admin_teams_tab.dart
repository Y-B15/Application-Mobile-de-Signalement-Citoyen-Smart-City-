import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/i18n/translator.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/widgets/city_button.dart';
import '../../shared/widgets/city_toast.dart';
import '../../shared/widgets/surface_card.dart';
import 'admin_data.dart';
import 'admin_widgets.dart';

/// Onglet « Équipes » : liste en direct, ajout, modification, suppression et
/// disponibilité des équipes. Fichier : lib/features/admin/admin_teams_tab.dart
class AdminTeamsTab extends StatelessWidget {
  const AdminTeamsTab({super.key, required this.store});

  final AdminStore store;

  Future<void> _toggle(BuildContext context, TeamItem t, bool value) async {
    try {
      await AdminLive.saveTeam(t.copyWith(available: value));
    } catch (_) {
      if (context.mounted) {
        CityToast.show(context, 'Action impossible', icon: Symbols.error_rounded);
      }
    }
  }

  Future<void> _delete(BuildContext context, TeamItem t) async {
    final busy = store.activeJobs(t);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Supprimer cette équipe ?'),
        content: Text(
          busy > 0
              ? '${t.name} a $busy intervention(s) en cours. Les signalements gardent le nom de l’équipe.'
              : '${t.name} sera supprimée définitivement.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.of(d).pop(true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await AdminLive.deleteTeam(t.id);
      if (context.mounted) {
        CityToast.show(context, 'Équipe supprimée', icon: Symbols.delete_rounded);
      }
    } catch (_) {
      if (context.mounted) {
        CityToast.show(context, 'Action impossible', icon: Symbols.error_rounded);
      }
    }
  }

  Future<void> _seed(BuildContext context) async {
    try {
      await AdminLive.seedTeams();
    } catch (_) {
      if (context.mounted) {
        CityToast.show(context, 'Action impossible', icon: Symbols.error_rounded);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final teams = store.teams;
        final available = teams.where((t) => t.available).length;
        return Column(
          children: [
            AdminHeader(
              title: 'Équipes',
              subtitle: teams.isEmpty ? 'Aucune équipe' : '${teams.length} équipes · $available disponibles',
              trailing: IconButton.filled(
                tooltip: 'Ajouter une équipe',
                style: IconButton.styleFrom(backgroundColor: c.primary, foregroundColor: c.onPrimary),
                icon: const Icon(Symbols.add_rounded),
                onPressed: () => showTeamForm(context),
              ),
            ),
            Expanded(
              child: store.loading
                  ? Center(child: CircularProgressIndicator(color: c.primary))
                  : teams.isEmpty
                      ? AdminEmpty(
                          icon: Symbols.groups_rounded,
                          title: 'Aucune équipe',
                          text: 'Ajoutez votre première équipe, ou créez les équipes de départ.',
                          actionLabel: 'Créer les équipes de départ',
                          onAction: () => _seed(context),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: teams.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final t = teams[i];
                            return _TeamCard(
                              team: t,
                              active: store.activeJobs(t),
                              onToggle: (v) => _toggle(context, t, v),
                              onEdit: () => showTeamForm(context, team: t),
                              onDelete: () => _delete(context, t),
                            );
                          },
                        ),
            ),
          ],
        );
      },
    );
  }
}

class _TeamCard extends StatelessWidget {
  const _TeamCard({
    required this.team,
    required this.active,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final TeamItem team;
  final int active;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SurfaceCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: c.tint(c.primary), borderRadius: BorderRadius.circular(AppRadius.md)),
                child: Icon(teamServiceIcon(team.service), color: c.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(team.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.cardTitle(c.text)),
                    Text(team.service, style: AppText.caption(c.caption)),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Symbols.more_vert_rounded, color: c.caption),
                onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
                itemBuilder: (_) => const [
                  PopupMenuItem<String>(value: 'edit', child: Text('Modifier')),
                  PopupMenuItem<String>(value: 'delete', child: Text('Supprimer')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _Stat(icon: Symbols.groups_rounded, text: '${team.members} agents'),
                _Stat(icon: Symbols.engineering_rounded, text: '$active en cours'),
                _Stat(icon: Symbols.schedule_rounded, text: 'ETA ${team.etaMinutes} min'),
              ],
            ),
          ),
          Divider(height: 18, color: c.line),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: team.available ? c.resolved : c.urgent, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    team.available ? 'Disponible' : 'Occupée',
                    style: AppText.bodyStrong(team.available ? c.resolved : c.urgent),
                  ),
                ),
                Switch(
                  value: team.available,
                  activeTrackColor: c.primary,
                  onChanged: onToggle,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: c.caption),
        const SizedBox(width: 5),
        Text(text, style: AppText.caption(c.text)),
      ],
    );
  }
}

/// Formulaire d'ajout / de modification d'une équipe.
Future<void> showTeamForm(BuildContext context, {TeamItem? team}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _TeamForm(team: team),
  );
}

class _TeamForm extends StatefulWidget {
  const _TeamForm({this.team});

  final TeamItem? team;

  @override
  State<_TeamForm> createState() => _TeamFormState();
}

class _TeamFormState extends State<_TeamForm> {
  late final TextEditingController _name = TextEditingController(text: widget.team?.name ?? '');
  late String _service = widget.team?.service ?? kTeamServices.first;
  late int _members = widget.team?.members ?? 3;
  late int _eta = widget.team?.etaMinutes ?? 30;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Saisissez le nom de l’équipe.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final t = TeamItem(
        id: widget.team?.id ?? AdminLive.newTeamId(),
        name: name,
        service: _service,
        members: _members,
        etaMinutes: _eta,
        available: widget.team?.available ?? true,
      );
      await AdminLive.saveTeam(t);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Enregistrement impossible. Réessayez.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: color),
        );
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.team == null ? 'Nouvelle équipe' : 'Modifier l’équipe', style: AppText.title(c.text)),
              const SizedBox(height: 16),
              Text('Nom de l’équipe', style: AppText.bodyStrong(c.text)),
              const SizedBox(height: 6),
              TextField(
                controller: _name,
                autofocus: widget.team == null,
                textCapitalization: TextCapitalization.sentences,
                style: AppText.body(c.text),
                decoration: InputDecoration(
                  hintText: tr('Ex. : Équipe Voirie 3'),
                  hintStyle: AppText.body(c.caption),
                  filled: true,
                  fillColor: c.background,
                  border: border(c.line),
                  enabledBorder: border(c.line),
                  focusedBorder: border(c.primary),
                ),
              ),
              const SizedBox(height: 16),
              Text('Service', style: AppText.bodyStrong(c.text)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in kTeamServices)
                    ChoiceChip(
                      avatar: Icon(teamServiceIcon(s), size: 16, color: _service == s ? c.onPrimary : c.primary),
                      label: Text(s, style: AppText.bodyStrong(_service == s ? c.onPrimary : c.text)),
                      selected: _service == s,
                      selectedColor: c.primary,
                      backgroundColor: c.background,
                      showCheckmark: false,
                      side: BorderSide(color: _service == s ? c.primary : c.line),
                      onSelected: (_) => setState(() => _service = s),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              _Stepper(
                label: 'Nombre d’agents',
                value: '$_members',
                onMinus: _members > 1 ? () => setState(() => _members--) : null,
                onPlus: _members < 50 ? () => setState(() => _members++) : null,
              ),
              const SizedBox(height: 8),
              _Stepper(
                label: 'Délai d’arrivée (min)',
                value: '$_eta',
                onMinus: _eta > 5 ? () => setState(() => _eta -= 5) : null,
                onPlus: _eta < 180 ? () => setState(() => _eta += 5) : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: AppText.caption(c.urgent)),
              ],
              const SizedBox(height: 18),
              CityButton(label: 'Enregistrer', isLoading: _saving, onPressed: _saving ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.label, required this.value, required this.onMinus, required this.onPlus});

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(child: Text(label, style: AppText.bodyStrong(c.text))),
        IconButton.outlined(
          icon: const Icon(Symbols.remove_rounded, size: 18),
          onPressed: onMinus,
        ),
        SizedBox(
          width: 48,
          child: Text(value, textAlign: TextAlign.center, style: AppText.cardTitle(c.text)),
        ),
        IconButton.outlined(
          icon: const Icon(Symbols.add_rounded, size: 18),
          onPressed: onPlus,
        ),
      ],
    );
  }
}
