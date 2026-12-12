import 'package:flutter/foundation.dart';

/// Profil de l'utilisateur connecté.
/// Fichier : lib/core/state/profile_store.dart
class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    required this.phone,
    this.photoUrl,
  });

  final String name;
  final String email;
  final String phone;

  /// Adresse de la photo de profil (null = afficher les initiales).
  final String? photoUrl;

  /// « Yassine B. » devient « YB ».
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  UserProfile copyWith({
    String? name,
    String? email,
    String? phone,
    String? photoUrl,
    bool clearPhoto = false,
  }) =>
      UserProfile(
        name: name ?? this.name,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
      );
}

/// Profil courant : les écrans qui l'affichent se mettent à jour tout seuls.
final ValueNotifier<UserProfile> profileNotifier = ValueNotifier<UserProfile>(
  const UserProfile(
    name: 'Yassine B.',
    email: 'yassine.b@email.com',
    phone: '+212 6 12 34 56 78',
  ),
);
