import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/models/app_notification.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_format.dart';
import '../../../shared/widgets/surface_card.dart';

/// Une notification (Figma : « notif » / « notif unread », carte de 84 px) :
/// cloche ronde de 40 px teintée, texte (en gras si non lue), date, et un point
/// primaire de 10 px à droite quand elle n'est pas lue. Padding 12, espace 12.
class NotificationTile extends StatelessWidget {
  const NotificationTile({super.key, required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  Color _tone(CityAlertColors c) => switch (notification.tone) {
        NotificationTone.resolved => c.resolved,
        NotificationTone.urgent => c.urgent,
        NotificationTone.inProgress => c.inProgress,
        NotificationTone.primary => c.primary,
        NotificationTone.reported => c.reported,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = _tone(c);
    final unread = !notification.isRead;

    return SurfaceCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.tint(tone), shape: BoxShape.circle),
            child: Icon(
              unread ? Symbols.notifications_active_rounded : Symbols.notifications_rounded,
              size: 22,
              color: tone,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: unread ? AppText.bodyStrong(c.text) : AppText.body(c.text),
                ),
                const SizedBox(height: 4),
                Text(
                  formatNotificationDate(notification.createdAt),
                  style: AppText.caption(c.caption),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Point « non lu » : décalé de 6 px vers le bas (Figma : dot-wrap).
          SizedBox(
            width: 10,
            child: unread
                ? Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
