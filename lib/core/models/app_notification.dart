/// Couleur d'accent d'une notification (cloche teintée à 10 % + icône).
enum NotificationTone { resolved, urgent, inProgress, primary, reported }

/// Une notification reçue par le citoyen.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.text,
    required this.createdAt,
    required this.tone,
    this.isRead = false,
  });

  final String id;
  final String text;
  final DateTime createdAt;
  final NotificationTone tone;

  /// Non lue : texte en gras, cloche « active » et point primaire à droite.
  final bool isRead;

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        text: text,
        createdAt: createdAt,
        tone: tone,
        isRead: isRead ?? this.isRead,
      );
}
