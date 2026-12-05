import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../models/admin.dart';
import '../models/report.dart';
import '../services/reports_events.dart';
import 'admin_repository.dart';

/// Étape 8 : espace agent réel (lecture de tous les signalements, assignation
/// d'équipe, résolution, notification du citoyen).
/// Fichier : lib/core/data/firestore_admin_repository.dart
///
/// Les écritures sont protégées côté serveur : seules les règles Firestore
/// `isAgent()` les autorisent.
class FirestoreAdminRepository implements AdminRepository {
  FirestoreAdminRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _reports => _db.collection('reports');

  static const _monthsShort = [
    'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
    'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
  ];

  // ───────────────────────── Conversion ─────────────────────────

  static ReportCategory _category(Object? v) => ReportCategory.values
      .firstWhere((c) => c.name == v, orElse: () => ReportCategory.pothole);

  static ReportStatus _status(Object? v) => ReportStatus.values
      .firstWhere((s) => s.name == v, orElse: () => ReportStatus.reported);

  static DateTime? _date(Object? v) => v is Timestamp ? v.toDate() : null;

  static IconData _icon(ReportCategory c) => switch (c) {
        ReportCategory.pothole => Symbols.construction_rounded,
        ReportCategory.streetLight => Symbols.lightbulb_rounded,
        ReportCategory.illegalDump => Symbols.delete_rounded,
      };

