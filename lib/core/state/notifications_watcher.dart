import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';

/// Écoute en temps réel les notifications non lues de l'utilisateur connecté.
/// Fichier : lib/core/state/notifications_watcher.dart
///
/// - [unreadCount] : nombre de notifications non lues (pastille, sous-titres).
/// - [incoming]    : texte de chaque NOUVELLE notification reçue pendant que
///                   l'application est ouverte (affiché en bannière).
class NotificationsWatcher {
  NotificationsWatcher._();

  static final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);

  static final StreamController<String> _incoming = StreamController<String>.broadcast();
  static Stream<String> get incoming => _incoming.stream;

  static StreamSubscription<fb.User?>? _authSub;
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _dataSub;
  static String? _uid;

  /// À appeler une fois dans `main()`, après `Firebase.initializeApp`.
  static void start() {
    _authSub?.cancel();
    _authSub = fb.FirebaseAuth.instance.authStateChanges().listen((u) => _watch(u?.uid));
  }

  static void _watch(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _dataSub?.cancel();
    _dataSub = null;
    unreadCount.value = 0;
    if (uid == null) return;

    final seen = <String>{};
    var ready = false; // devient vrai après le premier envoi du serveur

    _dataSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .snapshots()
        .listen(
      (snap) {
        unreadCount.value = snap.docs.length;

        final fresh = [for (final d in snap.docs) if (!seen.contains(d.id)) d];
        for (final d in snap.docs) {
          seen.add(d.id);
        }
        if (ready) {
          for (final d in fresh) {
            if (d.metadata.hasPendingWrites) continue;
            final text = d.data()['text'];
            if (text is String && text.isNotEmpty) _incoming.add(text);
          }
        }
        if (!snap.metadata.isFromCache) ready = true;
      },
      onError: (Object e) => debugPrint('NotificationsWatcher: $e'),
    );
  }
}
