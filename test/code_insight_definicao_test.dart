// m5-ide-1-2-2, fatia 2: ir para a definição e o hover no IDE (controlador e editor), com o
// servidor falso de test/lsp_falso.dart.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/git_local.dart';
import 'package:dartrad_studio/core/lsp_cliente.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/code_insight.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/code_editor.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'lsp_falso.dart';

CodeInsight fakeInsight({Object? definition, Object? hover}) => CodeInsight(
  log: (t, {warning = false}) {},
  memoryReader: (pid) async => null,
  clientFactory: (dart) => DartLanguageClient(
    dartExecutable: dart,
    stopGrace: const Duration(milliseconds: 50),
    killTree: (_) async {},
    starter: (exe, args, {workingDirectory}) async => FakeLspProcess(definitionResult: definition, hoverResult: hover),
  ),
);

Map<String, Object?> at(String path, int line, int col) => {
  'uri': Uri.file(path).toString(),
  'range': {
    'start': {'line': line, 'character': col},
    'end': {'line': line, 'character': col + 1},
  },
};

void main() {
  group('no controlador', () {
    late Directory dir;
    String path(String rel) => p.join(dir.path, rel);

    setUp(() {
      dir = Directory.systemTemp.createTempSync('dartrad_definicao');
      File(path('lib/app/cliente.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync('// cliente\nclass Cliente {\n  String nome = "";\n}\n');
      File(path('lib/app/usa.dart')).writeAsStringSync("import 'cliente.dart';\nfinal c = Cliente();\n");
    });
    tearDown(() => dir.deleteSync(recursive: true));

    Future<StudioController> open(CodeInsight ins) async {
      // De confiança (m5-ide-1-2-7): sem ela o Code Insight não arranca.
      final ctl = StudioController(
        settings: StudioSettings()..gitTrusted.add(gitTrustKey(gitTrustRoot(dir.path))),
        runtimeSource: '// runtime',
        insight: ins,
      );
      ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
      await ins.projectOpened(dir.path, 'dart');
      expect(ctl.openFile(path('lib/app/usa.dart')), isTrue);
      return ctl;
    }

    test('dentro do projeto abre o ficheiro e põe o cursor na linha e coluna da definição', () async {
      final ins = fakeInsight(definition: at(path('lib/app/cliente.dart'), 1, 6));
      final ctl = await open(ins);
      final usa = ctl.activeFile!.code;
      expect(await ctl.goToDefinition(usa, usa.text.indexOf('Cliente()')), isTrue);
      final f = ctl.activeFile!;
      expect(p.equals(f.path, path('lib/app/cliente.dart')), isTrue);
      final caret = f.code.selection.baseOffset;
      expect(f.code.text.substring(caret, caret + 7), 'Cliente');
      await ctl.closeProject();
      await ins.shutdown();
    });

    test('fora do projeto (SDK, pacotes) não abre nada: diz onde é nas Mensagens', () async {
      final sdk = p.join(Directory.systemTemp.path, 'sdk', 'lib', 'core', 'string.dart');
      final ins = fakeInsight(definition: [at(sdk, 99, 0)]);
      final ctl = await open(ins);
      final usa = ctl.activeFile!.code;
      expect(await ctl.goToDefinition(usa, 5), isFalse);
      expect(ctl.files, hasLength(1));
      expect(ctl.messages.last.text, contains('string.dart:100:1'));
      await ctl.closeProject();
      await ins.shutdown();
    });

    test('sem definição, nada muda', () async {
      final ins = fakeInsight();
      final ctl = await open(ins);
      final usa = ctl.activeFile!.code;
      expect(await ctl.goToDefinition(usa, 0), isFalse);
      expect(p.equals(ctl.activeFile!.path, path('lib/app/usa.dart')), isTrue);
      await ctl.closeProject();
      await ins.shutdown();
    });

    test('o hover devolve o texto do servidor; sem Code Insight, null', () async {
      final ins = fakeInsight(
        hover: {
          'contents': {'kind': 'markdown', 'value': '```dart\nclass Cliente\n```'},
        },
      );
      final ctl = await open(ins);
      final usa = ctl.activeFile!.code;
      expect(ctl.codeInsightOn, isTrue);
      expect(await ctl.hoverAt(usa, 30), 'class Cliente');
      final semInsight = StudioController(settings: StudioSettings(), runtimeSource: '// runtime');
      expect(await semInsight.hoverAt(usa, 30), isNull);
      expect(semInsight.codeInsightOn, isFalse);
      await ctl.closeProject();
      await ins.shutdown();
    });
  });

  group('no editor', () {
    Future<(List<int>, List<int>, GlobalKey<CodeEditorState>)> pump(WidgetTester t, {bool withInsight = true}) async {
      final defs = <int>[], hovers = <int>[];
      final key = GlobalKey<CodeEditorState>();
      final code = TextEditingController(text: 'abc\nfinal x = 1;\n');
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 600,
              height: 300,
              child: CodeEditor(
                key: key,
                controller: code,
                onDefinition: withInsight ? (off) async => defs.add(off) : null,
                onHover: withInsight
                    ? (off) async {
                        hovers.add(off);
                        return 'final int x';
                      }
                    : null,
              ),
            ),
          ),
        ),
      );
      return (defs, hovers, key);
    }

    testWidgets('Ctrl+F12 vai para a definição do que está no cursor (o F12 não)', (t) async {
      final (defs, _, _) = await pump(t);
      await t.tap(find.byType(TextField));
      final field = t.widget<TextField>(find.byType(TextField));
      field.controller!.selection = const TextSelection.collapsed(offset: 10);
      await t.sendKeyEvent(LogicalKeyboardKey.f12);
      expect(defs, isEmpty, reason: 'o F12 sozinho é do IDE (alterna o desenho e o código, como no Delphi)');
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.f12);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(defs, [10]);
    });

    testWidgets('a grelha: fora do texto (à esquerda ou depois do fim da linha), null', (t) async {
      final (_, _, key) = await pump(t);
      final s = key.currentState!;
      expect(s.offsetAt(const Offset(1000, 10)), isNull);
      expect(s.offsetAt(const Offset(-5, 10)), isNull);
    });

    testWidgets('sem Code Insight, F12 não faz nada e não há hover', (t) async {
      final (defs, hovers, _) = await pump(t, withInsight: false);
      await t.tap(find.byType(TextField));
      await t.sendKeyEvent(LogicalKeyboardKey.f12);
      expect(defs, isEmpty);
      expect(hovers, isEmpty);
      expect(find.byKey(const ValueKey('code-hover')), findsNothing);
    });

    testWidgets('o rato parado sobre uma palavra mostra o hover; mexer esconde-o', (t) async {
      final (_, hovers, key) = await pump(t);
      final s = key.currentState!;
      // Procura, pela grelha do próprio editor, um ponto sobre o "f" de "final" (offset 4).
      Offset? inside;
      for (var y = 0.0; y < 80 && inside == null; y += 1) {
        for (var x = 0.0; x < 120 && inside == null; x += 1) {
          if (s.offsetAt(Offset(x, y)) == 4) inside = Offset(x, y);
        }
      }
      expect(inside, isNotNull);
      final origin = t.getTopLeft(find.byType(TextField));
      final g = await t.createGesture(kind: PointerDeviceKind.mouse);
      await g.addPointer(location: origin + inside!);
      await g.moveTo(origin + inside + const Offset(0.5, 0));
      await t.pump(CodeEditor.hoverDelay + const Duration(milliseconds: 50));
      await t.pump();
      expect(hovers, isNotEmpty);
      expect(find.text('final int x'), findsOneWidget);
      await g.moveTo(origin + const Offset(400, 200));
      await t.pump();
      expect(find.text('final int x'), findsNothing);
      await g.removePointer();
      await t.pump(CodeEditor.hoverDelay * 2);
    });
  });
}
