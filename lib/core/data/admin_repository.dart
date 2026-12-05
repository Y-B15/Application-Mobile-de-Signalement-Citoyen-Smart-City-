import 'package:material_symbols_icons/symbols.dart';

import '../models/admin.dart';
import '../models/report.dart';

/// Espace agent municipal (tableau de bord, liste des signalements, équipes).
/// Firestore : `reports` (lecture complète pour le rôle `agent`), `teams`.
abstract class AdminRepository {
  Future<DashboardKpis> fetchKpis();
  Future<List<AdminReport>> fetchReports();
  Future<List<Team>> fetchTeams();
  Future<void> assignTeam(AdminReport report, Team team);
  Future<void> markResolved(AdminReport report);
}

/// Données de démonstration, conservées en mémoire pendant la session.
class MockAdminRepository implements AdminRepository {
  MockAdminRepository();

  final List<AdminReport> _reports = [
    AdminReport(
      id: '#CA-2051',
      icon: Symbols.construction_rounded,
      category: 'Nid-de-poule',
      service: 'Voirie',
      location: 'Bd Zerktouni, Maarif',
      urgency: Urgency.urgent,
      date: '18 oct. 09:12',
      status: ReportStatus.reported,
      description: 'Cratère profond sur la voie de droite : risque d’accident pour les deux-roues.',
      reporter: 'Salma R.',
      supports: 24,
    ),
    AdminReport(
      id: '#CA-2049',
      icon: Symbols.water_drop_rounded,
      category: 'Fuite d’eau',
      service: 'Eau et assainissement',
      location: 'Rue Hassan II, Centre',
      urgency: Urgency.urgent,
      date: '18 oct. 08:47',
      status: ReportStatus.reported,
      description: 'Fuite importante au pied d’un immeuble, la chaussée commence à se déformer.',
      reporter: 'Karim A.',
      supports: 11,
    ),
    AdminReport(
      id: '#CA-2047',
      icon: Symbols.lightbulb_rounded,
      category: 'Lampadaire',
      service: 'Éclairage public',
      location: 'Av. des FAR',
      urgency: Urgency.high,
      date: '18 oct. 08:20',
      status: ReportStatus.inProgress,
      description: 'Trois lampadaires éteints à la suite sur l’avenue, zone très fréquentée le soir.',
      reporter: 'Nadia B.',
      supports: 7,
      teamName: 'Équipe Éclairage 1',
    ),
    AdminReport(
      id: '#CA-2046',
      icon: Symbols.delete_rounded,
      category: 'Dépôt sauvage',
      service: 'Propreté',
      location: 'Rue 12, Aïn Sebaâ',
      urgency: Urgency.normal,
      date: '17 oct. 17:05',
      status: ReportStatus.inProgress,
      description: 'Gravats et encombrants déposés devant un terrain vague.',
      reporter: 'Youssef M.',
      supports: 3,
      teamName: 'Équipe Propreté 2',
    ),
    AdminReport(
      id: '#CA-2044',
      icon: Symbols.traffic_rounded,
      category: 'Feu tricolore',
      service: 'Circulation',
      location: 'Bd Mohammed V',
      urgency: Urgency.high,
      date: '17 oct. 15:40',
      status: ReportStatus.reported,
      description: 'Le feu piéton reste au rouge dans les deux sens.',
      reporter: 'Salma R.',
      supports: 9,
    ),
    AdminReport(
      id: '#CA-2041',
      icon: Symbols.brush_rounded,
      category: 'Graffiti',
      service: 'Propreté',
      location: 'Quartier Habous',
      urgency: Urgency.normal,
      date: '17 oct. 11:18',
      status: ReportStatus.resolved,
      description: 'Graffiti sur la façade d’un bâtiment public.',
      reporter: 'Omar L.',
      supports: 2,
      teamName: 'Équipe Propreté 1',
    ),
  ];

  static const List<Team> _teams = [
    Team(id: 't1', name: 'Équipe Voirie 3', service: 'Voirie', members: 5, activeJobs: 2, available: true, etaMinutes: 25),
    Team(id: 't2', name: 'Équipe Voirie 1', service: 'Voirie', members: 4, activeJobs: 4, available: false, etaMinutes: 55),
    Team(id: 't3', name: 'Équipe Éclairage 1', service: 'Éclairage public', members: 3, activeJobs: 1, available: true, etaMinutes: 35),
    Team(id: 't4', name: 'Équipe Propreté 1', service: 'Propreté', members: 6, activeJobs: 0, available: true, etaMinutes: 20),
    Team(id: 't5', name: 'Équipe Propreté 2', service: 'Propreté', members: 4, activeJobs: 3, available: true, etaMinutes: 40),
    Team(id: 't6', name: 'Équipe Eau 1', service: 'Eau et assainissement', members: 5, activeJobs: 1, available: true, etaMinutes: 30),
    Team(id: 't7', name: 'Équipe Circulation 1', service: 'Circulation', members: 3, activeJobs: 2, available: true, etaMinutes: 45),
  ];

  @override
  Future<DashboardKpis> fetchKpis() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return const DashboardKpis(
      today: 47,
      todayDelta: '+12 % vs hier',
      avgHours: 36,
      avgDelta: '−4 h vs semaine',
      resolutionRate: 87,
      resolutionDelta: '+3 pts ce mois-ci',
    );
  }

  @override
  Future<List<AdminReport>> fetchReports() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return List<AdminReport>.of(_reports);
  }

  @override
  Future<List<Team>> fetchTeams() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _teams;
  }

  @override
  Future<void> assignTeam(AdminReport report, Team team) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    report.teamName = team.name;
    if (report.status == ReportStatus.reported) report.status = ReportStatus.inProgress;
  }

  @override
  Future<void> markResolved(AdminReport report) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    report.status = ReportStatus.resolved;
  }
}
