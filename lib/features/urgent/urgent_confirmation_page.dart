import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/fx/reveal.dart';
import '../../shared/widgets/city_toast.dart';
import '../../shared/widgets/surface_card.dart';
import 'urgent_widgets.dart';

/// Écran « Alerte envoyée » (Figma : confirmation urgente) : services notifiés,
/// statut en direct (équipe assignée, ETA) et boutons de contact.
class UrgentConfirmationPage extends StatefulWidget {
  const UrgentConfirmationPage({super.key, required this.reference});

  /// Numéro de suivi (« #CA-2052 »).
  final String reference;

  @override
  State<UrgentConfirmationPage> createState() => _UrgentConfirmationPageState();
}

class _UrgentConfirmationPageState extends State<UrgentConfirmationPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final DateTime _sentAt = DateTime.now();
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!_started && !reduce) {
      _started = true;
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  String _hm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final received = _hm(_sentAt);
    final assigned = _hm(_sentAt.add(const Duration(minutes: 2)));

    return Scaffold(
      body: FxBackdrop(
        preset: FxPreset.urgentConfirm,
        child: SafeArea(
          child: Column(
            children: [
              const UrgentAccent(),
              const UrgentAppBar(title: 'Alerte envoyée', icon: Symbols.close_rounded),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 8),
                      Center(
                        child: PopIn(
                          child: AnimatedBuilder(
                            animation: _pulse,
                            builder: (context, child) =>
                                Transform.scale(scale: 1 + .06 * _pulse.value, child: child),
                            child: Container(
                              width: 112,
                              height: 112,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: c.tint(c.urgent), shape: BoxShape.circle),
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(color: c.urgent, shape: BoxShape.circle),
                                child: Icon(Symbols.notifications_active_rounded,
                                    size: 40, color: c.onPrimary),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text('Alerte envoyée — services notifiés',
                          textAlign: TextAlign.center, style: AppText.title(c.text)),
                      const SizedBox(height: 8),
                      Text(
                        'Signalement ${widget.reference} · Protection civile et services techniques alertés à $received',
                        textAlign: TextAlign.center,
                        style: AppText.body(c.caption),
                      ),
                      const SizedBox(height: 16),
                      Reveal(
                        child: SurfaceCard(
                          radius: AppRadius.lg,
                          sweep: true,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  AnimatedBuilder(
                                    animation: _pulse,
                                    builder: (context, _) => Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: c.resolved.withAlpha((255 * (.5 + .5 * (1 - _pulse.value))).round()),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text('Statut en direct', style: AppText.captionStrong(c.caption))),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: c.tint(c.resolved),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text('En direct', style: AppText.captionStrong(c.resolved)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: c.tint(c.urgent),
                                      borderRadius: BorderRadius.circular(AppRadius.md),
                                    ),
                                    child: Icon(Symbols.local_shipping_rounded, size: 24, color: c.urgent),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Équipe assignée • ETA 25 min', style: AppText.cardTitle(c.text)),
                                        const SizedBox(height: 2),
                                        Text('Équipe Voirie 3 · en route', style: AppText.caption(c.caption)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween<double>(begin: 0, end: .55),
                                  duration: const Duration(milliseconds: 900),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, v, _) => Stack(
                                    children: [
                                      Container(height: 8, color: c.line),
                                      FractionallySizedBox(
                                        widthFactor: v,
                                        child: Container(height: 8, color: c.urgent),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              _Step(label: 'Alerte reçue', time: received, done: true),
                              const SizedBox(height: 10),
                              _Step(label: 'Équipe assignée', time: assigned, done: true),
                              const SizedBox(height: 10),
                              const _Step(label: 'En route', time: 'ETA 25 min'),
                              const SizedBox(height: 10),
                              const _Step(label: 'Sur place'),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      UrgentButton(
                        label: 'Contacter les services',
                        icon: Symbols.call_rounded,
                        onPressed: () => CityToast.show(
                          context,
                          'Appel des services en cours…',
                          icon: Symbols.call_rounded,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: c.text,
                            side: BorderSide(color: c.line),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                          ),
                          onPressed: () => Navigator.of(context)
                              .pushNamedAndRemoveUntil('/home', (route) => false),
                          child: Text('Retour à l’accueil', style: AppText.cardTitle(c.text)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.label, this.time, this.done = false});

  final String label;
  final String? time;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Icon(
          done ? Symbols.check_circle_rounded : Symbols.radio_button_unchecked_rounded,
          size: 20,
          color: done ? c.resolved : c.caption,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label, style: done ? AppText.bodyStrong(c.text) : AppText.body(c.caption)),
        ),
        if (time != null) Text(time!, style: AppText.caption(c.caption)),
      ],
    );
  }
}
