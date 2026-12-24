// Modelos de projeto (Ficheiro ▸ Novo projeto a partir de modelo): cada modelo é criado
// numa pasta temporária pelo caminho real (ProjectIO.createProject), e os ficheiros, os
// formulários, os eventos e o código gerado são verificados. A compilação a sério
// (flutter analyze) e os testes de widgets estão em tool/verificar_modelos.dart.
import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/modelos.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/material_icons.g.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Faz de `flutter create` (sem correr o Flutter): escreve o mínimo que ele deixaria.
class _FakeFlutter extends FlutterTool {
  _FakeFlutter() : super('flutter');
  final calls = <List<String>>[];

  @override
  Future<int> exec(List<String> args, String cwd, LineSink onLine) async {
    calls.add(args);
    final pkg = args[args.indexOf('--project-name') + 1];
    File(p.join(cwd, 'pubspec.yaml')).writeAsStringSync(
      'name: $pkg\n\ndependencies:\n  flutter:\n    sdk: flutter\n\nflutter:\n  uses-material-design: true\n',
    );
    final runner = File(p.join(cwd, 'windows', 'runner', 'main.cpp'))..parent.createSync(recursive: true);
    runner.writeAsStringSync('Win32Window::Size size(1280, 720);\nwindow.Create(L"$pkg", origin, size);\n');
    Directory(p.join(cwd, 'test')).createSync();
    File(p.join(cwd, 'test', 'widget_test.dart')).writeAsStringSync('// apagado pelo DartRAD');
    return 0;
  }
}

/// Erros de sintaxe de [code] (lista vazia = o ficheiro lê-se bem).
List<String> _syntaxErrors(String code) => [
  for (final e in parseString(content: code, throwIfDiagnostics: false).errors) '${e.offset}: ${e.message}',
];

