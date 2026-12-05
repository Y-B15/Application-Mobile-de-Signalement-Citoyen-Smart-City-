import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'auth_repository.dart';

/// Implémentation Firebase de [AuthRepository].
/// Fichier : lib/core/data/firebase_auth_repository.dart
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({fb.FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? fb.FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  final fb.FirebaseAuth _auth;
  final FirebaseFirestore _db;

  // ───────────────────────── Helpers ─────────────────────────

  AuthUser? _map(fb.User? u) {
    if (u == null) return null;
    final email = u.email ?? '';
    final display = u.displayName?.trim() ?? '';
    final name = display.isNotEmpty
        ? display
        : (email.contains('@') ? email.split('@').first : 'Utilisateur');
    return AuthUser(
      uid: u.uid,
      name: name,
      email: email,
      emailVerified: u.emailVerified,
      photoUrl: u.photoURL,
    );
  }

  fb.User _requireUser() {
    final u = _auth.currentUser;
    if (u == null) throw const AuthException(AuthErrorCode.unknown);
    return u;
  }

  AuthException _convert(Object e) {
    if (e is AuthException) return e;
    if (e is fb.FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-credential':
        case 'wrong-password':
        case 'invalid-login-credentials':
          return const AuthException(AuthErrorCode.invalidCredentials);
        case 'user-not-found':
          return const AuthException(AuthErrorCode.userNotFound);
        case 'email-already-in-use':
          return const AuthException(AuthErrorCode.emailInUse);
        case 'weak-password':
          return const AuthException(AuthErrorCode.weakPassword);
        case 'invalid-email':
          return const AuthException(AuthErrorCode.invalidEmail);
        case 'too-many-requests':
          return const AuthException(AuthErrorCode.tooManyRequests);
        case 'requires-recent-login':
          return const AuthException(AuthErrorCode.requiresRecentLogin);
        case 'network-request-failed':
          return const AuthException(AuthErrorCode.network);
        default:
          debugPrint('FirebaseAuthException: ${e.code}');
          return const AuthException(AuthErrorCode.unknown);
      }
    }
    if (e is FirebaseException && e.code == 'unavailable') {
      return const AuthException(AuthErrorCode.network);
    }
    debugPrint('Auth error: $e');
    return const AuthException(AuthErrorCode.unknown);
  }

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } catch (e) {
      throw _convert(e);
    }
  }

  /// Crée users/{uid} s'il n'existe pas. Ne bloque jamais la connexion.
  Future<void> _ensureUserDoc(fb.User u, {String? name}) async {
    try {
      final ref = _db.collection('users').doc(u.uid);
      final snap = await ref.get();
      if (snap.exists) return;
      final mapped = _map(u)!;
      await ref.set({
        'name': (name != null && name.trim().isNotEmpty) ? name.trim() : mapped.name,
        'email': mapped.email,
        'photoUrl': u.photoURL,
        'role': 'citizen', // exigé par les règles de sécurité
        'points': 0, // exigé par les règles de sécurité
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('ensureUserDoc failed: $e');
    }
  }

  // ───────────────────────── Contrat ─────────────────────────

  @override
  AuthUser? get currentUser => _map(_auth.currentUser);

  @override
  Stream<AuthUser?> authStateChanges() => _auth.authStateChanges().map(_map);

  @override
  Future<AuthUser> signInWithEmail(String email, String password) => _guard(() async {
        final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        final u = cred.user!;
        await _ensureUserDoc(u);
        return _map(u)!;
      });

  @override
  Future<AuthUser> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        await cred.user!.updateDisplayName(name.trim());
        await cred.user!.reload();
        final u = _auth.currentUser!;
        await _ensureUserDoc(u, name: name);
        return _map(u)!;
      });

  bool _googleReady = false;

  @override
  Future<AuthUser> signInWithGoogle() => _guard(() async {
        final google = GoogleSignIn.instance;
        if (!_googleReady) {
          // L'identifiant « web » est lu automatiquement depuis google-services.json.
          await google.initialize();
          _googleReady = true;
        }

        final GoogleSignInAccount account;
        try {
          account = await google.authenticate();
        } on GoogleSignInException catch (e) {
          debugPrint('GoogleSignInException: ${e.code} ${e.description}');
          if (e.code == GoogleSignInExceptionCode.canceled) {
            throw const AuthException(AuthErrorCode.cancelled);
          }
          throw const AuthException(AuthErrorCode.unknown);
        }

        final idToken = account.authentication.idToken;
        if (idToken == null) {
          debugPrint('Google: aucun idToken (google-services.json sans client web ?)');
          throw const AuthException(AuthErrorCode.unknown);
        }

        final cred = await _auth.signInWithCredential(
          fb.GoogleAuthProvider.credential(idToken: idToken),
        );
        final u = cred.user!;
        await _ensureUserDoc(u);
        return _map(u)!;
      });

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> sendEmailVerification() => _guard(() => _requireUser().sendEmailVerification());

  @override
  Future<AuthUser> reloadUser() => _guard(() async {
        final u = _requireUser();
        await u.reload();
        return _map(_auth.currentUser)!;
      });

  @override
  Future<void> changePassword({required String current, required String next}) =>
      _guard(() async {
        final u = _requireUser();
        final email = u.email;
        if (email == null) throw const AuthException(AuthErrorCode.unknown);
        await u.reauthenticateWithCredential(
          fb.EmailAuthProvider.credential(email: email, password: current),
        );
        await u.updatePassword(next);
      });

  @override
  Future<void> signOut() => _guard(() async {
        if (_googleReady) {
          try {
            await GoogleSignIn.instance.signOut();
          } catch (e) {
            debugPrint('Google signOut: $e');
          }
        }
        await _auth.signOut();
      });

  @override
  Future<void> deleteAccount({String? password}) => _guard(() async {
        final u = _requireUser();
        final hasPassword = u.providerData.any((p) => p.providerId == 'password');
        if (hasPassword) {
          if (password == null || password.isEmpty || u.email == null) {
            throw const AuthException(AuthErrorCode.requiresRecentLogin);
          }
          await u.reauthenticateWithCredential(
            fb.EmailAuthProvider.credential(email: u.email!, password: password),
          );
        }
        // Le document est supprimé tant que l'utilisateur est encore connecté.
        try {
          await _db.collection('users').doc(u.uid).delete();
        } catch (e) {
          debugPrint('delete user doc failed: $e');
        }
        await u.delete();
      });
}
