// m5-ide-1-2-5 (F2), 3.º passo: o F2 no controlador, com o servidor falso de test/lsp_falso.dart.
// Decisão A do Líder: os nomes do desenhador recusam-se sem chegar ao servidor; antes de aplicar, a
// lista dos ficheiros e o número de alterações; tudo ou nada; um só desfazer repõe os bytes; se um
// ficheiro mudou entre a resposta e a aplicação, recusa-se tudo.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/lsp_cliente.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/code_insight.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/code_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'lsp_falso.dart';

Map<String, Object?> range(int l, int a, int b) => {
  'start': {'line': l, 'character': a},
  'end': {'line': l, 'character': b},
};

void main() {
  late Directory dir;
  String path(String rel) => p.join(dir.path, rel);
  late List<FakeLspProcess> servers;

  CodeInsight fakeInsight({Object? prepare, Object? rename}) => CodeInsight(
    log: (t, {warning = false}) {},
    memoryReader: (pid) async => null,
    clientFactory: (dart) => DartLanguageClient(
      dartExecutable: dart,
      stopGrace: const Duration(milliseconds: 50),
      killTree: (_) async {},
      starter: (exe, args, {workingDirectory}) async {
        final f = FakeLspProcess(prepareRenameResult: prepare, renameResult: rename);
        servers.add(f);
        return f;
      },
    ),
  );

  setUp(() {
    servers = [];
    dir = Directory.systemTemp.createTempSync('dartrad_f2');
    File(path('lib/app/cliente.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('class Cliente {\n  int total = 0;\n}\n');
    File(path('lib/app/usa.dart')).writeAsStringSync("import 'cliente.dart';\nint soma(Cliente c) => c.total;\nTForm1? f;\n");
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<StudioController> open(CodeInsight ins) async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '// runtime', insight: ins);
    ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    await ins.projectOpened(dir.path, 'dart');
    expect(ctl.openFile(path('lib/app/usa.dart')), isTrue);
    return ctl;
  }

  Map<String, Object?> totalEdit(String newName) => {
    'changes': {
      Uri.file(path('lib/app/cliente.dart')).toString(): [
        {'range': range(1, 6, 11), 'newText': newName},
      ],
      Uri.file(path('lib/app/usa.dart')).toString(): [
        {'range': range(1, 25, 30), 'newText': newName},
      ],
    },
  };

  bool asked(String method) => servers.any((s) => s.received.any((m) => m['method'] == method));

  test('o nome do desenhador recusa-se sem chegar ao servidor', () async {
    final ins = fakeInsight(prepare: {'range': range(2, 0, 6), 'placeholder': 'TForm1'});
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final r = await ctl.prepareSymbolRename(usa, usa.text.indexOf('TForm1') + 2);
    expect(r.name, isNull);
    expect(r.refusal, contains('Inspetor'));
    expect(asked('textDocument/prepareRename'), isFalse);
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('o servidor recusa o prepare: diz porquê e não abre nada', () async {
    final ins = fakeInsight();
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final r = await ctl.prepareSymbolRename(usa, usa.text.indexOf('soma'));
    expect(r.name, isNull);
    expect(r.refusal, isNotNull);
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('um nome novo inválido recusa-se antes do servidor', () async {
    final ins = fakeInsight(rename: totalEdit('class'));
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final plan = await ctl.planSymbolRename(usa, usa.text.indexOf('total'), 'class');
    expect(plan.refusal, isNotNull);
    expect(asked('textDocument/rename'), isFalse);
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('aplica no separador aberto e no disco, conta as alterações, e um desfazer repõe os bytes', () async {
    final ins = fakeInsight(prepare: {'range': range(1, 25, 30), 'placeholder': 'total'}, rename: totalEdit('valor'));
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final before = usa.text, beforeDisk = File(path('lib/app/cliente.dart')).readAsBytesSync();
    final off = usa.text.indexOf('total');
    expect((await ctl.prepareSymbolRename(usa, off)).name, 'total');
    final plan = await ctl.planSymbolRename(usa, off, 'valor');
    expect(plan.refusal, isNull);
    expect(plan.changes, 2);
    expect(plan.files.keys.map(p.basename), unorderedEquals(['cliente.dart', 'usa.dart']));
    expect(ctl.applySymbolRename(plan), isNull);
    expect(usa.text, contains('c.valor'), reason: 'o separador aberto muda no editor (fica por gravar)');
    expect(File(path('lib/app/cliente.dart')).readAsStringSync(), contains('int valor = 0;'));
    expect(ctl.messages.last.text, contains('2'));
    expect(ctl.undoSymbolRename(), isTrue);
    expect(usa.text, before);
    expect(File(path('lib/app/cliente.dart')).readAsBytesSync(), beforeDisk);
    expect(ctl.undoSymbolRename(), isFalse, reason: 'só um desfazer');
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('revisão HIGH 1: o que se escreve no editor durante o pedido ao servidor recusa tudo', () async {
    final ins = fakeInsight(rename: totalEdit('valor'));
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final pending = ctl.planSymbolRename(usa, usa.text.indexOf('total'), 'valor');
    usa.text = '// escrito durante o pedido\n${usa.text}';
    final plan = await pending;
    final why = plan.refusal ?? ctl.applySymbolRename(plan);
    expect(why, contains('usa.dart'));
    expect(usa.text, isNot(contains('valor')));
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('2.ª revisão HIGH: com o caminho do servidor noutras maiúsculas, o escrito durante o pedido também recusa', () async {
    if (!Platform.isWindows) return;
    final upper = {
      'changes': {
        Uri.file(path('lib/app/usa.dart').toUpperCase()).toString(): [
          {'range': range(1, 25, 30), 'newText': 'valor'},
        ],
      },
    };
    final ins = fakeInsight(rename: upper);
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final pending = ctl.planSymbolRename(usa, usa.text.indexOf('total'), 'valor');
    // Escrito na mesma linha, antes do nome: as colunas do servidor já não apontam para "total".
    usa.text = usa.text.replaceFirst('int soma(', 'int somatorio(');
    final plan = await pending;
    final why = plan.refusal ?? ctl.applySymbolRename(plan);
    expect(why, isNotNull, reason: 'as edições do texto antigo não podem ir para o texto novo');
    expect(usa.text, isNot(contains('valor')));
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('LOW: fechar o projeto esquece o desfazer da mudança de nome', () async {
    final ins = fakeInsight(rename: totalEdit('valor'));
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final plan = await ctl.planSymbolRename(usa, usa.text.indexOf('total'), 'valor');
    expect(ctl.applySymbolRename(plan), isNull);
    expect(ctl.canUndoSymbolRename, isTrue);
    await ctl.closeProject();
    expect(ctl.canUndoSymbolRename, isFalse, reason: 'o desfazer era do projeto fechado');
    expect(ctl.undoSymbolRename(), isFalse);
    await ins.shutdown();
  });

  test('LOW: sem projeto aberto, a aplicação recusa (não grava no disco)', () async {
    final ins = fakeInsight(rename: totalEdit('valor'));
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final plan = await ctl.planSymbolRename(usa, usa.text.indexOf('total'), 'valor');
    final antes = File(path('lib/app/cliente.dart')).readAsStringSync();
    await ctl.closeProject();
    expect(ctl.applySymbolRename(plan), isNotNull);
    expect(File(path('lib/app/cliente.dart')).readAsStringSync(), antes);
    await ins.shutdown();
  });

  test('um ficheiro que mudou entre a resposta e a aplicação recusa tudo', () async {
    final ins = fakeInsight(rename: totalEdit('valor'));
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final plan = await ctl.planSymbolRename(usa, usa.text.indexOf('total'), 'valor');
    File(path('lib/app/cliente.dart')).writeAsStringSync('class Cliente {\n  int total = 1;\n}\n');
    final why = ctl.applySymbolRename(plan);
    expect(why, contains('cliente.dart'));
    expect(usa.text, isNot(contains('valor')));
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('uma edição num .g.dart recusa tudo', () async {
    File(path('lib/forms/form1.g.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('// gerado\nint total = 0;\n');
    final ins = fakeInsight(
      rename: {
        'changes': {
          ...(totalEdit('valor')['changes']! as Map<String, Object?>),
          Uri.file(path('lib/forms/form1.g.dart')).toString(): [
            {'range': range(1, 4, 9), 'newText': 'valor'},
          ],
        },
      },
    );
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final plan = await ctl.planSymbolRename(usa, usa.text.indexOf('total'), 'valor');
    expect(plan.refusal, contains('gerado'));
    expect(plan.files, isEmpty);
    await ctl.closeProject();
    await ins.shutdown();
  });

  testWidgets('no editor, o F2 pede a mudança de nome e o Ctrl+. as correções, no cursor; o Ctrl+F2 não', (t) async {
    final code = TextEditingController(text: 'int total = 0;');
    final focus = FocusNode();
    final got = <int>[], fixes = <int>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CodeEditor(
            controller: code,
            focusNode: focus,
            onRename: (off) async => got.add(off),
            onQuickFix: (off) async => fixes.add(off),
          ),
        ),
      ),
    );
    focus.requestFocus();
    await t.pump();
    code.selection = const TextSelection.collapsed(offset: 6);
    await t.sendKeyEvent(LogicalKeyboardKey.f2);
    expect(got, [6]);
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.f2);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(got, [6], reason: 'o Ctrl+F2 é o Parar');
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.period);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(fixes, [6], reason: 'o Ctrl+. pede as correções no cursor');
    focus.dispose();
    code.dispose();
  });
}
