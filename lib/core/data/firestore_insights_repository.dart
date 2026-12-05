import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../models/insights.dart';
import '../models/report.dart';
import 'insights_repository.dart';

/// Étape 7 : statistiques, badges et catégories CALCULÉS à partir des vrais
/// signalements (aucune écriture, donc aucune règle de sécurité à ajouter).
/// Fichier : lib/core/data/firestore_insights_repository.dart
class FirestoreInsightsRepository implements InsightsRepository {
  FirestoreInsightsRepository({FirebaseFirestore? db, fb.FirebaseAuth? auth})
      : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? fb.FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final fb.FirebaseAuth _auth;

  static const _months = [
    'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
    'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
  ];
  static const _monthsShort = [
    'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
    'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
  ];
  static const _monthInitials = 'JFMAMJJASOND';
  static const _dayInitials = 'LMMJVSD';

  // ───────────────────────── Lecture d'un signalement ─────────────────────────

  _R _parse(Map<String, dynamic> m) {
    final created = (m['createdAt'] is Timestamp)
        ? (m['createdAt'] as Timestamp).toDate()
        : DateTime.now();
    final resolvedAt = (m['resolvedAt'] is Timestamp) ? (m['resolvedAt'] as Timestamp).toDate() : null;
    final address = (m['address'] as String?) ?? '';
    final locality = address.contains(',') ? address.split(',').last.trim() : null;
    return _R(
      created: created,
      resolved: m['status'] == 'resolved',
      resolvedAt: resolvedAt,
      category: (m['category'] as String?) ?? '',
      locality: (locality == null || locality.isEmpty) ? null : locality,
      hasPhoto: ((m['photoUrl'] as String?) ?? '').isNotEmpty,
    );
  }

  // ───────────────────────── Catégories ─────────────────────────

  static IconData _icon(ReportCategory c) => switch (c) {
        ReportCategory.pothole => Symbols.construction_rounded,
        ReportCategory.streetLight => Symbols.lightbulb_rounded,
        ReportCategory.illegalDump => Symbols.delete_rounded,
      };

  @override
  Future<List<CategoryStat>> fetchCategories() {
    return Future.wait(ReportCategory.values.map((cat) async {
      final agg = await _db.collection('reports').where('category', isEqualTo: cat.name).count().get();
      return CategoryStat(key: cat.name, name: cat.label, count: agg.count ?? 0, icon: _icon(cat));
    }));
  }

  // ───────────────────────── Badges et points ─────────────────────────

  static const _levelNames = ['Nouveau citoyen', 'Citoyen actif', 'Super Citoyen', 'Légende'];
  static const _levelStarts = [0, 100, 250, 500];

  String _monthYear(DateTime d) => '${_monthsShort[d.month - 1]} ${d.year}';

  @override
  Future<BadgesSummary> fetchBadges() async {
    final uid = _auth.currentUser?.uid;
    final list = <_R>[];
    if (uid != null) {
      final snap = await _db.collection('reports').where('authorUid', isEqualTo: uid).get();
      list.addAll(snap.docs.map((d) => _parse(d.data())));
      list.sort((a, b) => a.created.compareTo(b.created));
    }

    final created = list.map((r) => r.created).toList();
    final resolved = list.where((r) => r.resolved).map((r) => r.resolvedAt ?? r.created).toList();
    final potholes = list.where((r) => r.category == 'pothole').map((r) => r.created).toList();
    final lights = list.where((r) => r.category == 'streetLight').map((r) => r.created).toList();
    final photos = list.where((r) => r.hasPhoto).map((r) => r.created).toList();

    // Barème : 10 points par signalement, +40 quand il est résolu.
    final points = created.length * 10 + resolved.length * 40;

    var levelIdx = 0;
    for (var i = 0; i < _levelStarts.length; i++) {
      if (points >= _levelStarts[i]) levelIdx = i;
    }
    final nextLevel = levelIdx + 1 < _levelStarts.length ? _levelStarts[levelIdx + 1] : points;

    BadgeInfo byCount(String name, IconData icon, int tone, List<DateTime> dates, int need, String condition) {
      return dates.length >= need
          ? BadgeInfo(name: name, sub: _monthYear(dates[need - 1]), icon: icon, tone: tone, unlocked: true)
          : BadgeInfo(name: name, sub: condition, icon: Symbols.lock_rounded, tone: 0, unlocked: false);
    }

    BadgeInfo byPoints(String name, IconData icon, int tone, int need) {
      return points >= need
          ? BadgeInfo(
              name: name,
              sub: _monthYear(created.isEmpty ? DateTime.now() : created.last),
              icon: icon,
              tone: tone,
              unlocked: true)
          : BadgeInfo(name: name, sub: '$need points', icon: Symbols.lock_rounded, tone: 0, unlocked: false);
    }

    return BadgesSummary(
      points: points,
      nextLevel: nextLevel,
      level: _levelNames[levelIdx],
      badges: [
        byCount('Premier pas', Symbols.flag_rounded, 0, created, 1, '1 signalement'),
        byCount('Œil de lynx', Symbols.visibility_rounded, 1, resolved, 1, '1 signalement résolu'),
        byCount('Voisin solidaire', Symbols.groups_rounded, 2, created, 3, '3 signalements'),
        byCount('Réactif', Symbols.bolt_rounded, 3, created, 5, '5 signalements'),
        byCount('Photographe', Symbols.photo_camera_rounded, 0, photos, 3, '3 photos'),
        byPoints('Super Citoyen', Symbols.verified_rounded, 1, 250),
        byCount('Chasseur de trous', Symbols.construction_rounded, 0, potholes, 50, '50 signalements'),
        byCount('Gardien de la nuit', Symbols.lightbulb_rounded, 0, lights, 10, '10 lampadaires'),
        byPoints('Légende', Symbols.workspace_premium_rounded, 0, 500),
      ],
    );
  }

