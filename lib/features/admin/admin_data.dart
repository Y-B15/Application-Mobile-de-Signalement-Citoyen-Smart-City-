import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../core/models/report.dart';
import '../../core/services/reports_events.dart';

/// Données de l'espace agent, en TEMPS RÉEL (écoute Firestore).
/// Fichier : lib/features/admin/admin_data.dart

const List<String> kTeamServices = ['Voirie', 'Éclairage public', 'Propreté', 'Urgence'];

enum AdminFilter { all, urgent, toAssign, inProgress, resolved }

/// Un signalement vu par l'agent.
class AdminItem {
  AdminItem({
    required this.id,
    required this.tracking,
    required this.category,
    required this.title,
    required this.description,
    required this.address,
    required this.status,
    required this.createdAt,
    required this.urgent,
    required this.authorName,
    required this.authorUid,
    this.dangerType,
    this.photoUrl,
    this.teamName,
    this.resolvedAt,
  });

  factory AdminItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const <String, dynamic>{};
    DateTime? date(Object? v) => v is Timestamp ? v.toDate() : null;
    final name = ((m['authorName'] as String?) ?? '').trim();
    final photo = (m['photoUrl'] as String?) ?? '';
    return AdminItem(
      id: d.id,
      tracking: (m['trackingNumber'] as String?) ?? 'CA-?',
      category: ReportCategory.values
          .firstWhere((c) => c.name == m['category'], orElse: () => ReportCategory.pothole),
      title: (m['title'] as String?) ?? '',
      description: (m['description'] as String?) ?? '',
      address: (m['address'] as String?) ?? '',
      status: ReportStatus.values
          .firstWhere((s) => s.name == m['status'], orElse: () => ReportStatus.reported),
      createdAt: date(m['createdAt']) ?? DateTime.now(),
      resolvedAt: date(m['resolvedAt']),
      urgent: m['urgent'] == true,
      dangerType: m['dangerType'] as String?,
      authorName: name.isEmpty ? 'Citoyen' : name,
      authorUid: (m['authorUid'] as String?) ?? '',
      photoUrl: photo.isEmpty ? null : photo,
      teamName: m['teamName'] as String?,
    );
  }

  final String id;
  final String tracking;
  final ReportCategory category;
  final String title;
  final String description;
  final String address;
  final ReportStatus status;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final bool urgent;
  final String? dangerType;
  final String authorName;
  final String authorUid;
  final String? photoUrl;
  final String? teamName;

  bool get isOpen => status != ReportStatus.resolved;
  String get service => urgent ? 'Urgence' : category.service;
  String get categoryLabel => urgent ? (dangerType ?? 'Urgence') : category.label;

  /// 0 = urgent, 1 = élevé (nid-de-poule), 2 = normal. Sert au tri.
  int get priority => urgent ? 0 : (category == ReportCategory.pothole ? 1 : 2);
}

/// Une équipe municipale.
class TeamItem {
  const TeamItem({
    required this.id,
    required this.name,
    required this.service,
    required this.members,
    required this.etaMinutes,
    required this.available,
  });

  factory TeamItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const <String, dynamic>{};
    return TeamItem(
      id: d.id,
      name: (m['name'] as String?) ?? d.id,
      service: (m['service'] as String?) ?? kTeamServices.first,
      members: (m['members'] as num?)?.toInt() ?? 1,
      etaMinutes: (m['etaMinutes'] as num?)?.toInt() ?? 30,
      available: m['available'] != false,
    );
  }

  final String id;
  final String name;
  final String service;
  final int members;
  final int etaMinutes;
  final bool available;

  TeamItem copyWith({String? name, String? service, int? members, int? etaMinutes, bool? available}) => TeamItem(
        id: id,
        name: name ?? this.name,
        service: service ?? this.service,
        members: members ?? this.members,
        etaMinutes: etaMinutes ?? this.etaMinutes,
        available: available ?? this.available,
      );
}

/// Accès Firestore de l'espace agent (les règles réservent l'écriture aux agents).
abstract final class AdminLive {
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static Stream<List<AdminItem>> reports() => _db
      .collection('reports')
      .orderBy('createdAt', descending: true)
      .limit(300)
      .snapshots()
      .map((s) => s.docs.map(AdminItem.fromDoc).toList());

  static Stream<List<TeamItem>> teams() => _db.collection('teams').snapshots().map((s) {
        final list = s.docs.map(TeamItem.fromDoc).toList()..sort((a, b) => a.name.compareTo(b.name));
        return list;
      });

  static Future<int> supportCount(String reportId) async {
    final agg = await _db.collection('reports').doc(reportId).collection('supports').count().get();
    return agg.count ?? 0;
  }

  static Future<void> assignTeam(AdminItem r, TeamItem t) async {
    final becomesInProgress = r.status == ReportStatus.reported;
    await _db.collection('reports').doc(r.id).update({
      'teamName': t.name,
      'teamId': t.id,
      'interventionAt': FieldValue.serverTimestamp(),
      'interventionNote': '${t.name} assignée',
      if (becomesInProgress) 'status': ReportStatus.inProgress.name,
      if (becomesInProgress) 'takenAt': FieldValue.serverTimestamp(),
    });
    notifyReportsChanged();
    await _notify(
      r,
      becomesInProgress
          ? 'Votre signalement est pris en charge par ${t.name}'
          : '${t.name} intervient sur votre signalement',
      'inProgress',
    );
  }

  static Future<void> markResolved(AdminItem r) async {
    await _db.collection('reports').doc(r.id).update({
      'status': ReportStatus.resolved.name,
      'resolvedAt': FieldValue.serverTimestamp(),
    });
    notifyReportsChanged();
    await _notify(r, 'Votre signalement a été résolu. Merci pour votre aide !', 'resolved');
  }

