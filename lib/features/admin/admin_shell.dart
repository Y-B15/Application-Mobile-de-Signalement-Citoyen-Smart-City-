import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import 'admin_data.dart';
import 'admin_overview_tab.dart';
import 'admin_report_sheet.dart';
import 'admin_reports_tab.dart';
import 'admin_teams_tab.dart';

/// Espace agent : trois onglets (Accueil, Signalements, Équipes) en temps réel.
/// Fichier : lib/features/admin/admin_shell.dart
/// À ouvrir derrière `AdminGate` : `AdminGate(child: AdminShell())`.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  final AdminStore _store = AdminStore();
  final ValueNotifier<AdminFilter> _filter = ValueNotifier<AdminFilter>(AdminFilter.all);
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _store.start();
  }

  @override
  void dispose() {
    _store.dispose();
    _filter.dispose();
    super.dispose();
  }

  void _openReports(AdminFilter f) {
    _filter.value = f;
    setState(() => _tab = 1);
  }

  void _openItem(AdminItem item) => showAdminReportSheet(context, _store, item.id);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      body: FxBackdrop(
        preset: FxPreset.dashboard,
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _tab,
            children: [
              AdminOverviewTab(
                store: _store,
                onOpenReports: _openReports,
                onOpenTeams: () => setState(() => _tab = 2),
                onOpenItem: _openItem,
              ),
              AdminReportsTab(store: _store, filter: _filter, onOpenItem: _openItem),
              AdminTeamsTab(store: _store),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => _AdminNavBar(
          index: _tab,
          onTap: (i) => setState(() => _tab = i),
          badges: [0, _store.count(AdminFilter.toAssign), 0],
        ),
      ),
    );
  }
}

class _AdminNavBar extends StatelessWidget {
  const _AdminNavBar({required this.index, required this.onTap, required this.badges});

  final int index;
  final ValueChanged<int> onTap;
  final List<int> badges;

  static const List<(IconData, String)> _items = [
    (Symbols.dashboard_rounded, 'Accueil'),
    (Symbols.list_alt_rounded, 'Signalements'),
    (Symbols.groups_rounded, 'Équipes'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    onTap: () => onTap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: index == i ? c.tint(c.primary) : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(_items[i].$1, size: 24, color: index == i ? c.primary : c.caption),
                              if (badges[i] > 0)
                                PositionedDirectional(
                                  top: -5,
                                  end: -12,
                                  child: Container(
                                    constraints: const BoxConstraints(minWidth: 18),
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(color: c.urgent, borderRadius: BorderRadius.circular(9)),
                                    child: Text(
                                      '${badges[i]}',
                                      textAlign: TextAlign.center,
                                      style: AppText.captionStrong(Colors.white).copyWith(fontSize: 10, height: 1.3),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _items[i].$2,
                            style: AppText.captionStrong(index == i ? c.primary : c.caption),
                          ),
                        ],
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
