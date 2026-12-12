import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';

import '../services/photo_uploader.dart';
import '../state/profile_store.dart';
import 'auth_repository.dart';
import 'profile_repository.dart';

/// Étape 6 : profil réel (Firestore `users/{uid}` + Firebase Auth).
/// Fichier : lib/core/data/firebase_profile_repository.dart
class FirebaseProfileRepository implements ProfileRepository {
  FirebaseProfileRepository({FirebaseFirestore? db, fb.FirebaseAuth? auth})
      : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? fb.FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final fb.FirebaseAuth _auth;

  /// Profil minimal construit depuis Firebase Auth (sans réseau).
  static UserProfile profileFromAuth(fb.User u) {
    final email = u.email ?? '';
    final display = u.displayName?.trim() ?? '';
    return UserProfile(
      name: display.isNotEmpty ? display : (email.contains('@') ? email.split('@').first : ''),
      email: email,
      phone: '',
      photoUrl: u.photoURL,
    );
  }

  fb.User _requireUser() {
    final u = _auth.currentUser;
    if (u == null) throw StateError('Utilisateur non connecté');
    return u;
  }

  @override
  Future<UserProfile> fetchProfile() async {
    final user = _requireUser();
    final base = profileFromAuth(user);
    try {
      final snap = await _db.collection('users').doc(user.uid).get();
      final m = snap.data();
      if (m == null) return base;
      final name = ((m['name'] as String?) ?? '').trim();
      final photo = m.containsKey('photoUrl') ? m['photoUrl'] as String? : base.photoUrl;
      return UserProfile(
        name: name.isNotEmpty ? name : base.name,
        email: base.email,
        phone: (m['phone'] as String?) ?? '',
        photoUrl: (photo == null || photo.isEmpty) ? null : photo,
      );
    } catch (e) {
      debugPrint('fetchProfile failed: $e');
      return base;
    }
  }

  @override
  Future<void> updateProfile(UserProfile profile) async {
    final user = _requireUser();
    final name = profile.name.trim();
    final newEmail = profile.email.trim();

    // Changer l'e-mail : Firebase envoie un lien de confirmation à la NOUVELLE
    // adresse, l'e-mail ne change qu'après le clic sur ce lien.
    if (user.email != null && newEmail.toLowerCase() != user.email!.toLowerCase()) {
      try {
        await user.verifyBeforeUpdateEmail(newEmail);
      } on fb.FirebaseAuthException catch (e) {
        switch (e.code) {
          case 'requires-recent-login':
            throw const AuthException(AuthErrorCode.requiresRecentLogin);
          case 'email-already-in-use':
            throw const AuthException(AuthErrorCode.emailInUse);
          case 'invalid-email':
            throw const AuthException(AuthErrorCode.invalidEmail);
          case 'network-request-failed':
            throw const AuthException(AuthErrorCode.network);
          default:
            throw const AuthException(AuthErrorCode.unknown);
        }
      }
    }

    await user.updateDisplayName(name);
    await _db.collection('users').doc(user.uid).update({
      'name': name,
      'phone': profile.phone.trim(),
      'photoUrl': profile.photoUrl,
    });

    // L'e-mail affiché reste celui du compte tant que le lien n'est pas confirmé.
    profileNotifier.value = profile.copyWith(name: name, email: user.email ?? profile.email);
  }

  /// Envoie la photo vers Cloudinary, l'enregistre dans le profil et met à jour
  /// l'affichage partout. Retourne l'adresse de l'image.
  @override
  Future<String> uploadAvatar(String localPath) async {
    final user = _requireUser();
    final url = await PhotoUploader.upload(localPath);
    if (url == null) throw StateError('Cloudinary non configuré');
    await _db.collection('users').doc(user.uid).update({'photoUrl': url});
    await user.updatePhotoURL(url);
    profileNotifier.value = profileNotifier.value.copyWith(photoUrl: url);
    return url;
  }
}

StreamSubscription<fb.User?>? _profileSub;

/// Garde `profileNotifier` synchronisé avec le compte connecté :
/// - connexion / inscription : charge le profil réel ;
/// - déconnexion : vide le profil (plus d'identité de démonstration).
/// À appeler une fois dans `main()`, après `Firebase.initializeApp`.
void startProfileSync(ProfileRepository repo) {
  _profileSub?.cancel();

  const blank = UserProfile(name: '', email: '', phone: '');
  final current = fb.FirebaseAuth.instance.currentUser;
  profileNotifier.value =
      current == null ? blank : FirebaseProfileRepository.profileFromAuth(current);

  String? lastKey = current == null ? null : '${current.uid}|${current.displayName}';
  if (current != null) {
    repo.fetchProfile().then((p) => profileNotifier.value = p).catchError((Object e) {
      debugPrint('initial profile sync failed: $e');
      return blank;
    });
  }

  // userChanges (et non authStateChanges) pour réagir aussi au changement de nom
  // juste après l'inscription ; la clé évite de recharger à chaque reload().
  _profileSub = fb.FirebaseAuth.instance.userChanges().listen((u) async {
    final key = u == null ? null : '${u.uid}|${u.displayName}';
    if (key == lastKey) return;
    lastKey = key;
    if (u == null) {
      profileNotifier.value = blank;
      return;
    }
    try {
      profileNotifier.value = await repo.fetchProfile();
    } catch (e) {
      debugPrint('profile sync failed: $e');
    }
  });
}
