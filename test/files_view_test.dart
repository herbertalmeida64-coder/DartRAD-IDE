// A árvore dos ficheiros e os separadores dos ficheiros, nos dois estilos: no Clássico, o separador
// "Ficheiros" ao lado de "Estrutura"; no Moderno, a entrada "Ficheiros" na barra lateral. E a guarda
// do Clássico alargada: a arrumação de sempre, mais o separador "Ficheiros" e a lista do alvo.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/dialogs.dart' show saveAllOrExplain;
import 'package:dartrad_studio/ui/files_view.dart';
import 'package:dartrad_studio/ui/inspector.dart';
import 'package:dartrad_studio/ui/panels.dart';
import 'package:dartrad_studio/ui/run_target_menu.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('dartrad_arvore');
    File(p.join(dir.path, 'pubspec.yaml')).writeAsStringSync('name: app\n');
    File(p.join(dir.path, 'lib', 'app', 'cliente.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('class Cliente {}\n');
    File(p.join(dir.path, 'lib', 'forms', 'form1.g.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('// gerado\n');
    Directory(p.join(dir.path, 'build', 'windows')).createSync(recursive: true);
    Directory(p.join(dir.path, '.dart_tool')).createSync();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<StudioController> ide(WidgetTester t, {required String style}) async {
    t.view.physicalSize = Size(style == 'modern' ? 2560 : 1600, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    ideStyle.value = style;
    addTearDown(() => ideStyle.value = 'classic');
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    await t.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: StudioPage(ctl: ctl),
      ),
    );
    await t.pumpAndSettle();
    return ctl;
  }

  testWidgets('guarda do Clássico: a arrumação de sempre, com "Ficheiros" ao lado de "Estrutura" e o alvo', (t) async {
    await ide(t, style: 'classic');
    final tree = t.getRect(find.byType(StructureView));
    final inspector = t.getRect(find.byType(ObjectInspector));
    expect(tree.bottom, lessThan(inspector.top));
    expect(inspector.right, lessThan(720));
    expect(find.byKey(const ValueKey('left-tab-structure')), findsOneWidget);
    expect(find.byKey(const ValueKey('left-tab-files')), findsOneWidget);
    expect(find.byType(ProjectFilesView), findsNothing, reason: 'a estrutura continua a ser o que abre');
    expect(find.byType(RunTargetButton), findsOneWidget);
  });

  testWidgets('Clássico: a árvore abre ficheiros num separador, só leitura no gerado, e fecha-os', (t) async {
    final ctl = await ide(t, style: 'classic');
    await t.tap(find.byKey(const ValueKey('left-tab-files')));
    await t.pumpAndSettle();
    expect(find.byType(ProjectFilesView), findsOneWidget);
    // Sem build nem .dart_tool; a lib aberta.
    expect(find.byKey(const ValueKey('file-build')), findsNothing);
    expect(find.byKey(const ValueKey('file-.dart_tool')), findsNothing);
    expect(find.byKey(const ValueKey('file-lib/app')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('file-pubspec.yaml')));
    await t.pump(const Duration(milliseconds: 50));
    await t.tap(find.byKey(const ValueKey('file-pubspec.yaml')));
    await t.pumpAndSettle();
    expect(ctl.activeFile?.name, 'pubspec.yaml');
    expect(find.byKey(const ValueKey('file-tab-pubspec.yaml')), findsOneWidget);
    expect(find.byType(FileEditor), findsOneWidget);

    ctl.openFile(p.join(dir.path, 'lib', 'forms', 'form1.g.dart'));
    await t.pumpAndSettle();
    expect(find.textContaining('só de leitura (é refeito ao gravar)'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('file-tab-close-lib/forms/form1.g.dart')));
    await t.pumpAndSettle();
    expect(ctl.files.map((f) => f.name), ['pubspec.yaml']);
    // Os separadores Design/Código/Gerado voltam ao formulário.
    await t.tap(find.text('Design'));
    await t.pumpAndSettle();
    expect(ctl.activeFile, isNull);
  });

  testWidgets('mudou fora do IDE com alterações: a faixa pergunta qual fica', (t) async {
    final ctl = await ide(t, style: 'classic');
    ctl.openFile(p.join(dir.path, 'lib', 'app', 'cliente.dart'));
    final f = ctl.activeFile!;
    f.code.text = 'class Cliente { int? id; }\n';
    f.changedOnDisk = true;
    ctl.activateFile(f);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('file-load-disk')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('file-load-disk')));
    await t.pumpAndSettle();
    expect(f.code.text, 'class Cliente {}\n');
    expect(find.byKey(const ValueKey('file-load-disk')), findsNothing);
  });

  testWidgets('mudar o nome quando o gravar tudo falha: não muda, não perde as alterações e diz porquê', (t) async {
    final ctl = await ide(t, style: 'classic');
    await t.tap(find.byKey(const ValueKey('left-tab-files')));
    await t.pumpAndSettle();
    // O pubspec.yaml por resolver ("mudou fora do IDE"): o gravar tudo devolve false antes de gravar o
    // projeto (sem escritas assíncronas, que dentro do testWidgets não acabavam).
    ctl.openFile(p.join(dir.path, 'pubspec.yaml'));
    final f = ctl.activeFile!;
    f.code.text = 'name: app\ndescription: x\n';
    f.changedOnDisk = true;
    await t.pumpAndSettle();

    await t.tap(find.byKey(const ValueKey('file-pubspec.yaml')), buttons: kSecondaryButton);
    await t.pumpAndSettle();
    await t.tap(find.text('Mudar o nome…'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'outro.yaml');
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();

    expect(File(p.join(dir.path, 'pubspec.yaml')).existsSync(), isTrue);
    expect(File(p.join(dir.path, 'outro.yaml')).existsSync(), isFalse);
    expect(ctl.files, [f], reason: 'o separador continua aberto');
    expect(f.code.text, contains('description: x'), reason: 'as alterações não se perdem');
    expect(find.byKey(const ValueKey('files-rename-refused')), findsOneWidget, reason: 'um diálogo diz porquê');
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('files-rename-refused')), findsNothing);
  });

  testWidgets('mudar o nome com outro ficheiro por resolver: muda, porque esse não tem nada a ver', (t) async {
    final ctl = await ide(t, style: 'classic');
    await t.tap(find.byKey(const ValueKey('left-tab-files')));
    await t.pumpAndSettle();
    // O pubspec por resolver ("mudou fora do IDE") não impede mudar o nome do cliente.dart (por gravar).
    ctl.openFile(p.join(dir.path, 'pubspec.yaml'));
    ctl.activeFile!
      ..code.text = 'name: app\ndescription: x\n'
      ..changedOnDisk = true;
    ctl.openFile(p.join(dir.path, 'lib', 'app', 'cliente.dart'));
    ctl.activeFile!.code.text = 'class Cliente { int? id; }\n';
    await t.pumpAndSettle();
    // A pasta lib/app abre-se na árvore para o ficheiro aparecer.
    if (find.byKey(const ValueKey('file-lib/app/cliente.dart')).evaluate().isEmpty) {
      await t.tap(find.byKey(const ValueKey('file-lib/app')));
      await t.pumpAndSettle();
    }

    await t.tap(find.byKey(const ValueKey('file-lib/app/cliente.dart')), buttons: kSecondaryButton);
    await t.pumpAndSettle();
    await t.tap(find.text('Mudar o nome…'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'outro.dart');
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();

    expect(find.byKey(const ValueKey('files-rename-refused')), findsNothing);
    expect(File(p.join(dir.path, 'lib', 'app', 'cliente.dart')).existsSync(), isFalse);
    expect(File(p.join(dir.path, 'lib', 'app', 'outro.dart')).readAsStringSync(), contains('int? id'),
        reason: 'as alterações gravaram-se antes de mudar o nome');
  });

  testWidgets('gravar antes de sair ou fechar, quando falha: um diálogo diz que não se gravou tudo', (t) async {
    final ctl = await ide(t, style: 'classic');
    ctl.openFile(p.join(dir.path, 'pubspec.yaml'));
    ctl.activeFile!
      ..code.text = 'name: app\ndescription: x\n'
      ..changedOnDisk = true;
    await t.pumpAndSettle();
    final result = saveAllOrExplain(t.element(find.byType(StudioPage)), ctl);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('save-failed')), findsOneWidget);
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(await result, isFalse);
    expect(find.byKey(const ValueKey('save-failed')), findsNothing);
  });

  testWidgets('menu da árvore: na pasta dos formulários, mudar o nome e eliminar ficam desligados', (t) async {
    await ide(t, style: 'classic');
    await t.tap(find.byKey(const ValueKey('left-tab-files')));
    await t.pumpAndSettle();
    bool enabled(String text) =>
        t.widget<PopupMenuItem<String>>(find.widgetWithText(PopupMenuItem<String>, text)).enabled;

    await t.tap(find.byKey(const ValueKey('file-lib/forms')), buttons: kSecondaryButton);
    await t.pumpAndSettle();
    expect(enabled('Mudar o nome…'), isFalse);
    expect(enabled('Eliminar…'), isFalse);
    await t.tapAt(const Offset(5, 995));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const ValueKey('file-lib/app')), buttons: kSecondaryButton);
    await t.pumpAndSettle();
    expect(enabled('Mudar o nome…'), isTrue);
    expect(enabled('Eliminar…'), isTrue);
  });

  testWidgets('Moderno: "Ficheiros" na barra lateral troca a coluna da esquerda pela árvore', (t) async {
    final ctl = await ide(t, style: 'modern');
    expect(find.byType(ProjectFilesView), findsNothing);
    await t.tap(find.byKey(const ValueKey('rail-files')));
    await t.pumpAndSettle();
    expect(find.byType(ProjectFilesView), findsOneWidget);
    expect(find.byType(StructureView), findsNothing);
    ctl.openFile(p.join(dir.path, 'lib', 'app', 'cliente.dart'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('file-tab-lib/app/cliente.dart')), findsOneWidget);
    expect(find.byType(FileEditor), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('modern-view-design')));
    await t.pumpAndSettle();
    expect(ctl.activeFile, isNull);
    await t.tap(find.byKey(const ValueKey('rail-files')));
    await t.pumpAndSettle();
    expect(find.byType(StructureView), findsOneWidget);
  });

  // m5-ide-1-4-44: o duplo clique numa unidade de um formulário abre o formulário, cada ficheiro na sua vista.
  for (final style in ['classic', 'modern']) {
    for (final (ext, from, to) in [
      ('dart', EditorView.design, EditorView.code),
      ('rform', EditorView.code, EditorView.design),
      ('rform', EditorView.generated, EditorView.design),
    ]) {
      testWidgets('$style: duplo clique em form2.$ext, com a vista em ${from.name}, abre em ${to.name}', (t) async {
        for (final e in ['dart', 'rform']) {
          File(p.join(dir.path, 'lib', 'forms', 'form2.$e')).writeAsStringSync('');
        }
        final ctl = await ide(t, style: style);
        ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1', 'Form2'], mainForm: 'Form1'), [
          for (final n in ['Form1', 'Form2']) (root: newFormModel(n), code: initialUserUnit(n)),
        ]);
        ctl.setView(from);
        await t.pumpAndSettle();
        await t.tap(find.byKey(ValueKey(style == 'classic' ? 'left-tab-files' : 'rail-files')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('file-lib/forms')));
        await t.pumpAndSettle();

        final row = find.byKey(ValueKey('file-lib/forms/form2.$ext'));
        await t.tap(row);
        await t.pump(const Duration(milliseconds: 50));
        await t.tap(row);
        await t.pumpAndSettle();

        expect(ctl.active!.name, 'Form2');
        expect(ctl.activeFile, isNull, reason: 'abre o formulário, não um separador de ficheiro');
        expect(ctl.view, to);
      });
    }
  }
}
