// A pasta de trabalho do portão e da medida de fidelidade quando não se dá --saida: uma por
// corrida. Com uma pasta fixa (%TEMP%\dartrad_portao\<modo>), dois portões ao mesmo tempo
// escreviam nas mesmas cópias, e cada um apaga a cópia de um projeto antes de a refazer: o outro
// ficava com projetos sem pubspec.yaml, ou preso (06/12/2026).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/banco_importacao.dart' as banco;

void main() {
  final now = DateTime.utc(2026, 12, 6, 21, 5, 0);

  test('duas corridas ao mesmo tempo (dois processos) não partilham a pasta', () {
    final a = banco.runDir('dartrad_portao', 'rapido', now: now, processId: 4100);
    final b = banco.runDir('dartrad_portao', 'rapido', now: now, processId: 4200);
    expect(a, isNot(b));
    for (final d in [a, b]) {
      expect(p.dirname(d), p.join(Directory.systemTemp.path, 'dartrad_portao'));
      expect(banco.runDirName.hasMatch(p.basename(d)), isTrue, reason: d);
    }
    expect(p.basename(a), 'rapido-20261206-210500-4100');
  });

  test('o mesmo processo, um segundo depois, também tem outra pasta', () {
    final a = banco.runDir('dartrad_fidelidade', 'medida', now: now, processId: 7);
    final b = banco.runDir('dartrad_fidelidade', 'medida', now: now.add(const Duration(seconds: 1)), processId: 7);
    expect(a, isNot(b));
  });

  test('sem pid dado, usa o do processo', () {
    expect(banco.runDir('dartrad_portao', 'completo', now: now), endsWith('-$pid'));
  });

  test('a limpeza só apaga as pastas de corridas com mais de dois dias, e nada mais', () {
    final root = Directory.systemTemp.createTempSync('portao_saida_');
    addTearDown(() => root.deleteSync(recursive: true));
    Directory make(String name) => Directory(p.join(root.path, name))..createSync();
    final old = make('rapido-20261203-100000-11');
    final recent = make('completo-20261205-100000-12');
    final fixed = make('rapido'); // a pasta fixa de antes: não é uma corrida
    final other = make('projetos');
    final file = File(p.join(root.path, 'rapido-20261201-100000-13'))..writeAsStringSync('não é uma pasta');

    final gone = banco.pruneRuns(root.path, now: now);

    expect(gone, [old.path]);
    expect(old.existsSync(), isFalse);
    for (final kept in [recent, fixed, other]) {
      expect(kept.existsSync(), isTrue, reason: kept.path);
    }
    expect(file.existsSync(), isTrue);
  });

  test('a limpeza conta a hora em UTC (um now em hora local) e guarda a pasta do limite exato', () {
    final root = Directory.systemTemp.createTempSync('portao_saida_');
    addTearDown(() => root.deleteSync(recursive: true));
    final edge = Directory(p.join(root.path, 'rapido-20261204-210500-21'))..createSync(); // 2 dias certos
    final older = Directory(p.join(root.path, 'rapido-20261204-210459-22'))..createSync(); // 1 s a mais

    final gone = banco.pruneRuns(root.path, now: now.toLocal());

    expect(gone, [older.path]);
    expect(edge.existsSync(), isTrue);
  });

  test('a limpeza de uma pasta que não existe não faz nada', () {
    final missing = p.join(Directory.systemTemp.path, 'nao_existe_${DateTime.now().microsecondsSinceEpoch}');
    expect(banco.pruneRuns(missing), isEmpty);
  });

  // A saída presa (06/12/2026): os testes acabados e escritos, o `flutter test` sem sair, e o
  // portão à espera para sempre. Aqui um .cmd faz de `flutter test`.
  group('runTool: limite ao processo inteiro e saída presa', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('runtool_'));
    tearDown(() => dir.deleteSync(recursive: true));

    String script(String name, List<String> lines) {
      final f = File(p.join(dir.path, name))..writeAsStringSync(['@echo off', ...lines].join('\r\n'));
      return f.path;
    }

    // (o ping faz de espera: o timeout do cmd não corre sem consola)
    const sleep = 'ping -n 120 127.0.0.1 > nul';

    test('acabou (o evento done) mas não sai: para, avisa e conta como terminado', () async {
      final exe = script('preso.cmd', ['echo {"success":true,"type":"done"}', sleep]);
      int? stuckAfter;
      final sw = Stopwatch()..start();
      final r = await banco.runTool(
        exe,
        const [],
        dir.path,
        const Duration(minutes: 2),
        doneMarker: banco.testsDone,
        grace: const Duration(seconds: 2),
        onStuck: (s) => stuckAfter = s,
      );
      expect(sw.elapsed, lessThan(const Duration(seconds: 30)), reason: 'não espera pelo limite');
      expect(stuckAfter, isNotNull);
      expect(r.exitCode, 0, reason: 'o evento done diz success: true');
      expect('${r.stdout}', contains(banco.testsDone));
    }, skip: !Platform.isWindows);

    test('acabou com testes a falhar e não sai: código 1', () async {
      final exe = script('preso_falhou.cmd', ['echo {"success":false,"type":"done"}', sleep]);
      final r = await banco.runTool(
        exe,
        const [],
        dir.path,
        const Duration(minutes: 2),
        doneMarker: banco.testsDone,
        grace: const Duration(seconds: 2),
      );
      expect(r.exitCode, 1);
    }, skip: !Platform.isWindows);

    test('sem o evento done, o limite conta como falha (faltam resultados)', () async {
      final exe = script('mudo.cmd', [sleep]);
      var stuck = false;
      final sw = Stopwatch()..start();
      final r = await banco.runTool(
        exe,
        const [],
        dir.path,
        const Duration(seconds: 3),
        doneMarker: banco.testsDone,
        onStuck: (_) => stuck = true,
      );
      expect(sw.elapsed, lessThan(const Duration(seconds: 30)));
      expect(r.exitCode, -1);
      expect(stuck, isFalse);
    }, skip: !Platform.isWindows);

    test('um processo que sai a horas não é tocado', () async {
      final exe = script('normal.cmd', ['echo {"success":true,"type":"done"}', 'exit /b 0']);
      var stuck = false;
      final r = await banco.runTool(
        exe,
        const [],
        dir.path,
        const Duration(minutes: 1),
        doneMarker: banco.testsDone,
        onStuck: (_) => stuck = true,
      );
      expect(r.exitCode, 0);
      expect(stuck, isFalse);
    }, skip: !Platform.isWindows);

    test('o registo da saída presa: data, projeto, o que corria e segundos, uma linha por vez', () {
      final log = p.join(dir.path, 'saidas_presas.log');
      banco.logStuck('padroes', 'testes de abertura', 312, log: log);
      banco.logStuck('tenda', 'testes de comportamento', 45, log: log);
      final lines = File(log).readAsLinesSync();
      expect(lines, hasLength(2));
      final f = lines.first.split('\t');
      expect(DateTime.tryParse(f[0]), isNotNull);
      expect(f.sublist(1), ['padroes', 'testes de abertura', '312']);
    });
  });
}
