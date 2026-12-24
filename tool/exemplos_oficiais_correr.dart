// Corre os 7 exemplos oficiais do flutter/packages no portão, segundo o parecer da Segurança
// (tool/exemplos_oficiais.dart). Só corre os que o Líder pôs em tool/banco/confianca_execucao.txt.
//
//   dart run tool/exemplos_oficiais_correr.dart [--corpora <flutter_packages>] [--so <nome>] [--saida <pasta>]
//   dart run tool/exemplos_oficiais_correr.dart --gerar-locks [--substituir] [--so <nome>]
//   dart run tool/exemplos_oficiais_correr.dart --fidelidade --so <nome> [--guardar-relatorio <pasta>]
//
// --gerar-locks é o único passo sem lock (pub get com rede só ao pub.dev): grava UM lock por exemplo em
// tool/banco/exemplos_locks/ com o SHA-256 em locks.sha256, para a Segurança ler antes da 1.ª corrida real.
// O relançamento isolado põe o APPDATA, o LOCALAPPDATA e o TEMP/TMP numa pasta própria (PUB_CACHE fixo).
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:path/path.dart' as p;

import 'appdata_isolado.dart';
import 'banco_importacao.dart' show runTool;
import 'exemplos_oficiais.dart';
import 'portao_seguro.dart';

String? _option(List<String> args, String name) {
  final i = args.indexOf(name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
}

Future<void> main(List<String> args) async {
  final code = await relaunchIsolated(args);
  if (code != null) exit(code);
  final dartrad = p.dirname(p.dirname(Platform.script.toFilePath()));
  final repoRoot = p.normalize(
    p.absolute(_option(args, '--corpora') ?? p.join(dartrad, '..', 'biblioteca', 'corpora', 'flutter_packages')),
  );
  final only = _option(args, '--so');
  final names = [
    for (final n in exemplosOficiais)
      if (only == null || only == n) n,
  ];
  if (names.isEmpty) {
    stderr.writeln('Exemplo desconhecido: $only (são ${exemplosOficiais.join(', ')})');
    exit(2);
  }
  final flutterExe = FlutterTool.detect(null);
  final env = Platform.environment;

  if (args.contains('--gerar-locks')) {
    final notes = await generateLocks(
      repoRoot: repoRoot,
      locksDir: p.join(dartrad, locksDirRel),
      env: env,
      flutterExe: flutterExe,
      run: runTool,
      names: names,
      replace: args.contains('--substituir'),
    );
    notes.forEach(stdout.writeln);
    exit(notes.any((n) => n.contains('falhou') || n.contains('recusado')) ? 1 : 0);
  }

  final trusted = readExecutionTrust(executionTrustFile());
  if (args.contains('--fidelidade')) {
    if (only == null) {
      stderr.writeln('--fidelidade pede --so com um exemplo.');
      exit(2);
    }
    // (a saída e as cópias do portão ficam no TEMP desta corrida e apagam-se no fim; só o relatório se guarda, a pedido)
    final out = p.join(Directory.systemTemp.path, 'dartrad_fidelidade_$only');
    final r = await runExampleFidelity(
      name: only,
      repoRoot: repoRoot,
      dartradRoot: dartrad,
      trusted: trusted,
      env: env,
      dartExe: Platform.resolvedExecutable,
      out: out,
      keepReportTo: _option(args, '--guardar-relatorio'),
      run: runTool,
    );
    stdout.writeln('${r.name}: ${r.status} (${r.detail}) pids ${r.pids.join(',')}');
    exit(r.status == 'correu' ? 0 : 1);
  }
  final results = <ExampleResult>[];
  for (final name in names) {
    final r = await runExample(
      name: name,
      repoRoot: repoRoot,
      dartradRoot: dartrad,
      trusted: trusted,
      env: env,
      flutterExe: flutterExe,
      run: runTool,
    );
    results.add(r);
    stdout.writeln(
      '${r.name}: ${r.status} (${r.detail}; ${r.passed} passam, ${r.failed} falham, ${r.skipped} saltados, '
      '${r.excluded.length} excluídos por rede) pids ${r.pids.join(',')}',
    );
  }
  final out = _option(args, '--saida');
  if (out != null) {
    Directory(out).createSync(recursive: true);
    File(
      p.join(out, 'exemplos_oficiais.json'),
    ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert([for (final r in results) r.toJson()]));
  }
  // (um exemplo recusado não conta como regressão; só um que correu e falhou)
  exit(results.any((r) => r.status == 'falhou') ? 1 : 0);
}
