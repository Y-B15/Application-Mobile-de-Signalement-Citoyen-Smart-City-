import 'package:flutter/widgets.dart';

enum StatsPeriod {
  week('Semaine'),
  month('Mois'),
  year('Année');

  const StatsPeriod(this.label);
  final String label;
}

/// Statistiques de la ville pour une période (écran « Statistiques »).
class StatsSnapshot {
  const StatsSnapshot({
    required this.rate,
    required this.caption,
    required this.delta,
    required this.categories,
    required this.trendTitle,
    required this.trend,
    required this.trendLabels,
    required this.trendDelta,
    required this.districts,
  });

  final int rate;
  final String caption;
  final String delta;
  final List<(String, int)> categories;
  final String trendTitle;
  final List<double> trend;
  final List<String> trendLabels;
  final String trendDelta;
  final List<(String, int)> districts;
}

/// Un badge de l'utilisateur (« Mes badges »).
class BadgeInfo {
  const BadgeInfo({
    required this.name,
    required this.sub,
    required this.icon,
    required this.tone,
    required this.unlocked,
  });

  final String name;

  /// Date d'obtention, ou condition pour le débloquer.
  final String sub;
  final IconData icon;

  /// 0 primaire, 1 résolu, 2 en cours, 3 signalé.
  final int tone;
  final bool unlocked;
}

class BadgesSummary {
  const BadgesSummary({required this.points, required this.nextLevel, required this.level, required this.badges});

  final int points;
  final int nextLevel;
  final String level;
  final List<BadgeInfo> badges;
}

/// Catégorie de problème avec son nombre de signalements.
class CategoryStat {
  const CategoryStat({required this.key, required this.name, required this.count, required this.icon});

  /// `pothole`, `streetLight`, `illegalDump` pour les catégories gérées par le
  /// formulaire ; sinon un identifiant libre (`graffiti`...).
  final String key;
  final String name;
  final int count;
  final IconData icon;
}
