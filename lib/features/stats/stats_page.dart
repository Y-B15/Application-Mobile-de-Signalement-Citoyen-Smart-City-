import 'package:cityalert/core/i18n/text.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/fx/reveal.dart';
import '../../shared/widgets/city_app_bar.dart';
import '../../shared/widgets/surface_card.dart';
import '../../core/models/insights.dart';
import '../../core/services/services.dart';
import '../../shared/widgets/load_state.dart';

/// Écran « Statistiques » (Figma : « Statistiques ») : taux de résolution,
/// signalements par catégorie, courbe des 7 derniers jours, classement des
/// quartiers. Les chiffres sont des données de démonstration.
class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  StatsPeriod _period = StatsPeriod.month;
  StatsSnapshot? _snap;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final period = _period;
    setState(() {
      _snap = null;
      _error = false;
    });
    try {
      final snap = await Services.insights.fetchStats(period);
      if (!mounted || period != _period) return;
      setState(() => _snap = snap);
    } catch (_) {
      if (!mounted || period != _period) return;
      setState(() => _error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final d = _snap;
    final maxCat = d == null ? 1 : math.max(1, d.categories.map((e) => e.$2).reduce(math.max));

    return Scaffold(
      body: FxBackdrop(
        preset: FxPreset.stats,
        child: SafeArea(
          child: Column(
            children: [
              const CityAppBar(title: 'Statistiques'),
              Expanded(
                child: LoadStateView(
                  loading: d == null && !_error,
                  hasError: _error,
                  onRetry: _load,
                  child: d == null ? const SizedBox.shrink() : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    _Segmented(
                      current: _period,
                      onChanged: (p) {
                        if (p == _period) return;
                        setState(() => _period = p);
                        _load();
                      },
                    ),
                    const SizedBox(height: 12),
                    Reveal(
                      child: SurfaceCard(
                        padding: const EdgeInsets.all(16),
                        sweep: true,
                        child: Row(
                          children: [
                            _Ring(value: d.rate / 100),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _period == StatsPeriod.month
                                        ? 'résolus ce mois-ci'
                                        : (_period == StatsPeriod.week
                                            ? 'résolus cette semaine'
                                            : 'résolus cette année'),
                                    style: AppText.cardTitle(c.text),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(d.caption, style: AppText.caption(c.caption)),
                                  const SizedBox(height: 8),
                                  _Pill(
                                    icon: Symbols.trending_up_rounded,
                                    label: d.delta,
                                    color: c.resolved,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Reveal(
                      delay: Reveal.stagger(1),
                      child: SurfaceCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Signalements par catégorie', style: AppText.cardTitle(c.text)),
                            const SizedBox(height: 12),
                            for (final (name, value) in d.categories) ...[
                              _BarRow(label: name, value: value, max: maxCat),
                              const SizedBox(height: 10),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Reveal(
                      delay: Reveal.stagger(2),
                      child: SurfaceCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(d.trendTitle, style: AppText.cardTitle(c.text))),
                                _Pill(label: d.trendDelta, color: c.resolved),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 110,
                              child: TweenAnimationBuilder<double>(
                                key: ValueKey(_period),
                                tween: Tween<double>(begin: 0, end: 1),
                                duration: const Duration(milliseconds: 900),
                                curve: Curves.easeOutCubic,
                                builder: (context, v, _) => CustomPaint(
                                  size: Size.infinite,
                                  painter: _LinePainter(
                                    values: d.trend,
                                    progress: v,
                                    line: c.primary,
                                    grid: c.line,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                for (final l in d.trendLabels)
                                  Text(l, style: AppText.caption(c.caption)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Reveal(
                      delay: Reveal.stagger(3),
                      child: SurfaceCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Classement des quartiers', style: AppText.cardTitle(c.text)),
                            const SizedBox(height: 2),
                            Text('Taux de résolution ce mois-ci', style: AppText.caption(c.caption)),
                            const SizedBox(height: 12),
                            for (var i = 0; i < d.districts.length; i++) ...[
                              _DistrictRow(
                                rank: i + 1,
                                name: d.districts[i].$1,
                                rate: d.districts[i].$2,
                              ),
                              if (i < d.districts.length - 1) const SizedBox(height: 12),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sélecteur Semaine / Mois / Année.
class _Segmented extends StatelessWidget {
  const _Segmented({required this.current, required this.onChanged});

  final StatsPeriod current;
  final ValueChanged<StatsPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.line),
      ),
      child: Row(
        children: [
          for (final p in StatsPeriod.values)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(p),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p == current ? c.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.sm + 1),
                  ),
                  child: Text(
                    p.label,
                    style: (p == current ? AppText.bodyStrong(c.onPrimary) : AppText.body(c.text)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color, this.icon});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.tint(color), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(label, style: AppText.captionStrong(color)),
        ],
      ),
    );
  }
}

/// Anneau de progression avec le pourcentage au centre.
class _Ring extends StatelessWidget {
  const _Ring({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox(
        width: 92,
        height: 92,
        child: CustomPaint(
          painter: _RingPainter(progress: v, color: c.primary, track: c.tint(c.primary)),
          child: Center(
            child: Text('${(v * 100).round()}%', style: AppText.title(c.text)),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress, required this.color, required this.track});

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 10.0;
    final rect = Rect.fromLTWH(w / 2, w / 2, size.width - w, size.height - w);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, base..color = track);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, base..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}

class _BarRow extends StatelessWidget {
  const _BarRow({required this.label, required this.value, required this.max});

  final String label;
  final int value;
  final int max;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        SizedBox(
          width: 108,
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.body(c.text)),
        ),
        Expanded(child: _Bar(fraction: value / max, color: c.primary, height: 8)),
        SizedBox(
          width: 44,
          child: Text('$value', textAlign: TextAlign.right, style: AppText.bodyStrong(c.text)),
        ),
      ],
    );
  }
}

/// Barre horizontale qui « pousse » de 0 à sa valeur.
class _Bar extends StatelessWidget {
  const _Bar({required this.fraction, required this.color, required this.height});

  final double fraction;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: math.min(1.0, math.max(0.0, fraction))),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Stack(
          children: [
            Container(height: height, color: c.line),
            FractionallySizedBox(
              widthFactor: v,
              child: Container(height: height, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _DistrictRow extends StatelessWidget {
  const _DistrictRow({required this.rank, required this.name, required this.rate});

  final int rank;
  final String name;
  final int rate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final top = rank <= 3;
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: top ? c.tint(c.primary) : c.line,
            shape: BoxShape.circle,
          ),
          child: Text('$rank',
              style: AppText.captionStrong(top ? c.primary : c.caption)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: AppText.bodyStrong(c.text)),
              const SizedBox(height: 6),
              _Bar(fraction: rate / 100, color: c.primary, height: 6),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text('$rate%', style: AppText.bodyStrong(rate >= 85 ? c.resolved : c.text)),
      ],
    );
  }
}

/// Courbe (aire + ligne + points) qui se dessine de gauche à droite.
class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.values,
    required this.progress,
    required this.line,
    required this.grid,
  });

  final List<double> values;
  final double progress;
  final Color line;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 8.0;
    final minV = values.reduce(math.min) - 1;
    final maxV = values.reduce(math.max) + 1;
    final stepX = (size.width - pad * 2) / (values.length - 1);
    Offset pt(int i) => Offset(
          pad + stepX * i,
          pad + (size.height - pad * 2) * (1 - (values[i] - minV) / (maxV - minV)),
        );

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var k = 0; k < 3; k++) {
      final y = pad + (size.height - pad * 2) * k / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));

    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < values.length; i++) {
      final a = pt(i - 1), b = pt(i);
      final mx = (a.dx + b.dx) / 2;
      path.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    final area = Path.from(path)
      ..lineTo(pt(values.length - 1).dx, size.height)
      ..lineTo(pt(0).dx, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [line.withAlpha(56), line.withAlpha(0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = line,
    );
    for (var i = 0; i < values.length; i++) {
      canvas.drawCircle(pt(i), 3.5, Paint()..color = line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.progress != progress || old.values != values || old.line != line;
}
