import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import '../models/comment.dart';
import '../models/new_report.dart';
import '../models/report.dart';
import '../models/report_detail.dart';
import '../services/photo_uploader.dart';
import '../services/reports_events.dart';
import 'reports_repository.dart';

/// Étape 4 : signalements réels dans Firestore.
/// Fichier : lib/core/data/firestore_reports_repository.dart
///
/// Étapes 4 + 5 : toutes les méthodes du contrat sont maintenant réelles.
class FirestoreReportsRepository extends MockReportsRepository {
  FirestoreReportsRepository({FirebaseFirestore? db, fb.FirebaseAuth? auth})
      : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? fb.FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final fb.FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _reports => _db.collection('reports');

  // ───────────────────────── Conversion ─────────────────────────

  static ReportCategory _category(Object? v) => ReportCategory.values
      .firstWhere((c) => c.name == v, orElse: () => ReportCategory.pothole);

  static ReportStatus _status(Object? v) => ReportStatus.values
      .firstWhere((s) => s.name == v, orElse: () => ReportStatus.reported);

  static DateTime? _date(Object? v) => v is Timestamp ? v.toDate() : null;

  static double? _num(Object? v) => v is num ? v.toDouble() : null;

  Report _report(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const <String, dynamic>{};
    return Report(
      id: d.id,
      trackingNumber: (m['trackingNumber'] as String?) ?? 'CA-?',
      category: _category(m['category']),
      title: (m['title'] as String?) ?? '',
      address: (m['address'] as String?) ?? '',
      // createdAt est null un court instant juste après l'écriture (serverTimestamp).
      createdAt: _date(m['createdAt']) ?? DateTime.now(),
      status: _status(m['status']),
      latitude: _num(m['latitude']),
      longitude: _num(m['longitude']),
      photoUrl: m['photoUrl'] as String?,
    );
  }

  // ───────────────────────── Lecture ─────────────────────────

