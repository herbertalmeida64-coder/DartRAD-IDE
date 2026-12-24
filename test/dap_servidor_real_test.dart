// m5-ide-1-2-1, fatia 1: o ÚNICO teste com o `flutter debug_adapter` verdadeiro (regra do Líder:
// os outros usam o adaptador falso). Cria e compila uma app Windows pequena, por isso é pesado: o
// `flutter test` normal salta-o; o portão completo liga-o com DARTRAD_DAP_REAL=1.
// Verifica: para num ponto de paragem, há pilha e variáveis, e depois de Parar não fica a app nem
// nenhum dart da sessão vivo (o job da sessão do Produto mata a árvore toda).
@Timeout(Duration(minutes: 15))
library;

import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/core/dap_cliente.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/job_kill.dart';
import 'package:dartrad_studio/core/lsp_cliente.dart' show killProcessTree;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Os pids vivos de [image] (por ex. `dap_real.exe`).
Future<List<int>> alive(String image) async {
  final r = await Process.run('tasklist', ['/FI', 'IMAGENAME eq $image', '/FO', 'CSV', '/NH']);
  return [for (final m in RegExp(r'^"[^"]+","(\d+)"', multiLine: true).allMatches('${r.stdout}')) int.parse(m[1]!)];
}

void main() {
  final wanted = Platform.environment['DARTRAD_DAP_REAL'] == '1';
  final flutter = FlutterTool.detect(null);

  test(
    'o depurador real: para no ponto de paragem, mostra a pilha e, ao parar, não fica nada vivo',
    () async {
      final dir = Directory.systemTemp.createTempSync('dap_real_');
      addTearDown(() {
        try {
          dir.deleteSync(recursive: true);
        } on FileSystemException {
          // o Windows pode ainda segurar a pasta um instante
        }
      });
      final app = p.join(dir.path, 'dap_real');
      final created = await Process.run(flutter, [
        'create',
        '--platforms=windows',
        '--project-name',
        'dap_real',
        app,
      ], runInShell: true);
      expect(created.exitCode, 0, reason: '${created.stderr}');
      final main = File(p.join(app, 'lib', 'main.dart'));
      main.writeAsStringSync(
        "import 'package:flutter/material.dart';\n"
        '\n'
        'void main() {\n'
        '  final n = 41 + 1;\n'
        "  runApp(MaterialApp(home: Text('\$n')));\n"
        '}\n',
      );

      final client = DebugClient(
        flutterExecutable: flutter,
        killTree: killProcessTree,
        startJob: startJobSession,
        killJob: (s) => killJobTree(s as JobSession),
      );
      final stopped = Completer<void>();
      client.changes.listen((_) {
        if (client.state == DebugState.paused && client.stopReason == 'breakpoint' && !stopped.isCompleted) {
          stopped.complete();
        }
        // A pausa de arranque ('entry') retoma-a o próprio adaptador depois de pôr os pontos:
        // um continue nosso cai em cima da paragem no ponto e a app volta a correr (registo 08/12).
      });
      await client.start(app, 'windows', {
        main.path: [5],
      });
      await stopped.future.timeout(const Duration(minutes: 12));
      final frames = await client.stack();
      expect(frames.first.line, 5);
      final scopes = await client.scopes(frames.first.id);
      final vars = await client.variables(scopes.first.reference);
      expect(vars.firstWhere((v) => v.name == 'n').value, '42');
      expect(await alive('dap_real.exe'), isNotEmpty);

      await client.dispose();
      await Future<void>.delayed(const Duration(seconds: 2));
      expect(await alive('dap_real.exe'), isEmpty, reason: 'a app não pode ficar viva depois de Parar');
      final dart = await Process.run('powershell', [
        '-NoProfile',
        '-Command',
        "@(Get-CimInstance Win32_Process | ? { \$_.CommandLine -like '*${p.basename(dir.path)}*' -and "
            "\$_.Name -match '^(dart|dartvm|dartaotruntime)' }).Count",
      ]);
      expect('${dart.stdout}'.trim(), '0', reason: 'nenhum dart da sessão fica vivo');
    },
    skip: !wanted
        ? 'só no portão completo (DARTRAD_DAP_REAL=1)'
        : !Platform.isWindows
        ? 'só no Windows'
        : null,
  );
}
