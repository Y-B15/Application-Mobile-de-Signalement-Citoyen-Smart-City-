import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/fx/reveal.dart';
import '../../shared/widgets/city_button.dart';
import '../../shared/widgets/surface_card.dart';

/// Écran « Autorisations » (après la création du compte) : explique pourquoi
/// l'application demande la position, l'appareil photo et les notifications.
///
/// Pour l'instant l'état « autorisé » est local à l'écran ; branchez
/// `permission_handler` dans [_request] pour demander les vraies permissions.
class PermissionsPage extends StatefulWidget {
  const PermissionsPage({super.key});

  @override
  State<PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends State<PermissionsPage> {
  static const List<(IconData, String, String)> _items = [
    (Symbols.my_location_rounded, 'Position', 'Pour localiser automatiquement le problème que vous signalez.'),
    (Symbols.photo_camera_rounded, 'Appareil photo', 'Pour prendre une photo du problème directement dans l’application.'),
    (Symbols.notifications_rounded, 'Notifications', 'Pour suivre l’avancement de vos signalements en temps réel.'),
  ];

  final Set<int> _granted = {};

  Future<void> _request(int i) async {
    // TODO(backend): remplacer par permission_handler (Permission.location, .camera, .notification).
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() => _granted.add(i));
  }

  Future<void> _all() async {
    for (var i = 0; i < _items.length; i++) {
      if (!_granted.contains(i)) await _request(i);
    }
  }

  void _continue() =>
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final all = _granted.length == _items.length;

    return Scaffold(
      body: FxBackdrop(
        preset: FxPreset.onboarding2,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Presque terminé !', style: AppText.display(c.text)),
                const SizedBox(height: 8),
                Text(
                  'Autorisez ces accès pour profiter pleinement de CityAlert. Vous pourrez les modifier plus tard dans les réglages du téléphone.',
                  style: AppText.body(c.caption),
                ),
                const SizedBox(height: 24),
                for (var i = 0; i < _items.length; i++) ...[
                  Reveal(
                    delay: Reveal.stagger(i),
                    child: _PermissionCard(
                      icon: _items[i].$1,
                      title: _items[i].$2,
                      text: _items[i].$3,
                      granted: _granted.contains(i),
                      onAllow: () => _request(i),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                const Spacer(),
                CityButton(
                  label: all ? 'Continuer' : 'Tout autoriser',
                  onPressed: all ? _continue : _all,
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: _continue,
                    child: Text('Plus tard', style: AppText.bodyStrong(c.caption)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.granted,
    required this.onAllow,
  });

  final IconData icon;
  final String title;
  final String text;
  final bool granted;
  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = granted ? c.resolved : c.primary;
    return SurfaceCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: c.tint(tone), borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Icon(granted ? Symbols.check_circle_rounded : icon, color: tone, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.cardTitle(c.text)),
                const SizedBox(height: 2),
                Text(text, style: AppText.caption(c.caption)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (granted)
            Text('Autorisé', style: AppText.captionStrong(c.resolved))
          else
            TextButton(
              onPressed: onAllow,
              child: Text('Autoriser', style: AppText.bodyStrong(c.primary)),
            ),
        ],
      ),
    );
  }
}
