import 'dart:io';

import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/catalogo_formularios/gravar_catalogo.dart';
import '../tool/form_spec_catalog.dart';

void main() {
  test('o ficheiro gravado é o catálogo que o DartRAD manda ao modelo', () {
    final dir = Directory.systemTemp.createTempSync('catalogo_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final out = p.join(dir.path, 'sub', 'catalogo.txt');

    writeFormSpecCatalog(out);

    final text = File(out).readAsStringSync();
    expect(text, formSpecCatalog());
    expect(text.length, lessThan(20000)); // o catálogo inteiro (a nuvem e o Claude): cresce com cada componente novo; os locais levam a seleção, abaixo de 13500
  });

  test('só aceita --saida <ficheiro>, e devolve o caminho absoluto', () {
    expect(formSpecCatalogOutput([]), isNull);
    expect(formSpecCatalogOutput(['--saida']), isNull);
    expect(formSpecCatalogOutput(['--saida', ' ']), isNull);
    expect(formSpecCatalogOutput(['-o', 'x.txt']), isNull);
    expect(formSpecCatalogOutput(['--saida', 'a,b.txt']), isNull); // o --dart-define parte nas vírgulas
    expect(formSpecCatalogOutput(['--saida', 'x.txt']), p.absolute('x.txt'));
  });
}