void main() {
  late Directory temp;
  final runtime = File('lib/runtime/dartrad.dart').readAsStringSync();

  setUp(() => temp = Directory.systemTemp.createTempSync('dartrad_modelos_test_'));
  tearDown(() {
    try {
      temp.deleteSync(recursive: true);
    } catch (_) {}
  });

  testWidgets('diálogo: escolher o modelo muda o nome sugerido e devolve modelo, nome e pasta', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ({ProjectTemplate template, String name, String dir})? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showTemplateDialog(context, r'C:\Projetos'),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    for (final t in projectTemplates) {
      expect(find.text(t.name), findsOneWidget);
      expect(find.text(t.description), findsOneWidget);
    }
    expect(find.widgetWithText(TextField, projectTemplates.first.defaultName), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('modelo-loja')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Loja'), findsOneWidget, reason: 'o nome acompanha o modelo');
    await tester.tap(find.text('Criar'));
    await tester.pumpAndSettle();
    expect(result?.template.id, 'loja');
    expect(result?.name, 'Loja');
    expect(result?.dir, r'C:\Projetos');
  });

  test('procedimentos async (Future<void>) contam como procedimentos de evento', () {
    const code = '''
class TForm1 extends TForm1Base {
  Future<void> btnEntrarClick(TComponent sender) async {
    await showMessage('olá');
  }

  void formCreate(TComponent sender) {}
}
''';
    expect(listHandlers(code), {'btnEntrarClick', 'formCreate'});
    expect(findHandler(code, 'btnEntrarClick'), isNotNull);
    expect(ensureHandler(code, 'TForm1', 'btnEntrarClick').code, code, reason: 'não o duplica');
    expect(replaceHandlerBody(code, 'btnEntrarClick', 'close();'), contains('async {\n    close();\n  }'));
  });

  test('pelo menos 4 modelos, com identificador, ícone e tradução inglesa', () {
    expect(projectTemplates.length, greaterThanOrEqualTo(4));
    expect({for (final t in projectTemplates) t.id}.length, projectTemplates.length, reason: 'ids repetidos');
    expect({for (final t in projectTemplates) t.id}, containsAll(['lista-detalhe', 'login', 'loja', 'painel']));
    for (final t in projectTemplates) {
      expect(radMaterialIcons.containsKey(t.icon), isTrue, reason: '${t.id}: ícone ${t.icon}');
      expect(ProjectIO.nameRe.hasMatch(t.defaultName), isTrue, reason: '${t.id}: nome sugerido');
      expect(t.description.contains('\n'), isFalse, reason: '${t.id}: a descrição é de uma linha');
      expect(templateById(t.id), same(t));
    }
    expect(
      missingTranslations('en', [
        for (final t in projectTemplates) ...[t.name, t.description],
      ]),
      isEmpty,
      reason: 'acrescenta-as a lib/l10n/ide_en.dart',
    );
  });

  test('os formulários de um modelo são novos a cada vez (o designer pode alterá-los)', () {
    for (final t in projectTemplates) {
      final a = t.build(), b = t.build();
      expect(identical(a.first.root, b.first.root), isFalse);
      a.first.root.props['Caption'] = 'mudado';
      a.first.root.events['OnShow'] = 'formShow';
      a.first.root.children.add(CompModel(type: 'TLabel', name: 'Novo'));
      expect(b.first.root.props['Caption'], isNot('mudado'));
      expect(t.build().first.root.children.any((c) => c.name == 'Novo'), isFalse);
    }
  });

  for (final t in projectTemplates) {
    test('modelo "${t.name}": cria o projeto, os formulários e o código', () async {
      final tool = _FakeFlutter();
      final io = ProjectIO(tool, runtime, unitSources: ProjectIO.unitSourcesFrom('.'));
      final logged = <String>[];
      final (proj, forms) = await io.createProject(
        name: t.defaultName,
        parentDir: temp.path,
        template: t,
        log: (l, _) => logged.add(l),
      );

      // O projeto: flutter create, .radproj com os formulários do modelo, título e tema.
      expect(tool.calls.single.first, 'create');
      expect(proj.mainForm, t.mainForm);
      expect(proj.forms.first, t.mainForm);
      expect(proj.forms.length, forms.length);
      expect(proj.forms.length, greaterThanOrEqualTo(2), reason: 'cada modelo tem mais de um ecrã');
      expect(proj.title, t.title);
      final radproj = jsonDecode(File(proj.file).readAsStringSync()) as Map<String, Object?>;
      expect(radproj['forms'], proj.forms);
      expect(radproj['mainForm'], t.mainForm);
      if (t.seedColor.isNotEmpty) expect((radproj['theme'] as Map)['seedColor'], t.seedColor);
      expect(File(p.join(proj.dir, 'test', 'widget_test.dart')).existsSync(), isFalse);
      expect(File(p.join(proj.dir, 'lib', 'rad', 'dartrad.dart')).readAsStringSync(), runtime);

      // Os ficheiros extra (dados de exemplo) e o main.dart.
      final dartFiles = <String, String>{};
      for (final rel in t.files.keys) {
        final f = File(p.joinAll([proj.dir, ...rel.split('/')]));
        expect(f.existsSync(), isTrue, reason: rel);
        dartFiles[rel] = f.readAsStringSync();
      }
      final main = File(p.join(proj.dir, 'lib', 'main.dart')).readAsStringSync();
      dartFiles['lib/main.dart'] = main;
      expect(main, contains('mainForm: () => ${formClassName(t.mainForm)}()'));
      if (t.seedColor.isNotEmpty) expect(main, contains('Application.seedColor'));

      final allClasses = {for (final f in proj.forms) formClassName(f)};
      for (final name in proj.forms) {
        final rform = File(proj.formFile(name));
        final gen = File(proj.genUnitFile(name));
        final unit = File(proj.userUnitFile(name));
        expect(rform.existsSync() && gen.existsSync() && unit.existsSync(), isTrue, reason: name);
        expect(main, contains("import 'forms/${unitName(name)}.dart';"));
        final root = decodeForm(rform.readAsStringSync());
        expect(root.name, name);
        final code = unit.readAsStringSync();
        dartFiles[p.relative(gen.path, from: proj.dir)] = gen.readAsStringSync();
        dartFiles[p.relative(unit.path, from: proj.dir)] = code;

        // Componentes conhecidos, nomes únicos que não colidem com o TForm, ícones que existem.
        final names = <String>{};
        for (final c in root.descendants) {
          expect(() => metaOf(c.type), returnsNormally, reason: '$name.${c.name}: ${c.type}');
          expect(names.add(c.name.toLowerCase()), isTrue, reason: '$name: ${c.name} repetido');
          expect(isIdentifier(c.name) && !formMembers.contains(fieldName(c.name)), isTrue, reason: c.name);
          for (final d in c.meta.props.where((d) => d.type == PType.icon)) {
            final v = c.props[d.key] as String? ?? '';
            if (v.isNotEmpty) expect(radMaterialIcons.containsKey(v), isTrue, reason: '$name.${c.name}.${d.key}: $v');
          }
          for (final e in c.events.keys) {
            expect(c.meta.events, contains(e), reason: '$name.${c.name}: evento $e');
          }
        }

        // Cada procedimento de evento ligado no desenho está escrito na unidade.
        final wired = {
          for (final c in [root, ...root.descendants]) ...c.events.values,
        };
        expect(listHandlers(code), containsAll(wired), reason: '$name: procedimentos em falta');
        for (final h in wired) {
          // O duplo clique no designer tem de encontrar o procedimento (corpo com chavetas).
          expect(findHandler(code, h), isNotNull, reason: '$name: $h');
          expect(ensureHandler(code, formClassName(name), h).code, code, reason: '$name: $h duplicado');
        }
        expect(code, contains('class ${formClassName(name)} extends ${formClassName(name)}Base'));

        // Os outros formulários usados têm o import (o "uses" que o IDE juntaria ao gravar).
        for (final other in allClasses.difference({formClassName(name)})) {
          if (RegExp('\\b$other\\b').hasMatch(code)) {
            expect(code, contains("import '${unitName(other.substring(1))}.dart';"), reason: '$name usa $other');
          }
        }
      }

      // Todo o código Dart do projeto lê-se sem erros de sintaxe.
      for (final e in dartFiles.entries) {
        expect(_syntaxErrors(e.value), isEmpty, reason: e.key);
      }

      // Abrir o projeto outra vez dá os mesmos formulários e o mesmo código.
      final (again, reopened) = await io.openProject(proj.file);
      expect(again.forms, proj.forms);
      for (var i = 0; i < forms.length; i++) {
        final f = forms.firstWhere((x) => x.root.name == reopened[i].root.name);
        expect(encodeForm(reopened[i].root), encodeForm(f.root));
        expect(reopened[i].code, f.code);
      }

      // A pasta tem de estar vazia: criar outra vez no mesmo sítio falha.
      expect(
        () => io.createProject(name: t.defaultName, parentDir: temp.path, template: t, log: (_, _) {}),
        throwsA(isA<RadError>()),
      );
    });
  }
}
