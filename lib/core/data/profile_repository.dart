import '../state/profile_store.dart';

/// Profil de l'utilisateur (Firestore : `users/{uid}`, photo : Storage `avatars/{uid}.jpg`).
abstract class ProfileRepository {
  Future<UserProfile> fetchProfile();
  Future<void> updateProfile(UserProfile profile);

  /// Envoie la photo et retourne son URL publique.
  Future<String> uploadAvatar(String localPath);
}

class MockProfileRepository implements ProfileRepository {
  const MockProfileRepository();

  @override
  Future<UserProfile> fetchProfile() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return profileNotifier.value;
  }

  @override
  Future<void> updateProfile(UserProfile profile) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    profileNotifier.value = profile;
  }

  @override
  Future<String> uploadAvatar(String localPath) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    return localPath;
  }
}
