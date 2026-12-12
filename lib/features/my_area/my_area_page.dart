import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/data/reports_repository.dart';
import '../../core/models/report.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../shared/widgets/city_fab.dart';
import '../../shared/widgets/report_card.dart';
import '../../shared/widgets/state_cards.dart';
import '../../core/state/profile_store.dart';
import '../new_report/new_report_page.dart';
import '../notifications/notifications_page.dart';
import '../settings/settings_page.dart';
import '../report_detail/report_detail_page.dart';
import 'report_filter.dart';
import 'widgets/account_row.dart';
import 'widgets/filter_tabs.dart';
import 'widgets/profile_header.dart';
import 'widgets/stats_card.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/fx/reveal.dart';
import '../badges/badges_page.dart';
import '../stats/stats_page.dart';
import '../categories/categories_page.dart';
import '../../core/services/reports_proxy.dart';
import '../../core/state/notifications_watcher.dart';
import '../../core/services/reports_events.dart';
import '../../core/models/insights.dart';
import '../../core/services/services.dart';

/// Écran « Mon espace » (Figma : « 5 · Mon espace », clair et sombre).
/// La barre de navigation du bas est fournie par `HomeShell`.
///
/// Ordre des blocs, espacés de 12 px : profil, statistiques, compte, onglets,
/// liste « Mes signalements ». Marges de l'écran : 16 (gauche/droite/bas) et 8 (haut).
class MyAreaPage extends StatefulWidget {
  /// [repository] choisit la source des données (démo aujourd'hui, Firestore demain).
  const MyAreaPage({super.key, ReportsRepository? repository})
      : repository = repository ?? const ReportsRepositoryProxy();

  final ReportsRepository repository;

  @override
  State<MyAreaPage> createState() => _MyAreaPageState();
}

class _MyAreaPageState extends State<MyAreaPage> {
  // Utilisateur de démonstration (viendra de Firebase Auth plus tard).
  String _badgesSub = 'Vos points et badges';
  String _statsSub = 'Résolution et tendance';
  String _catsSub = 'Catégories de signalement';

  Future<void> _loadSummaries() async {
    try {
      final r = await Future.wait<Object>([
        Services.insights.fetchBadges(),
        Services.insights.fetchStats(StatsPeriod.month),
        Services.insights.fetchCategories(),
      ]);
      if (!mounted) return;
      final b = r[0] as BadgesSummary;
      final s = r[1] as StatsSnapshot;
      final cats = r[2] as List<CategoryStat>;
      setState(() {
        _badgesSub = '${b.points} pts · ${b.level}';
        _statsSub = '${s.rate} % résolus ce mois-ci';
        _catsSub = '${cats.length} catégories de signalement';
      });
    } catch (_) {
      // On garde les textes neutres si le chargement échoue.
    }
  }

  List<Report> _reports = const [];
  bool _isLoading = true;
  bool _hasError = false;
  ReportFilter _filter = ReportFilter.all;

  @override
  void initState() {
    super.initState();
    _loadReports();
    reportsChanged.addListener(_onLiveChange);
  }

  @override
  void dispose() {
    reportsChanged.removeListener(_onLiveChange);
    super.dispose();
  }

  void _onLiveChange() => _loadReports(showLoader: false);

