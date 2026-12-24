// Os valores de exemplo do portão (tool/portao.dart, exampleFor) para os parâmetros dos ecrãs:
// os tipos que deixavam ecrãs do banco sem teste (m4-importador-1-1-6).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/portao.dart';

void main() {
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('portao_exemplos_');
    File('${dir.path}/pubspec.yaml').writeAsStringSync('name: app\ndependencies:\n  flutter:\n    sdk: flutter\n');
    File('${dir.path}/lib/modelos.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('''
class Auto {
  const Auto({required this.nome});
  final String nome;
}

abstract class Bloco {}

class Capitulo {
  const Capitulo({required this.numero, required this.blocos});
  final int numero;
  final List<Bloco> blocos;
}

typedef Estado = ({
  Auto auto, // o auto desta revisão
  List<Auto> outros,
  int total,
});

typedef Par = (int, String);
''');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('um typedef de registo com nomes, em várias linhas e com comentários', () {
    final r = exampleValue(dir.path, 'app', 'Estado');
    expect(r.value, matches(RegExp(r"^\(auto: c\w+\.Auto\(nome: 'exemplo'\), outros: \[\], total: 1\)$")));
    expect(r.imports, contains(matches(RegExp(r"^import 'package:app/modelos.dart' as c\w+;$"))));
  });

  test('um registo posicional', () {
    expect(exampleValue(dir.path, 'app', 'Par').value, "(1, 'exemplo')");
  });

  test('uma lista obrigatória de uma classe abstrata vai vazia, em vez de deixar o ecrã sem teste', () {
    expect(exampleValue(dir.path, 'app', 'Capitulo').value, matches(RegExp(r'^c\w+\.Capitulo\(numero: 1, blocos: \[\]\)$')));
  });

  test('uma classe abstrata sozinha continua sem exemplo', () {
    expect(exampleValue(dir.path, 'app', 'Bloco').value, isNull);
  });
}
