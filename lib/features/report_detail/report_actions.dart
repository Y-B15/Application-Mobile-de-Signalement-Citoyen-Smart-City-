import 'package:cityalert/core/i18n/text.dart';
import 'package:cityalert/core/i18n/translator.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/data/reports_repository.dart';
import '../../core/models/report.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/widgets/city_button.dart';
import '../../shared/widgets/city_toast.dart';

/// Résultat d'une action du menu ⋮ (l'écran appelant réagit : retour, rafraîchissement…).
enum ReportActionResult { none, deleted, edited }

ShapeBorder get _sheetShape => const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    );

/// Menu ⋮ d'un signalement : partager, modifier, supprimer (les siens, tant
/// qu'ils ne sont pas résolus) ou signaler un abus (ceux des autres).
Future<ReportActionResult> showReportActions(
  BuildContext context, {
  required Report report,
  required ReportsRepository repository,
  required bool isMine,
  String? trackingId,
}) async {
  final c = context.colors;
  final canEdit = isMine && report.status != ReportStatus.resolved;

  final choice = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: c.surface,
    shape: _sheetShape,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(2)),
            ),
            _Action(icon: Symbols.share_rounded, label: 'Partager le lien', onTap: () => Navigator.pop(sheet, 'share')),
            if (canEdit) ...[
              _Action(icon: Symbols.edit_rounded, label: 'Modifier la description', onTap: () => Navigator.pop(sheet, 'edit')),
              _Action(icon: Symbols.delete_rounded, label: 'Supprimer le signalement', danger: true, onTap: () => Navigator.pop(sheet, 'delete')),
            ],
            if (!isMine)
              _Action(icon: Symbols.flag_rounded, label: 'Signaler un abus', danger: true, onTap: () => Navigator.pop(sheet, 'abuse')),
          ],
        ),
      ),
    ),
  );
  if (choice == null || !context.mounted) return ReportActionResult.none;

  switch (choice) {
    case 'share':
      await Clipboard.setData(ClipboardData(text: 'https://cityalert.example/r/${trackingId ?? report.id}'));
      if (context.mounted) CityToast.show(context, 'Lien copié ✓', icon: Symbols.share_rounded);
      return ReportActionResult.none;
    case 'edit':
      final changed = await _editDescription(context, report, repository);
      return changed ? ReportActionResult.edited : ReportActionResult.none;
    case 'delete':
      final ok = await _confirm(
        context,
        title: 'Supprimer ce signalement ?',
        body: 'Cette action est définitive. Le signalement disparaîtra de la carte.',
        confirm: 'Supprimer',
      );
      if (ok != true || !context.mounted) return ReportActionResult.none;
      await repository.deleteReport(report);
      if (context.mounted) CityToast.show(context, 'Signalement supprimé', icon: Symbols.delete_rounded);
      return ReportActionResult.deleted;
    case 'abuse':
      await _reportAbuse(context, report, repository);
      return ReportActionResult.none;
  }
  return ReportActionResult.none;
}

Future<bool?> _confirm(BuildContext context,
    {required String title, required String body, required String confirm}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(confirm)),
      ],
    ),
  );
}

Future<bool> _editDescription(BuildContext context, Report report, ReportsRepository repo) async {
  var initial = '';
  try {
    initial = (await repo.fetchReportDetail(report)).description.trim();
  } catch (_) {}
  if (!context.mounted) return false;

  final text = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    shape: _sheetShape,
    builder: (_) => _EditDescriptionSheet(initial: initial),
  );
  if (text == null || text.isEmpty || text == initial || !context.mounted) return false;

  await repo.updateReportDescription(report, text);
  if (context.mounted) {
    CityToast.show(context, 'Description modifiée ✓', icon: Symbols.check_circle_rounded);
  }
  return true;
}

class _EditDescriptionSheet extends StatefulWidget {
  const _EditDescriptionSheet({required this.initial});

  final String initial;

  @override
  State<_EditDescriptionSheet> createState() => _EditDescriptionSheetState();
}

class _EditDescriptionSheetState extends State<_EditDescriptionSheet> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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
            Text('Modifier la description', style: AppText.title(c.text)),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: true,
              minLines: 3,
              maxLines: 6,
              maxLength: 300,
              style: AppText.body(c.text),
              decoration: InputDecoration(
                hintText: tr('Décrivez le problème…'),
                hintStyle: AppText.body(c.caption),
                filled: true,
                fillColor: c.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  borderSide: BorderSide(color: c.line),
                ),
              ),
            ),
            const SizedBox(height: 12),
            CityButton(
              label: 'Enregistrer',
              onPressed: () => Navigator.pop(context, _controller.text.trim()),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _reportAbuse(BuildContext context, Report report, ReportsRepository repo) async {
  const reasons = ['Contenu inapproprié', 'Faux signalement', 'Doublon', 'Informations personnelles'];
  final c = context.colors;
  final reason = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: c.surface,
    shape: _sheetShape,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('Pourquoi signalez-vous ce contenu ?', style: AppText.title(c.text)),
            ),
            for (final r in reasons)
              _Action(icon: Symbols.flag_rounded, label: r, onTap: () => Navigator.pop(sheet, r)),
          ],
        ),
      ),
    ),
  );
  if (reason == null || !context.mounted) return;
  await repo.reportAbuse(report, reason);
  if (context.mounted) CityToast.show(context, 'Merci, nous allons examiner ce contenu', icon: Symbols.check_circle_rounded);
}

/// Feuille « Noter la résolution » : 1 à 5 étoiles + commentaire facultatif.
Future<bool> showRateResolution(
  BuildContext context, {
  required Report report,
  required ReportsRepository repository,
}) async {
  final controller = TextEditingController();
  var stars = 0;
  var sending = false;

  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    shape: _sheetShape,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, setState) {
        final c = sheet.colors;
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 14, 16, 16 + MediaQuery.viewInsetsOf(sheet).bottom),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Le problème est-il bien réglé ?', style: AppText.title(c.text)),
                const SizedBox(height: 4),
                Text('Votre avis aide la ville à s’améliorer.', style: AppText.body(c.caption)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 1; i <= 5; i++)
                      GestureDetector(
                        onTap: () => setState(() => stars = i),
                        child: AnimatedScale(
                          scale: i <= stars ? 1.15 : 1,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutBack,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(
                              Symbols.star_rounded,
                              size: 40,
                              color: i <= stars ? c.reported : c.line,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 200,
                  style: AppText.body(c.text),
                  decoration: InputDecoration(
                    hintText: tr('Un commentaire ? (facultatif)'),
                    hintStyle: AppText.body(c.caption),
                    filled: true,
                    fillColor: c.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      borderSide: BorderSide(color: c.line),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                CityButton(
                  label: 'Envoyer mon avis',
                  isLoading: sending,
                  onPressed: stars == 0 || sending
                      ? null
                      : () async {
                          setState(() => sending = true);
                          final text = controller.text.trim();
                          await repository.rateResolution(report, stars, text.isEmpty ? null : text);
                          if (sheet.mounted) Navigator.pop(sheet, true);
                        },
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
  Future<void>.delayed(const Duration(milliseconds: 500), controller.dispose);
  if (sent == true && context.mounted) {
    CityToast.show(context, 'Merci pour votre avis ✓', icon: Symbols.check_circle_rounded);
  }
  return sent == true;
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap, this.danger = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = danger ? c.urgent : c.text;
    return ListTile(
      leading: Icon(icon, color: danger ? c.urgent : c.caption),
      title: Text(label, style: AppText.body(color)),
      onTap: onTap,
    );
  }
}
