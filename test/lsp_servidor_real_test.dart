// m5-ide-1-2-2, fatia 1: o ÚNICO teste com o `dart language-server` verdadeiro (regra do Líder:
// os outros usam o servidor falso). Corre no completo. Um projeto Dart mínimo numa pasta
// temporária: arranca, chega um diagnóstico, o willRenameFiles corrige o import, e ao parar não
// fica processo. O servidor ocupa cerca de 1 GB: o `flutter test` normal salta-o; o portão completo
// liga-o com a variável de ambiente DARTRAD_LSP_REAL=1.
@Timeout(Duration(minutes: 3))
library;

import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/lsp_cliente.dart';
import 'package:dartrad_studio/ide/code_insight.dart';
import 'package:dartrad_studio/ide/symbol_rename.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'cache_analisador_temporaria.dart';

void main() {
  final dart = dartOfFlutter(FlutterTool.detect(null));
  final wanted = Platform.environment['DARTRAD_LSP_REAL'] == '1';

  test(
    'o servidor real: diagnósticos, willRenameFiles e paragem sem órfão',
    () async {
      final dir = Directory.systemTemp.createTempSync('lsp_real_');
      addTearDown(() {
        try {
          dir.deleteSync(recursive: true);
        } on FileSystemException {
          // o Windows pode ainda segurar a pasta um instante
        }
      });
      File(p.join(dir.path, 'pubspec.yaml')).writeAsStringSync('name: lsp_real\nenvironment:\n  sdk: ^3.0.0\n');
      File(p.join(dir.path, 'lib', 'a.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync('int a = 1;\n');
      final main = File(p.join(dir.path, 'lib', 'main.dart'))
        ..writeAsStringSync("import 'a.dart';\n\nint b = a + naoExiste;\n");

      final c = DartLanguageClient(
        dartExecutable: dart!,
        starter: starterWithAnalyzerCache(temporaryAnalyzerCache().path),
      );
      final diagnostics = Completer<void>();
      c.changes.listen((_) {
        if (c.diagnosticsOf(main.path).isNotEmpty && !diagnostics.isCompleted) diagnostics.complete();
      });
      await c.start(dir.path);
      expect(c.state, LspState.ready);
      final pid = c.pid!;
      await diagnostics.future.timeout(const Duration(minutes: 2));
      expect(c.diagnosticsOf(main.path).any((d) => d.isError && d.message.contains('naoExiste')), isTrue);

      final edits = await c.willRename(
        p.join(dir.path, 'lib', 'a.dart'),
        p.join(dir.path, 'lib', 'b.dart'),
        within: const Duration(seconds: 30),
      );
      final inside = editsInsideProject(dir.path, edits!).inside;
      final fixed = applyTextEdits(main.readAsStringSync(), inside[p.normalize(main.path)]!);
      expect(fixed, startsWith("import 'b.dart';"));

      await c.dispose();
      expect(c.state, LspState.off);
      if (Platform.isWindows) {
        final r = await Process.run('tasklist', ['/FI', 'PID eq $pid', '/NH']);
        expect('${r.stdout}', isNot(contains('$pid')), reason: 'o servidor não pode ficar órfão');
      }
    },
    skip: !wanted
        ? 'só no portão completo (DARTRAD_LSP_REAL=1)'
        : dart == null
        ? 'sem o Dart do SDK'
        : null,
  );

  test(
    'o servidor real (m5-ide-1-2-5): F2 numa variável local e Ctrl+. a acrescentar um import',
    () async {
      final dir = Directory.systemTemp.createTempSync('lsp_real_f2_');
      addTearDown(() {
        try {
          dir.deleteSync(recursive: true);
        } on FileSystemException {
          // o Windows pode ainda segurar a pasta um instante
        }
      });
      File(p.join(dir.path, 'pubspec.yaml')).writeAsStringSync('name: lsp_real_f2\nenvironment:\n  sdk: ^3.0.0\n');
      File(p.join(dir.path, 'lib', 'cliente.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync('class Cliente {}\n');
      final main = File(p.join(dir.path, 'lib', 'main.dart'))
        ..writeAsStringSync('int f() {\n  final total = 1;\n  return total + 1;\n}\n\nfinal c = Cliente();\n');
      String? disk(String f) => File(f).existsSync() ? File(f).readAsStringSync() : null;
      void write(String f, String t) => File(f).writeAsStringSync(t);

      final c = DartLanguageClient(
        dartExecutable: dart!,
        starter: starterWithAnalyzerCache(temporaryAnalyzerCache().path),
      );
      final diagnostics = Completer<void>();
      c.changes.listen((_) {
        if (c.diagnosticsOf(main.path).isNotEmpty && !diagnostics.isCompleted) diagnostics.complete();
      });
      await c.start(dir.path);
      final pid = c.pid!;
      await diagnostics.future.timeout(const Duration(minutes: 2));

      // F2 em "total" (linha 1).
      // Como o IDE: o ficheiro está aberto no servidor (o Code Insight acompanha os separadores).
      c.openDocument(main.path, main.readAsStringSync());
      final prep = await c.prepareRename(main.path, 1, 9, within: const Duration(seconds: 30));
      expect(prep, isNotNull);
      final edit = await c.rename(main.path, 1, 9, 'soma', within: const Duration(seconds: 30));
      final plan = planRename(dir.path, edit, disk);
      expect(plan.refusal, isNull, reason: plan.refusal);
      expect(plan.changes, 2);
      expect(applyRenamePlan(plan, disk, write).refusal, isNull);
      expect(main.readAsStringSync(), contains('return soma + 1;'));
      // Como o IDE: o texto novo vai para o servidor (o documento aberto acompanha o editor).
      c.changeDocument(main.path, main.readAsStringSync());

      // Ctrl+. no Cliente (linha 5): a correção "Import library".
      // O servidor reanalisa o texto novo antes de dar as correções (no IDE, o Ctrl+. vem bem depois):
      // pede-se outra vez, até 15 s, até a correção aparecer.
      bool isImport(Map<String, Object?> a) =>
          '${a['kind']}'.startsWith('quickfix') && '${a['title']}'.contains('cliente.dart') && a['edit'] != null;
      var actions = <Map<String, Object?>>[];
      for (var i = 0; i < 30 && !actions.any(isImport); i++) {
        if (i > 0) await Future<void>.delayed(const Duration(milliseconds: 500));
        final line = c.diagnosticsOf(main.path).where((d) => d.line == 5).toList();
        actions = await c.codeActions(main.path, 5, 12, 5, 12, line, within: const Duration(seconds: 30));
      }
      final fix = actions.firstWhere(isImport);
      final fixPlan = planRename(dir.path, fix['edit'], disk);
      expect(fixPlan.refusal, isNull, reason: fixPlan.refusal);
      expect(applyRenamePlan(fixPlan, disk, write).refusal, isNull);
      expect(main.readAsStringSync(), contains("import 'cliente.dart';"));

      await c.dispose();
      if (Platform.isWindows) {
        final r = await Process.run('tasklist', ['/FI', 'PID eq $pid', '/NH']);
        expect('${r.stdout}', isNot(contains('$pid')), reason: 'o servidor não pode ficar órfão');
      }
    },
    skip: !wanted
        ? 'só no portão completo (DARTRAD_LSP_REAL=1)'
        : dart == null
        ? 'sem o Dart do SDK'
        : null,
  );
}
