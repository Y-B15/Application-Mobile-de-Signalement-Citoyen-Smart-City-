import 'package:flutter/widgets.dart';

import 'report.dart';

enum Urgency {
  urgent('Urgent'),
  high('Élevée'),
  normal('Normale');

  const Urgency(this.label);
  final String label;
}

/// Signalement vu par un agent municipal (tableau de bord, liste complète).
class AdminReport {
  AdminReport({
    required this.id,
    required this.icon,
    required this.category,
    required this.service,
    required this.location,
    required this.urgency,
    required this.date,
    required this.status,
    required this.description,
    required this.reporter,
    required this.supports,
    this.teamName,
    this.docId,
  });

  final String id;
  final IconData icon;
  final String category;
  final String service;
  final String location;
  final Urgency urgency;
  final String date;
  ReportStatus status;
  final String description;
  final String reporter;
  final int supports;
  final String? docId;

  /// Équipe assignée (null = pas encore assigné).
  String? teamName;
}

class Team {
  const Team({
    required this.id,
    required this.name,
    required this.service,
    required this.members,
    required this.activeJobs,
    required this.available,
    required this.etaMinutes,
  });

  final String id;
  final String name;
  final String service;
  final int members;
  final int activeJobs;
  final bool available;

  /// Délai moyen d'arrivée sur place.
  final int etaMinutes;
}

class DashboardKpis {
  const DashboardKpis({
    required this.today,
    required this.todayDelta,
    required this.avgHours,
    required this.avgDelta,
    required this.resolutionRate,
    required this.resolutionDelta,
  });

  final int today;
  final String todayDelta;
  final int avgHours;
  final String avgDelta;
  final int resolutionRate;
  final String resolutionDelta;
}
