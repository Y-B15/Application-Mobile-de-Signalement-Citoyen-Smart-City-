import '../state/locale_store.dart';
import 'dictionary.dart';

/// Traduit un texte français vers la langue courante (`fr` : inchangé).
/// Fichier : lib/core/i18n/translator.dart
///
/// Ordre : 1) correspondance exacte dans le dictionnaire, 2) modèles avec
/// variables (« Niveau {#1} »), 3) dates (mois), 4) texte d'origine.
/// Un texte inconnu reste en français : rien ne casse.
String tr(String fr) {
  final lang = localeNotifier.value;
  if (lang == 'fr' || fr.isEmpty) return fr;
  if (_cache.length > 3000) _cache.clear();
  return _cache.putIfAbsent('$lang\u0000$fr', () => _translate(fr, lang));
}

final Map<String, String> _cache = {};

class _Template {
  _Template(this.regex, this.target);
  final RegExp regex;
  final String target;
}

List<_Template>? _enTemplates;
List<_Template>? _arTemplates;

/// Transforme « Niveau {#1} » en expression régulière : {#1} = nombre,
/// {1} = texte quelconque ; le reste est comparé tel quel.
RegExp _regexFor(String tpl) {
  final b = StringBuffer('^');
  var last = 0;
  for (final m in RegExp(r'\{(#?)(\d)\}').allMatches(tpl)) {
    b.write(RegExp.escape(tpl.substring(last, m.start)));
    b.write(m[1] == '#' ? r'(\d+)' : '(.+?)');
    last = m.end;
  }
  b.write(RegExp.escape(tpl.substring(last)));
  b.write(r'$');
  return RegExp(b.toString(), dotAll: true);
}

List<_Template> _build(int index) => [
      for (final t in templates) _Template(_regexFor(t[0]), t[index]),
    ];

String _translate(String fr, String lang) {
  final map = lang == 'ar' ? arMap : enMap;
  final exact = map[fr];
  if (exact != null) return exact;

  final list = lang == 'ar' ? (_arTemplates ??= _build(2)) : (_enTemplates ??= _build(1));
  for (final t in list) {
    final m = t.regex.firstMatch(fr);
    if (m == null) continue;
    var out = t.target;
    for (var i = 1; i <= m.groupCount; i++) {
      out = out.replaceAll('{$i}', tr(m.group(i)!));
    }
    return out;
  }
  return _dates(fr, lang);
}

const List<String> _frShort = [
  'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
];
const List<String> _frLong = [
  'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin', 'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre',
];
const List<String> _enShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const List<String> _enLong = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December',
];
const List<String> _arMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'ماي', 'يونيو', 'يوليوز', 'غشت', 'شتنبر', 'أكتوبر', 'نونبر', 'دجنبر',
];

/// « 14 oct. », « 16 oct. 2026 à 09:14 », « Décembre 2026 ».
String _dates(String fr, String lang) {
  var out = fr;
  final shortRe = RegExp('(\\d{1,2}) (${_frShort.map(RegExp.escape).join('|')})');
  out = out.replaceAllMapped(shortRe, (m) {
    final i = _frShort.indexOf(m[2]!);
    return '${m[1]} ${lang == 'ar' ? _arMonths[i] : _enShort[i]}';
  });
  final longRe = RegExp('(${_frLong.join('|')}) (\\d{4})');
  out = out.replaceAllMapped(longRe, (m) {
    final i = _frLong.indexOf(m[1]!);
    return '${lang == 'ar' ? _arMonths[i] : _enLong[i]} ${m[2]}';
  });
  out = out.replaceAllMapped(
    RegExp(r'(\d{4}) à (\d{2}:\d{2})'),
    (m) => '${m[1]} ${lang == 'ar' ? 'الساعة' : 'at'} ${m[2]}',
  );
  return out;
}
