import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/models/report.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/fx/fx_backdrop.dart';
import '../../shared/fx/reveal.dart';
import '../../shared/widgets/city_app_bar.dart';
import '../../shared/widgets/city_toast.dart';
import '../../shared/widgets/surface_card.dart';
import '../../core/models/insights.dart';
import '../../core/services/services.dart';
import '../../shared/widgets/load_state.dart';
import '../new_report/new_report_page.dart';

/// Écran « Catégories » (Figma : « Catégories ») : total et grille de 8 types
/// de problèmes avec leur nombre de signalements. Un toucher ouvre « Nouveau
/// signalement » (pour les catégories déjà gérées par l'application).
class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  List<CategoryStat>? _cats;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = false);
    try {
      final list = await Services.insights.fetchCategories();
      if (!mounted) return;
      setState(() => _cats = list);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = true);
    }
  }

  static ReportCategory? _toCategory(String key) => switch (key) {
        'pothole' => ReportCategory.pothole,
        'streetLight' => ReportCategory.streetLight,
        'illegalDump' => ReportCategory.illegalDump,
        _ => null,
      };

  void _open(BuildContext context, CategoryStat cat) {
    final category = _toCategory(cat.key);
    if (category == null) {
      CityToast.show(context, '${cat.name} : bientôt disponible', icon: cat.icon);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => NewReportPage(initialCategory: category)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cats = _cats;
    final total = cats == null ? 0 : cats.fold<int>(0, (sum, e) => sum + e.count);

    return Scaffold(
      body: FxBackdrop(
        preset: FxPreset.categories,
        child: SafeArea(
          child: Column(
            children: [
              CityAppBar(
                title: 'Catégories',
                trailingIcon: Symbols.search_rounded,
                trailingLabel: 'Rechercher',
                onTrailingTap: () => CityToast.show(
                  context,
                  'Recherche bientôt disponible',
                  icon: Symbols.search_rounded,
                ),
              ),
              Expanded(
                child: LoadStateView(
                  loading: cats == null && !_error,
                  hasError: _error,
                  onRetry: _load,
                  child: cats == null
                      ? const SizedBox.shrink()
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          children: [
                            Reveal(
                              child: SurfaceCard(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: c.tint(c.primary),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(Symbols.interests_rounded, color: c.primary, size: 24),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('$total signalements', style: AppText.cardTitle(c.text)),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Choisissez un type de problème à signaler ou à explorer',
                                            style: AppText.caption(c.caption),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 1.12,
                              children: [
                                for (var i = 0; i < cats.length; i++)
                                  Reveal(
                                    delay: Reveal.stagger(i + 1),
                                    child: _CategoryCard(cat: cats[i], onTap: () => _open(context, cats[i])),
                                  ),
                              ],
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

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.cat, required this.onTap});

  final CategoryStat cat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SurfaceCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: c.tint(c.primary), shape: BoxShape.circle),
            child: Icon(cat.icon, size: 22, color: c.primary),
          ),
          Text(cat.name, style: AppText.cardTitle(c.text)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              CountUpText(cat.count, style: AppText.title(c.primary)),
              const SizedBox(width: 6),
              Text('signalements', style: AppText.caption(c.caption)),
            ],
          ),
        ],
      ),
    );
  }
}