  @override
  Future<List<Report>> fetchMyReports() async {
    final user = _auth.currentUser;
    if (user == null) return [];
    // Pas de orderBy ici : where + orderBy sur deux champs demanderait un index
    // composite. On trie côté application.
    final snap = await _reports.where('authorUid', isEqualTo: user.uid).get();
    final list = snap.docs.map(_report).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<List<Report>> fetchMapReports() async {
    final snap = await _reports.orderBy('createdAt', descending: true).limit(200).get();
    return snap.docs
        .map(_report)
        .where((r) => r.latitude != null && r.longitude != null)
        .toList();
  }

  @override
  Future<ReportDetail> fetchReportDetail(Report report) async {
    final d = await _reports.doc(report.id).get();
    final m = d.data() ?? const <String, dynamic>{};
    return ReportDetail(
      report: _report(d),
      fullAddress: (m['address'] as String?) ?? report.address,
      description: (m['description'] as String?) ?? '',
      takenAt: _date(m['takenAt']),
      interventionAt: _date(m['interventionAt']),
      interventionNote: m['interventionNote'] as String?,
      resolvedAt: _date(m['resolvedAt']),
    );
  }

  // ───────────────────────── Écriture ─────────────────────────

  /// La photo (photoPath) est compressée puis envoyée vers Cloudinary ; son URL
  /// est enregistrée dans le signalement.
  @override
  Future<String> submitReport(NewReport report) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Utilisateur non connecté');

    final ref = _reports.doc();
    // Numéro de suivi unique dérivé de l'identifiant du document.
    final tracking = 'CA-${ref.id.substring(0, 6).toUpperCase()}';

    final desc = report.description.trim();
    final title = desc.isEmpty
        ? report.category.label
        : (desc.length <= 40 ? desc : '${desc.substring(0, 40).trim()}…');

    final path = report.photoPath;
    final photoUrl = (path == null || path.isEmpty) ? null : await PhotoUploader.upload(path);

    await ref.set({
      'authorUid': user.uid, // exigé par les règles
      'authorName': user.displayName ?? '',
      'category': report.category.name,
      'title': title,
      'description': desc,
      'address': report.address,
      'latitude': report.latitude,
      'longitude': report.longitude,
      'status': ReportStatus.reported.name, // exigé par les règles
      'trackingNumber': tracking,
      'photoUrl': photoUrl,
      'supportCount': 0,
      'commentCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
    notifyReportsChanged();
    return tracking;
  }

  @override
  Future<void> deleteReport(Report report) async {
    await _reports.doc(report.id).delete();
    notifyReportsChanged();
  }

  @override
  Future<void> updateReportDescription(Report report, String description) async {
    await _reports.doc(report.id).update({'description': description.trim()});
    notifyReportsChanged();
  }

  // ═════════════════════ Étape 5 : commentaires & soutiens ═════════════════════

  String _requireUid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Utilisateur non connecté');
    return uid;
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  /// L'identifiant d'un commentaire est « idSignalement|idCommentaire » : l'écran
  /// ne transmet que cet id à setCommentLike, il doit donc contenir le chemin.
  Comment _comment(String reportId, QueryDocumentSnapshot<Map<String, dynamic>> d, String? uid) {
    final m = d.data();
    final name = ((m['authorName'] as String?) ?? '').trim();
    final likedBy = List<String>.from((m['likedBy'] as List?) ?? const []);
    final official = m['isOfficial'] == true;
    return Comment(
      id: '$reportId|${d.id}',
      authorName: name.isEmpty ? 'Citoyen' : name,
      initials: _initials(name),
      tone: official
          ? CommentTone.resolved
          : (uid != null && m['authorUid'] == uid ? CommentTone.primary : CommentTone.inProgress),
      createdAt: _date(m['createdAt']) ?? DateTime.now(),
      text: (m['text'] as String?) ?? '',
      likes: likedBy.length,
      likedByMe: uid != null && likedBy.contains(uid),
      isOfficial: official,
      role: m['role'] as String?,
    );
  }

  @override
  Future<CommentThread> fetchComments(Report report) async {
    final uid = _auth.currentUser?.uid;
    final ref = _reports.doc(report.id);

    final commentsF = ref.collection('comments').orderBy('createdAt').get();
    final countF = ref.collection('supports').count().get();
    final mineF = uid == null ? null : ref.collection('supports').doc(uid).get();

    final commentsSnap = await commentsF;
    final countSnap = await countF;
    final mine = mineF == null ? null : await mineF;

    return CommentThread(
      comments: commentsSnap.docs.map((d) => _comment(report.id, d, uid)).toList(),
      supportCount: countSnap.count ?? 0,
      supportedByMe: mine?.exists ?? false,
    );
  }

  @override
  Future<Comment> addComment(Report report, String text) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Utilisateur non connecté');
    final name = (user.displayName ?? '').trim();
    final clean = text.trim();

    final ref = _reports.doc(report.id).collection('comments').doc();
    await ref.set({
      'authorUid': user.uid, // exigé par les règles
      'authorName': name,
      'text': clean,
      'createdAt': FieldValue.serverTimestamp(),
      'likedBy': <String>[],
      'isOfficial': false,
      'role': null,
    });
    await _notifyReportAuthor(report, user.uid, name);

    return Comment(
      id: '${report.id}|${ref.id}',
      authorName: name.isEmpty ? 'Citoyen' : name,
      initials: _initials(name),
      tone: CommentTone.primary,
      createdAt: DateTime.now(),
      text: clean,
    );
  }

  /// Prévient l'auteur du signalement (sauf s'il commente lui-même).
  /// Ne fait jamais échouer le commentaire.
  Future<void> _notifyReportAuthor(Report report, String myUid, String myName) async {
    try {
      final doc = await _reports.doc(report.id).get();
      final authorUid = doc.data()?['authorUid'];
      if (authorUid is! String || authorUid == myUid) return;
      final tracking = (doc.data()?['trackingNumber'] as String?) ?? '';
      final who = myName.isEmpty ? 'Un citoyen' : myName;
      await _notifs(authorUid).add({
        'text': '$who a commenté votre signalement $tracking',
        'tone': NotificationTone.primary.name,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('notify author failed: $e');
    }
  }

  @override
  Future<void> setSupport(Report report, {required bool supported}) async {
    final ref = _reports.doc(report.id).collection('supports').doc(_requireUid());
    if (supported) {
      await ref.set({'createdAt': FieldValue.serverTimestamp()});
    } else {
      await ref.delete();
    }
  }

  @override
  Future<void> setCommentLike(String commentId, {required bool liked}) async {
    final i = commentId.indexOf('|');
    if (i < 0) return; // id de démonstration, sans chemin
    final uid = _requireUid();
    final ref = _reports
        .doc(commentId.substring(0, i))
        .collection('comments')
        .doc(commentId.substring(i + 1));
    await ref.update({
      'likedBy': liked ? FieldValue.arrayUnion([uid]) : FieldValue.arrayRemove([uid]),
    });
  }

  // ═════════════════════ Étape 5 : notifications ═════════════════════

  CollectionReference<Map<String, dynamic>> _notifs(String uid) =>
      _db.collection('users').doc(uid).collection('notifications');

  static NotificationTone _tone(Object? v) => NotificationTone.values
      .firstWhere((t) => t.name == v, orElse: () => NotificationTone.primary);

  @override
  Future<List<AppNotification>> fetchNotifications() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return [];
    final snap = await _notifs(uid).orderBy('createdAt', descending: true).limit(100).get();
    return snap.docs.map((d) {
      final m = d.data();
      return AppNotification(
        id: d.id,
        text: (m['text'] as String?) ?? '',
        createdAt: _date(m['createdAt']) ?? DateTime.now(),
        tone: _tone(m['tone']),
        isRead: m['isRead'] == true,
      );
    }).toList();
  }

  @override
  Future<void> markNotificationsRead({String? id}) async {
    final uid = _requireUid();
    if (id != null) {
      await _notifs(uid).doc(id).update({'isRead': true});
      return;
    }
    final unread = await _notifs(uid).where('isRead', isEqualTo: false).get();
    if (unread.docs.isEmpty) return;
    final batch = _db.batch();
    for (final d in unread.docs) {
      batch.update(d.reference, {'isRead': true});
    }
    await batch.commit();
  }

  @override
  Future<void> deleteNotification(String id) => _notifs(_requireUid()).doc(id).delete();

  // ═════════════════════ Étape 5 : notation & abus ═════════════════════

  @override
  Future<void> rateResolution(Report report, int stars, String? comment) {
    final text = comment?.trim() ?? '';
    return _reports.doc(report.id).collection('ratings').doc(_requireUid()).set({
      'stars': stars,
      'comment': text.isEmpty ? null : text,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> reportAbuse(Report report, String reason) =>
      _db.collection('abuse_reports').add({
        'reportId': report.id,
        'reporterUid': _requireUid(),
        'reason': reason,
        'createdAt': FieldValue.serverTimestamp(),
      });
}
