import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/services/navigation.dart';
import '../../core/services/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../features/offline/queue_page.dart';

/// Bannière ambre « Hors ligne — signalement en file d'attente » (Figma : état
/// « Hors ligne »). Placée au-dessus de toute l'application (voir `main.dart`) ;
/// un toucher ouvre la file d'attente. Au retour du réseau, la file est envoyée
/// automatiquement.
class OfflineBanner extends StatefulWidget {
  const OfflineBanner({super.key});

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  @override
  void initState() {
    super.initState();
    Services.connectivity.online.addListener(_onOnline);
  }

  @override
  void dispose() {
    Services.connectivity.online.removeListener(_onOnline);
    super.dispose();
  }

  void _onOnline() {
    if (Services.connectivity.online.value) {
      Services.connectivity.flush(Services.reports);
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = Services.connectivity;
    final c = context.colors;
    final dark = context.isDark;

    return ListenableBuilder(
      listenable: Listenable.merge([svc.online, svc.queue, svc.flushing]),
      builder: (context, _) {
        final offline = !svc.online.value;
        final sending = svc.flushing.value;
        final show = offline || sending;
        final pending = svc.queue.value.length;

        final title = sending
            ? 'Envoi des signalements en attente…'
            : 'Hors ligne — signalement en file d’attente';
        final sub = sending
            ? 'Merci de patienter quelques secondes.'
            : (pending > 0
                ? '$pending en attente d’envoi · Appuyez pour voir'
                : 'Vos signalements seront envoyés au retour du réseau.');

        return IgnorePointer(
          ignoring: !show,
          child: AnimatedSlide(
            offset: show ? Offset.zero : const Offset(0, -1.6),
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            child: AnimatedOpacity(
              opacity: show ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: Material(
                color: Colors.transparent,
                child: GestureDetector(
                  onTap: () => appNavigatorKey.currentState?.push(
                    MaterialPageRoute<void>(builder: (_) => const QueuePage()),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF3A2C14) : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.reported),
                    ),
                    child: Row(
                      children: [
                        if (sending)
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: c.reported),
                          )
                        else
                          Icon(Symbols.wifi_off_rounded, size: 24, color: c.reported),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: AppText.bodyStrong(c.reported)),
                              const SizedBox(height: 2),
                              Text(sub, style: AppText.caption(c.text)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
