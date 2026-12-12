import 'package:cityalert/core/i18n/text.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decor.dart';
import '../../core/theme/app_text.dart';
import 'city_button.dart';

/// Vérification « je ne suis pas un robot » : l'utilisateur doit toucher toutes
/// les icônes demandées dans une grille 3 × 3.
/// Fichier : lib/shared/widgets/human_check.dart
///
/// Usage : `if (!await HumanCheck.verify(context)) return;`
///
/// ATTENTION : c'est un filtre d'interface (il gêne l'usage automatisé de
/// l'écran), pas une protection serveur. La protection serveur, c'est App Check.
abstract final class HumanCheck {
  static Future<bool> verify(BuildContext context) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _HumanCheckSheet(),
    );
    return ok == true;
  }
}

class _HumanCheckSheet extends StatefulWidget {
  const _HumanCheckSheet();

  @override
  State<_HumanCheckSheet> createState() => _HumanCheckSheetState();
}

class _HumanCheckSheetState extends State<_HumanCheckSheet> {
  static const List<(IconData, String)> _pool = [
    (Symbols.lightbulb_rounded, 'les lampadaires'),
    (Symbols.construction_rounded, 'les nids-de-poule'),
    (Symbols.delete_rounded, 'les poubelles'),
    (Symbols.park_rounded, 'les arbres'),
    (Symbols.directions_car_rounded, 'les voitures'),
    (Symbols.pedal_bike_rounded, 'les vélos'),
  ];

  final math.Random _rng = math.Random();
  late (IconData, String) _target;
  late List<IconData> _cells;
  late Set<int> _answer;
  final Set<int> _picked = <int>{};
  String? _error;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  void _generate() {
    _target = _pool[_rng.nextInt(_pool.length)];
    final others = [
      for (final p in _pool)
        if (p.$1.codePoint != _target.$1.codePoint) p.$1,
    ];
    final count = 2 + _rng.nextInt(3); // 2 à 4 bonnes cases
    final positions = (List<int>.generate(9, (i) => i)..shuffle(_rng)).take(count).toSet();
    _answer = positions;
    _cells = [
      for (var i = 0; i < 9; i++)
        positions.contains(i) ? _target.$1 : others[_rng.nextInt(others.length)],
    ];
    _picked.clear();
  }

  void _check() {
    final ok = _picked.length == _answer.length && _picked.containsAll(_answer);
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _error = 'Incorrect, essayez cette nouvelle grille.';
        _generate();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Symbols.shield_person_rounded, color: c.primary),
                const SizedBox(width: 8),
                Text('Vérification de sécurité', style: AppText.title(c.text)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Touchez toutes les icônes : ${_target.$2}.',
              style: AppText.body(c.caption),
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                for (var i = 0; i < _cells.length; i++)
                  GestureDetector(
                    onTap: () => setState(() {
                      _error = null;
                      if (!_picked.add(i)) _picked.remove(i);
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        color: _picked.contains(i) ? c.tint(c.primary) : c.background,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: _picked.contains(i) ? c.primary : c.line,
                          width: _picked.contains(i) ? 2 : 1,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Center(child: Icon(_cells[i], size: 34, color: c.text)),
                          if (_picked.contains(i))
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Icon(Symbols.check_circle_rounded, size: 18, color: c.primary),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: AppText.caption(c.urgent)),
            ],
            const SizedBox(height: 14),
            CityButton(
              label: 'Vérifier',
              onPressed: _picked.isEmpty ? null : _check,
            ),
          ],
        ),
      ),
    );
  }
}
