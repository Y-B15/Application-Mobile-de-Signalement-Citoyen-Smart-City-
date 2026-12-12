import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/fx/glow.dart';
import '../../shared/fx/reveal.dart';
import '../../shared/fx/shake_on_tap.dart';
import '../../shared/widgets/city_app_bar.dart';
import '../../shared/widgets/city_toast.dart';
import '../../shared/widgets/surface_card.dart';
import '../../shared/widgets/load_state.dart';
import '../../core/models/insights.dart';
import '../../core/services/services.dart';

/// Écran « Mes badges » (Figma : « Badges ») : niveau et points, badges
/// débloqués (grille de 3) et badges à débloquer (verrouillés, ils tremblent
/// au toucher). Données : `Services.insights.fetchBadges()`.
class BadgesPage extends StatefulWidget {
  const BadgesPage({super.key});

  @override
  State<BadgesPage> createState() => _BadgesPageState();
}

class _BadgesPageState extends State<BadgesPage> {
  BadgesSummary? _data;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = false);
    try {
      final d = await Services.insights.fetchBadges();
      if (!mounted) return;
      setState(() => _data = d);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final d = _data;
    final unlocked = d == null ? const <BadgeInfo>[] : d.badges.where((b) => b.unlocked).toList();
    final locked = d == null ? const <BadgeInfo>[] : d.badges.where((b) => !b.unlocked).toList();

    return Scaffold(
      body: FxBackdrop(
        preset: FxPreset.badges,
        child: SafeArea(
          child: Column(
            children: [
              const CityAppBar(title: 'Mes badges'),
              Expanded(
                child: LoadStateView(
                  loading: d == null && !_error,
                  hasError: _error,
                  onRetry: _load,
                  skeletons: 2,
                  child: d == null
                      ? const SizedBox.shrink()
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            children: [
                              Reveal(child: _LevelCard(points: d.points, next: d.nextLevel, level: d.level)),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Expanded(child: Text('Badges débloqués', style: AppText.cardTitle(c.text))),
                                  Text('${unlocked.length} sur ${d.badges.length}',
                                      style: AppText.caption(c.caption)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _grid([
                                for (var i = 0; i < unlocked.length; i++)
                                  Reveal(
                                    delay: Reveal.stagger(i),
                                    child: _BadgeCard(info: unlocked[i]),
                                  ),
                              ]),
                              if (locked.isNotEmpty) ...[
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(child: Text('À débloquer', style: AppText.cardTitle(c.text))),
                                    Text('${locked.length} restants', style: AppText.caption(c.caption)),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _grid([
                                  for (final b in locked)
                                    ShakeOnTap(
                                      onTap: () => CityToast.show(
                                        context,
                                        'À débloquer : ${b.sub}',
                                        icon: Symbols.lock_rounded,
                                      ),
                                      child: _BadgeCard(info: b, locked: true),
                                    ),
                                ]),
                              ],
                            ],
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _grid(List<Widget> children) => GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: .72,
        children: children,
      );
}

Color _tone(CityAlertColors c, int tone) => switch (tone) {
      1 => c.resolved,
      2 => c.inProgress,
      3 => c.reported,
      _ => c.primary,
    };

/// Carte « niveau » : points, niveau, barre de progression vers le prochain.
class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.points, required this.next, required this.level});

  final int points;
  final int next;
  final String level;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final on = c.onPrimary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.primary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: cityGlow(c.primary, dark: context.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        CountUpText(points, style: AppText.display(on)),
                        const SizedBox(width: 6),
                        Text('pts', style: AppText.title(on)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('Niveau $level', style: AppText.bodyStrong(on)),
                  ],
                ),
              ),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: on.withAlpha(48), shape: BoxShape.circle),
                child: Icon(Symbols.workspace_premium_rounded, color: on, size: 28),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: points / next),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => Stack(
                children: [
                  Container(height: 8, color: on.withAlpha(64)),
                  FractionallySizedBox(
                    widthFactor: v > 1 ? 1.0 : (v < 0 ? 0.0 : v),
                    child: Container(height: 8, color: on),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text('${next - points} pts avant « Citoyen Légendaire »',
                    style: AppText.caption(on)),
              ),
              Text('$points / $next', style: AppText.captionStrong(on)),
            ],
          ),
        ],
      ),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.info, this.locked = false});

  final BadgeInfo info;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = _tone(c, info.tone);

    final card = SurfaceCard(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: locked ? c.line : c.tint(tone),
              shape: BoxShape.circle,
            ),
            child: Icon(info.icon, size: 24, color: locked ? c.caption : tone),
          ),
          const SizedBox(height: 8),
          Text(
            info.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.bodyStrong(c.text).copyWith(fontSize: 13, height: 1.25),
          ),
          const SizedBox(height: 4),
          Text(
            info.sub,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption(c.caption).copyWith(fontSize: 11),
          ),
        ],
      ),
    );
    return locked ? Opacity(opacity: .75, child: card) : card;
  }
}
