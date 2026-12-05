import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import 'location_service.dart';
import 'photo_uploader.dart';
import 'reports_events.dart';

/// Envoi réel d'un signalement URGENT (danger immédiat) dans Firestore.
/// Fichier : lib/core/services/urgent_reports.dart
///
/// Le signalement est un document `reports` comme les autres, avec en plus
/// `urgent: true` et `dangerType`. L'espace agent l'affiche en priorité.
class UrgentReports {
  UrgentReports._();

  /// Retourne le numéro de suivi (ex. « CA-7K2M9X »).
  static Future<String> submit({
    required String type,
    required String description,
    required PlaceInfo? place,
    required String? photoPath,
  }) async {
    final user = fb.FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Utilisateur non connecté');

    final ref = FirebaseFirestore.instance.collection('reports').doc();
    final tracking = 'CA-${ref.id.substring(0, 6).toUpperCase()}';
    final photoUrl =
        (photoPath == null || photoPath.isEmpty) ? null : await PhotoUploader.upload(photoPath);

    await ref.set({
      'authorUid': user.uid, // exigé par les règles
      'authorName': user.displayName ?? '',
      'category': 'urgent',
      'urgent': true,
      'dangerType': type,
      'title': '🚨 $type',
      'description': description.trim(),
      'address': place?.address ?? 'Position non disponible',
      'latitude': place?.latitude,
      'longitude': place?.longitude,
      'status': 'reported', // exigé par les règles
      'trackingNumber': tracking,
      'photoUrl': photoUrl,
      'supportCount': 0,
      'commentCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
    notifyReportsChanged();
    return tracking;
  }
}
