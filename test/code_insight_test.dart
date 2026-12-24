// m5-ide-1-2-2, fatia 1: a ligação do Code Insight ao IDE (lib/ide/code_insight.dart), com o
// servidor falso de test/lsp_falso.dart, e o sublinhado dos diagnósticos no editor.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/lsp_cliente.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/code_highlight.dart';
import 'package:dartrad_studio/ide/code_insight.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'lsp_falso.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));

/// Um CodeInsight com servidores falsos (cada arranque, um processo novo em [started]).
(CodeInsight, List<FakeLspProcess>, List<String>) fakeInsight({Map<String, Object?>? renameEdit}) {
  final started = <FakeLspProcess>[];
  final logs = <String>[];
  final ins = CodeInsight(
    log: (t, {warning = false}) => logs.add(t),
    memoryReader: (pid) async => 990 * 1024 * 1024,
    clientFactory: (dart) => DartLanguageClient(
      dartExecutable: dart,
      stopGrace: const Duration(milliseconds: 50),
      killTree: (_) async {},
      starter: (exe, args, {workingDirectory}) async {
        final f = FakeLspProcess(renameEdit: renameEdit);
        started.add(f);
        return f;
      },
    ),
  );
  return (ins, started, logs);
}

void main() {
  test('condição 2: ligado por omissão; com menos de 8 GB arranca desligado; a escolha do utilizador manda', () {
    expect(codeInsightDefault(null, 16 * 1024 * 1024 * 1024), isTrue);
    expect(codeInsightDefault(null, 4 * 1024 * 1024 * 1024), isFalse);
    expect(codeInsightDefault(null, null), isTrue);
    expect(codeInsightDefault(true, 4 * 1024 * 1024 * 1024), isTrue);
    expect(codeInsightDefault(false, 32 * 1024 * 1024 * 1024), isFalse);
  });

  test('condição 2: desligado, nenhum processo arranca e nada se envia (o IDE fica como hoje)', () async {
    final (ins, started, _) = fakeInsight();
    await ins.setEnabled(false);
    await ins.projectOpened('/proj', 'dart');
    ins.track('/proj/lib/a.dart', TextEditingController(text: 'x'));
    expect(started, isEmpty);
    expect(ins.problems, isEmpty);
    await ins.shutdown();
  });

  test('ligar depois de abrir o projeto arranca; desligar para o servidor (sem órfão)', () async {
    final (ins, started, _) = fakeInsight();
    await ins.setEnabled(false);
    await ins.projectOpened('/proj', 'dart');
    await ins.setEnabled(true);
    expect(started, hasLength(1));
    expect(ins.state, LspState.ready);
    await settle();
    expect(ins.memoryBytes, 990 * 1024 * 1024, reason: 'o painel Problemas mostra a memória do servidor');
    await ins.setEnabled(false);
    expect(started.single.exited, isTrue);
    expect(ins.memoryBytes, isNull);
    await ins.shutdown();
  });

  test('condição 1: trocar de projeto para o servidor anterior antes do novo; sair do IDE não deixa órfão', () async {
    final (ins, started, _) = fakeInsight();
    await ins.projectOpened('/a', 'dart');
    await ins.projectClosed();
    await ins.projectOpened('/b', 'dart');
    expect(started, hasLength(2));
    expect(started[0].exited, isTrue);
    await ins.shutdown();
    expect(started[1].exited, isTrue);
  });

  test('sem o Dart do SDK, avisa e não arranca', () async {
    final (ins, started, logs) = fakeInsight();
    await ins.projectOpened('/a', null);
    expect(started, isEmpty);
    expect(logs.single, contains('Dart do SDK'));
  });

  test('condição 3: à segunda queda a opção fica desligada e os separadores reabrem depois da primeira', () async {
    final (ins, started, logs) = fakeInsight();
    final code = TextEditingController(text: 'void main() {}');
    await ins.projectOpened('/a', 'dart');
    ins.track('/a/lib/main.dart', code);
    started.last.crash();
    await settle();
    expect(started, hasLength(2));
    expect(
      started.last.methods,
      contains('textDocument/didOpen'),
      reason: 'o separador volta a abrir no servidor novo',
    );
    started.last.crash();
    await settle();
    expect(ins.enabled, isFalse);
    expect(ins.state, LspState.crashed);
    expect(logs, hasLength(2));
    await ins.shutdown();
  });

  test('os diagnósticos chegam ao editor do separador e ao painel, e o realce não reenvia o texto', () async {
    final (ins, started, _) = fakeInsight();
    final file = p.join(Directory.systemTemp.path, 'a', 'lib', 'x.dart');
    final code = DartCodeController(text: 'void main() { x }');
    await ins.projectOpened(p.dirname(p.dirname(file)), 'dart');
    ins.track(file, code);
    started.single.notifyClient('textDocument/publishDiagnostics', {
      'uri': Uri.file(file).toString(),
      'diagnostics': [
        {
          'range': {
            'start': {'line': 0, 'character': 14},
            'end': {'line': 0, 'character': 15},
          },
          'message': "Undefined name 'x'.",
          'severity': 1,
        },
      ],
    });
    await settle();
    expect(code.diagnostics.single.message, "Undefined name 'x'.");
    expect(ins.problems.single.path, p.normalize(file));
    await Future<void>.delayed(codeInsightTypingDelay * 2);
    expect(started.single.methods.where((m) => m == 'textDocument/didChange'), isEmpty);
    await ins.shutdown();
  });

  test('o que se escreve chega ao servidor uma vez, depois de uma pausa', () async {
    final (ins, started, _) = fakeInsight();
    final code = TextEditingController(text: 'a');
    await ins.projectOpened('/a', 'dart');
    ins.track('/a/lib/main.dart', code);
    code
      ..text = 'ab'
      ..text = 'abc';
    await Future<void>.delayed(codeInsightTypingDelay * 2);
    final changes = started.single.received.where((m) => m['method'] == 'textDocument/didChange').toList();
    expect(changes, hasLength(1));
    expect((((changes.single['params']! as Map)['contentChanges']! as List).single as Map)['text'], 'abc');
    ins.untrack('/a/lib/main.dart');
    await settle();
    expect(started.single.methods.last, 'textDocument/didClose');
    await ins.shutdown();
  });

  test('condição 4: as edições do willRenameFiles de fora do projeto recusam-se', () async {
    final root = p.join(Directory.systemTemp.path, 'proj_ins');
    Map<String, Object?> edit(String path) => {
      Uri.file(path).toString(): [
        {
          'range': {
            'start': {'line': 0, 'character': 0},
            'end': {'line': 0, 'character': 0},
          },
          'newText': '',
        },
      ],
    };
    final (ins, _, _) = fakeInsight(
      renameEdit: {
        'changes': {...edit(p.join(root, 'lib', 'main.dart')), ...edit(p.join(Directory.systemTemp.path, 'x.dart'))},
      },
    );
    await ins.projectOpened(root, 'dart');
    final r = await ins.renameEdits(p.join(root, 'lib', 'a.dart'), p.join(root, 'lib', 'b.dart'));
    expect(r!.inside.keys, [p.join(root, 'lib', 'main.dart')]);
    expect(r.refused, [p.join(Directory.systemTemp.path, 'x.dart')]);
    await ins.shutdown();
  });

  group('sublinhado no editor', () {
    test('parte as palavras nos limites do diagnóstico e sublinha só o intervalo', () {
      const t = 'int abc = 1;';
      final out = underlineDiagnostics(
        t,
        [
          const TextSpan(text: 'int'),
          const TextSpan(text: ' '),
          const TextSpan(text: 'abc'),
          const TextSpan(text: ' = 1;'),
        ],
        [const LspDiagnostic(0, 5, 0, 7, 'm', 1, null)],
      ).cast<TextSpan>();
      expect(out.map((s) => s.text).join(), t);
      final wavy = [
        for (final s in out)
          if (s.style?.decorationStyle == TextDecorationStyle.wavy) s.text,
      ];
      expect(wavy, ['bc']);
    });

    test('um diagnóstico sem largura sublinha o carácter ao lado; sem diagnósticos fica igual', () {
      expect(diagnosticRanges('ab', [const LspDiagnostic(0, 2, 0, 2, 'm', 2, null)]), [(1, 2, 2)]);
      final spans = [const TextSpan(text: 'x')];
      expect(underlineDiagnostics('x', spans, const []), same(spans));
    });
  });

  test(
    'mudar o nome no IDE corrige os import: separador aberto por gravar, fechado no disco, de fora recusado',
    () async {
      final dir = Directory.systemTemp.createTempSync('dartrad_rename_imports');
      final outside = File(p.join(Directory.systemTemp.path, 'dartrad_fora_${dir.hashCode}.dart'))
        ..writeAsStringSync("import 'cliente.dart';\n");
      addTearDown(() {
        dir.deleteSync(recursive: true);
        outside.deleteSync();
      });
      String path(String rel) => p.join(dir.path, rel);
      File(path('lib/app/cliente.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync('class Cliente {}\n');
      File(path('lib/app/usa.dart')).writeAsStringSync("import 'cliente.dart';\n");
      File(path('lib/app/aberto.dart')).writeAsStringSync("import 'cliente.dart';\n");
      Map<String, Object?> fix(String file) => {
        Uri.file(file).toString(): [
          {
            'range': {
              'start': {'line': 0, 'character': 8},
              'end': {'line': 0, 'character': 20},
            },
            'newText': 'pessoa.dart',
          },
        ],
      };
      final (ins, _, _) = fakeInsight(
        renameEdit: {
          'changes': {...fix(path('lib/app/usa.dart')), ...fix(path('lib/app/aberto.dart')), ...fix(outside.path)},
        },
      );
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '// runtime', insight: ins);
      ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
      await ins.projectOpened(dir.path, 'dart');
      expect(ctl.openFile(path('lib/app/aberto.dart')), isTrue);

    // Um nome que já existe: a mudança recusa-se e nenhum import muda (nem no disco nem no separador).
    expect(await ctl.renamePathFixingImports(path('lib/app/cliente.dart'), 'usa.dart'), isNull);
    expect(File(path('lib/app/usa.dart')).readAsStringSync(), "import 'cliente.dart';\n");
    expect(ctl.files.single.dirty, isFalse);

      final renamed = await ctl.renamePathFixingImports(path('lib/app/cliente.dart'), 'pessoa.dart');
      expect(p.normalize(renamed!), p.normalize(path('lib/app/pessoa.dart')));
      expect(File(path('lib/app/usa.dart')).readAsStringSync(), "import 'pessoa.dart';\n");
      final open = ctl.files.firstWhere((f) => p.equals(f.path, path('lib/app/aberto.dart')));
      expect(open.code.text, "import 'pessoa.dart';\n");
      expect(open.dirty, isTrue, reason: 'no separador aberto a correção fica por gravar');
      expect(File(path('lib/app/aberto.dart')).readAsStringSync(), "import 'cliente.dart';\n");
      expect(outside.readAsStringSync(), "import 'cliente.dart';\n", reason: 'fora do projeto não se mexe');
      expect(ctl.messages.map((m) => m.text), contains(contains('recusada')));
      await ctl.closeProject();
      await ins.shutdown();
    },
  );
}