  static String _fmt(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.day} ${_monthsShort[d.month - 1]} ${two(d.hour)}:${two(d.minute)}';
  }

  /// L'urgence est déduite : catégorie dangereuse + nombre de soutiens citoyens.
  static Urgency _urgency(ReportCategory c, int supports) {
    if (supports >= 10) return Urgency.urgent;
    if (supports >= 5 || c == ReportCategory.pothole) return Urgency.high;
    return Urgency.normal;
  }

  AdminReport _admin(DocumentSnapshot<Map<String, dynamic>> d, int supports) {
    final m = d.data() ?? const <String, dynamic>{};
    final cat = _category(m['category']);
    final name = ((m['authorName'] as String?) ?? '').trim();
    final urgent = m['urgent'] == true;
    return AdminReport(
      docId: d.id,
      id: '#${(m['trackingNumber'] as String?) ?? 'CA-?'}',
      icon: urgent ? Symbols.emergency_rounded : _icon(cat),
      category: urgent ? '🚨 ${(m['dangerType'] as String?) ?? 'Urgence'}' : cat.label,
      service: urgent ? 'Urgence' : cat.service,
      location: (m['address'] as String?) ?? '',
      urgency: urgent ? Urgency.urgent : _urgency(cat, supports),
      date: _fmt(_date(m['createdAt']) ?? DateTime.now()),
      status: _status(m['status']),
      description: (m['description'] as String?) ?? '',
      reporter: name.isEmpty ? 'Citoyen' : name,
      supports: supports,
      teamName: m['teamName'] as String?,
    );
  }

  // ───────────────────────── Lecture ─────────────────────────

  @override
  Future<List<AdminReport>> fetchReports() async {
    final snap = await _reports.orderBy('createdAt', descending: true).limit(300).get();
    // Soutiens comptés pour les 100 plus récents (au-delà : 0, pour limiter les lectures).
    final counts = await Future.wait<int>(snap.docs.map((d) async {
      final agg = await d.reference.collection('supports').count().get();
      return agg.count ?? 0;
    }).take(100));
    return [
      for (var i = 0; i < snap.docs.length; i++)
        _admin(snap.docs[i], i < counts.length ? counts[i] : 0),
    ];
  }

  @override
  Future<DashboardKpis> fetchKpis() async {
    final snap = await _reports.orderBy('createdAt', descending: true).limit(1000).get();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final monthStart = DateTime(now.year, now.month);
    final prevMonthStart = DateTime(now.year, now.month - 1);

    var todayN = 0, yesterdayN = 0;
    var resolved = 0;
    var thisMonth = 0, thisMonthResolved = 0, prevMonth = 0, prevMonthResolved = 0;
    final hours = <int>[];

    for (final d in snap.docs) {
      final m = d.data();
      final created = _date(m['createdAt']) ?? now;
      final isResolved = m['status'] == 'resolved';
      if (!created.isBefore(today)) {
        todayN++;
      } else if (!created.isBefore(yesterday)) {
        yesterdayN++;
      }
      if (isResolved) {
        resolved++;
        final at = _date(m['resolvedAt']);
        if (at != null) hours.add(at.difference(created).inHours.clamp(0, 100000).toInt());
      }
      if (!created.isBefore(monthStart)) {
        thisMonth++;
        if (isResolved) thisMonthResolved++;
      } else if (!created.isBefore(prevMonthStart)) {
        prevMonth++;
        if (isResolved) prevMonthResolved++;
      }
    }

    int pct(int a, int b) => b == 0 ? 0 : (a * 100 / b).round();
    final total = snap.docs.length;
    final avg = hours.isEmpty ? 0 : (hours.reduce((a, b) => a + b) / hours.length).round();

    String todayDelta;
    if (yesterdayN == 0) {
      todayDelta = todayN == 0 ? 'Aucun signalement' : 'Hier : 0';
    } else {
      final v = ((todayN - yesterdayN) * 100 / yesterdayN).round();
      todayDelta = '${v >= 0 ? '+' : ''}$v % vs hier';
    }

    String resDelta;
    if (prevMonth == 0) {
      resDelta = 'Ce mois-ci';
    } else {
      final v = pct(thisMonthResolved, thisMonth) - pct(prevMonthResolved, prevMonth);
      resDelta = '${v >= 0 ? '+' : ''}$v pts vs mois préc.';
    }

    return DashboardKpis(
      today: todayN,
      todayDelta: todayDelta,
      avgHours: avg,
      avgDelta: hours.isEmpty ? 'Aucun résolu' : 'sur ${hours.length} résolus',
      resolutionRate: pct(resolved, total),
      resolutionDelta: resDelta,
    );
  }

  // ───────────────────────── Équipes ─────────────────────────

  static const _defaultTeams = [
    ('t1', 'Équipe Voirie 1', 'Voirie', 4, 35),
    ('t2', 'Équipe Voirie 2', 'Voirie', 5, 25),
    ('t3', 'Équipe Éclairage 1', 'Éclairage public', 3, 35),
    ('t4', 'Équipe Éclairage 2', 'Éclairage public', 3, 40),
    ('t5', 'Équipe Propreté 1', 'Propreté', 6, 20),
    ('t6', 'Équipe Propreté 2', 'Propreté', 4, 40),
  ];

  @override
  Future<List<Team>> fetchTeams() async {
    var snap = await _db.collection('teams').get();
    if (snap.docs.isEmpty) {
      // Première utilisation : création des équipes de départ (réservé aux agents).
      final batch = _db.batch();
      for (final t in _defaultTeams) {
        batch.set(_db.collection('teams').doc(t.$1), {
          'name': t.$2,
          'service': t.$3,
          'members': t.$4,
          'etaMinutes': t.$5,
          'available': true,
        });
      }
      await batch.commit();
      snap = await _db.collection('teams').get();
    }

    // L'équipe « Urgence » reçoit les signalements urgents.
    if (!snap.docs.any((d) => d.data()['service'] == 'Urgence')) {
      await _db.collection('teams').doc('t7').set({
        'name': 'Équipe Urgence',
        'service': 'Urgence',
        'members': 5,
        'etaMinutes': 15,
        'available': true,
      });
      snap = await _db.collection('teams').get();
    }

    final teams = await Future.wait<Team>(snap.docs.map((d) async {
      final m = d.data();
      final name = (m['name'] as String?) ?? d.id;
      // Interventions en cours = signalements « en cours » assignés à cette équipe.
      final agg = await _reports
          .where('teamName', isEqualTo: name)
          .where('status', isEqualTo: 'inProgress')
          .count()
          .get();
      return Team(
        id: d.id,
        name: name,
        service: (m['service'] as String?) ?? '',
        members: (m['members'] as num?)?.toInt() ?? 0,
        activeJobs: agg.count ?? 0,
        available: m['available'] != false,
        etaMinutes: (m['etaMinutes'] as num?)?.toInt() ?? 30,
      );
    }));
    teams.sort((a, b) => a.name.compareTo(b.name));
    return teams;
  }

  // ───────────────────────── Actions ─────────────────────────

  @override
  Future<void> assignTeam(AdminReport report, Team team) async {
    final id = report.docId;
    if (id == null) throw StateError('Signalement sans identifiant');
    final becomesInProgress = report.status == ReportStatus.reported;

    await _reports.doc(id).update({
      'teamName': team.name,
      'teamId': team.id,
      'interventionAt': FieldValue.serverTimestamp(),
      'interventionNote': '${team.name} assignée',
      if (becomesInProgress) 'status': ReportStatus.inProgress.name,
      if (becomesInProgress) 'takenAt': FieldValue.serverTimestamp(),
    });

    report.teamName = team.name;
    if (becomesInProgress) report.status = ReportStatus.inProgress;
    notifyReportsChanged();

    await _notifyCitizen(
      id,
      becomesInProgress
          ? 'Votre signalement est pris en charge par ${team.name}'
          : '${team.name} intervient sur votre signalement',
      'inProgress',
    );
  }

  @override
  Future<void> markResolved(AdminReport report) async {
    final id = report.docId;
    if (id == null) throw StateError('Signalement sans identifiant');

    await _reports.doc(id).update({
      'status': ReportStatus.resolved.name,
      'resolvedAt': FieldValue.serverTimestamp(),
    });

    report.status = ReportStatus.resolved;
    notifyReportsChanged();

    await _notifyCitizen(id, 'Votre signalement a été résolu. Merci pour votre aide !', 'resolved');
  }

  /// Prévient l'auteur. Ne fait jamais échouer l'action de l'agent.
  Future<void> _notifyCitizen(String reportId, String text, String tone) async {
    try {
      final doc = await _reports.doc(reportId).get();
      final authorUid = doc.data()?['authorUid'];
      if (authorUid is! String) return;
      final tracking = (doc.data()?['trackingNumber'] as String?) ?? '';
      await _db.collection('users').doc(authorUid).collection('notifications').add({
        'text': tracking.isEmpty ? text : '$text ($tracking)',
        'tone': tone,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('notify citizen failed: $e');
    }
  }
}
