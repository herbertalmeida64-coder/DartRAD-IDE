// m5-ide-1-2-2, fatia 3: completar pelo servidor, ajuda de assinatura, referências e código de
// fora só para leitura, com o servidor falso de test/lsp_falso.dart. As quatro condições do Líder:
// 1) as do DartRAD primeiro e sempre, as do servidor juntam-se sem repetir, e sem servidor fica
//    como hoje; 2) um import só na zona dos import do utilizador, nunca nas zonas geradas;
// 3) a resposta tem prazo e não prende a escrita; 4) o código de fora só se lê.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/insight.dart';
import 'package:dartrad_studio/core/lsp_cliente.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/code_insight.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/project_files.dart';
import 'package:dartrad_studio/ui/code_editor.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'lsp_falso.dart';

Map<String, Object?> item(String label, {int kind = 7, String? detail, List<Object>? imports, String? insert}) => {
  'label': label,
  'kind': kind,
  'detail': ?detail,
  'insertText': ?insert,
  'additionalTextEdits': ?imports,
};

Map<String, Object?> importEdit(int line, String uri) => {
  'range': {
    'start': {'line': line, 'character': 0},
    'end': {'line': line, 'character': 0},
  },
  'newText': "import '$uri';\n",
};

CodeInsight fakeInsight({
  Object? completion,
  Duration delay = Duration.zero,
  Object? resolve,
  Object? signature,
  Object? references,
  Object? definition,
}) => CodeInsight(
  log: (t, {warning = false}) {},
  memoryReader: (pid) async => null,
  clientFactory: (dart) => DartLanguageClient(
    dartExecutable: dart,
    stopGrace: const Duration(milliseconds: 50),
    killTree: (_) async {},
    starter: (exe, args, {workingDirectory}) async => FakeLspProcess(
      completionResult: completion,
      completionDelay: delay,
      resolveResult: resolve,
      signatureResult: signature,
      referencesResult: references,
      definitionResult: definition,
    ),
  ),
);

