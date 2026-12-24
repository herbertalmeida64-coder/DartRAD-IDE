// A prova do zero, ao regenerar a app, tira de lib/forms os ficheiros de formulários que não estão
// no .radproj (como o form1 de quando o projeto foi criado): o .rform, o .dart e o .g.dart. Os dos
// formulários do projeto ficam, e nada fora de lib/forms se toca.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/prova_do_zero.dart' as prova;

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('prova_forms_'));
  tearDown(() => dir.deleteSync(recursive: true));

  File ficheiro(String nome) => File(p.join(dir.path, 'lib', 'forms', nome))
    ..createSync(recursive: true)
    ..writeAsStringSync('{}');

  test('apaga o .rform, o .dart e o .g.dart fora do projeto e deixa os do projeto', () {
    final doProjeto = [
      for (final n in ['form_lista', 'form_sobre']) ...[
        ficheiro('$n.rform'),
        ficheiro('$n.dart'),
        ficheiro('$n.g.dart'),
      ],
    ];
    final velhos = [ficheiro('form1.rform'), ficheiro('form1.dart'), ficheiro('form1.g.dart')];
    final soltos = [ficheiro('form_velha.dart'), ficheiro('form_velha.g.dart')]; // sem .rform
    final outros = [
      ficheiro('notas.txt'),
      File(p.join(dir.path, 'lib', 'main.dart'))..writeAsStringSync(''),
      File(p.join(dir.path, 'lib', 'form1.dart'))..writeAsStringSync(''), // fora de lib/forms
    ];

    final apagados = prova.provaRemoverFormsForaDoProjeto(dir.path, ['FormLista', 'FormSobre']);

    expect(apagados, ['form1.dart', 'form1.g.dart', 'form1.rform', 'form_velha.dart', 'form_velha.g.dart']);
    expect([...velhos, ...soltos].any((f) => f.existsSync()), isFalse);
    expect([...doProjeto, ...outros].every((f) => f.existsSync()), isTrue);
  });

  test('sem lib/forms, ou sem nada a mais, não apaga nada', () {
    expect(prova.provaRemoverFormsForaDoProjeto(dir.path, ['FormLista']), isEmpty);
    ficheiro('form_lista.rform');
    expect(prova.provaRemoverFormsForaDoProjeto(dir.path, ['FormLista']), isEmpty);
  });
}
