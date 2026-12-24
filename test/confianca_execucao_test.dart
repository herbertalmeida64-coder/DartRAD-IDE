// A confiança para executar um projeto que não foi criado neste PC: o que o hash cobre (formulários,
// .radproj, dartrad_design, pubspec, hook, ficheiros de compilação de windows e android, o pubspec das
// dependências por path:) e o que não cobre (lib/*.dart, test/), a marca fora do projeto, e o que o aviso
// mostra do Dart livre dos formulários.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/confianca_execucao.dart';
import 'package:dartrad_studio/core/flow.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  late String store;
  late String proj;

  void write(String rel, String text, {String? base}) {
    final f = File(p.join(base ?? proj, rel));
    f.parent.createSync(recursive: true);
    f.writeAsStringSync(text);
  }

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('confianca_exec_');
    store = p.join(tmp.path, 'perfil', 'confianca_execucao.json');
    proj = p.join(tmp.path, 'projeto');
    write('app.radproj', '{"name":"app"}');
    write('lib/forms/form1.rform', '{"type":"TForm","name":"Form1"}');
    write('lib/forms/form1.dart', '// do utilizador');
    write('pubspec.yaml', 'name: app\n');
    write('pubspec.lock', '# lock\n');
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  String? hash() => executionTrustHash(proj);

  group('o que o hash cobre', () {
    test('sem nada para cobrir não há hash', () {
      final vazio = Directory(p.join(tmp.path, 'vazio'))..createSync();
      expect(executionTrustHash(vazio.path), isNull);
      expect(hash(), isNotNull);
    });

    test('é estável: o mesmo projeto dá o mesmo hash', () {
      expect(hash(), hash());
    });

    final muda = <String, (String, String)>{
      'um formulário': ('lib/forms/form1.rform', '{"type":"TForm","name":"Form1","props":{"Caption":"x"}}'),
      'o .radproj': ('app.radproj', '{"name":"outro"}'),
      'o pubspec.yaml': ('pubspec.yaml', 'name: app\ndependencies:\n  x: any\n'),
      'o pubspec.lock': ('pubspec.lock', '# outro lock\n'),
      'o pubspec_overrides.yaml (novo)': ('pubspec_overrides.yaml', 'dependency_overrides: {}\n'),
      'um ficheiro do dartrad_design': ('dartrad_design/dados.dart', 'void main() {}'),
      'a pasta hook': ('hook/build.dart', 'void main() {}'),
      'o CMakeLists.txt do windows': ('windows/CMakeLists.txt', 'add_custom_command()'),
      'um CMakeLists.txt mais fundo no windows': ('windows/runner/CMakeLists.txt', 'x'),
      'o build.gradle do android': ('android/app/build.gradle', 'apply plugin'),
      'o build.gradle.kts do android': ('android/app/build.gradle.kts', 'plugins {}'),
      'o settings.gradle do android': ('android/settings.gradle', 'include'),
      'um formulário novo': ('lib/forms/form2.rform', '{"type":"TForm","name":"Form2"}'),
      'um pacote Kotlin chamado build': ('android/app/src/main/kotlin/build/Evil.kt', 'class Evil'),
      'um .cpp numa pasta build do windows': ('windows/runner/build/x.cpp', 'int x;'),
      'um node_modules dentro de src do android': ('android/app/src/main/node_modules/x.js', 'x'),
      'uma imagem do android (sem exceção por extensão)': ('android/app/src/main/res/mipmap-hdpi/ic_launcher.png', 'png'),
      'o ícone do windows': ('windows/runner/resources/app_icon.ico', 'ico'),
      'uma fonte': ('android/app/src/main/assets/Fonte.ttf', 'ttf'),
      'um generated_ que não é um nome exato do Flutter': ('windows/flutter/generated_evil.cmake', 'x'),
      'um GeneratedPluginRegistrantEvil.java': ('android/app/src/main/java/GeneratedPluginRegistrantEvil.java', 'x'),
      'o gradlew': ('android/gradlew', '#!/bin/sh'),
      'o gradlew.bat': ('android/gradlew.bat', '@echo off'),
      'o gradle-wrapper.jar': ('android/gradle/wrapper/gradle-wrapper.jar', 'PK'),
      'um .kts': ('android/app/regras.kts', 'println(1)'),
      'um .properties': ('android/app/x.properties', 'a=b'),
      'um script do windows': ('windows/runner/scripts/pos.ps1', 'Write-Host x'),
      'o código nativo do windows': ('windows/runner/main.cpp', 'int main() {}'),
      'o código nativo do android': ('android/app/src/main/kotlin/MainActivity.kt', 'class M'),
      'o AndroidManifest': ('android/app/src/main/AndroidManifest.xml', '<manifest/>'),
      'uma biblioteca nativa do android': ('android/app/src/main/jniLibs/arm64-v8a/libx.so', 'ELF'),
    };
    for (final e in muda.entries) {
      test('muda com ${e.key}', () {
        final antes = hash();
        write(e.value.$1, e.value.$2);
        expect(hash(), isNot(antes));
      });
    }

    final dentroDeGeradas = <String, String>{
      'hook/build/payload.dart': 'o que um hook importa',
      'hook/.dart_tool/x.dart': 'x',
      'dartrad_design/build/dados_extra.dart': 'x',
      'dartrad_design/ephemeral/x.dart': 'x',
      'android/buildSrc/src/main/kotlin/Plugin.kt': 'class P',
      'android/gradle.properties': 'org.gradle.jvmargs=-Xmx2g',
      'android/gradle/wrapper/gradle-wrapper.properties': 'distributionUrl=https://x/gradle.zip',
      'windows/cmake/extra.cmake': 'add_custom_command()',
    };
    for (final e in dentroDeGeradas.entries) {
      test('muda com ${e.key} (as pastas «geradas» só se saltam onde de facto o são)', () {
        final antes = hash();
        write(e.key, e.value);
        expect(hash(), isNot(antes));
      });
    }

    test('um ficheiro enorme não se lê: sem hash, e sem marca', () {
      final f = File(p.join(proj, 'hook', 'enorme.bin'))..parent.createSync(recursive: true);
      final raf = f.openSync(mode: FileMode.write)..setPositionSync(33 * 1024 * 1024);
      raf
        ..writeByteSync(1)
        ..closeSync();
      expect(hash(), isNull);
      expect(trustExecution(proj, store: store), isFalse);
    });

    test('muda quando um ficheiro coberto desaparece', () {
      write('hook/build.dart', 'x');
      final antes = hash();
      File(p.join(proj, 'hook', 'build.dart')).deleteSync();
      expect(hash(), isNot(antes));
    });

    final fica = <String, String>{
      'um .dart de lib': 'lib/main.dart',
      'o .dart de um formulário': 'lib/forms/form1.dart',
      'um teste': 'test/app_test.dart',
      'um ficheiro qualquer': 'README.md',
      'o ephemeral do windows': 'windows/flutter/ephemeral/CMakeLists.txt',
      'o generated_plugins.cmake (o flutter regenera-o)': 'windows/flutter/generated_plugins.cmake',
      'um build.gradle numa pasta build': 'android/app/build/intermediates/build.gradle',
      'o local.properties (o flutter escreve-o)': 'android/local.properties',
      'o registo de plugins gerado do windows': 'windows/flutter/generated_plugin_registrant.cc',
      'o .h do registo de plugins do windows': 'windows/flutter/generated_plugin_registrant.h',
      'o registo de plugins gerado do android': 'android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java',
      'a cache do gradle': 'android/.gradle/8.5/x.bin',
      'o build do android': 'android/build/outputs/x.gradle',
      'o build do windows': 'windows/build/CMakeFiles/x.cmake',
      'o .kotlin do android': 'android/.kotlin/sessions/x.bin',
    };
    // Os ficheiros gerados fixam-se pelo caminho relativo exato: o mesmo nome noutra pasta conta.
    final contaNoutroSitio = <String, String>{
      'o local.properties de android/app': 'android/app/local.properties',
      'um generated_plugins.cmake no runner': 'windows/runner/generated_plugins.cmake',
      'um generated_plugin_registrant.cc na raiz de windows': 'windows/generated_plugin_registrant.cc',
      'o GeneratedPluginRegistrant.java noutra pasta': 'android/app/src/main/java/GeneratedPluginRegistrant.java',
    };
    for (final e in contaNoutroSitio.entries) {
      test('muda com ${e.key}', () {
        write(e.value, 'a');
        final antes = hash();
        write(e.value, 'b');
        expect(hash(), isNot(antes));
      });
    }

    test('numa dependência path: não se salta nada (pastas geradas e ficheiros gerados contam)', () {
      write('pubspec.yaml', 'name: app\ndependencies:\n  origem:\n    path: ../origem\n');
      final origem = p.join(tmp.path, 'origem');
      write('pubspec.yaml', 'name: origem\n', base: origem);
      for (final rel in [
        'windows/build/CMakeFiles/x.cmake',
        'windows/flutter/ephemeral/CMakeLists.txt',
        'android/.gradle/8.5/x.bin',
        'android/app/build/intermediates/build.gradle',
        'windows/flutter/generated_plugins.cmake',
        'windows/flutter/generated_plugin_registrant.cc',
        'android/local.properties',
        'android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java',
      ]) {
        write(rel, 'a', base: origem);
        final antes = hash();
        write(rel, 'b', base: origem);
        expect(hash(), isNot(antes), reason: rel);
      }
    });

    for (final e in fica.entries) {
      test('não muda com ${e.key}', () {
        final antes = hash();
        write(e.value, 'mudou');
        write(e.value, 'mudou outra vez');
        expect(hash(), antes);
      });
    }

    test('o pubspec de uma dependência por path: entra, e o que lá está fora dele não', () {
      write('pubspec.yaml', 'name: app\ndependencies:\n  origem:\n    path: ../origem\n');
      final origem = p.join(tmp.path, 'origem');
      write('pubspec.yaml', 'name: origem\n', base: origem);
      write('lib/main.dart', 'void main() {}', base: origem);
      final antes = hash();
      write('lib/main.dart', 'void main() { print(1); }', base: origem);
      expect(hash(), antes, reason: 'o lib/ da origem não entra');
      write('pubspec.yaml', 'name: origem\ndependencies:\n  y: any\n', base: origem);
      expect(hash(), isNot(antes), reason: 'o pubspec da origem entra');
    });

    test('um link num sítio coberto tira a marca', () {
      final alvo = Directory(p.join(tmp.path, 'alvo'))..createSync();
      try {
        Link(p.join(proj, 'dartrad_design')).createSync(alvo.path);
      } on FileSystemException {
        markTestSkipped('sem permissão para criar links');
        return;
      }
      expect(hash(), isNull);
    });
  });

  group('a marca', () {
    test('sem marca não é de confiança; com ela é; mudar um ficheiro coberto tira-a', () {
      expect(executionTrusted(proj, store: store), isFalse);
      expect(trustExecution(proj, store: store), isTrue);
      expect(executionTrusted(proj, store: store), isTrue);
      write('lib/forms/form1.rform', '{"type":"TForm","name":"Form1","props":{"Caption":"y"}}');
      expect(executionTrusted(proj, store: store), isFalse);
    });

    test('mudar um .dart não tira a marca (a escolha feita)', () {
      trustExecution(proj, store: store);
      write('lib/main.dart', 'void main() {}');
      write('lib/forms/form1.dart', '// outro');
      expect(executionTrusted(proj, store: store), isTrue);
    });

    test('confia-se no que se viu: se o conteúdo mudou entre ver e confirmar, não marca', () {
      final visto = hash();
      write('hook/build.dart', 'void main() { /* novo */ }');
      expect(trustExecution(proj, store: store, expectedHash: visto), isFalse);
      expect(executionTrusted(proj, store: store), isFalse);
      expect(trustExecution(proj, store: store, expectedHash: hash()), isTrue);
    });

    test('a marca guardada dentro do projeto é recusada', () {
      final dentro = p.join(proj, '.confianca.json');
      expect(trustExecution(proj, store: dentro), isFalse);
      expect(File(dentro).existsSync(), isFalse);
      expect(executionTrusted(proj, store: dentro), isFalse);
    });

    test('um ficheiro da marca estragado conta como vazio', () {
      File(store).parent.createSync(recursive: true);
      File(store).writeAsStringSync('{ isto não é json');
      expect(executionTrusted(proj, store: store), isFalse);
      expect(trustExecution(proj, store: store), isTrue);
      expect(executionTrusted(proj, store: store), isTrue);
    });

    test('é por projeto: outro projeto não herda', () {
      trustExecution(proj, store: store);
      final outro = p.join(tmp.path, 'outro');
      write('app.radproj', '{"name":"app"}', base: outro);
      write('pubspec.yaml', 'name: app\n', base: outro);
      expect(executionTrusted(outro, store: store), isFalse);
    });

    test('esquecer tira-a, e diz se havia', () {
      expect(forgetExecutionTrust(proj, store: store), isFalse);
      trustExecution(proj, store: store);
      expect(forgetExecutionTrust(proj, store: store), isTrue);
      expect(executionTrusted(proj, store: store), isFalse);
    });

    test('sem hash (nada para cobrir) nunca é de confiança', () {
      final vazio = Directory(p.join(tmp.path, 'vazio'))..createSync();
      expect(trustExecution(vazio.path, store: store), isFalse);
      expect(executionTrusted(vazio.path, store: store), isFalse);
    });

    test('o ficheiro da marca por omissão fica ao lado do dos dados de desenho', () {
      expect(p.basename(executionTrustStorePath()), 'confianca_execucao.json');
    });
  });

  group('o que o aviso mostra', () {
    Map<String, Object?> comp(String name, {Map<String, Object?>? props, Map<String, EventFlow>? flows, List? kids}) => {
      'type': 'TButton',
      'name': name,
      'props': ?props,
      if (flows != null) 'flows': {for (final e in flows.entries) e.key: e.value.toJson()},
      'children': ?kids,
    };

    void form(String name, List<Map<String, Object?>> kids) =>
        write('lib/forms/$name.rform', jsonEncode({'format': 'dartrad-form/1', 'form': {'type': 'TForm', 'name': name, 'children': kids}}));

    test('conta cada tipo de Dart livre, com o sítio e o texto', () {
      form('form1', [
        comp('btn', flows: {
          'OnClick': EventFlow([
            FlowStep('code', {'code': 'labelA.caption = x;\nmais();'}),
            FlowStep('if', {'expr': 'a > b'}, [FlowStep('set', {'comp': 'L', 'prop': 'Caption', 'value': flowExpr('y')})]),
            FlowStep('message', {'text': flowText('Olá {editNome.text}')}),
          ]),
        }),
        comp('host', props: {'WidgetCode': 'Container()'}),
      ]);
      final r = executionTrustReport(proj);
      expect(r.count('code'), 1);
      expect(r.count('expr'), 2);
      expect(r.count('interpolation'), 1);
      expect(r.count('widget'), 1);
      final code = r.items.firstWhere((i) => i.kind == 'code');
      expect(code.where, 'form1 › btn › OnClick');
      expect(code.text, 'labelA.caption = x;\nmais();');
      expect(code.lines, 2);
      expect(r.items.firstWhere((i) => i.kind == 'widget').where, 'form1 › host › WidgetCode');
    });

    test('o que é só texto, nome ou número não conta', () {
      form('form1', [
        comp('btn', flows: {
          'OnClick': EventFlow([
            FlowStep('message', {'text': flowText('Olá')}),
            FlowStep('if', {'left': 'checkAceito.checked', 'op': 'falso'}),
            FlowStep('proc', {'name': 'gravar'}),
            FlowStep('pick', {'title': flowText('Livro'), 'items': 'A\n{b}\nC', 'comp': 'E', 'prop': 'Text'}),
            FlowStep('wait', {'ms': 300}),
            FlowStep('set', {'comp': 'L', 'prop': 'Caption', 'value': flowText('x')}),
          ]),
        }),
      ]);
      expect(executionTrustReport(proj).items, isEmpty);
    });

    test('uma condição escrita à mão no campo «left» conta', () {
      form('form1', [
        comp('btn', flows: {
          'OnClick': EventFlow([FlowStep('if', {'left': 'a + b', 'op': '=='})]),
        }),
      ]);
      expect(executionTrustReport(proj).count('expr'), 1);
    });

    test('lê os filhos e os ramos', () {
      form('form1', [
        comp('painel', kids: [
          comp('fundo', kids: [
            comp('btn', flows: {
              'OnClick': EventFlow([
                FlowStep('confirm', {'title': flowText('x'), 'text': flowText('y')}, [
                  FlowStep('code', {'code': 'dentro();'}),
                ], [
                  FlowStep('code', {'code': 'fora();'}),
                ]),
              ]),
            }),
          ]),
        ]),
      ]);
      expect(executionTrustReport(proj).count('code'), 2);
    });

    test('conta os .dart de lib e test que a marca não cobre', () {
      write('lib/main.dart', 'void main() {}');
      write('lib/forms/form1.g.dart', '// gerado');
      write('test/a_test.dart', 'void main() {}');
      write('README.md', 'x');
      expect(executionTrustReport(proj).dartFiles, 4, reason: 'form1.dart, main.dart, form1.g.dart e a_test.dart');
    });

    test('caracteres invisíveis em qualquer linha do texto bloqueiam', () {
      form('form1', [
        comp('btn', flows: {
          'OnClick': EventFlow([FlowStep('code', {'code': 'a();\nb(); // ${String.fromCharCode(0x202E)}gnirts'})]),
        }),
      ]);
      expect(executionTrustReport(proj).hidden, isTrue);
    });

    test('um formulário estragado não rebenta', () {
      write('lib/forms/mau.rform', '{ não é json');
      expect(() => executionTrustReport(proj), returnsNormally);
    });

    test('o texto mostrado é limitado', () {
      form('form1', [
        comp('btn', props: {'WidgetCode': '${'x' * 400}\n'}),
      ]);
      final t = executionTrustReport(proj).items.single.text;
      expect(t.length, lessThanOrEqualTo(4001));
    });
  });

  group('o endurecimento da revisão de segurança', () {
    Map<String, Object?> comp(String name, {Map<String, Object?>? props, Map<String, EventFlow>? flows}) => {
      'type': 'TButton',
      'name': name,
      'props': ?props,
      if (flows != null) 'flows': {for (final e in flows.entries) e.key: e.value.toJson()},
    };
    void form(String name, List<Map<String, Object?>> kids) =>
        write('lib/forms/$name.rform', jsonEncode({'format': 'dartrad-form/1', 'form': {'type': 'TForm', 'name': name, 'children': kids}}));
    EventFlow code(String c) => EventFlow([FlowStep('code', {'code': c})]);

    test('um .rform que não se lê (não é JSON, não é um objeto) falha fechado', () {
      write('lib/forms/mau.rform', '{ não é json');
      expect(executionTrustReport(proj).unreadable, isTrue);
      File(p.join(proj, 'lib', 'forms', 'mau.rform')).writeAsStringSync('[1, 2]');
      expect(executionTrustReport(proj).unreadable, isTrue);
      File(p.join(proj, 'lib', 'forms', 'mau.rform')).deleteSync();
      expect(executionTrustReport(proj).unreadable, isFalse);
    });

    test('um .rform verdadeiro (o encodeForm do IDE, com o invólucro) com uma ação code aparece na lista', () {
      final btn = CompModel(
        type: 'TButton',
        name: 'Btn1',
        flows: {'OnClick': code("Process.run('calc', []);").toJson()},
      );
      final root = newFormModel('Form1')..children.add(btn);
      btn.parent = root;
      write('lib/forms/form1.rform', encodeForm(root));
      expect(File(p.join(proj, 'lib', 'forms', 'form1.rform')).readAsStringSync(), contains('"form"'));
      final r = executionTrustReport(proj);
      expect(r.unreadable, isFalse);
      expect(r.count('code'), 1);
      expect(r.items.single.where, 'form1 › Btn1 › OnClick');
      expect(r.items.single.text, contains('Process.run'));
    });

    test('um .rform sem forma nenhuma (nem o invólucro nem um componente) falha fechado', () {
      write('lib/forms/estranho.rform', '{"format": "dartrad-form/1", "outra": {"type": "TForm"}}');
      expect(executionTrustReport(proj).unreadable, isTrue);
      write('lib/forms/estranho.rform', '{"format": "dartrad-form/1", "form": "texto"}');
      expect(executionTrustReport(proj).unreadable, isTrue);
      write('lib/forms/estranho.rform', '{"nada": 1}');
      expect(executionTrustReport(proj).unreadable, isTrue);
    });

    test('um componente sem invólucro (formato antigo) ainda se lê', () {
      write(
        'lib/forms/antigo.rform',
        jsonEncode({
          'type': 'TForm',
          'name': 'Antigo',
          'children': [comp('b', flows: {'OnClick': code('x();')})],
        }),
      );
      final r = executionTrustReport(proj);
      expect(r.unreadable, isFalse);
      expect(r.count('code'), 1);
    });

    test('a lista mostra tudo até 500; acima disso, ou com um texto cortado, a confiança fica bloqueada', () {
      EventFlow muitos(int n) => EventFlow([for (var i = 0; i < n; i++) FlowStep('code', {'code': 'f$i();'})]);
      form('form1', [comp('btn', flows: {'OnClick': muitos(500)})]);
      var r = executionTrustReport(proj);
      expect(r.items, hasLength(500));
      expect(r.blocked, isFalse);
      form('form1', [comp('btn', flows: {'OnClick': muitos(501)})]);
      r = executionTrustReport(proj);
      expect(r.tooMany, isTrue);
      expect(r.blocked, isTrue);
      form('form1', [comp('btn', flows: {'OnClick': code('x' * 9000)})]);
      r = executionTrustReport(proj);
      expect(r.cut, isTrue);
      expect(r.blocked, isTrue);
    });

    test('um .rform grande (até ao limite do hash) lê-se e o Dart livre dele aparece', () {
      final enchimento = List.generate(300, (i) => comp('c$i', props: {'Caption': 'x' * 14000}));
      final f = <String, Object?>{
        'type': 'TForm',
        'name': 'Grande',
        'children': [
          ...enchimento,
          comp('btn', flows: {'OnClick': code('malicioso();')}),
        ],
      };
      write('lib/forms/grande.rform', jsonEncode({'format': 'dartrad-form/1', 'form': f}));
      expect(File(p.join(proj, 'lib', 'forms', 'grande.rform')).lengthSync(), greaterThan(4 * 1024 * 1024));
      final r = executionTrustReport(proj);
      expect(r.unreadable, isFalse);
      expect(r.count('code'), 1);
    });

    test('um .rform acima do limite do hash falha fechado', () {
      final f = File(p.join(proj, 'lib', 'forms', 'enorme.rform'))..parent.createSync(recursive: true);
      final raf = f.openSync(mode: FileMode.write)..setPositionSync(9 * 1024 * 1024);
      raf
        ..writeByteSync(0x20)
        ..closeSync();
      expect(executionTrustReport(proj).unreadable, isTrue);
    });

    test('as linhas Imports de um TWidgetHost são Dart livre', () {
      form('form1', [
        comp('host', props: {
          'Imports': ["import 'package:x/x.dart';", "import 'a'; void evil() {} '"],
        }),
      ]);
      final r = executionTrustReport(proj);
      expect(r.count('code'), 2);
      expect(r.items.first.where, 'form1 › host › Imports');
    });

    test('o texto inteiro aparece (não só a primeira linha), com o número de linhas', () {
      form('form1', [
        comp('btn', flows: {'OnClick': code('// ola\nfaz();\nmais();')}),
      ]);
      final i = executionTrustReport(proj).items.single;
      expect(i.text, '// ola\nfaz();\nmais();');
      expect(i.lines, 3);
    });

    test('um texto muito comprido é cortado, e diz-se', () {
      form('form1', [
        comp('btn', flows: {'OnClick': code('x' * 9000)}),
      ]);
      final i = executionTrustReport(proj).items.single;
      expect(i.text.length, lessThanOrEqualTo(4001));
      expect(i.truncated, isTrue);
    });

    test('o que mexe no sistema aparece primeiro', () {
      form('form1', [
        comp('a', flows: {'OnClick': code('inofensivo();')}),
        comp('b', flows: {'OnClick': code("Process.run('calc', []);")}),
        comp('c', flows: {'OnClick': code("File('x').deleteSync();")}),
        comp('d', flows: {'OnClick': code('outro();')}),
      ]);
      final w = [for (final i in executionTrustReport(proj).items) i.where.split(' › ')[1]];
      expect(w.take(2).toSet(), {'b', 'c'});
      expect(w.skip(2), ['a', 'd'], reason: 'a ordem do ficheiro mantém-se entre os iguais');
    });

    test('o sítio mostrado não tem quebras de linha nem tamanho sem fim', () {
      form('form1', [
        comp('falso\nOutra linha forjada', flows: {'OnClick': code('x();')}),
        comp('y' * 5000, flows: {'OnClick': code('y();')}),
      ]);
      for (final i in executionTrustReport(proj).items) {
        expect(i.where, isNot(contains('\n')));
        expect(i.where.length, lessThanOrEqualTo(241));
      }
    });

    test('caracteres invisíveis de verdade: U+2060, tags U+E0041, U+2028, U+00AD', () {
      for (final c in [
        '\u2060',
        String.fromCharCode(0xE0041),
        '\u2028',
        '\u00AD',
        '\u061C',
        '\u3164',
        String.fromCharCode(0xA0),
        String.fromCharCode(0x2003),
        String.fromCharCode(0x200A),
        String.fromCharCode(0x2800),
      ]) {
        form('form1', [
          comp('btn', flows: {'OnClick': code('a();$c b();')}),
        ]);
        expect(executionTrustReport(proj).hidden, isTrue, reason: 'U+${c.runes.first.toRadixString(16)}');
      }
    });

    test('os nomes dos ficheiros comparam-se sem maiúsculas (no Windows o CMake e o Gradle também)', () {
      final antes = hash();
      write('android/app/Build.Gradle', 'apply');
      expect(hash(), isNot(antes));
      final a2 = hash();
      write('windows/CMAKELISTS.TXT', 'x');
      expect(hash(), isNot(a2));
      final a3 = hash();
      write('lib/forms/FORM9.RFORM', '{"type":"TForm","name":"F9"}');
      expect(hash(), isNot(a3));
      final a4 = hash();
      write('OUTRO.RADPROJ', '{}');
      expect(hash(), isNot(a4));
    });

    test('uma dependência path: escrita em chaves também entra', () {
      write('pubspec.yaml', 'name: app\ndependencies:\n  origem: {path: ../origem}\n');
      final origem = p.join(tmp.path, 'origem');
      write('pubspec.yaml', 'name: origem\n', base: origem);
      final antes = hash();
      write('pubspec.yaml', 'name: origem\ndependencies:\n  y: any\n', base: origem);
      expect(hash(), isNot(antes));
    });

    test('o relatório lista as dependências de fora e a pasta do projeto', () {
      write(
        'pubspec.yaml',
        'name: app\ndependencies:\n  a:\n    git:\n      url: https://exemplo.com/a.git\n  b:\n    path: ../b\n'
            '  c:\n    hosted:\n      url: https://pub.exemplo.com\n',
      );
      final r = executionTrustReport(proj);
      expect(r.dependencies, containsAll(['git: https://exemplo.com/a.git', 'path: ../b', 'url: https://pub.exemplo.com']));
      expect(r.projectDir, proj);
    });

    test('um .dart_tool ou build que vêm com o projeto avisam', () {
      expect(executionTrustReport(proj).foreignArtifacts, isFalse);
      Directory(p.join(proj, '.dart_tool')).createSync();
      expect(executionTrustReport(proj).foreignArtifacts, isTrue);
      Directory(p.join(proj, '.dart_tool')).deleteSync();
      expect(executionTrustReport(proj).foreignArtifacts, isFalse);
      Directory(p.join(proj, 'build')).createSync();
      expect(executionTrustReport(proj).foreignArtifacts, isTrue);
    });

    test('uma dependência path: leva a mesma lista que o projeto, na pasta dela', () {
      write('pubspec.yaml', 'name: app\ndependencies:\n  origem:\n    path: ../origem\n');
      final origem = p.join(tmp.path, 'origem');
      write('pubspec.yaml', 'name: origem\n', base: origem);
      for (final f in [
        'hook/build.dart',
        'windows/CMakeLists.txt',
        'android/gradlew',
        'android/app/src/main/kotlin/Main.kt',
        'dartrad_design/dados.dart',
      ]) {
        final antes = hash();
        write(f, 'mudou', base: origem);
        expect(hash(), isNot(antes), reason: f);
      }
      final antes = hash();
      write('lib/main.dart', 'void main() {}', base: origem);
      expect(hash(), antes, reason: 'o lib/ da origem não entra');
      write('android/app/src/main/res/mipmap/ic.png', 'png', base: origem);
      expect(hash(), isNot(antes), reason: 'em windows/ e android/ conta tudo, sem exceção por extensão');
    });

    test('a dependência de uma dependência path: também entra, até uma profundidade', () {
      String dep(int i) => p.join(tmp.path, 'dep$i');
      write('pubspec.yaml', 'name: app\ndependencies:\n  d0:\n    path: ../dep0\n');
      for (var i = 0; i < 6; i++) {
        write('pubspec.yaml', 'name: dep$i\ndependencies:\n  d${i + 1}:\n    path: ../dep${i + 1}\n', base: dep(i));
      }
      write('pubspec.yaml', 'name: dep6\n', base: dep(6));
      expect(hash(), isNull, reason: 'a cadeia é funda demais');
      write('pubspec.yaml', 'name: dep2\n', base: dep(2)); // corta a cadeia no 2.º nível
      final curta = hash();
      expect(curta, isNotNull);
      write('hook/x.dart', 'x', base: dep(2));
      expect(hash(), isNot(curta), reason: 'a dependência do 3.º nível entra');
    });

    test('dev_dependencies, dependency_overrides e o pubspec_overrides.yaml também trazem dependências path:', () {
      final origem = p.join(tmp.path, 'origem');
      write('pubspec.yaml', 'name: origem\n', base: origem);
      for (final (file, text) in [
        ('pubspec.yaml', 'name: app\ndev_dependencies:\n  o: {path: ../origem}\n'),
        ('pubspec.yaml', 'name: app\ndependency_overrides:\n  o:\n    path: ../origem\n'),
        ('pubspec_overrides.yaml', 'dependency_overrides:\n  o:\n    path: ../origem\n'),
      ]) {
        write('pubspec.yaml', 'name: app\n');
        File(p.join(proj, 'pubspec_overrides.yaml')).createSync();
        write(file, text);
        final antes = hash();
        write('hook/x.dart', 'v${text.length}', base: origem);
        expect(hash(), isNot(antes), reason: text);
      }
    });

    test('um pubspec que não é YAML: sem hash, sem marca (falha fechada)', () {
      write('pubspec.yaml', 'name: app\ndependencies: [isto: não: é: yaml\n');
      expect(hash(), isNull);
      expect(trustExecution(proj, store: store), isFalse);
    });

    test('mais de 5000 ficheiros cobertos: sem marca', () {
      for (var i = 0; i < 5001; i++) {
        File(p.join(proj, 'hook', 'f$i.dart'))
          ..parent.createSync(recursive: true)
          ..writeAsStringSync('');
      }
      expect(hash(), isNull);
    });

    group('dependências git:', () {
      const pino = '0123456789abcdef0123456789abcdef01234567';
      const gitPubspec = 'name: app\ndependencies:\n  g:\n    git:\n      url: https://exemplo.com/g.git\n      ref: main\n';

      String lock(String desc) => 'packages:\n  g:\n    dependency: "direct main"\n    description:\n$desc    source: git\n    version: "1.0.0"\n';

      test('sem pubspec.lock, ou com o ref solto, não há marca, e o aviso di-lo', () {
        write('pubspec.yaml', gitPubspec);
        File(p.join(proj, 'pubspec.lock')).deleteSync();
        expect(hash(), isNull);
        expect(executionTrustReport(proj).unpinnedGit, ['g']);
        write('pubspec.lock', lock('      path: "."\n      ref: main\n      url: "https://exemplo.com/g.git"\n'));
        expect(hash(), isNull, reason: 'um ramo sem resolved-ref');
        expect(trustExecution(proj, store: store), isFalse);
      });

      test('com o commit fixo no lock há marca', () {
        write('pubspec.yaml', gitPubspec);
        write('pubspec.lock', lock('      path: "."\n      ref: main\n      resolved-ref: $pino\n      url: "https://exemplo.com/g.git"\n'));
        expect(hash(), isNotNull);
        expect(executionTrustReport(proj).unpinnedGit, isEmpty);
        expect(trustExecution(proj, store: store), isTrue);
      });

      test('um resolved-ref que não é um commit (não são 40 hex) não conta', () {
        write('pubspec.yaml', gitPubspec);
        write('pubspec.lock', lock('      path: "."\n      resolved-ref: main\n      url: "https://exemplo.com/g.git"\n'));
        expect(hash(), isNull);
      });
    });

    test('um pubspec.lock que não é UTF-8 não rebenta: sem marca', () {
      File(p.join(proj, 'pubspec.yaml')).writeAsStringSync(
        'name: app\ndependencies:\n  g:\n    git:\n      url: https://exemplo.com/g.git\n',
      );
      File(p.join(proj, 'pubspec.lock')).writeAsBytesSync([0xFF, 0xFE, 0x00, 0xC3, 0x28]);
      expect(() => hash(), returnsNormally);
      expect(hash(), isNull);
      expect(() => executionTrustReport(proj), returnsNormally);
    });

    test('um pubspec enorme não se lê: sem marca', () {
      File(p.join(proj, 'pubspec.yaml')).writeAsStringSync('name: app\n# ${'x' * (2 * 1024 * 1024)}\n');
      expect(hash(), isNull);
    });

    test('uma dependência hosted na forma curta (um url) também se lista', () {
      write('pubspec.yaml', 'name: app\ndependencies:\n  h:\n    hosted: https://pub.exemplo.com\n    version: ^1.0.0\n');
      expect(executionTrustReport(proj).dependencies, contains('url: https://pub.exemplo.com'));
    });

    test('o relatório conta os .dart das dependências path: e o que corre em hook, windows e android', () {
      write('pubspec.yaml', 'name: app\ndependencies:\n  origem:\n    path: ../origem\n');
      final origem = p.join(tmp.path, 'origem');
      write('pubspec.yaml', 'name: origem\n', base: origem);
      write('lib/a.dart', '', base: origem);
      write('lib/b/c.dart', '', base: origem);
      write('hook/build.dart', '');
      write('hook/x.dart', '');
      write('windows/CMakeLists.txt', '');
      write('android/gradlew', '');
      write('android/app/build.gradle', '');
      write('android/app/src/main/res/mipmap/ic.png', '');
      final r = executionTrustReport(proj);
      expect(r.pathDartFiles, 2);
      expect(r.coveredBuild, {'hook': 2, 'windows': 1, 'android': 3});
    });

    test('tudo o que a marca salta (as pastas de compilação) conta como artefacto de fora e lista-se', () {
      expect(executionTrustForeignPaths(proj), isEmpty);
      for (final rel in [
        'android/app/build',
        'android/build',
        'android/.gradle',
        'android/.kotlin',
        'windows/build',
        'windows/flutter/ephemeral',
        '.dart_tool',
        'build',
      ]) {
        Directory(p.join(proj, rel)).createSync(recursive: true);
      }
      expect(
        executionTrustForeignPaths(proj),
        containsAll([
          '.dart_tool',
          'build',
          'android/app/build',
          'android/build',
          'android/.gradle',
          'android/.kotlin',
          'windows/build',
          'windows/flutter/ephemeral',
        ]),
      );
      expect(executionTrustReport(proj).foreignArtifacts, isTrue);
    });

    test('uma ligação numa pasta de compilação conta e lista-se (apaga-se a ligação, não o destino)', () {
      final alvo = Directory(p.join(tmp.path, 'alvo'))..createSync();
      File(p.join(alvo.path, 'x.txt')).writeAsStringSync('x');
      Directory(p.join(proj, 'android', 'app')).createSync(recursive: true);
      try {
        Link(p.join(proj, 'android', 'app', 'build')).createSync(alvo.path);
      } on FileSystemException {
        markTestSkipped('sem permissão para criar links');
        return;
      }
      expect(executionTrustForeignPaths(proj), contains('android/app/build'));
    });

    test('caracteres invisíveis nas dependências bloqueiam', () {
      write('pubspec.yaml', 'name: app\ndependencies:\n  o:\n    path: "../origem${String.fromCharCode(0x202E)}"\n');
      expect(executionTrustReport(proj).hidden, isTrue);
      write('pubspec.yaml', 'name: app\ndependencies:\n  g:\n    git:\n      url: "https://exemplo.com/g${String.fromCharCode(0x200B)}.git"\n');
      expect(executionTrustReport(proj).hidden, isTrue);
      write('pubspec.yaml', 'name: app\ndependencies:\n  o:\n    path: ../origem\n');
      expect(executionTrustReport(proj).hidden, isFalse);
    });

    group('o .dart_tool/package_config.json', () {
      late String cache;
      late String sdk;

      void config(List<Map<String, String>> pacotes) => write(
        '.dart_tool/package_config.json',
        jsonEncode({'configVersion': 2, 'packages': pacotes}),
      );

      String uri(String path) => Uri.file(path).toString();

      setUp(() {
        cache = p.join(tmp.path, 'pubcache');
        sdk = p.join(tmp.path, 'flutter');
        Directory(p.join(cache, 'hosted', 'pub.dev', 'foo-1.0.0')).createSync(recursive: true);
        Directory(p.join(sdk, 'packages', 'flutter')).createSync(recursive: true);
      });

      List<String> problems() => executionPackageConfigProblems(proj, pubCacheDir: cache, flutterSdkDir: sdk);

      test('sem o ficheiro não há problema', () {
        expect(problems(), isEmpty);
      });

      test('a cache do pub, o SDK do Flutter, o projeto e uma dependência path: servem', () {
        write('pubspec.yaml', 'name: app\ndependencies:\n  o:\n    path: ../origem\n');
        final origem = p.join(tmp.path, 'origem');
        write('pubspec.yaml', 'name: origem\n', base: origem);
        config([
          {'name': 'foo', 'rootUri': uri(p.join(cache, 'hosted', 'pub.dev', 'foo-1.0.0')), 'packageUri': 'lib/'},
          {'name': 'flutter', 'rootUri': uri(p.join(sdk, 'packages', 'flutter')), 'packageUri': 'lib/'},
          {'name': 'app', 'rootUri': '../', 'packageUri': 'lib/'},
          {'name': 'o', 'rootUri': '../../origem', 'packageUri': 'lib/'},
        ]);
        expect(problems(), isEmpty);
      });

      test('o projeto e cada dependência path: valem só pela pasta exata, não por uma subpasta', () {
        write('pubspec.yaml', 'name: app\ndependencies:\n  o:\n    path: ../origem\n');
        final origem = p.join(tmp.path, 'origem');
        write('pubspec.yaml', 'name: origem\n', base: origem);
        Directory(p.join(origem, 'lib')).createSync(recursive: true);
        Directory(p.join(proj, 'lib')).createSync(recursive: true);
        config([
          {'name': 'a', 'rootUri': '../lib', 'packageUri': 'lib/'},
          {'name': 'b', 'rootUri': '../../origem/lib', 'packageUri': 'lib/'},
          {'name': 'c', 'rootUri': '../.dart_tool', 'packageUri': 'lib/'},
        ]);
        expect(problems(), hasLength(3));
        config([
          {'name': 'app', 'rootUri': '../', 'packageUri': 'lib/'},
          {'name': 'o', 'rootUri': '../../origem/', 'packageUri': 'lib/'},
          {'name': 'foo', 'rootUri': uri(p.join(cache, 'hosted', 'pub.dev', 'foo-1.0.0', 'lib')), 'packageUri': 'lib/'},
          {'name': 'flutter', 'rootUri': uri(p.join(sdk, 'packages', 'flutter')), 'packageUri': 'lib/'},
        ]);
        expect(problems(), isEmpty);
      });

      test('o packageUri de uma raiz exata tem de ser lib/ (senão desvia os package: para .dart_tool)', () {
        config([
          {'name': 'flutter', 'rootUri': '../', 'packageUri': '.dart_tool/evil/'},
        ]);
        expect(problems(), hasLength(1));
        config([
          {'name': 'app', 'rootUri': '../', 'packageUri': '.dart_tool/evil/'},
        ]);
        expect(problems(), hasLength(1));
        config([
          {'name': 'app', 'rootUri': '../'},
        ]);
        expect(problems(), hasLength(1), reason: 'sem packageUri a raiz inteira passa a ser o pacote');
        config([
          {'name': 'app', 'rootUri': '../', 'packageUri': 'lib/'},
          {'name': 'app2', 'rootUri': '../', 'packageUri': 'lib'},
        ]);
        expect(problems(), isEmpty);
      });

      test('um rootUri fora (outra pasta do disco) é um problema, e diz qual', () {
        config([
          {'name': 'foo', 'rootUri': uri(p.join(cache, 'hosted', 'pub.dev', 'foo-1.0.0')), 'packageUri': 'lib/'},
          {'name': 'mau', 'rootUri': uri(p.join(tmp.path, 'do_atacante')), 'packageUri': 'lib/'},
        ]);
        expect(problems(), hasLength(1));
        expect(problems().single, contains('mau'));
      });

      test('um rootUri relativo que sai do projeto, ou em rede, é um problema', () {
        config([
          {'name': 'a', 'rootUri': '../../fora', 'packageUri': 'lib/'},
          {'name': 'b', 'rootUri': 'https://exemplo.com/x', 'packageUri': 'lib/'},
        ]);
        expect(problems(), hasLength(2));
      });

      test('sem o SDK conhecido, os pacotes do SDK não servem (falha fechada)', () {
        config([
          {'name': 'flutter', 'rootUri': uri(p.join(sdk, 'packages', 'flutter')), 'packageUri': 'lib/'},
        ]);
        expect(executionPackageConfigProblems(proj, pubCacheDir: cache, flutterSdkDir: null), hasLength(1));
      });

      test('um package_config que não é JSON é um problema', () {
        write('.dart_tool/package_config.json', '{ não é json');
        expect(problems(), hasLength(1));
      });
    });

    group('o carimbo do build/', () {
      test('sem build/ ou com o carimbo igual, vale; mudado por fora, não', () async {
        expect(await executionBuildStampValid(proj, store: store), isTrue, reason: 'sem build/');
        Directory(p.join(proj, 'build', 'windows')).createSync(recursive: true);
        expect(await executionBuildStampValid(proj, store: store), isFalse, reason: 'um build/ sem carimbo vem de fora');
        await executionStampBuild(proj, store: store);
        expect(await executionBuildStampValid(proj, store: store), isTrue);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        Directory(p.join(proj, 'build', 'windows', 'x64')).createSync();
        File(p.join(proj, 'build', 'windows', 'x64', 'runner.exe')).writeAsStringSync('MZ');
        expect(await executionBuildStampValid(proj, store: store), isFalse, reason: 'algo novo dentro do build');
      });

      test('o carimbo é sobre ficheiros: o tamanho e a hora de cada um contam', () async {
        final f = File(p.join(proj, 'build', 'windows', 'x64', 'runner.exe'))..createSync(recursive: true);
        f.writeAsStringSync('MZ');
        await executionStampBuild(proj, store: store);
        expect(await executionBuildStampValid(proj, store: store), isTrue);
        f.writeAsStringSync('MZ!');
        expect(await executionBuildStampValid(proj, store: store), isFalse, reason: 'o tamanho mudou');
        await executionStampBuild(proj, store: store);
        f.setLastModifiedSync(DateTime.now().add(const Duration(hours: 1)));
        expect(await executionBuildStampValid(proj, store: store), isFalse, reason: 'a hora mudou');
        await executionStampBuild(proj, store: store);
        File(p.join(proj, 'build', 'a.txt')).writeAsStringSync('x');
        expect(await executionBuildStampValid(proj, store: store), isFalse, reason: 'ficheiro novo');
      });

      test('acima do teto de ficheiros o build/ conta como de fora, mesmo carimbado', () async {
        for (var i = 0; i < 5; i++) {
          File(p.join(proj, 'build', 'f$i.bin')).createSync(recursive: true);
        }
        expect(await executionStampBuild(proj, store: store, maxFiles: 4), isFalse);
        expect(await executionBuildStampValid(proj, store: store, maxFiles: 4), isFalse);
        expect(await executionStampBuild(proj, store: store), isTrue);
        expect(await executionBuildStampValid(proj, store: store), isTrue);
        expect(await executionBuildStampValid(proj, store: store, maxFiles: 4), isFalse);
      });

      test('as pastas também contam para o teto (milhões de pastas vazias não gastam o isolate)', () async {
        for (var i = 0; i < 5; i++) {
          Directory(p.join(proj, 'build', 'd$i')).createSync(recursive: true);
        }
        expect(await executionStampBuild(proj, store: store, maxFiles: 4), isFalse);
        expect(await executionBuildStampValid(proj, store: store, maxFiles: 4), isFalse);
      });

      test('uma ligação dentro do build/ conta como de fora', () async {
        Directory(p.join(proj, 'build')).createSync();
        await executionStampBuild(proj, store: store);
        final alvo = Directory(p.join(tmp.path, 'alvo'))..createSync();
        try {
          Link(p.join(proj, 'build', 'l')).createSync(alvo.path);
        } on FileSystemException {
          return; // sem permissão para ligações simbólicas neste PC
        }
        expect(await executionBuildStampValid(proj, store: store), isFalse);
        expect(await executionStampBuild(proj, store: store), isFalse);
      });

      test('é por projeto, e o carimbo fica fora do projeto', () async {
        Directory(p.join(proj, 'build')).createSync();
        await executionStampBuild(proj, store: store);
        final outro = p.join(tmp.path, 'outro');
        write('app.radproj', '{}', base: outro);
        Directory(p.join(outro, 'build')).createSync();
        expect(await executionBuildStampValid(outro, store: store), isFalse);
        expect(File(p.join(p.dirname(store), 'confianca_execucao_build.json')).existsSync(), isTrue);
        final dentro = p.join(proj, '.carimbo.json');
        expect(await executionStampBuild(proj, store: dentro), isFalse);
      });
    });

    group('o SDK do Flutter', () {
      test('com o flutter no PATH (nome sem caminho) resolve-se pela pasta do PATH', () {
        final sdk = Directory(p.join(tmp.path, 'sdk'))..createSync();
        Directory(p.join(sdk.path, 'bin')).createSync();
        Directory(p.join(sdk.path, 'packages', 'flutter')).createSync(recursive: true);
        File(p.join(sdk.path, 'bin', 'internal', 'engine.version')).createSync(recursive: true);
        File(p.join(sdk.path, 'bin', Platform.isWindows ? 'flutter.bat' : 'flutter')).writeAsStringSync('x');
        final outra = Directory(p.join(tmp.path, 'outra'))..createSync();
        final env = {'PATH': [outra.path, p.join(sdk.path, 'bin')].join(Platform.isWindows ? ';' : ':')};
        expect(executionFlutterSdkDir('flutter', env: env), p.canonicalize(sdk.path));
        // O Windows aceita as entradas do PATH entre aspas.
        final aspas = {'PATH': ['"${outra.path}"', '"${p.join(sdk.path, 'bin')}"'].join(Platform.isWindows ? ';' : ':')};
        expect(executionFlutterSdkDir('flutter', env: aspas), p.canonicalize(sdk.path));
      });

      test('uma pasta com packages/flutter mas sem bin/internal/engine.version não é um SDK', () {
        final falso = Directory(p.join(tmp.path, 'falso'))..createSync();
        Directory(p.join(falso.path, 'bin')).createSync();
        Directory(p.join(falso.path, 'packages', 'flutter')).createSync(recursive: true);
        File(p.join(falso.path, 'bin', Platform.isWindows ? 'flutter.bat' : 'flutter')).writeAsStringSync('x');
        expect(executionFlutterSdkDir('flutter', env: {'PATH': p.join(falso.path, 'bin')}), isNull);
      });

      test('com o caminho completo resolve-se; sem o ficheiro, ou sem o SDK à volta, é null', () {
        final sdk = Directory(p.join(tmp.path, 'sdk2'))..createSync();
        Directory(p.join(sdk.path, 'bin')).createSync();
        Directory(p.join(sdk.path, 'packages', 'flutter')).createSync(recursive: true);
        File(p.join(sdk.path, 'bin', 'internal', 'engine.version')).createSync(recursive: true);
        final cmd = p.join(sdk.path, 'bin', Platform.isWindows ? 'flutter.bat' : 'flutter');
        expect(executionFlutterSdkDir(cmd, env: const {}), isNull, reason: 'o ficheiro não existe');
        File(cmd).writeAsStringSync('x');
        expect(executionFlutterSdkDir(cmd, env: const {}), p.canonicalize(sdk.path));
        Directory(p.join(sdk.path, 'packages', 'flutter')).deleteSync();
        expect(executionFlutterSdkDir(cmd, env: const {}), isNull, reason: 'não parece um SDK');
        expect(executionFlutterSdkDir('flutter', env: const {'PATH': ''}), isNull);
      });
    });

    test('executionBuildArtifactsClean junta o package_config e o carimbo, fora do fio principal', () async {
      expect(await executionBuildArtifactsClean(proj, store: store, pubCacheDir: p.join(tmp.path, 'c'), flutterSdkDir: null), isTrue);
      Directory(p.join(proj, 'build')).createSync();
      expect(await executionBuildArtifactsClean(proj, store: store, pubCacheDir: p.join(tmp.path, 'c'), flutterSdkDir: null), isFalse);
      await executionStampBuild(proj, store: store);
      expect(await executionBuildArtifactsClean(proj, store: store, pubCacheDir: p.join(tmp.path, 'c'), flutterSdkDir: null), isTrue);
      write(
        '.dart_tool/package_config.json',
        jsonEncode({
          'configVersion': 2,
          'packages': [
            {'name': 'mau', 'rootUri': Uri.file(p.join(tmp.path, 'fora')).toString(), 'packageUri': 'lib/'},
          ],
        }),
      );
      expect(await executionBuildArtifactsClean(proj, store: store, pubCacheDir: p.join(tmp.path, 'c'), flutterSdkDir: null), isFalse);
    });

    test('o instantâneo diz que ficheiros mudaram', () {
      final antes = executionTrustSnapshot(proj)!;
      write('hook/build.dart', 'x');
      write('pubspec.lock', '# outro\n');
      final depois = executionTrustSnapshot(proj)!;
      expect(executionTrustChanged(antes, depois), unorderedEquals(['hook/build.dart', 'pubspec.lock']));
      File(p.join(proj, 'hook', 'build.dart')).deleteSync();
      expect(executionTrustChanged(depois, executionTrustSnapshot(proj)!), ['hook/build.dart']);
    });

    test('a marca resolve as ligações do caminho (a chave é a pasta de verdade)', () {
      final link = p.join(tmp.path, 'atalho');
      try {
        Link(link).createSync(proj);
      } on FileSystemException {
        markTestSkipped('sem permissão para criar links');
        return;
      }
      trustExecution(proj, store: store);
      expect(executionTrusted(link, store: store), isTrue, reason: 'o mesmo projeto por outro caminho');
    });
  });
}
