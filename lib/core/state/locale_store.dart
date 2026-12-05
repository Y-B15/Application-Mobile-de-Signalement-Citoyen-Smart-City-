import 'package:flutter/foundation.dart';

/// Langue choisie (code ISO). Seul `fr` est traduit pour l'instant ;
/// brancher `flutter_localizations` / `intl` plus tard et écouter ce notifier.
final ValueNotifier<String> localeNotifier = ValueNotifier<String>('fr');

/// Nom lisible d'une langue (pour la ligne « Langue » des paramètres).
String localeLabel(String code) => switch (code) {
      'ar' => 'العربية',
      'en' => 'English',
      _ => 'Français',
    };
