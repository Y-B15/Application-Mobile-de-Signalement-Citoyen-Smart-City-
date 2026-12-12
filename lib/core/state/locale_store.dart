import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Langue choisie (`fr`, `en` ou `ar`). Fichier : lib/core/state/locale_store.dart
///
/// C'est la seule source de vérité : `MaterialApp` (langue, sens d'écriture) et
/// le traducteur (`tr`) l'écoutent. Le choix est mémorisé sur le téléphone.
final ValueNotifier<String> localeNotifier = ValueNotifier<String>('fr');

const List<String> supportedLangCodes = ['fr', 'en', 'ar'];

/// Nom lisible d'une langue (dans sa propre langue).
String localeLabel(String code) => switch (code) {
      'ar' => 'العربية',
      'en' => 'English',
      _ => 'Français',
    };

/// À appeler une fois dans `main()` avant `runApp`.
Future<void> loadSavedLocale() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('app_lang');
    if (code != null && supportedLangCodes.contains(code)) {
      localeNotifier.value = code;
    }
  } catch (_) {}
}

/// Change la langue de l'application et la mémorise.
Future<void> setAppLocale(String code) async {
  if (!supportedLangCodes.contains(code)) return;
  localeNotifier.value = code;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_lang', code);
  } catch (_) {}
}
