// m5-ide-1-2-5, 08/12: no guião, o disco tinha `valor` depois do F2 mas o separador aberto continuava
// com `total`. O F2 aplicado tem de chegar ao editor aberto, com o caminho como o servidor o manda.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/symbol_rename.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('editor_f2_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('o F2 muda o texto do separador aberto (e não só o ficheiro em disco)', () {
    final conta = File(p.join(dir.path, 'lib', 'conta.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('int soma() {\n  final total = 1;\n  return total + 1;\n}\n');
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    expect(ctl.openFile(conta.path), isTrue);
    // O URI como o servidor o manda no Windows: a letra da unidade em minúscula.
    var uri = Uri.file(conta.path, windows: Platform.isWindows).toString();
    if (Platform.isWindows) {
      uri = uri.replaceFirstMapped(RegExp(r'file:///([A-Z]):'), (m) => 'file:///${m[1]!.toLowerCase()}:');
    }
    Map<String, Object> at(int line, int from, int to) => {
      'range': {
        'start': {'line': line, 'character': from},
        'end': {'line': line, 'character': to},
      },
      'newText': 'valor',
    };
    final edit = {
      'changes': {
        uri: [at(1, 8, 13), at(2, 9, 14)],
      },
    };
    final plan = planRename(dir.path, edit, (path) => ctl.activeFile!.code.text);
    expect(plan.refusal, isNull);
    expect(ctl.applySymbolRename(plan), isNull);
    expect(ctl.activeFile!.code.text, contains('return valor + 1;'), reason: 'o editor aberto mostra a mudança');
  });

  testWidgets('no ecrã do IDE, o editor desenha o texto novo depois do F2', (t) async {
    t.view.physicalSize = const Size(1536, 889);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final conta = File(p.join(dir.path, 'lib', 'conta.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('int soma() {\n  final total = 1;\n  return total + 1;\n}\n');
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
    expect(ctl.openFile(conta.path), isTrue);
    await t.pumpAndSettle();
    expect(find.textContaining('return total + 1;', findRichText: true), findsWidgets);
    final edit = {
      'changes': {
        Uri.file(conta.path, windows: Platform.isWindows).toString(): [
          for (final (line, from) in [(1, 8), (2, 9)])
            {
              'range': {
                'start': {'line': line, 'character': from},
                'end': {'line': line, 'character': from + 5},
              },
              'newText': 'valor',
            },
        ],
      },
    };
    expect(ctl.applySymbolRename(planRename(dir.path, edit, (_) => ctl.activeFile!.code.text)), isNull);
    await t.pump();
    expect(find.textContaining('return valor + 1;', findRichText: true), findsWidgets);
    expect(find.textContaining('return total + 1;', findRichText: true), findsNothing);
  });
}
