import 'package:material_symbols_icons/symbols.dart';

import '../models/insights.dart';

/// Statistiques, badges et catégories (écrans « Statistiques », « Mes badges »,
/// « Catégories »). Firestore : documents agrégés `stats/{period}`,
/// `users/{uid}/badges`, `categories` (voir `FIREBASE_GUIDE.md`).
abstract class InsightsRepository {
  Future<StatsSnapshot> fetchStats(StatsPeriod period);
  Future<BadgesSummary> fetchBadges();
  Future<List<CategoryStat>> fetchCategories();
}

class MockInsightsRepository implements InsightsRepository {
  const MockInsightsRepository();

  @override
  Future<StatsSnapshot> fetchStats(StatsPeriod period) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    switch (period) {
      case StatsPeriod.week:
        return const StatsSnapshot(
          rate: 91,
          caption: 'Semaine du 12 au 18 oct. · 74 signalements',
          delta: '+2 pts vs semaine précédente',
          categories: [
            ('Nid-de-poule', 30),
            ('Dépôt sauvage', 22),
            ('Voirie', 15),
            ('Lampadaire', 13),
            ('Graffiti', 10),
            ('Éclairage public', 8),
          ],
          trendTitle: '7 derniers jours',
          trend: [5, 6, 8, 7, 9, 6, 4],
          trendLabels: ['L', 'M', 'M', 'J', 'V', 'S', 'D'],
          trendDelta: '+4 %',
          districts: [('Anfa', 96), ('Maârif', 93), ('Gauthier', 90), ('Hay Hassani', 84), ('Aïn Sebaâ', 77)],
        );
      case StatsPeriod.month:
        return const StatsSnapshot(
          rate: 87,
          caption: 'Octobre 2026 · 312 signalements',
          delta: '+5 pts vs septembre',
          categories: [
            ('Nid-de-poule', 128),
            ('Dépôt sauvage', 97),
            ('Voirie', 62),
            ('Lampadaire', 54),
            ('Graffiti', 41),
            ('Éclairage public', 35),
          ],
          trendTitle: '7 derniers jours',
          trend: [6, 8, 7, 10, 8, 6, 5],
          trendLabels: ['L', 'M', 'M', 'J', 'V', 'S', 'D'],
          trendDelta: '+12 %',
          districts: [('Maârif', 94), ('Anfa', 91), ('Gauthier', 88), ('Hay Hassani', 82), ('Aïn Sebaâ', 74)],
        );
      case StatsPeriod.year:
        return const StatsSnapshot(
          rate: 84,
          caption: '2026 · 3 214 signalements',
          delta: '+9 pts vs 2025',
          categories: [
            ('Nid-de-poule', 1320),
            ('Dépôt sauvage', 980),
            ('Voirie', 640),
            ('Lampadaire', 590),
            ('Graffiti', 430),
            ('Éclairage public', 360),
          ],
          trendTitle: '7 derniers mois',
          trend: [7, 8, 9, 8, 10, 11, 12],
          trendLabels: ['A', 'M', 'J', 'J', 'A', 'S', 'O'],
          trendDelta: '+18 %',
          districts: [('Maârif', 90), ('Anfa', 88), ('Gauthier', 85), ('Hay Hassani', 79), ('Aïn Sebaâ', 71)],
        );
    }
  }

  @override
  Future<BadgesSummary> fetchBadges() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return const BadgesSummary(
      points: 340,
      nextLevel: 500,
      level: 'Super Citoyen',
      badges: [
        BadgeInfo(name: 'Premier pas', sub: 'Oct. 2026', icon: Symbols.flag_rounded, tone: 0, unlocked: true),
        BadgeInfo(name: 'Œil de lynx', sub: 'Oct. 2026', icon: Symbols.visibility_rounded, tone: 1, unlocked: true),
        BadgeInfo(name: 'Voisin solidaire', sub: 'Sept. 2026', icon: Symbols.groups_rounded, tone: 2, unlocked: true),
        BadgeInfo(name: 'Réactif', sub: 'Sept. 2026', icon: Symbols.bolt_rounded, tone: 3, unlocked: true),
        BadgeInfo(name: 'Photographe', sub: 'Sept. 2026', icon: Symbols.photo_camera_rounded, tone: 0, unlocked: true),
        BadgeInfo(name: 'Super Citoyen', sub: 'Août 2026', icon: Symbols.verified_rounded, tone: 1, unlocked: true),
        BadgeInfo(name: 'Chasseur de trous', sub: '50 signalements', icon: Symbols.lock_rounded, tone: 0, unlocked: false),
        BadgeInfo(name: 'Gardien de la nuit', sub: '10 lampadaires', icon: Symbols.lock_rounded, tone: 0, unlocked: false),
        BadgeInfo(name: 'Légende', sub: '500 points', icon: Symbols.lock_rounded, tone: 0, unlocked: false),
      ],
    );
  }

  @override
  Future<List<CategoryStat>> fetchCategories() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return const [
      CategoryStat(key: 'pothole', name: 'Nid-de-poule', count: 128, icon: Symbols.construction_rounded),
      CategoryStat(key: 'streetLight', name: 'Lampadaire', count: 54, icon: Symbols.lightbulb_rounded),
      CategoryStat(key: 'illegalDump', name: 'Dépôt sauvage', count: 97, icon: Symbols.delete_rounded),
      CategoryStat(key: 'trafficLight', name: 'Feu tricolore', count: 23, icon: Symbols.traffic_rounded),
      CategoryStat(key: 'graffiti', name: 'Graffiti', count: 41, icon: Symbols.brush_rounded),
      CategoryStat(key: 'publicLighting', name: 'Éclairage public', count: 35, icon: Symbols.bolt_rounded),
      CategoryStat(key: 'roadwork', name: 'Voirie', count: 62, icon: Symbols.edit_road_rounded),
      CategoryStat(key: 'other', name: 'Autre', count: 18, icon: Symbols.more_horiz_rounded),
    ];
  }
}
