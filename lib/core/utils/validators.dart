/// Validations de formulaires (retournent un message d'erreur en français, ou null).
abstract final class Validators {
  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');

  static String? email(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'Saisissez votre adresse e-mail.';
    if (!_email.hasMatch(v)) return 'Adresse e-mail invalide.';
    return null;
  }

  static String? password(String value, {int min = 8}) {
    if (value.isEmpty) return 'Saisissez votre mot de passe.';
    if (value.length < min) return 'Au moins $min caractères.';
    return null;
  }

  static String? name(String value) {
    if (value.trim().length < 2) return 'Saisissez votre nom complet.';
    return null;
  }

  static String? phone(String value) {
    final v = value.replaceAll(RegExp(r'[\s.-]'), '');
    if (v.isEmpty) return null; // facultatif
    if (!RegExp(r'^(\+212|0)[5-7]\d{8}$').hasMatch(v)) return 'Numéro invalide (ex. 06 12 34 56 78).';
    return null;
  }

  /// Force d'un mot de passe, de 0 à 4.
  static int passwordScore(String p) {
    var s = 0;
    if (p.length >= 8) s++;
    if (RegExp(r'[A-Z]').hasMatch(p) && RegExp(r'[a-z]').hasMatch(p)) s++;
    if (RegExp(r'\d').hasMatch(p)) s++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) s++;
    return s;
  }
}
