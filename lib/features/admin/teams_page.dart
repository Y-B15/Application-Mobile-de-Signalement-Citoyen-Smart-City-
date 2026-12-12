import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/models/admin.dart';
import '../../core/services/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/fx/reveal.dart';
import '../../shared/widgets/city_app_bar.dart';
import '../../shared/widgets/load_state.dart';
import '../../shared/widgets/surface_card.dart';

/// Équipes d'intervention : disponibilité, effectif, missions en cours, ETA.
class TeamsPage extends StatefulWidget {
  const TeamsPage({super.key});

  @override
  State<TeamsPage> createState() => _TeamsPageState();
}

class _TeamsPageState extends State<TeamsPage> {
  List<Team> _teams = [];
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final t = await Services.admin.fetchTeams();
      if (!mounted) return;
      setState(() {
        _teams = t;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final available = _teams.where((t) => t.available).length;

    return Scaffold(
      body: FxBackdrop(
        preset: FxPreset.stats,
        child: SafeArea(
          child: Column(
            children: [
              const CityAppBar(title: 'Équipes'),
              Expanded(
                child: LoadStateView(
                  loading: _loading,
                  hasError: _error,
                  onRetry: _load,
                  child: RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        Reveal(
                          child: SurfaceCard(
                            padding: const EdgeInsets.all(14),
                            sweep: true,
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(color: c.tint(c.primary), shape: BoxShape.circle),
                                  child: Icon(Symbols.groups_rounded, color: c.primary, size: 24),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('${_teams.length} équipes', style: AppText.cardTitle(c.text)),
                                      Text('$available disponibles maintenant', style: AppText.caption(c.caption)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (var i = 0; i < _teams.length; i++) ...[
                          Reveal(
                            delay: Reveal.stagger(i + 1),
                            child: _TeamCard(team: _teams[i]),
                          ),
                          const SizedBox(height: 10),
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
}

class _TeamCard extends StatelessWidget {
  const _TeamCard({required this.team});

  final Team team;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = team.available ? c.resolved : c.caption;
    return SurfaceCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: c.tint(c.primary), borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Icon(Symbols.local_shipping_rounded, color: c.primary, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(team.name, style: AppText.cardTitle(c.text)),
                const SizedBox(height: 2),
                Text('${team.service} · ${team.members} agents', style: AppText.caption(c.caption)),
                const SizedBox(height: 2),
                Text('${team.activeJobs} mission(s) en cours · ETA ${team.etaMinutes} min',
                    style: AppText.caption(c.caption)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: c.tint(tone), borderRadius: BorderRadius.circular(8)),
            child: Text(team.available ? 'Disponible' : 'Occupée', style: AppText.captionStrong(tone)),
          ),
        ],
      ),
    );
  }
}
