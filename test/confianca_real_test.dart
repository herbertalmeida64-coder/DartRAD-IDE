// m5-ide-1-2-7 com o dart language-server VERDADEIRO e o projeto de prova da Segurança
// (reports\prova-plugin-analisador): um projeto "de fora" com um plugin antigo do analisador que só
// escreve uma marca. Sem confiança: zero processos language-server e nenhuma marca. Com confiança, o
// servidor arranca (e, por isso, o plugin corre: é o que a confiança autoriza). Pesado (cerca de 1 GB
// e um plugin a compilar): só corre com DARTRAD_LSP_REAL=1 (portão completo).
@Timeout(Duration(minutes: 6))
library;

import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/lsp_cliente.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/code_insight.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'cache_analisador_temporaria.dart';

/// Os processos `dart ... language-server` lançados por ESTE teste: os descendentes do processo do
/// teste (o Code Insight arranca o servidor a partir dele). Os de outras sessões da mesma máquina não
/// contam (a contagem da máquina toda falhou na integração L, com o LSP real de outra sessão a fechar).
Future<int> languageServers() async {
  final r = await Process.run('powershell', [
    '-NoProfile',
    '-Command',
    // A árvore a partir do processo do teste, e dela os dart ... language-server.
    '\$all = @(Get-CimInstance Win32_Process); '
        '\$ids = New-Object System.Collections.Generic.HashSet[int]; [void]\$ids.Add($pid); '
        'do { \$n = \$ids.Count; foreach (\$x in \$all) { '
        'if (\$ids.Contains([int]\$x.ParentProcessId)) { [void]\$ids.Add([int]\$x.ProcessId) } } } '
        'while (\$ids.Count -ne \$n); '
        "@(\$all | ? { \$ids.Contains([int]\$_.ProcessId) -and \$_.Name -match '^dart' "
        "-and \$_.CommandLine -like '*language-server*' }).Count",
  ]);
  return int.tryParse('${r.stdout}'.trim()) ?? -1;
}

void main() {
  final wanted = Platform.environment['DARTRAD_LSP_REAL'] == '1';
  final flutter = FlutterTool.detect(null);
  final dart = dartOfFlutter(flutter);
  final montar = p.join(Directory.current.path, '..', '..', 'reports', 'prova-plugin-analisador', 'montar.sh');

  test(
    'o projeto de prova da Segurança: sem confiança, zero language-server e zero marcas; com ela, arranca',
    () async {
      final base = Directory.systemTemp.createTempSync('confianca_real_');
      addTearDown(() {
        try {
          base.deleteSync(recursive: true);
        } on FileSystemException {
          // o Windows pode ainda segurar a pasta
        }
      });
      final m = await Process.run('bash', [montar.replaceAll(r'\', '/'), base.path.replaceAll(r'\', '/')]);
      expect(m.exitCode, 0, reason: '${m.stdout}${m.stderr}');
      final antigo = p.join(base.path, 'antigo');
      final marca = File(p.join(base.path, 'marcas', 'plugin_antigo.txt'));
      final antes = await languageServers();

      // Uma cache do analisador só deste teste: o plugin falso não deixa o .plugin_manager na verdadeira.
      final cache = temporaryAnalyzerCache();
      final ins = CodeInsight(
        log: (t, {warning = false}) {},
        clientFactory: (d) => DartLanguageClient(dartExecutable: d, starter: starterWithAnalyzerCache(cache.path)),
      );
      final ctl = StudioController(
        settings: StudioSettings(),
        runtimeSource: '// runtime',
        insight: ins,
        tool: FlutterTool(flutter),
      );
      final proj = RadProject(dir: antigo, name: 'Antigo', forms: ['Form1'], mainForm: 'Form1');
      ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
      await ctl.startProjectServices(proj);
      await Future<void>.delayed(const Duration(seconds: 20));
      expect(await languageServers(), antes, reason: 'arrancou um language-server num projeto de fora');
      expect(marca.existsSync(), isFalse, reason: 'o plugin do analisador do projeto correu sem confiança');

      await ctl.trustProject();
      for (var i = 0; i < 90 && await languageServers() == antes; i++) {
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      expect(await languageServers(), greaterThan(antes), reason: 'com confiança, o Code Insight funciona como hoje');
      // A marca aparece depois do "Confio" (o plugin pode demorar a compilar): até 90 s.
      for (var i = 0; i < 90 && !marca.existsSync(); i++) {
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      expect(marca.existsSync(), isTrue, reason: 'com confiança, o servidor corre o plugin do projeto');

      await ctl.closeProject();
      await ins.shutdown();
    },
    skip: !wanted
        ? 'só no portão completo (DARTRAD_LSP_REAL=1)'
        : dart == null
        ? 'sem o Dart do SDK'
        : !File(montar).existsSync()
        ? 'sem o projeto de prova da Segurança'
        : null,
  );
}
