// O código gerado do projeto medido (m4-importador-1-1-22): na cópia de medição, o portão corre o
// build_runner quando o projeto o declara e faltam ficheiros gerados (`part 'x.g.dart'`,
// `part 'x.freezed.dart'`); a falha fica escrita, nunca calada; os gerados nunca se convertem.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/banco_gerado.dart';

void main() {
  late Directory tmp;

  setUp(() => tmp = Directory.systemTemp.createTempSync('banco_gerado_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  void escreve(String rel, String texto) => File(p.join(tmp.path, rel))
    ..createSync(recursive: true)
    ..writeAsStringSync(texto);

  test('as partes geradas em falta: só as que apontam para um gerado e não existem', () {
    escreve('lib/modelo.dart', "part 'modelo.g.dart';\npart 'modelo.freezed.dart';\nclass Modelo {}\n");
    escreve('lib/modelo.g.dart', '// gerado\n');
    escreve('lib/rotas.dart', 'part "rotas.gr.dart";\n');
    escreve('lib/pedaco.dart', "part 'pedaco_manual.dart';\n");
    final falta = generatedPartsMissing(p.join(tmp.path, 'lib')).map((f) => p.basename(f)).toList()..sort();
    expect(falta, ['modelo.freezed.dart', 'rotas.gr.dart'], reason: 'a parte escrita à mão não conta');
  });

  test('o pubspec declara o build_runner nas dependencies ou nas dev_dependencies', () {
    expect(declaresBuildRunner('name: a\ndev_dependencies:\n  build_runner: ^2.4.0\n'), isTrue);
    expect(declaresBuildRunner('name: a\ndependencies:\n  build_runner: any\n'), isTrue);
    expect(declaresBuildRunner('name: a\ndev_dependencies:\n  flutter_test:\n    sdk: flutter\n'), isFalse);
    expect(declaresBuildRunner('name: a\n# build_runner: ^2.4.0\n'), isFalse, reason: 'um comentário não conta');
  });

  test('o build_runner só conta nas dependencies ou nas dev_dependencies (não nos overrides nem dentro de outro)', () {
    expect(declaresBuildRunner('name: a\ndependency_overrides:\n  build_runner: ^2.4.0\n'), isFalse);
    expect(
      declaresBuildRunner('name: a\ndev_dependencies:\n  outro:\n    git:\n      url: x\n      build_runner: y\n'),
      isFalse,
      reason: 'uma chave lá dentro de outro pacote não é a dependência',
    );
    expect(declaresBuildRunner('name: a\ndev_dependencies:\n  build_runner:\n'), isTrue, reason: 'sem versão');
    expect(declaresBuildRunner('name: [a\n'), isFalse, reason: 'um pubspec que não se lê');
  });

  test('as partes geradas de geradores fora da lista: pela convenção <ficheiro>.<gerador>.dart', () {
    escreve('lib/carro.dart', "part 'carro.mapper.dart';\npart 'carro.drift.dart';\nclass Carro {}\n");
    escreve('lib/tabela.dart', "part 'outra.mapper.dart';\n");
    escreve('lib/pedaco.dart', "part 'pedaco_manual.dart';\n");
    final falta = generatedPartsMissing(p.join(tmp.path, 'lib')).map((f) => p.basename(f)).toList()..sort();
    // (um part com outro nome antes do ponto não segue a convenção: escrito à mão, não conta)
    expect(falta, ['carro.drift.dart', 'carro.mapper.dart']);
  });

  test('o plano: corre, não precisa, ou não pode (com o porquê)', () {
    escreve('pubspec.yaml', 'name: a\ndev_dependencies:\n  build_runner: ^2.4.0\n');
    escreve('lib/a.dart', 'class A {}\n');
    expect(buildRunnerPlan(tmp.path).state, BuildRunnerState.naoPrecisa);

    escreve('lib/m.dart', "part 'm.g.dart';\n");
    final corre = buildRunnerPlan(tmp.path);
    expect(corre.state, BuildRunnerState.corre);
    expect(corre.missing, hasLength(1));

    escreve('pubspec.yaml', 'name: a\n');
    final naoPode = buildRunnerPlan(tmp.path);
    expect(naoPode.state, BuildRunnerState.naoPode);
    expect(naoPode.reason, contains('build_runner'));
  });

  test('um ficheiro gerado nunca é candidato a ecrã', () {
    for (final f in ['a.g.dart', 'a.freezed.dart', 'a.gr.dart', 'a.config.dart', 'a.mocks.dart']) {
      expect(isGeneratedDart(f), isTrue, reason: f);
    }
    expect(isGeneratedDart('agenda.dart'), isFalse);
    expect(isGeneratedDart('config.dart'), isFalse, reason: 'só o sufixo .config.dart, não o nome');
  });

  test('o resultado do build_runner fica escrito: corrido, falhou ou tempo, com o motivo', () {
    expect(buildRunnerOutcome(exitCode: 0, seconds: 12, output: 'Succeeded after 12s'), {'estado': 'corrido', 'segundos': 12});
    final falhou = buildRunnerOutcome(exitCode: 1, seconds: 3, output: 'line 1\n[SEVERE] json_serializable on lib/m.dart: x\n');
    expect(falhou['estado'], 'falhou');
    expect(falhou['motivo'], contains('[SEVERE]'));
    // (o runTool do banco devolve -1 quando o limite passa: é esse o tempo, não um 124 que não existe)
    final tempo = buildRunnerOutcome(exitCode: -1, seconds: 300, output: 'a compilar os construtores…');
    expect(tempo['estado'], 'tempo');
    expect(tempo['motivo'], contains('limite'));
  });

  test('as partes que não contam: fora de lib/, com package: ou dart:, e os ficheiros que não são UTF-8', () {
    escreve('lib/a.dart', "part '../../fora.g.dart';\npart 'package:x/y.g.dart';\npart 'dart:core.g.dart';\n");
    File(p.join(tmp.path, 'lib', 'latin1.dart'))
      ..createSync(recursive: true)
      ..writeAsBytesSync([...'// caf'.codeUnits, 0xE9, 10, ...("part 'l.g.dart';\n").codeUnits]);
    final falta = generatedPartsMissing(p.join(tmp.path, 'lib')).map((f) => p.basename(f)).toList();
    expect(falta, ['l.g.dart'], reason: 'só a parte do ficheiro latin1, que se lê na mesma');
  });

  test('o comando nunca apaga os gerados que vieram da origem', () {
    expect(buildRunnerArgs, isNot(contains('--delete-conflicting-outputs')));
    expect(buildRunnerArgs, containsAllInOrder(['build_runner', 'build']));
  });

  test('o resultado depois da corrida: corrido mas ainda faltam, e o pub get que falhou', () {
    final ainda = buildRunnerOutcome(exitCode: 0, seconds: 9, output: 'Succeeded', stillMissing: 2);
    expect(ainda['estado'], 'corridoIncompleto');
    expect(ainda['motivo'], contains('2'));
    expect(buildRunnerSkipped(missing: 3), {'estado': 'naoCorreu', 'faltavam': 3, 'motivo': 'o pub get falhou'});
  });

  test('fora da lista de confiança da execução, o build_runner não corre: não testável (terceiros)', () {
    // (a lista é a do portão: os testes dela estão em portao_seguro_test.dart)
    expect(buildRunnerUntrusted(missing: 4), {
      'estado': 'naoConfiado',
      'faltavam': 4,
      'motivo': 'não testável: código gerado em falta (terceiros)',
    });
  });

  // m5-ide-1-2-19: as leituras recursivas do banco e do portão não seguem ligações nem junções (higiene).
  group('filesUnder: não segue ligações nem junções para fora da pasta', () {
    test('um ficheiro de uma pasta de fora, apontada por uma junção em lib/, não conta', () {
      escreve('lib/a.dart', 'class A {}\n');
      escreve('fora/b.dart', 'class B {}\n');
      // (no Windows, uma ligação a uma pasta é uma junção, que não pede administrador)
      Link(p.join(tmp.path, 'lib', 'ligacao')).createSync(p.join(tmp.path, 'fora'));
      final names = [for (final f in filesUnder(Directory(p.join(tmp.path, 'lib')))) p.basename(f.path)];
      expect(names, ['a.dart']);
    });

    test('as partes geradas em falta só olham para a lib, nunca para o que a junção aponta', () {
      escreve('lib/a.dart', 'class A {}\n');
      escreve('fora/b.dart', "part 'b.g.dart';\nclass B {}\n");
      Link(p.join(tmp.path, 'lib', 'ligacao')).createSync(p.join(tmp.path, 'fora'));
      expect(generatedPartsMissing(p.join(tmp.path, 'lib')), isEmpty);
    });

    test('nenhuma leitura recursiva de tool/ (banco e portão) segue ligações', () {
      for (final f in ['banco_gerado.dart', 'banco_importacao.dart', 'portao.dart']) {
        final text = File(p.join('tool', f)).readAsStringSync();
        expect(RegExp(r'listSync\(recursive: true\)').hasMatch(text), isFalse, reason: f);
      }
    });
  });
}