  // ───────────────────────── Statistiques de la ville ─────────────────────────

  String _delta(int cur, int prev) {
    if (prev == 0) return cur == 0 ? '0 %' : 'Nouveau';
    final v = ((cur - prev) * 100 / prev).round();
    return '${v >= 0 ? '+' : ''}$v %';
  }

  @override
  Future<StatsSnapshot> fetchStats(StatsPeriod period) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final DateTime curStart;
    final DateTime prevStart;
    final String vs;
    final String head;
    switch (period) {
      case StatsPeriod.week:
        curStart = DateTime(today.year, today.month, today.day - 6);
        prevStart = DateTime(today.year, today.month, today.day - 13);
        vs = 'sem. préc.';
        head = '7 derniers jours';
      case StatsPeriod.month:
        curStart = DateTime(now.year, now.month);
        prevStart = DateTime(now.year, now.month - 1);
        vs = 'mois préc.';
        final name = _months[now.month - 1];
        head = '${name[0].toUpperCase()}${name.substring(1)} ${now.year}';
      case StatsPeriod.year:
        curStart = DateTime(now.year);
        prevStart = DateTime(now.year - 1);
        vs = 'an préc.';
        head = '${now.year}';
    }

    final snap = await _db
        .collection('reports')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(prevStart))
        .orderBy('createdAt', descending: true)
        .limit(5000)
        .get();
    final all = snap.docs.map((d) => _parse(d.data())).toList();
    final cur = all.where((r) => !r.created.isBefore(curStart)).toList();
    final prev = all.where((r) => r.created.isBefore(curStart)).toList();

    int rateOf(List<_R> l) => l.isEmpty ? 0 : (l.where((r) => r.resolved).length * 100 / l.length).round();

    final rate = rateOf(cur);
    final String delta;
    if (prev.isEmpty) {
      delta = 'Pas de comparaison';
    } else {
      final d = rate - rateOf(prev);
      delta = '${d >= 0 ? '+' : ''}$d pts vs $vs';
    }

    final caption = '$head · ${cur.length} ${cur.length > 1 ? 'signalements' : 'signalement'}';

    // Répartition par catégorie (toutes les catégories, triées).
    final cats = [
      for (final c in ReportCategory.values)
        (c.label, cur.where((r) => r.category == c.name).length),
    ]..sort((a, b) => b.$2.compareTo(a.$2));

    // Courbe : 7 derniers jours, ou 7 derniers mois pour l'année.
    final trend = <double>[];
    final labels = <String>[];
    final String trendTitle;
    if (period == StatsPeriod.year) {
      trendTitle = '7 derniers mois';
      for (var i = 6; i >= 0; i--) {
        final m = DateTime(now.year, now.month - i);
        trend.add(all.where((r) => r.created.year == m.year && r.created.month == m.month).length.toDouble());
        labels.add(_monthInitials[m.month - 1]);
      }
    } else {
      trendTitle = '7 derniers jours';
      for (var i = 6; i >= 0; i--) {
        final d0 = DateTime(today.year, today.month, today.day - i);
        final d1 = DateTime(today.year, today.month, today.day - i + 1);
        trend.add(all.where((r) => !r.created.isBefore(d0) && r.created.isBefore(d1)).length.toDouble());
        labels.add(_dayInitials[d0.weekday - 1]);
      }
    }

    // Classement par localité (l'adresse enregistrée contient « rue, ville »).
    final byPlace = <String, List<_R>>{};
    for (final r in cur) {
      if (r.locality != null) byPlace.putIfAbsent(r.locality!, () => []).add(r);
    }
    final places = byPlace.entries.toList()
      ..sort((a, b) {
        final c = rateOf(b.value).compareTo(rateOf(a.value));
        return c != 0 ? c : b.value.length.compareTo(a.value.length);
      });
    final districts = [for (final e in places.take(5)) (e.key, rateOf(e.value))];

    return StatsSnapshot(
      rate: rate,
      caption: caption,
      delta: delta,
      categories: cats,
      trendTitle: trendTitle,
      trend: trend,
      trendLabels: labels,
      trendDelta: _delta(cur.length, prev.length),
      districts: districts,
    );
  }
}

class _R {
  const _R({
    required this.created,
    required this.resolved,
    required this.resolvedAt,
    required this.category,
    required this.locality,
    required this.hasPhoto,
  });

  final DateTime created;
  final bool resolved;
  final DateTime? resolvedAt;
  final String category;
  final String? locality;
  final bool hasPhoto;
}