  /// Charge les signalements. [showLoader] est false pour le « tirer pour
  /// rafraîchir », qui affiche déjà son propre indicateur.
  Future<void> _loadReports({bool showLoader = true}) async {
    if (showLoader && !_isLoading) {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });
    }

    try {
      final reports = await widget.repository.fetchMyReports();
      if (!mounted) return; // la page a été fermée pendant l'attente
      setState(() {
        _reports = reports;
        _hasError = false;
        _isLoading = false;
        _loadSummaries();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  int _count(ReportStatus status) =>
      _reports.where((r) => r.status == status).length;

  /// Ouvre le formulaire de signalement (qui se termine sur l'écran de confirmation).
  void _openNewReport() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NewReportPage()),
    );
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NotificationsPage()),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    // Icônes de la barre d'état adaptées au thème.
    final overlay = (context.isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
        .copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: c.surface,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        body: FxBackdrop(preset: FxPreset.myArea, child: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: RefreshIndicator(
                color: c.primary,
                backgroundColor: c.surface,
                onRefresh: () => _loadReports(showLoader: false),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  // Bas : 16 + place du bouton flottant (19 + 56) pour que la
                  // dernière carte puisse défiler au-dessus de lui.
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 91),
                  children: [
                    // Le nom suit « Modifier le profil ».
                    ValueListenableBuilder<UserProfile>(
                      valueListenable: profileNotifier,
                      builder: (context, profile, _) => ProfileHeader(
                        name: profile.name,
                        subtitle: profile.email.isEmpty ? 'Citoyen' : profile.email,
                        photoUrl: profile.photoUrl,
                      ),
                    ),
                    const SizedBox(height: 12),
                    StatsCard(
                      total: _reports.length,
                      reported: _count(ReportStatus.reported),
                      inProgress: _count(ReportStatus.inProgress),
                      resolved: _count(ReportStatus.resolved),
                    ),
                    const SizedBox(height: 12),
                    _Section(
                      title: 'Activité',
                      children: [
                        AccountRow(
                          icon: Symbols.workspace_premium_rounded,
                          title: 'Mes badges',
                          subtitle: _badgesSub,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => const BadgesPage()),
                          ),
                        ),
                        AccountRow(
                          icon: Symbols.bar_chart_rounded,
                          title: 'Statistiques',
                          subtitle: _statsSub,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => const StatsPage()),
                          ),
                        ),
                        AccountRow(
                          icon: Symbols.category_rounded,
                          title: 'Catégories',
                          subtitle: _catsSub,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => const CategoriesPage()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _Section(
                      title: 'Compte',
                      children: [
                        ValueListenableBuilder<int>(
                          valueListenable: NotificationsWatcher.unreadCount,
                          builder: (_, n, __) => AccountRow(
                            icon: Symbols.notifications_rounded,
                            title: 'Notifications',
                            subtitle: n == 0
                                ? 'Vos alertes et mises à jour'
                                : '$n non lue${n > 1 ? 's' : ''}',
                            onTap: _openNotifications,
                          ),
                        ),
                        AccountRow(
                          icon: Symbols.settings_rounded,
                          title: 'Paramètres',
                          subtitle: 'Notifications, profil et préférences',
                          onTap: _openSettings,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilterTabs(
                      selected: _filter,
                      onChanged: (f) => setState(() => _filter = f),
                    ),
                    const SizedBox(height: 12),
                    _Section(title: 'Mes signalements', children: _buildReports()),
                  ],
                ),
              ),
            ),
            // Bouton flottant : 16 du bord droit, 19 au-dessus de la barre du bas.
            Positioned(
              right: 16,
              bottom: 19,
              child: CityFab(onPressed: _openNewReport),
            ),
          ],
        )),
      ),
    );
  }

  /// Contenu de la section « Mes signalements » selon l'état.
  List<Widget> _buildReports() {
    if (_isLoading) return const [SkeletonCard()];
    if (_hasError) return [ErrorStateCard(onRetry: _loadReports)];

    final visible = _reports.where(_filter.matches).toList();
    if (visible.isEmpty) {
      return [
        EmptyStateCard(
          message: 'Aucun signalement à afficher pour le moment.',
          actionLabel: 'Signaler un problème',
          onAction: _openNewReport,
        ),
      ];
    }

    return [
      for (final report in visible)
        Reveal(
          key: ValueKey('reveal-${report.id}'),
          delay: Reveal.stagger(visible.indexOf(report)),
          child: ReportCard(
          key: ValueKey(report.id),
          report: report,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ReportDetailPage(report: report, isMine: true),
            ),
          ),
        )),
    ];
  }
}

/// Titre de section (style « Title ») suivi de ses éléments, espacés de 8 px.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: AppText.title(c.text)),
        for (final child in children) ...[
          const SizedBox(height: 8),
          child,
        ],
      ],
    );
  }
}
