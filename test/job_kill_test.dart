// A pré-visualização morre com o IDE (Job Object com KILL_ON_JOB_CLOSE): um processo auxiliar faz de
// IDE, mete um ping longo no job e sai; o ping não pode ficar órfão.
@TestOn('windows')
library;

import 'dart:io';

import 'package:dartrad_studio/core/job_kill.dart';
import 'package:flutter_test/flutter_test.dart';

Future<bool> _vivo(int pid) async {
  final r = await Process.run('tasklist', ['/FI', 'PID eq $pid', '/NH']);
  return '${r.stdout}'.contains(' $pid ');
}

void main() {
  test('sem processo órfão depois de fechar o "IDE"', () async {
    final r = await Process.run(_dart(), ['run', 'test/ajuda/job_filho.dart']);
    final out = '${r.stdout}'.trim().split('\n').last.trim().split(' ');
    expect(out, hasLength(2), reason: 'saída: ${r.stdout}\n${r.stderr}');
    final pid = int.parse(out[0]);
    expect(out[1], 'true', reason: 'o processo entrou no job');
    var morto = false;
    for (var i = 0; i < 30 && !morto; i++) {
      morto = !await _vivo(pid);
      if (!morto) await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if (!morto) await Process.run('taskkill', ['/F', '/PID', '$pid']);
    expect(morto, isTrue, reason: 'o ping ficou a correr depois de o "IDE" sair');
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('matar a pedido (o Parar), sem fechar o IDE: a árvore toda morre', () async {
    // O cmd espera um segundo (o primeiro ping) e só depois lança o segundo: esse neto nasce já
    // dentro do job.
    final cmd = await Process.start('cmd', ['/c', 'ping -n 2 127.0.0.1 >nul & ping -n 120 127.0.0.1 >nul']);
    final filhos = <int>{};
    addTearDown(() async {
      for (final pid in {cmd.pid, ...filhos}) {
        await Process.run('taskkill', ['/T', '/F', '/PID', '$pid']);
      }
    });
    final job = startJobSession(cmd.pid);
    expect(job, isNotNull, reason: 'o cmd entrou no job');
    // Espera pelo segundo ping (o primeiro dura cerca de um segundo).
    for (var i = 0; i < 40 && filhos.length < 2; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      filhos.addAll(await _filhos(cmd.pid));
    }
    expect(filhos, isNotEmpty, reason: 'o cmd lançou os pings');
    expect(killJobTree(job!), isTrue);
    expect(job.open, isFalse);
    expect(await cmd.exitCode.timeout(const Duration(seconds: 10)), 1);
    for (final pid in {cmd.pid, ...filhos}) {
      var morto = false;
      for (var i = 0; i < 30 && !morto; i++) {
        morto = !await _vivo(pid);
        if (!morto) await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(morto, isTrue, reason: 'o processo $pid ficou vivo depois do killJobTree');
    }
    expect(killJobTree(job), isFalse, reason: 'um job já morto não se mata outra vez');
  }, timeout: const Timeout(Duration(minutes: 1)));
}

/// O dart.exe do SDK do Flutter que corre este teste (o dart pode não estar no PATH): procura-se a
/// partir do flutter_tester (`<flutter>/bin/cache/artifacts/engine/…`) e do FLUTTER_ROOT.
String _dart() {
  final dirs = <String>[
    if (Platform.environment['FLUTTER_ROOT'] case final String root) '$root\\bin\\cache',
  ];
  for (var d = File(Platform.resolvedExecutable).parent; d.parent.path != d.path; d = d.parent) {
    dirs.add(d.path);
  }
  for (final dir in dirs) {
    final f = File('$dir\\dart-sdk\\bin\\dart.exe');
    if (f.existsSync()) return f.path;
  }
  fail('não encontrei o dart.exe do SDK a partir de ${Platform.resolvedExecutable}');
}

/// Os filhos de [pid], pelo Windows (CIM).
Future<Set<int>> _filhos(int pid) async {
  final r = await Process.run('powershell', [
    '-NoProfile',
    '-Command',
    '(Get-CimInstance Win32_Process -Filter "ParentProcessId=$pid").ProcessId',
  ]);
  return {
    for (final l in '${r.stdout}'.split('\n'))
      if (int.tryParse(l.trim()) case final int n) n,
  };
}