void main() {
  group('regras puras', () {
    const local = [Member('button1', 'componente', 'TButton'), Member('caption', 'propriedade', 'String')];

    test('condição 1: as do DartRAD primeiro e todas; as do servidor depois, só as do prefixo, sem repetir', () {
      final server = [
        const Member('caption', 'propriedade', 'String', source: 1),
        const Member('capitalize', 'método', 'String', source: 1),
        const Member('zzz', 'método', '', source: 1),
        const Member('capitalize', 'método', 'String', source: 1),
      ];
      final m = mergeSuggestions(local, server, 'cap');
      expect(m.map((x) => x.name), ['button1', 'caption', 'capitalize']);
      expect(m.take(2), local, reason: 'as do DartRAD nunca desaparecem nem mudam de lugar');
      expect(mergeSuggestions(local, const [], 'cap'), local);
    });

    test('as sugestões do servidor: lista ou CompletionList, textEdit, snippets e o nome sem parâmetros', () {
      final l = parseCompletions({
        'isIncomplete': false,
        'items': [
          item('soma(…)', kind: 2, detail: 'int', insert: r'soma(${1:a}, ${2:b})$0')..['insertTextFormat'] = 2,
          {
            'label': 'Cliente',
            'kind': 7,
            'textEdit': {
              'range': {
                'start': {'line': 0, 'character': 0},
                'end': {'line': 0, 'character': 2},
              },
              'newText': 'Cliente',
            },
          },
          {'label': ''},
        ],
      });
      expect(l.map((c) => c.insertText), ['soma(a, b)', 'Cliente']);
      final m = memberOfCompletion(l.first);
      expect((m.name, m.kind, m.label, m.insert, m.fromServer), ('soma', 'método', 'soma(…)', 'soma(a, b)', true));
      expect(parseCompletions(null), isEmpty);
      expect(plainSnippet(r'f(${1:x})$0'), 'f(x)');
    });

    test('a assinatura ativa', () {
      expect(
        signatureText({
          'signatures': [
            {'label': 'soma(int a, int b)'},
            {'label': 'soma(double a)'},
          ],
          'activeSignature': 1,
        }),
        'soma(double a)',
      );
      expect(signatureText({'signatures': <Object>[]}), isNull);
    });

    test('condição 2: a zona dos import acaba na primeira linha de código', () {
      final unit = initialUserUnit('Form1');
      final end = importZoneEnd(unit);
      expect(unit.split('\n')[end], startsWith('class TForm1'));
      final edit = LspTextEdit(end - 1, 0, end - 1, 0, "import 'package:intl/intl.dart';\n");
      expect(isImportZoneEdit(unit, edit), isTrue);
      expect(isImportZoneEdit(unit, LspTextEdit(end + 1, 0, end + 1, 0, "import 'x.dart';\n")), isFalse);
      expect(isImportZoneEdit(unit, const LspTextEdit(0, 0, 0, 0, 'void hack() {}\n')), isFalse);
    });
  });

  group('cliente', () {
    test('condição 3: passado o prazo, vazio (sem esperar pela resposta tardia)', () async {
      final c = DartLanguageClient(
        dartExecutable: 'dart',
        killTree: (_) async {},
        starter: (e, a, {workingDirectory}) async =>
            FakeLspProcess(completionResult: [item('tarde')], completionDelay: const Duration(milliseconds: 300)),
      );
      await c.start('/a');
      final sw = Stopwatch()..start();
      expect(await c.completion('/a/lib/x.dart', 0, 0, within: const Duration(milliseconds: 50)), isEmpty);
      expect(sw.elapsedMilliseconds, lessThan(250));
      expect((await c.completion('/a/lib/x.dart', 0, 0, within: const Duration(seconds: 2))).single.label, 'tarde');
      await c.dispose();
    });
  });

  group('no controlador', () {
    late Directory dir;
    String path(String rel) => p.join(dir.path, rel);

    setUp(() {
      dir = Directory.systemTemp.createTempSync('dartrad_completar');
      File(path('lib/forms/form1.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync(initialUserUnit('Form1'));
      File(path('lib/forms/form1.rform')).writeAsStringSync('{}');
      File(path('lib/forms/form1.g.dart')).writeAsStringSync('// GERADO\nclass TForm1Base {}\n');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    Future<StudioController> open(CodeInsight ins) async {
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '// runtime', insight: ins);
      ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
      await ins.projectOpened(dir.path, 'dart');
      ins.track(path('lib/forms/form1.dart'), ctl.docs.single.code);
      return ctl;
    }

    test('condição 2 (com um .rform): o import vai para a zona dos import da unidade do formulário', () async {
      final unit = initialUserUnit('Form1');
      final end = importZoneEnd(unit);
      final ins = fakeInsight(
        completion: [
          item('DateFormat', imports: [importEdit(end - 1, 'package:intl/intl.dart')]),
        ],
      );
      final ctl = await open(ins);
      final code = ctl.docs.single.code;
      final at = code.text.indexOf('{') + 1;
      const typed = '\n  final f = DateFormat';
      code
        ..text = code.text.replaceRange(at, at, '$typed;')
        ..selection = TextSelection.collapsed(offset: at + typed.length);
      final caretWord = code.text.substring(code.selection.baseOffset - 10, code.selection.baseOffset);
      final sugg = await ctl.serverCompletions(code, code.selection.baseOffset);
      expect(sugg.single.name, 'DateFormat');
      expect(await ctl.addImportsFor(code, sugg.single), 1);
      final lines = code.text.split('\n');
      expect(lines.indexWhere((l) => l.contains('package:intl/intl.dart')), lessThan(importZoneEnd(code.text)));
      expect(
        code.text.substring(code.selection.baseOffset - 10, code.selection.baseOffset),
        caretWord,
        reason: 'o cursor fica onde estava, no texto que escreveu',
      );
      expect(await ctl.addImportsFor(code, sugg.single), 0, reason: 'um import que já lá está não se repete');
      await ctl.closeProject();
      await ins.shutdown();
    });

    test('condição 2: uma edição fora da zona dos import ou num ficheiro gerado recusa-se', () async {
      final ins = fakeInsight(
        completion: [
          item(
            'Mau',
            imports: [
              {
                'range': {
                  'start': {'line': 12, 'character': 0},
                  'end': {'line': 12, 'character': 0},
                },
                'newText': 'void hack() {}\n',
              },
            ],
          ),
        ],
      );
      final ctl = await open(ins);
      final code = ctl.docs.single.code;
      final before = code.text;
      final sugg = await ctl.serverCompletions(code, 5);
      expect(await ctl.addImportsFor(code, sugg.single), 0);
      expect(code.text, before);
      // No .g.dart (gerado a partir do .rform) nunca se acrescenta nada.
      expect(ctl.openFile(path('lib/forms/form1.g.dart')), isTrue);
      final gen = ctl.activeFile!;
      expect(gen.readOnly, isTrue);
      ins.track(gen.path, gen.code);
      final ok = await ctl.addImportsFor(gen.code, sugg.single);
      expect(ok, 0);
      expect(gen.code.text, startsWith('// GERADO'));
      expect(File(path('lib/forms/form1.g.dart')).readAsStringSync(), startsWith('// GERADO'));
      await ctl.closeProject();
      await ins.shutdown();
    });

    // Condição do Coordenador (08/12 23:42): passados 300 ms aparece a lista do DartRAD e a do servidor
    // junta-se quando chegar. Uma resposta que chega depois desse tempo não se perde.
    test('condição 3: uma resposta do servidor que chega depois dos 300 ms ainda vem (junta-se depois)', () async {
      final ins = fakeInsight(completion: [item('tardio')], delay: const Duration(milliseconds: 700));
      final ctl = await open(ins);
      final sugg = await ctl.serverCompletions(ctl.docs.single.code, 5);
      expect(sugg.map((m) => m.name), contains('tardio'));
      expect(codeInsightTypingDelay, const Duration(milliseconds: 300));
      await ctl.closeProject();
      await ins.shutdown();
    });

    test('condição 1: sem Code Insight não há sugestões do servidor (o completar fica como hoje)', () async {
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '// runtime');
      expect(await ctl.serverCompletions(TextEditingController(text: 'x'), 1), isEmpty);
      expect(ctl.codeInsightOn, isFalse);
    });

    test('referências: uma linha por sítio nas Mensagens; um clique abre', () async {
      final f = path('lib/forms/form1.dart');
      final ins = fakeInsight(
        references: [
          for (final l in [3, 9])
            {
              'uri': Uri.file(f).toString(),
              'range': {
                'start': {'line': l, 'character': 2},
                'end': {'line': l, 'character': 5},
              },
            },
        ],
      );
      final ctl = await open(ins);
      expect(await ctl.findReferences(ctl.docs.single.code, 3), 2);
      final lines = ctl.messages.map((m) => m.text).toList();
      expect(lines, containsAll(['  lib/forms/form1.dart:4:3', '  lib/forms/form1.dart:10:3']));
      expect(ctl.messages.last.action, isNotNull);
      await ctl.closeProject();
      await ins.shutdown();
    });

    test('condição 4: o código de fora abre só para leitura, não se grava e não é do projeto', () async {
      final outside = File(p.join(Directory.systemTemp.path, 'sdk_${dir.hashCode}.dart'))
        ..writeAsStringSync('class String {}\n');
      addTearDown(outside.deleteSync);
      final ins = fakeInsight(
        definition: {
          'uri': Uri.file(outside.path).toString(),
          'range': {
            'start': {'line': 0, 'character': 6},
            'end': {'line': 0, 'character': 12},
          },
        },
      );
      final ctl = await open(ins);
      expect(await ctl.goToDefinition(ctl.docs.single.code, 3), isTrue);
      final ext = ctl.activeFile!;
      expect((ext.readOnly, ext.note), (true, externalNote));
      ext.code.text = 'mudado';
      expect(ctl.saveFile(ext), isTrue);
      expect(outside.readAsStringSync(), 'class String {}\n', reason: 'sem Guardar');
      expect(ins.pathOf(ext.code), isNull, reason: 'não vai ao servidor como ficheiro do projeto');
      expect(p.isWithin(dir.path, ext.path), isFalse);
      await ctl.closeProject();
      await ins.shutdown();
    });
  });

  group('no editor', () {
    Future<(TextEditingController, List<Member>)> pump(
      WidgetTester t, {
      Future<List<Member>> Function(int)? server,
    }) async {
      final accepted = <Member>[];
      final code = TextEditingController(text: 'bu');
      t.view.physicalSize = const Size(1440, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: ideTheme(),
          home: Scaffold(
            body: SizedBox(
              width: 600,
              height: 300,
              child: CodeEditor(
                controller: code,
                insight: (before, explicit) => explicit
                    ? (items: const [Member('button1', 'componente', 'TButton')], prefix: identifierPrefix(before))
                    : null,
                serverComplete: server,
                onAcceptServer: (m) async => accepted.add(m),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.byType(TextField));
      await t.pump();
      code.selection = const TextSelection.collapsed(offset: 2);
      await t.pump();
      return (code, accepted);
    }

    Future<void> ctrlSpace(WidgetTester t) async {
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await t.pump();
    }

    testWidgets('condição 1: sem servidor, só as do DartRAD (como hoje)', (t) async {
      await pump(t);
      await ctrlSpace(t);
      expect(find.text('button1'), findsOneWidget);
    });

    testWidgets('condição 1: as do servidor juntam-se depois das do DartRAD, sem repetir', (t) async {
      await pump(
        t,
        server: (off) async => const [
          Member('button1', 'classe', '', source: 1),
          Member('buildContext', 'variável', 'BuildContext', source: 1),
        ],
      );
      await ctrlSpace(t);
      await t.pump();
      final state = t.state<CodeEditorState>(find.byType(CodeEditor));
      expect(state.suggestions.map((m) => m.name), ['button1', 'buildContext']);
      expect(state.suggestions.first.fromServer, isFalse);
    });

    testWidgets('condição 3: servidor lento: ficam as do DartRAD e a escrita continua', (t) async {
      final (code, _) = await pump(
        t,
        server: (off) => Future.delayed(const Duration(seconds: 5), () => const <Member>[]),
      );
      await ctrlSpace(t);
      final state = t.state<CodeEditorState>(find.byType(CodeEditor));
      expect(state.suggestions.map((m) => m.name), ['button1']);
      code.text = 'but';
      expect(code.text, 'but');
      await t.pump(const Duration(seconds: 6));
    });

    testWidgets('escolher uma sugestão do servidor avisa para os import', (t) async {
      final (code, accepted) = await pump(
        t,
        server: (off) async => const [Member('buildContext', 'variável', '', source: 1)],
      );
      await ctrlSpace(t);
      await t.pump();
      final state = t.state<CodeEditorState>(find.byType(CodeEditor));
      expect(state.suggestions.last.name, 'buildContext');
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pump();
      expect(code.text, 'buildContext');
      expect(accepted.single.name, 'buildContext');
    });
  });
}