  /// Prévient le citoyen. Ne fait jamais échouer l'action de l'agent.
  static Future<void> _notify(AdminItem r, String text, String tone) async {
    if (r.authorUid.isEmpty) return;
    try {
      await _db.collection('users').doc(r.authorUid).collection('notifications').add({
        'text': '$text (${r.tracking})',
        'tone': tone,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('notify citizen failed: $e');
    }
  }

  static String newTeamId() => _db.collection('teams').doc().id;

  static Future<void> saveTeam(TeamItem t) => _db.collection('teams').doc(t.id).set({
        'name': t.name,
        'service': t.service,
        'members': t.members,
        'etaMinutes': t.etaMinutes,
        'available': t.available,
      });

  static Future<void> deleteTeam(String id) => _db.collection('teams').doc(id).delete();

  static Future<void> seedTeams() async {
    const defaults = [
      ('t1', 'Équipe Voirie 1', 'Voirie', 4, 35),
      ('t2', 'Équipe Voirie 2', 'Voirie', 5, 25),
      ('t3', 'Équipe Éclairage 1', 'Éclairage public', 3, 35),
      ('t4', 'Équipe Éclairage 2', 'Éclairage public', 3, 40),
      ('t5', 'Équipe Propreté 1', 'Propreté', 6, 20),
      ('t6', 'Équipe Propreté 2', 'Propreté', 4, 40),
      ('t7', 'Équipe Urgence', 'Urgence', 5, 15),
    ];
    final batch = _db.batch();
    for (final t in defaults) {
      batch.set(_db.collection('teams').doc(t.$1), {
        'name': t.$2,
        'service': t.$3,
        'members': t.$4,
        'etaMinutes': t.$5,
        'available': true,
      });
    }
    await batch.commit();
  }
}

/// État partagé par les trois onglets (une seule écoute Firestore).
class AdminStore extends ChangeNotifier {
  List<AdminItem> reports = const [];
  List<TeamItem> teams = const [];
  bool loading = true;
  bool error = false;
  bool _reportsReady = false;
  bool _teamsReady = false;

  StreamSubscription<List<AdminItem>>? _reportsSub;
  StreamSubscription<List<TeamItem>>? _teamsSub;

  void start() {
    _reportsSub = AdminLive.reports().listen(
      (v) {
        reports = v;
        _reportsReady = true;
        _update(false);
      },
      onError: (Object e) {
        debugPrint('AdminStore reports: $e');
        _reportsReady = true;
        _update(true);
      },
    );
    _teamsSub = AdminLive.teams().listen(
      (v) {
        teams = v;
        _teamsReady = true;
        _update(false);
      },
      onError: (Object e) {
        debugPrint('AdminStore teams: $e');
        _teamsReady = true;
        _update(true);
      },
    );
  }

  void _update(bool failed) {
    loading = !(_reportsReady && _teamsReady);
    if (failed) error = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _reportsSub?.cancel();
    _teamsSub?.cancel();
    super.dispose();
  }

  // ───────────── Compteurs ─────────────

  bool _matches(AdminItem r, AdminFilter f) => switch (f) {
        AdminFilter.all => true,
        AdminFilter.urgent => r.urgent && r.isOpen,
        AdminFilter.toAssign => r.status == ReportStatus.reported,
        AdminFilter.inProgress => r.status == ReportStatus.inProgress,
        AdminFilter.resolved => r.status == ReportStatus.resolved,
      };

  int count(AdminFilter f) => reports.where((r) => _matches(r, f)).length;

  int get resolvedToday {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    return reports
        .where((r) => r.status == ReportStatus.resolved && !(r.resolvedAt ?? r.createdAt).isBefore(start))
        .length;
  }

  int get resolutionRate =>
      reports.isEmpty ? 0 : (count(AdminFilter.resolved) * 100 / reports.length).round();

  int activeJobs(TeamItem t) => reports
      .where((r) => r.teamName == t.name && r.status == ReportStatus.inProgress)
      .length;

  /// Nouveaux signalements des 7 derniers jours (du plus ancien au plus récent).
  List<(DateTime, int)> get last7Days {
    final now = DateTime.now();
    return [
      for (var i = 6; i >= 0; i--)
        () {
          final d0 = DateTime(now.year, now.month, now.day - i);
          final d1 = DateTime(now.year, now.month, now.day - i + 1);
          final n = reports.where((r) => !r.createdAt.isBefore(d0) && r.createdAt.isBefore(d1)).length;
          return (d0, n);
        }(),
    ];
  }

  static String _norm(String s) {
    const from = 'àâäáãéèêëíîïìóôöòõúùûüçñ';
    const to = 'aaaaaeeeeiiiiooooouuuucn';
    final b = StringBuffer();
    for (final ch in s.toLowerCase().split('')) {
      final i = from.indexOf(ch);
      b.write(i >= 0 ? to[i] : ch);
    }
    return b.toString();
  }

  List<AdminItem> filtered(AdminFilter f, String query) {
    final q = _norm(query.trim());
    final list = reports.where((r) {
      if (!_matches(r, f)) return false;
      if (q.isEmpty) return true;
      final hay = _norm('${r.tracking} ${r.title} ${r.address} ${r.categoryLabel} ${r.authorName} ${r.teamName ?? ''}');
      return hay.contains(q);
    }).toList();
    // Ouverts d'abord (urgents en tête), puis les résolus ; récents en premier.
    list.sort((a, b) {
      if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
      final p = a.priority.compareTo(b.priority);
      return p != 0 ? p : b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  AdminItem? byId(String id) {
    for (final r in reports) {
      if (r.id == id) return r;
    }
    return null;
  }
}
