import 'package:flutter/foundation.dart';

/// Se déclenche quand un signalement est créé, modifié ou supprimé.
/// Les écrans qui gardent une liste en mémoire (la carte) l'écoutent pour se recharger.
/// Fichier : lib/core/services/reports_events.dart
final ValueNotifier<int> reportsChanged = ValueNotifier<int>(0);

void notifyReportsChanged() => reportsChanged.value++;
