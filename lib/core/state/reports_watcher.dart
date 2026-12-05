import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';

import '../services/reports_events.dart';

/// Écoute les signalements en temps réel : dès qu'un signalement est créé,
/// modifié ou supprimé (par n'importe quel utilisateur), les écrans qui écoutent
/// [reportsChanged] (carte, Mon espace, espace agent) se rechargent seuls.
/// Fichier : lib/core/state/reports_watcher.dart
class ReportsWatcher {
  ReportsWatcher._();

  static StreamSubscription<fb.User?>? _authSub;
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _dataSub;
  static Timer? _debounce;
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
    if (uid == null) return;

    var ready = false; // le premier envoi du serveur n'est pas un « changement »
    _dataSub = FirebaseFirestore.instance
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .limit(300)
        .snapshots()
        .listen(
      (snap) {
        // Nos propres écritures préviennent déjà les écrans (notifyReportsChanged).
        final changed = ready && !snap.metadata.hasPendingWrites && snap.docChanges.isNotEmpty;
        if (!snap.metadata.isFromCache) ready = true;
        if (!changed) return;
        _debounce?.cancel();
        _debounce = Timer(const Duration(milliseconds: 500), notifyReportsChanged);
      },
      onError: (Object e) => debugPrint('ReportsWatcher: $e'),
    );
  }
}
