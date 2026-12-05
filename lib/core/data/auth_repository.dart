import 'dart:async';

/// Utilisateur connecté (Firebase Auth : `User`).
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.name,
    required this.email,
    this.emailVerified = false,
    this.photoUrl,
  });

  final String uid;
  final String name;
  final String email;
  final bool emailVerified;
  final String? photoUrl;

  AuthUser copyWith({String? name, String? email, bool? emailVerified, String? photoUrl}) =>
      AuthUser(
        uid: uid,
        name: name ?? this.name,
        email: email ?? this.email,
        emailVerified: emailVerified ?? this.emailVerified,
        photoUrl: photoUrl ?? this.photoUrl,
      );
}

/// Erreurs d'authentification, indépendantes de Firebase.
/// Le futur `FirebaseAuthRepository` convertit `FirebaseAuthException.code`
/// en [AuthErrorCode] (voir `FIREBASE_GUIDE.md`).
enum AuthErrorCode {
  invalidCredentials,
  userNotFound,
  emailInUse,
  weakPassword,
  invalidEmail,
  tooManyRequests,
  requiresRecentLogin,
  network,
  cancelled,
  unknown,
}

class AuthException implements Exception {
  const AuthException(this.code);

  final AuthErrorCode code;

  /// Message prêt à afficher (français).
  String get message => switch (code) {
        AuthErrorCode.invalidCredentials => 'E-mail ou mot de passe incorrect.',
        AuthErrorCode.userNotFound => 'Aucun compte ne correspond à cette adresse.',
        AuthErrorCode.emailInUse => 'Cette adresse e-mail est déjà utilisée.',
        AuthErrorCode.weakPassword => 'Mot de passe trop faible (8 caractères minimum).',
        AuthErrorCode.invalidEmail => 'Adresse e-mail invalide.',
        AuthErrorCode.tooManyRequests => 'Trop de tentatives. Réessayez dans quelques minutes.',
        AuthErrorCode.requiresRecentLogin => 'Par sécurité, reconnectez-vous puis réessayez.',
        AuthErrorCode.network => 'Pas de connexion. Vérifiez votre réseau.',
        AuthErrorCode.cancelled => 'Connexion annulée.',
        AuthErrorCode.unknown => 'Une erreur est survenue. Réessayez.',
      };

  @override
  String toString() => 'AuthException($code)';
}

/// Contrat d'authentification. Les écrans dépendent de cette classe, jamais de Firebase.
abstract class AuthRepository {
  AuthUser? get currentUser;

  /// Émet l'utilisateur à chaque connexion / déconnexion (`authStateChanges()`).
  Stream<AuthUser?> authStateChanges();

  Future<AuthUser> signInWithEmail(String email, String password);
  Future<AuthUser> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  });
  Future<AuthUser> signInWithGoogle();
  Future<void> sendPasswordReset(String email);
  Future<void> sendEmailVerification();

  /// Recharge l'utilisateur (pour savoir si l'e-mail est vérifié).
  Future<AuthUser> reloadUser();
  Future<void> changePassword({required String current, required String next});
  Future<void> signOut();
  Future<void> deleteAccount({String? password});
}

/// Démonstration en mémoire.
///
/// Pour tester les erreurs : `erreur@test.com` → identifiants incorrects,
/// `existe@test.com` → e-mail déjà utilisé, `offline@test.com` → pas de réseau.
/// L'e-mail est considéré « vérifié » 6 s après l'envoi du lien.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository();

  final StreamController<AuthUser?> _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _user;
  DateTime? _verificationSentAt;

  Future<void> _latency() => Future<void>.delayed(const Duration(milliseconds: 900));

  void _check(String email) {
    if (email.trim().toLowerCase() == 'offline@test.com') {
      throw const AuthException(AuthErrorCode.network);
    }
  }

  void _emit(AuthUser? u) {
    _user = u;
    _controller.add(u);
  }

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> authStateChanges() => _controller.stream;

  @override
  Future<AuthUser> signInWithEmail(String email, String password) async {
    await _latency();
    _check(email);
    if (email.trim().toLowerCase() == 'erreur@test.com' || password == 'wrong') {
      throw const AuthException(AuthErrorCode.invalidCredentials);
    }
    final u = AuthUser(uid: 'demo', name: 'Yassine B.', email: email.trim(), emailVerified: true);
    _emit(u);
    return u;
  }

  @override
  Future<AuthUser> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    await _latency();
    _check(email);
    if (email.trim().toLowerCase() == 'existe@test.com') {
      throw const AuthException(AuthErrorCode.emailInUse);
    }
    final u = AuthUser(uid: 'demo', name: name.trim(), email: email.trim());
    _emit(u);
    return u;
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    await _latency();
    const u = AuthUser(
      uid: 'demo-google',
      name: 'Yassine B.',
      email: 'yassine.b@gmail.com',
      emailVerified: true,
    );
    _emit(u);
    return u;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await _latency();
    _check(email);
    if (email.trim().toLowerCase() == 'inconnu@test.com') {
      throw const AuthException(AuthErrorCode.userNotFound);
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    _verificationSentAt = DateTime.now();
  }

  @override
  Future<AuthUser> reloadUser() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final u = _user;
    if (u == null) throw const AuthException(AuthErrorCode.unknown);
    final sent = _verificationSentAt;
    if (sent != null && DateTime.now().difference(sent).inSeconds >= 6) {
      _emit(u.copyWith(emailVerified: true));
    }
    return _user!;
  }

  @override
  Future<void> changePassword({required String current, required String next}) async {
    await _latency();
    if (current == 'wrong') throw const AuthException(AuthErrorCode.invalidCredentials);
  }

  @override
  Future<void> signOut() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _emit(null);
  }

  @override
  Future<void> deleteAccount({String? password}) async {
    await _latency();
    if (password == 'wrong') throw const AuthException(AuthErrorCode.invalidCredentials);
    _emit(null);
  }
}
