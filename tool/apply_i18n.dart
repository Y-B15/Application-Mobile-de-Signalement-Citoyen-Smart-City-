import 'dart:io';

/// Branche la traduction sur tous les écrans : à lancer UNE fois, à la racine
/// du projet, avec `dart run tool/apply_i18n.dart`.
///
/// Dans chaque fichier qui utilise `Text(...)`, il :
///  1. ajoute `hide Text` aux imports de Flutter (material / widgets) ;
///  2. ajoute l'import du `Text` traduisant (lib/core/i18n/text.dart).
/// Il ne touche pas aux textes eux-mêmes. Sans danger si on le relance.
/// Pour annuler : `git checkout .` (pensez à faire un commit avant).
void main() {
  final lib = Directory('lib');
  if (!lib.existsSync()) {
    stderr.writeln('Lancez ce script à la racine du projet (dossier contenant lib/).');
    exit(1);
  }
  final usesText = RegExp(r'(?<![A-Za-z0-9_])Text(\.rich)?\(');
  final flutterImport = RegExp(r"import 'package:flutter/(material|widgets|cupertino)\.dart'\s*;");
  var changed = 0;

  for (final entity in lib.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final path = entity.path.replaceAll('\\', '/');
    if (path.contains('core/i18n/')) continue;

    var src = entity.readAsStringSync();
    if (src.contains('core/i18n/text.dart')) continue;
    if (!usesText.hasMatch(src)) continue;

    var hidden = false;
    src = src.replaceAllMapped(flutterImport, (m) {
      hidden = true;
      return "import 'package:flutter/${m[1]}.dart' hide Text;";
    });
    if (!hidden) continue;

    final firstImport = RegExp(r'^import ', multiLine: true).firstMatch(src);
    if (firstImport == null) continue;
    src = src.replaceRange(
      firstImport.start,
      firstImport.start,
      "import 'package:cityalert/core/i18n/text.dart';\n",
    );
    entity.writeAsStringSync(src);
    changed++;
  }
  stdout.writeln('Fichiers modifiés : $changed');
}
