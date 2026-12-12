import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/i18n/translator.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import 'admin_data.dart';
import 'admin_widgets.dart';

/// Onglet « Signalements » : recherche, filtres avec compteurs, liste en direct.
/// Fichier : lib/features/admin/admin_reports_tab.dart
class AdminReportsTab extends StatefulWidget {
  const AdminReportsTab({super.key, required this.store, required this.filter, required this.onOpenItem});

  final AdminStore store;
  final ValueNotifier<AdminFilter> filter;
  final void Function(AdminItem) onOpenItem;

  @override
  State<AdminReportsTab> createState() => _AdminReportsTabState();
}

class _AdminReportsTabState extends State<AdminReportsTab> {
  final TextEditingController _search = TextEditingController();

  static const List<(AdminFilter, String)> _filters = [
    (AdminFilter.all, 'Tous'),
    (AdminFilter.urgent, 'Urgents'),
    (AdminFilter.toAssign, 'À assigner'),
    (AdminFilter.inProgress, 'En cours'),
    (AdminFilter.resolved, 'Résolus'),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reset() {
    _search.clear();
    widget.filter.value = AdminFilter.all;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, widget.filter, _search]),
      builder: (context, _) {
        final store = widget.store;
        final current = widget.filter.value;
        final list = store.filtered(current, _search.text);

        return Column(
          children: [
            AdminHeader(title: 'Signalements', subtitle: '${store.reports.length} signalements'),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: TextField(
                controller: _search,
                style: AppText.body(c.text),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: tr('Rechercher (n°, catégorie, adresse, équipe)…'),
                  hintStyle: AppText.body(c.caption),
                  filled: true,
                  fillColor: c.surface,
                  isDense: true,
                  prefixIcon: Icon(Symbols.search_rounded, color: c.caption),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          icon: Icon(Symbols.close_rounded, color: c.caption),
                          onPressed: _search.clear,
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(color: c.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(color: c.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(color: c.primary),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final f = _filters[i];
                  return _FilterChip(
                    label: f.$2,
                    count: store.count(f.$1),
                    selected: current == f.$1,
                    onTap: () => widget.filter.value = f.$1,
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: store.loading
                  ? Center(child: CircularProgressIndicator(color: c.primary))
                  : list.isEmpty
                      ? AdminEmpty(
                          icon: Symbols.search_off_rounded,
                          title: 'Aucun résultat',
                          text: 'Aucun signalement ne correspond à vos critères.',
                          actionLabel: (_search.text.isNotEmpty || current != AdminFilter.all)
                              ? 'Réinitialiser les filtres'
                              : null,
                          onAction: _reset,
                        )
                      : ListView.separated(
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: list.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, i) => AdminItemCard(
                            item: list[i],
                            onTap: () => widget.onOpenItem(list[i]),
                          ),
                        ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.count, required this.selected, required this.onTap});

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? c.primary : c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? c.primary : c.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: AppText.bodyStrong(selected ? c.onPrimary : c.text)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: selected ? Colors.white24 : c.tint(c.primary),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('$count', style: AppText.captionStrong(selected ? c.onPrimary : c.primary)),
            ),
          ],
        ),
      ),
    );
  }
}
