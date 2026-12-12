import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/models/report.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import '../../shared/widgets/city_toast.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/surface_card.dart';

/// Résultat de la recherche : un signalement à afficher, ou une position.
class MapSearchResult {
  const MapSearchResult.report(Report this.report) : position = null;
  const MapSearchResult.position(LatLng this.position) : report = null;

  final Report? report;
  final LatLng? position;
}

/// Recherche de la carte : signalements (titre, adresse, numéro de suivi,
/// catégorie) et adresses (géocodage).
/// Fichier : lib/features/map/map_search_page.dart
class MapSearchPage extends StatefulWidget {
  const MapSearchPage({super.key, required this.reports});

  /// Signalements déjà chargés par la carte (du plus récent au plus ancien).
  final List<Report> reports;

  @override
  State<MapSearchPage> createState() => _MapSearchPageState();
}

class _MapSearchPageState extends State<MapSearchPage> {
  final TextEditingController _query = TextEditingController();
  bool _searching = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// Minuscules et sans accents, pour que « eclairage » trouve « Éclairage ».
  static String _norm(String s) {
    const from = 'àâäáãéèêëíîïìóôöòõúùûüçñ';
    const to = 'aaaaaeeeeiiiiooooouuuucn';
    final lower = s.toLowerCase();
    final b = StringBuffer();
    for (final ch in lower.split('')) {
      final i = from.indexOf(ch);
      b.write(i >= 0 ? to[i] : ch);
    }
    return b.toString();
  }

  List<Report> _matches() {
    final q = _norm(_query.text.trim());
    if (q.isEmpty) return widget.reports.take(5).toList();
    return widget.reports
        .where((r) => _norm('${r.title} ${r.address} ${r.trackingNumber} ${r.category.label}').contains(q))
        .take(8)
        .toList();
  }

  Future<void> _goToAddress() async {
    final text = _query.text.trim();
    if (text.length < 3 || _searching) return;
    setState(() => _searching = true);
    try {
      final found = await locationFromAddress('$text, Maroc');
      if (!mounted) return;
      if (found.isEmpty) throw StateError('aucun résultat');
      Navigator.of(context).pop(
        MapSearchResult.position(LatLng(found.first.latitude, found.first.longitude)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _searching = false);
      CityToast.show(context, 'Adresse introuvable', icon: Symbols.location_off_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = _query.text.trim();
    final matches = _matches();

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Symbols.arrow_back_rounded, color: c.text),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _query,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _goToAddress(),
                      style: AppText.body(c.text),
                      decoration: InputDecoration(
                        hintText: 'Signalement, numéro ou adresse…',
                        hintStyle: AppText.body(c.caption),
                        filled: true,
                        fillColor: c.surface,
                        prefixIcon: Icon(Symbols.search_rounded, color: c.caption),
                        suffixIcon: text.isEmpty
                            ? null
                            : IconButton(
                                icon: Icon(Symbols.close_rounded, color: c.caption),
                                onPressed: () => setState(_query.clear),
                              ),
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
                          borderSide: BorderSide(color: c.primary),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  if (text.length >= 3) ...[
                    SurfaceCard(
                      radius: AppRadius.lg,
                      padding: const EdgeInsets.all(14),
                      onTap: _goToAddress,
                      child: Row(
                        children: [
                          Icon(Symbols.location_on_rounded, color: c.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Aller à l’adresse « $text »',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.bodyStrong(c.text),
                            ),
                          ),
                          if (_searching)
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: c.primary),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    text.isEmpty ? 'Signalements récents' : 'Signalements',
                    style: AppText.cardTitle(c.text),
                  ),
                  const SizedBox(height: 10),
                  if (matches.isEmpty)
                    Text('Aucun signalement trouvé', style: AppText.body(c.caption))
                  else
                    for (final r in matches) ...[
                      SurfaceCard(
                        radius: AppRadius.lg,
                        padding: const EdgeInsets.all(12),
                        onTap: () => Navigator.of(context).pop(MapSearchResult.report(r)),
                        child: Row(
                          children: [
                            Icon(Symbols.location_on_rounded, color: c.primary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    r.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.cardTitle(c.text),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${r.trackingNumber} · ${r.address}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.caption(c.caption),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(status: r.status),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
