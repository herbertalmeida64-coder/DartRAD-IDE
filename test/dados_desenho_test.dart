// Dados de desenho (1-1-20, fatia 1): o ficheiro dartrad_design/dados.dart de um projeto (o d: do
// XAML), lido sem o executar; os parâmetros dos formulários; o main de pré-visualização, que vai para
// fora do lib/; o detetor de imports do dartrad_design no lib/; e o modelo, que nunca escreve por
// cima do ficheiro do utilizador.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/dados_desenho.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('dados_desenho_'));
  tearDown(() => dir.deleteSync(recursive: true));

  void escreve(String rel, String text) => File(p.join(dir.path, rel))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  const bom = '''
import 'package:flutter/widgets.dart';
import 'package:app/modelos.dart';

Widget envolver(Widget app) => app;

final amostras = <String, Object? Function()>{
  'Produto': () => const Produto(nome: 'Exemplo'),
  'FormDetalhe.produto': () => const Produto(nome: 'Outro'),
};
''';

  group('leitura', () {
    test('sem o ficheiro: não existe, sem problemas (o IDE fica como hoje)', () {
      final d = readDesignData(dir.path);
      expect(d.exists, isFalse);
      expect(d.problems, isEmpty);
      expect(d.sampleKeys, isEmpty);
    });

    test('um ficheiro bom: o envolver e as chaves das amostras, pela ordem', () {
      escreve(designDataFile, bom);
      final d = readDesignData(dir.path);
      expect(d.exists, isTrue);
      expect(d.problems, isEmpty);
      expect(d.hasEnvolver, isTrue);
      expect(d.sampleKeys, ['Produto', 'FormDetalhe.produto']);
    });

    test('um ficheiro que não compila dá um aviso, e não rebenta', () {
      escreve(designDataFile, 'final amostras = <String, Object? Function()>{ \'X\': () => ;');
      final d = readDesignData(dir.path);
      expect(d.exists, isTrue);
      expect(d.problems, isNotEmpty);
    });

    test('sem envolver nem amostras: avisos, e conta como vazio', () {
      escreve(designDataFile, '// nada');
      final d = readDesignData(dir.path);
      expect(d.hasEnvolver, isFalse);
      expect(d.problems, [contains('envolver'), contains('amostras')]);
    });

    test('uma chave para um formulário que o projeto não tem é aviso', () {
      escreve(designDataFile, bom);
      final d = readDesignData(dir.path);
      expect(designDataWarnings(d, ['FormLista']), [contains('FormDetalhe')]);
      expect(designDataWarnings(d, ['FormDetalhe']), isEmpty);
    });
  });

  test('os parâmetros de um formulário: os campos late sem valor da classe dele', () {
    const unit = '''
class TFormDetalhe extends TFormDetalheBase {
  late Produto produto;
  late final int indice;
  late List<Produto>? outros;
  late String titulo = 'já tem valor';
  final int naoLate = 1;
  static late String global;
}
''';
    expect(formParameters(unit, 'FormDetalhe'), [
      (name: 'produto', type: 'Produto'),
      (name: 'indice', type: 'int'),
      (name: 'outros', type: 'List<Produto>?'),
    ]);
  });

  test('uma chave que não é um texto simples dá um aviso, em vez de se perder', () {
    escreve(designDataFile, '''
import 'package:flutter/widgets.dart';
const k = 'Produto';
Widget envolver(Widget app) => app;
final amostras = <String, Object? Function()>{k: () => 1, 'Outro': () => 2};
''');
    final d = readDesignData(dir.path);
    expect(d.sampleKeys, ['Outro']);
    expect(d.problems, [contains('não é um texto simples')]);
  });

  group('pré-visualização', () {
    test('nomes que iriam para o código gerado têm de ser identificadores', () {
      const d = DesignData(exists: true, hasEnvolver: true);
      expect(() => generateDesignPreview(package: "a';x", form: 'F', params: const [], data: d), throwsArgumentError);
      expect(() => generateDesignPreview(package: 'app', form: '../F', params: const [], data: d), throwsArgumentError);
      expect(
        () => generateDesignPreview(package: 'app', form: 'F', params: const [(name: 'a b', type: 'int')], data: d),
        throwsArgumentError,
      );
    });

    test('um tipo com quebra de linha fica num comentário de uma linha só', () {
      const d = DesignData(exists: true, hasEnvolver: true);
      final code = generateDesignPreview(
        package: 'app',
        form: 'F',
        params: const [(name: 'x', type: 'Foo<\nevil()>')],
        data: d,
      );
      expect(code, contains('// sem amostra: x (Foo< evil()>)'));
      expect(code, isNot(contains('\nevil()')));
    });

    test('o writeDesignPreview escreve no .dart_tool, por cima de uma pré-visualização antiga', () {
      final path = writeDesignPreview(dir.path, '// um');
      expect(path, designPreviewPath(dir.path));
      expect(writeDesignPreview(dir.path, '// dois'), path);
      expect(File(path!).readAsStringSync(), '// dois');
      expect(Directory(p.join(dir.path, 'lib')).existsSync(), isFalse);
    });

    test('fica fora do lib/, numa pasta que o git e a build ignoram', () {
      final path = designPreviewPath(dir.path);
      expect(p.isWithin(p.join(dir.path, '.dart_tool'), path), isTrue);
      expect(p.isWithin(p.join(dir.path, 'lib'), path), isFalse);
    });

    test('o main abre um formulário com o envolver e as amostras (o parâmetro ganha ao tipo)', () {
      escreve(designDataFile, bom);
      final d = readDesignData(dir.path);
      final code = generateDesignPreview(
        package: 'app',
        form: 'FormDetalhe',
        params: const [
          (name: 'produto', type: 'Produto'),
          (name: 'outro', type: 'Produto'),
          (name: 'nota', type: 'String?'),
          (name: 'indice', type: 'int'),
        ],
        data: d,
      );
      expect(code, contains("import 'package:app/forms/form_detalhe.dart';"));
      expect(code, contains("import '../../dartrad_design/dados.dart' as dados;"));
      expect(code, contains("form.produto = _amostra('FormDetalhe.produto');"));
      expect(code, contains("form.outro = _amostra('Produto');"));
      expect(code, contains('form.nota = null;'), reason: 'um anulável sem amostra fica null');
      expect(code, contains('// sem amostra: indice (int)'), reason: 'o que falta diz-se, não se cala');
      expect(code, contains('runApp(dados.envolver(RadApp('));
      expect(designPreviewMissing(form: 'FormDetalhe', params: const [(name: 'indice', type: 'int')], data: d),
          ['indice (int)']);
    });
  });

  group('a app nunca vê o dartrad_design', () {
    test('o detetor encontra um import do dartrad_design no lib/', () {
      escreve('lib/main.dart', "import 'package:flutter/material.dart';\n");
      escreve('lib/forms/form1.dart', "import '../../dartrad_design/dados.dart';\n");
      expect(designDataLeaks(dir.path), [p.join('lib', 'forms', 'form1.dart')]);
    });

    test('não se contorna: comentário no meio, aspas duplas, package: do próprio pacote, export, URI montado', () {
      escreve('lib/a.dart', "import /* x */ \"../dartrad_design/dados.dart\";\n");
      escreve('lib/b.dart', "export 'package:app/../dartrad_design/dados.dart';\n");
      escreve('lib/c.dart', "import 'package:app/forms/form1.dart';\nimport 'dart:io';\n");
      escreve('lib/d.dart', "import '\${x}/dados.dart';\nconst x = 'dartrad_design';\n");
      escreve('lib/e.dart', "// import '../dartrad_design/dados.dart';\nimport 'package:flutter/widgets.dart';\n");
      expect(designDataLeaks(dir.path, package: 'app'), [
        p.join('lib', 'a.dart'),
        p.join('lib', 'b.dart'),
        p.join('lib', 'd.dart'),
      ], reason: 'o c importa coisas do lib/ e o e só tem um comentário');
    });

    test('o código que o DartRAD gera nunca o importa', () {
      final proj = RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1');
      for (final code in [generateMain(proj), initialUserUnit('Form1'), generateFormBase(newFormModel('Form1'))]) {
        expect(code, isNot(contains(designDataDir)));
      }
    });
  });

  group('confiança por projeto (antes de correr o dados.dart)', () {
    late Directory perfil;
    late String store;
    setUp(() {
      perfil = Directory.systemTemp.createTempSync('perfil_');
      store = p.join(perfil.path, 'confianca.json');
    });
    tearDown(() => perfil.deleteSync(recursive: true));

    test('sem confiança dada: não confia; depois de a dar: confia', () {
      escreve(designDataFile, bom);
      expect(trustedDesignData(dir.path, store: store), isFalse);
      expect(trustDesignData(dir.path, store: store), isTrue);
      expect(trustedDesignData(dir.path, store: store), isTrue);
      expect(File(store).existsSync(), isTrue, reason: 'guardada no perfil, fora do projeto');
    });

    test('esquecer: tira só este projeto, por cima de um .tmp velho, sem deixar .tmp', () {
      escreve(designDataFile, bom);
      trustDesignData(dir.path, store: store);
      File('$store.tmp').writeAsStringSync('velho');
      expect(forgetDesignDataTrust(dir.path, store: store), isTrue);
      expect(trustedDesignData(dir.path, store: store), isFalse);
      expect(File('$store.tmp').existsSync(), isFalse);
      expect(File(store).readAsStringSync().trim(), '{}');
      expect(forgetDesignDataTrust(dir.path, store: store), isFalse);
    });

    test('o dados.dart mudou (hash novo): pede outra vez', () {
      escreve(designDataFile, bom);
      trustDesignData(dir.path, store: store);
      escreve(designDataFile, '$bom\n// mudou');
      expect(trustedDesignData(dir.path, store: store), isFalse);
      trustDesignData(dir.path, store: store);
      expect(trustedDesignData(dir.path, store: store), isTrue);
    });

    test('o pubspec_overrides.yaml (que o pub lê ao lado do pubspec): criar, mudar ou apagar tira a confiança',
        () {
      escreve(designDataFile, bom);
      escreve('pubspec.yaml', 'name: x\n');
      trustDesignData(dir.path, store: store);
      expect(trustedDesignData(dir.path, store: store), isTrue);
      // Criar: um colaborador ou um pull muda as dependências sem tocar no pubspec nem no lock.
      escreve('pubspec_overrides.yaml', 'dependency_overrides:\n  x:\n    path: ./outro\n');
      expect(trustedDesignData(dir.path, store: store), isFalse, reason: 'criado');
      trustDesignData(dir.path, store: store);
      expect(trustedDesignData(dir.path, store: store), isTrue);
      // Mudar.
      escreve('pubspec_overrides.yaml', 'dependency_overrides:\n  x:\n    path: ./mais_outro\n');
      expect(trustedDesignData(dir.path, store: store), isFalse, reason: 'mudado');
      trustDesignData(dir.path, store: store);
      // Apagar: a ausência também conta (volta ao hash de sem ele, que não é o confiado agora).
      File(p.join(dir.path, 'pubspec_overrides.yaml')).deleteSync();
      expect(trustedDesignData(dir.path, store: store), isFalse, reason: 'apagado');
    });

    test('um pubspec_overrides.yaml que é uma ligação: não serve (sem hash, sem confiança)', () {
      escreve(designDataFile, bom);
      final fora = Directory.systemTemp.createTempSync('fora_');
      addTearDown(() => fora.deleteSync(recursive: true));
      final alvo = File(p.join(fora.path, 'o.yaml'))..writeAsStringSync('x');
      try {
        Link(p.join(dir.path, 'pubspec_overrides.yaml')).createSync(alvo.path);
      } on FileSystemException {
        markTestSkipped('sem permissão para criar ligações a ficheiros neste Windows');
        return;
      }
      expect(designTrustHash(dir.path), isNull);
      expect(trustDesignData(dir.path, store: store), isFalse);
    });

    test('um projeto sem pubspec_overrides.yaml fica com o mesmo hash de antes (a confiança dada mantém-se)', () {
      escreve(designDataFile, '// dados de desenho fixos\n');
      escreve('pubspec.yaml', 'name: x\n');
      escreve('pubspec.lock', 'packages: {}\n');
      // O valor que o código de antes desta correção (10c9678) dá para estes três ficheiros: é o que
      // está guardado nas confianças já dadas.
      expect(designTrustHash(dir.path), '602afa59ee3946d8b695d6f1ecef2e2d1286a963bb594a79cb7e0f7a2d0eb2c4');
    });

    group('workspace do pub (resolution: workspace)', () {
      // dir/raiz é a raiz do workspace (pubspec com `workspace:`); dir/raiz/app é o projeto.
      late String app;
      void raiz(String rel, String text) => escreve(p.join('raiz', rel), text);
      setUp(() {
        app = p.join(dir.path, 'raiz', 'app');
        raiz(p.join('app', designDataFile), '// dados de desenho fixos\n');
        raiz(p.join('app', 'pubspec.yaml'), 'name: app\nresolution: workspace\n');
        raiz('pubspec.yaml', 'name: raiz\nworkspace:\n  - app\n');
        raiz('pubspec.lock', 'packages: {}\n');
      });

      test('mudar o pubspec, o lock ou o pubspec_overrides da raiz tira a confiança', () {
        trustDesignData(app, store: store);
        expect(trustedDesignData(app, store: store), isTrue);
        raiz('pubspec.yaml', 'name: raiz\nworkspace:\n  - app\ndependency_overrides:\n  x: any\n');
        expect(trustedDesignData(app, store: store), isFalse, reason: 'o pubspec da raiz');
        trustDesignData(app, store: store);
        raiz('pubspec_overrides.yaml', 'dependency_overrides:\n  x:\n    path: ./outro\n');
        expect(trustedDesignData(app, store: store), isFalse, reason: 'o pubspec_overrides da raiz, criado');
        trustDesignData(app, store: store);
        raiz('pubspec.lock', 'packages: {x: {}}\n');
        expect(trustedDesignData(app, store: store), isFalse, reason: 'o lock da raiz');
      });

      test('a raiz é a primeira pasta acima com `workspace:`, saltando os pubspec sem ele', () {
        raiz(p.join('meio', 'pubspec.yaml'), 'name: meio\n');
        final fundo = p.join(dir.path, 'raiz', 'meio', 'app2');
        escreve(p.join('raiz', 'meio', 'app2', designDataFile), '// x\n');
        escreve(p.join('raiz', 'meio', 'app2', 'pubspec.yaml'), 'name: app2\nresolution: workspace\n');
        final antes = designTrustHash(fundo);
        expect(antes, isNotNull);
        raiz('pubspec.yaml', 'name: raiz\nworkspace:\n  - meio/app2\n');
        expect(designTrustHash(fundo), isNot(antes), reason: 'a raiz de cima conta');
      });

      test('com resolution: workspace e sem raiz acima: sem confiança', () {
        File(p.join(dir.path, 'raiz', 'pubspec.yaml')).writeAsStringSync('name: raiz\n');
        expect(designTrustHash(app), isNull);
        expect(trustDesignData(app, store: store), isFalse);
      });

      test('um pubspec da raiz que é uma ligação: sem confiança', () {
        final fora = Directory.systemTemp.createTempSync('fora_');
        addTearDown(() => fora.deleteSync(recursive: true));
        final alvo = File(p.join(fora.path, 'o.yaml'))..writeAsStringSync('x');
        try {
          Link(p.join(dir.path, 'raiz', 'pubspec_overrides.yaml')).createSync(alvo.path);
        } on FileSystemException {
          markTestSkipped('sem permissão para criar ligações a ficheiros neste Windows');
          return;
        }
        expect(designTrustHash(app), isNull);
      });

      test('sem resolution: workspace, a raiz de cima não conta (o hash de hoje)', () {
        raiz(p.join('app', 'pubspec.yaml'), 'name: x\n');
        raiz(p.join('app', 'pubspec.lock'), 'packages: {}\n');
        expect(designTrustHash(app), '602afa59ee3946d8b695d6f1ecef2e2d1286a963bb594a79cb7e0f7a2d0eb2c4');
      });

      test('o resolution só conta como chave de topo (não dentro de outra, nem num comentário)', () {
        for (final pub in ['name: x\n# resolution: workspace\n', 'name: x\nenvironment:\n  resolution: workspace\n']) {
          raiz(p.join('app', 'pubspec.yaml'), pub);
          raiz('pubspec.yaml', 'name: raiz\nworkspace:\n  - app\n');
          final comRaiz = designTrustHash(app);
          expect(comRaiz, isNotNull, reason: pub);
          raiz('pubspec.yaml', 'name: raiz2\nworkspace:\n  - app\n');
          expect(designTrustHash(app), comRaiz, reason: 'a raiz não entrou: $pub');
        }
      });

      test('as outras formas do YAML: a chave entre aspas, o estilo flow e o BOM também contam', () {
        for (final pub in [
          'name: app\n"resolution": workspace\n',
          '{name: app, resolution: workspace}\n',
          '﻿name: app\nresolution: workspace\n',
          'name: app\r\nresolution: workspace # o pub do workspace\r\n',
        ]) {
          raiz(p.join('app', 'pubspec.yaml'), pub);
          raiz('pubspec.yaml', 'name: raiz\nworkspace:\n  - app\n');
          final antes = designTrustHash(app);
          raiz('pubspec.yaml', 'name: raiz\nworkspace:\n  - app\n# mudou\n');
          expect(designTrustHash(app), isNot(antes), reason: 'a raiz conta: ${pub.trim()}');
        }
        // E a raiz com a chave entre aspas.
        raiz(p.join('app', 'pubspec.yaml'), 'name: app\nresolution: workspace\n');
        raiz('pubspec.yaml', 'name: raiz\n"workspace": [app]\n');
        expect(designTrustHash(app), isNotNull);
      });

      test('bytes que não são UTF-8 num pubspec não rebentam (nem no do projeto, nem num de cima)', () {
        File(p.join(app, 'pubspec.yaml')).writeAsBytesSync([...'name: x\n'.codeUnits, 0xFF, 0xFE, 10]);
        expect(() => designTrustHash(app), returnsNormally);
        expect(designTrustHash(app), isNotNull, reason: 'sem resolution: workspace, o hash de sempre');
        raiz(p.join('app', 'pubspec.yaml'), 'name: app\nresolution: workspace\n');
        File(p.join(dir.path, 'raiz', 'pubspec.yaml')).writeAsBytesSync([...'workspace:\n  - app\n'.codeUnits, 0xC3, 10]);
        expect(() => designTrustHash(app), returnsNormally);
      });
    });

    test('a confiança é do projeto: outro projeto com o mesmo dados.dart não conta', () {
      escreve(designDataFile, bom);
      trustDesignData(dir.path, store: store);
      final outro = Directory.systemTemp.createTempSync('outro_');
      addTearDown(() => outro.deleteSync(recursive: true));
      File(p.join(outro.path, designDataFile))
        ..createSync(recursive: true)
        ..writeAsStringSync(bom);
      expect(trustedDesignData(outro.path, store: store), isFalse);
    });

    test('sem o dados.dart, ou com a confiança guardada dentro do projeto: não conta', () {
      expect(trustDesignData(dir.path, store: store), isFalse, reason: 'não há ficheiro');
      escreve(designDataFile, bom);
      final dentro = p.join(dir.path, 'confianca.json');
      expect(trustDesignData(dir.path, store: dentro), isFalse, reason: 'a confiança não pode viver no projeto');
      expect(File(dentro).existsSync(), isFalse);
      expect(trustedDesignData(dir.path, store: dentro), isFalse);
    });

    test('um ficheiro de confiança estragado não rebenta: conta como sem confiança', () {
      escreve(designDataFile, bom);
      File(store).writeAsStringSync('{ isto não é json');
      expect(trustedDesignData(dir.path, store: store), isFalse);
      expect(trustDesignData(dir.path, store: store), isTrue);
      expect(trustedDesignData(dir.path, store: store), isTrue);
    });

    test('o sítio de omissão fica no perfil do utilizador', () {
      expect(designTrustStorePath(), contains('DartRAD'));
    });
  });

  group('o modelo do ficheiro', () {
    test('só amostras neutras: nada de URLs, chaves ou tokens', () {
      final t = designDataTemplate();
      expect(t, contains('Widget envolver(Widget app)'));
      expect(t, contains('final amostras = <String, Object? Function()>{'));
      expect(t.toLowerCase(), isNot(contains('http')));
      expect(t.toLowerCase(), isNot(contains('token')));
    });

    test('escreve-se só quando não existe: nunca por cima das edições do utilizador', () {
      expect(writeDesignDataTemplate(dir.path), isTrue);
      final f = File(p.join(dir.path, designDataFile));
      f.writeAsStringSync('// editado pelo utilizador');
      expect(writeDesignDataTemplate(dir.path), isFalse);
      expect(f.readAsStringSync(), '// editado pelo utilizador');
      final d = readDesignData(dir.path);
      expect(d.exists, isTrue);
    });
  });
}
