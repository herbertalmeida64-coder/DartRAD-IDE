// m5-ide-1-2-5 (Ctrl+.): as correções rápidas, com o servidor falso de test/lsp_falso.dart.
// Decisão A do Líder: só `quickfix` e `source.organizeImports` (os refactor ficam fora); uma ação com
// `edit` aplica-se com as regras do F2, tudo ou nada; uma com `command` corre o executeCommand, e o
// workspace/applyEdit que o servidor manda de volta passa pelas mesmas regras e só é aceite DURANTE o
// comando; fora dele, recusa-se. Nunca sem o clique do utilizador, e sem "corrigir tudo".
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/lsp_cliente.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/code_insight.dart';
import 'package:dartrad_studio/ide/controller.dart';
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

  CodeInsight fakeInsight({Object? actions, Object? commandEdit}) => CodeInsight(
    log: (t, {warning = false}) {},
    memoryReader: (pid) async => null,
    clientFactory: (dart) => DartLanguageClient(
      dartExecutable: dart,
      stopGrace: const Duration(milliseconds: 50),
      killTree: (_) async {},
      starter: (exe, args, {workingDirectory}) async {
        final f = FakeLspProcess(codeActionResult: actions, commandEdit: commandEdit);
        servers.add(f);
        return f;
      },
    ),
  );

  setUp(() {
    servers = [];
    dir = Directory.systemTemp.createTempSync('dartrad_ctrl_ponto');
    File(path('lib/app/usa.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('void f() {\n  final x = Cliente();\n}\n');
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

  Map<String, Object?> importEdit(String file) => {
    'changes': {
      Uri.file(path(file)).toString(): [
        {'range': range(0, 0, 0), 'newText': "import 'cliente.dart';\n"},
      ],
    },
  };

  List<Map<String, Object?>> actions() => [
    {'title': "Import library 'cliente.dart'", 'kind': 'quickfix', 'edit': importEdit('lib/app/usa.dart')},
    {'title': 'Extract Method', 'kind': 'refactor.extract', 'edit': importEdit('lib/app/usa.dart')},
    {
      'title': 'Organize Imports',
      'kind': 'source.organizeImports',
      'command': {'title': 'Organize Imports', 'command': 'edit.organizeImports', 'arguments': <Object>[]},
    },
    {'title': 'Sort Members', 'kind': 'source.sortMembers'},
  ];

  test('o cliente anuncia o codeActionLiteralSupport só com quickfix e organizeImports', () async {
    final ins = fakeInsight(actions: actions());
    final ctl = await open(ins);
    final init = servers.single.received.firstWhere((m) => m['method'] == 'initialize');
    final caps = ((init['params']! as Map)['capabilities']! as Map)['textDocument']! as Map;
    final kinds = (((caps['codeAction']! as Map)['codeActionLiteralSupport']! as Map)['codeActionKind']! as Map)['valueSet'];
    expect(kinds, unorderedEquals(['quickfix', 'source.organizeImports']));
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('a lista fica só com quickfix e organizeImports (sem refactor nem sortMembers)', () async {
    final ins = fakeInsight(actions: actions());
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final list = await ctl.codeActionsAt(usa, usa.text.indexOf('Cliente'));
    expect(list.map((a) => a.title), ["Import library 'cliente.dart'", 'Organize Imports']);
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('uma ação com edit aplica-se no editor, com desfazer', () async {
    final ins = fakeInsight(actions: actions());
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final before = usa.text;
    final list = await ctl.codeActionsAt(usa, usa.text.indexOf('Cliente'));
    expect(await ctl.applyCodeAction(list.first), isNull);
    expect(usa.text, startsWith("import 'cliente.dart';\n"));
    expect(ctl.undoSymbolRename(), isTrue);
    expect(usa.text, before);
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('uma ação com edit num .g.dart recusa-se inteira', () async {
    File(path('lib/forms/form1.g.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('// gerado\n');
    final ins = fakeInsight(
      actions: [
        {
          'title': 'Fix',
          'kind': 'quickfix',
          'edit': {
            'changes': {
              ...(importEdit('lib/app/usa.dart')['changes']! as Map<String, Object?>),
              ...(importEdit('lib/forms/form1.g.dart')['changes']! as Map<String, Object?>),
            },
          },
        },
      ],
    );
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final before = usa.text;
    final list = await ctl.codeActionsAt(usa, 0);
    expect(await ctl.applyCodeAction(list.single), contains('gerado'));
    expect(usa.text, before);
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('uma ação com command: o applyEdit do servidor é aceite durante o comando e aplica-se', () async {
    final ins = fakeInsight(actions: actions(), commandEdit: importEdit('lib/app/usa.dart'));
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final list = await ctl.codeActionsAt(usa, 0);
    final organize = list.firstWhere((a) => a.title == 'Organize Imports');
    expect(await ctl.applyCodeAction(organize), isNull);
    expect(servers.single.applyEditResults.single, containsPair('applied', true));
    expect(usa.text, startsWith("import 'cliente.dart';\n"));
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('revisão HIGH 4: um comando de cada vez (o segundo não troca nem apaga o handler do primeiro)', () async {
    final c = DartLanguageClient(
      dartExecutable: 'dart',
      stopGrace: const Duration(milliseconds: 50),
      killTree: (_) async {},
      starter: (e, a, {workingDirectory}) async {
        final f = FakeLspProcess(commandEdit: importEdit('lib/app/usa.dart'));
        servers.add(f);
        return f;
      },
    );
    await c.start(dir.path);
    var first = 0;
    final a = c.executeCommand('x', const [], (_) {
      first++;
      return true;
    });
    final b = await c.executeCommand('y', const [], (_) => true);
    expect(b, isFalse, reason: 'o segundo comando, com o primeiro a correr, é recusado');
    expect(await a, isTrue);
    expect(first, 1, reason: 'o applyEdit do primeiro foi ao handler do primeiro');
    await c.dispose();
  });

  test('um applyEdit fora de um comando é recusado e não muda nada', () async {
    final ins = fakeInsight(actions: actions());
    final ctl = await open(ins);
    final usa = ctl.activeFile!.code;
    final before = usa.text;
    servers.single.sendApplyEdit(importEdit('lib/app/usa.dart'));
    for (var i = 0; i < 50 && servers.single.applyEditResults.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(servers.single.applyEditResults.single, containsPair('applied', false));
    expect(usa.text, before);
    await ctl.closeProject();
    await ins.shutdown();
  });
}
