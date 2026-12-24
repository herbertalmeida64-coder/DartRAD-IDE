// Grava a referência dos componentes (gerada dos metadados) em Docs/ajuda/referencia/
// (português) e em Docs/ajuda/en/referencia/ (inglês).
//   dart run tool/gerar_ajuda.dart
// Correr depois de acrescentar ou mudar componentes, propriedades ou a ajuda do
// inspetor. O teste test/help_test.dart falha se os ficheiros estiverem desatualizados.
import 'dart:io';

import 'package:dartrad_studio/core/help_reference.dart';
import 'package:path/path.dart' as p;

void main() {
  final root = p.dirname(p.dirname(Platform.script.toFilePath()));
  for (final lang in referenceLanguages) {
    final dir = Directory(p.joinAll([root, 'Docs', 'ajuda', if (lang != 'pt') lang, 'referencia']))
      ..createSync(recursive: true);
    final ids = referencePages(lang: lang).keys.toSet();
    for (final f in dir.listSync().whereType<File>()) {
      if (f.path.endsWith('.md') && !ids.contains(p.basenameWithoutExtension(f.path))) f.deleteSync();
    }
    for (final id in ids) {
      File(p.join(dir.path, '$id.md')).writeAsStringSync(referenceMarkdown(id, lang: lang)!);
    }
    stdout.writeln('${ids.length} páginas em ${dir.path}');
  }
}
