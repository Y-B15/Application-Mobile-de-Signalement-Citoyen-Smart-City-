import 'package:cityalert/core/i18n/text.dart';
import 'package:cityalert/core/i18n/translator.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/services/location_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/widgets/city_toast.dart';
import '../../shared/widgets/surface_card.dart';
import '../camera/camera_page.dart';
import 'urgent_confirmation_page.dart';
import 'urgent_widgets.dart';
import '../../core/services/urgent_reports.dart';

/// Écran « Signalement urgent » (Figma : formulaire rouge) : réservé aux
/// dangers immédiats. Type de danger, position GPS, description, photo
/// facultative, puis « Envoyer en priorité ».
class UrgentReportPage extends StatefulWidget {
  const UrgentReportPage({super.key, this.locationService = const LocationService()});

  final LocationService locationService;

  @override
  State<UrgentReportPage> createState() => _UrgentReportPageState();
}

class _UrgentReportPageState extends State<UrgentReportPage> {
  static const List<(String, IconData)> _types = [
    ('Incendie', Symbols.local_fire_department_rounded),
    ('Gaz', Symbols.air_rounded),
    ('Électricité', Symbols.bolt_rounded),
    ('Blessé', Symbols.healing_rounded),
    ('Autre', Symbols.more_horiz_rounded),
  ];

  final TextEditingController _description = TextEditingController();
  int _type = 0;
  PlaceInfo? _place;
  bool _locating = true;
  String? _locationError;
  String? _photoPath;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _locate();
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    try {
      final place = await widget.locationService.currentPlace();
      if (!mounted) return;
      setState(() {
        _place = place;
        _locating = false;
      });
    } on LocationException catch (e) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _locationError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _locationError = 'Impossible de trouver votre position.';
      });
    }
  }

  Future<void> _takePhoto() async {
    final path = await Navigator.of(context).push<String>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => const CameraPage()),
    );
    if (path != null && mounted) {
      setState(() => _photoPath = path);
      CityToast.show(context, 'Photo ajoutée ✓', icon: Symbols.check_circle_rounded);
    }
  }

  Future<void> _send() async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      // Sans GPS, l'alerte part quand même (l'adresse sera « Position non disponible »).
      final ref = await UrgentReports.submit(
        type: _types[_type].$1,
        description: _description.text,
        place: _place,
        photoPath: _photoPath,
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => UrgentConfirmationPage(reference: '#$ref')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _sending = false);
      CityToast.show(
        context,
        'Envoi impossible. Vérifiez votre connexion.',
        icon: Symbols.error_rounded,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      body: FxBackdrop(
        preset: FxPreset.urgentForm,
        child: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusScope.of(context).unfocus(),
            child: Column(
              children: [
                const UrgentAccent(),
                const UrgentAppBar(title: 'Signalement urgent 🚨'),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Banner(colors: c),
                        const SizedBox(height: 14),
                        Text('Type de danger', style: AppText.captionStrong(c.caption)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (var i = 0; i < _types.length; i++)
                              _DangerChip(
                                label: _types[i].$1,
                                icon: _types[i].$2,
                                selected: i == _type,
                                onTap: () => setState(() => _type = i),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _LocationCard(
                          place: _place,
                          loading: _locating,
                          error: _locationError,
                          onRetry: _locate,
                        ),
                        const SizedBox(height: 14),
                        Text('Décrivez le danger', style: AppText.captionStrong(c.caption)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _description,
                          minLines: 4,
                          maxLines: 6,
                          maxLength: 300,
                          style: AppText.body(c.text),
                          decoration: InputDecoration(
                            hintText: tr('Ex. : câble électrique tombé sur le trottoir, personne à proximité…'),
                            hintStyle: AppText.body(c.caption),
                            filled: true,
                            fillColor: c.surface,
                            counterText: '',
                            contentPadding: const EdgeInsets.all(12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              borderSide: BorderSide(color: c.line),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              borderSide: BorderSide(color: c.line),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              borderSide: BorderSide(color: c.urgent, width: 1.5),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _DashedButton(
                          icon: _photoPath == null ? Symbols.photo_camera_rounded : Symbols.check_circle_rounded,
                          label: _photoPath == null ? 'Ajouter une photo (facultatif)' : 'Photo ajoutée ✓',
                          onTap: _takePhoto,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Danger vital : appelez aussi le 15 (Protection civile).',
                          textAlign: TextAlign.center,
                          style: AppText.caption(c.caption),
                        ),
                        const SizedBox(height: 12),
                        UrgentButton(
                          label: 'Envoyer en priorité',
                          icon: Symbols.priority_high_rounded,
                          isLoading: _sending,
                          onPressed: _send,
                        ),
                      ],
                    ),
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

class _Banner extends StatelessWidget {
  const _Banner({required this.colors});

  final CityAlertColors colors;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.tint(c.urgent),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.urgent),
      ),
      child: Row(
        children: [
          Icon(Symbols.warning_rounded, size: 24, color: c.urgent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Réservé aux dangers immédiats', style: AppText.bodyStrong(c.urgent)),
                const SizedBox(height: 2),
                Text('Incendie, fuite de gaz, câble tombé, effondrement…',
                    style: AppText.caption(c.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Puce « type de danger » : sélectionnée = fond rouge 100 %, texte clair.
class _DangerChip extends StatelessWidget {
  const _DangerChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected ? c.onPrimary : c.text;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? c.urgent : c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? c.urgent : c.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: selected ? c.onPrimary : c.caption),
            const SizedBox(width: 6),
            Text(label, style: (selected ? AppText.bodyStrong(fg) : AppText.body(fg))),
          ],
        ),
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.place,
    required this.loading,
    required this.error,
    required this.onRetry,
  });

  final PlaceInfo? place;
  final bool loading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final title = loading
        ? 'Localisation en cours…'
        : (error != null ? 'Position introuvable' : place!.address);
    final subtitle = loading
        ? 'Recherche du signal GPS'
        : (error ?? 'Position GPS · ${place!.coordinates}');

    return SurfaceCard(
      padding: const EdgeInsets.all(12),
      onTap: error != null ? onRetry : null,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: c.tint(c.primary), shape: BoxShape.circle),
            child: Icon(Symbols.my_location_rounded, size: 20, color: c.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyStrong(c.text)),
                const SizedBox(height: 2),
                Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.caption(c.caption)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (loading)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: c.primary),
            )
          else
            Icon(
              error != null ? Symbols.refresh_rounded : Symbols.check_circle_rounded,
              size: 20,
              color: error != null ? c.caption : c.resolved,
            ),
        ],
      ),
    );
  }
}

/// Bouton à contour pointillé (« Ajouter une photo »).
class _DashedButton extends StatelessWidget {
  const _DashedButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        painter: _DashedPainter(color: c.line, radius: AppRadius.md),
        child: SizedBox(
          height: 48,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: c.caption),
              const SizedBox(width: 8),
              Text(label, style: AppText.body(c.caption)),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedPainter extends CustomPainter {
  const _DashedPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, math.min(d + 6, metric.length)), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) => old.color != color || old.radius != radius;
}
