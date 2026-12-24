// m5-ide-1-2-11: num projeto de fora e confiado, o depurador arranca ou diz porquê. No guião, o debugStart ficou
// mais de 5 min à espera do diálogo da confiança para EXECUTAR (o {"trust": true} só liga a do Git). Agora: o passo
// tem limite e erro com a razão; a confiança para executar dá-se por um passo explícito, registado e fora de release;
// e o diálogo de confiança pede a janela à frente.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/confianca_execucao.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/git_local.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/run_target.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/depurador.dart';
import 'package:dartrad_studio/ide/ide_drive.dart';
import 'package:dartrad_studio/ui/confianca_execucao_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'depurador_ide_test.dart' show fakeDebugger;

class _FakeTool extends FlutterTool {
  _FakeTool() : super('flutter');
  @override
  Future<void> startRun(String cwd, String device, LineSink onLine, void Function(int code) onExit) async {}
  @override
  Future<List<RunDevice>> devices() async => const [];
}

void main() {
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('dartrad_depurar_fora');
    File(p.join(dir.path, 'lib/forms/form1.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync(initialUserUnit('Form1'));
    // Um .rform verdadeiro: um que não se lê bloqueia a confiança (e com razão).
    File(p.join(dir.path, 'lib/forms/form1.rform'))
        .writeAsStringSync(jsonEncode({'format': 'dartrad-form/1', 'form': newFormModel('Form1').toJson()}));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// Um projeto de fora, já com a confiança do Git (o {"trust": true}), mas SEM a confiança para executar; o diálogo
  /// dela nunca responde (no guião ninguém carrega nele).
  StudioController aberto(Debugger d) {
    final ctl = StudioController(
      settings: StudioSettings()..gitTrusted.add(gitTrustKey(gitTrustRoot(dir.path))),
      runtimeSource: '// runtime',
      tool: _FakeTool(),
      debugger: d,
      freeRam: () async => 16 << 30,
      totalRam: () async => 32 << 30,
    );
    ctl.confirmExecutionTrust = (report, action) => Completer<bool>().future; // nunca responde
    ctl.executionTrustStore =
        '${Directory.systemTemp.path}/confianca_fora_${identityHashCode(ctl)}_${DateTime.now().microsecondsSinceEpoch}.json';
    final proj = RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1')..runDevice = 'windows';
    ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    d.projectOpened(dir.path);
    return ctl;
  }

  IdeDrive guiao(StudioController ctl, String script, List<String> log, {bool release = false}) => IdeDrive(
    script: script,
    ctl: ctl,
    log: log.add,
    save: (_, _) async {},
    capture: () async => Uint8List.fromList([1]),
    isVisible: (_) => true,
    frame: () async {},
    release: release,
  );

  test('debugStart com limite: à espera da confiança para executar, falha com a razão em vez de ficar pendurado',
      () async {
    final f = fakeDebugger();
    final ctl = aberto(f.debugger);
    // O aviso nunca responde; marca-se quando o IDE o pede. O limite conta desde o início do debugStart (que antes
    // grava e calcula o hash): 20 s chegam com a máquina carregada para lá chegar (no portão do lote 23, 1 s não
    // chegou) e a espera do aviso fica sempre a última.
    final pedido = Completer<void>();
    ctl.confirmExecutionTrust = (report, action) {
      if (!pedido.isCompleted) pedido.complete();
      return Completer<bool>().future;
    };
    final log = <String>[];
    final inicio = DateTime.now();
    final codigo = await guiao(ctl, '[{"debugStart": {"limite": 20}}]', log).run();
    expect(pedido.isCompleted, isTrue, reason: 'o IDE chegou ao aviso de confiança antes do limite');
    expect(codigo, 1);
    expect(DateTime.now().difference(inicio), lessThan(const Duration(seconds: 60)), reason: 'não ficou pendurado');
    expect(log.join('\n'), contains('confiança para executar'));
    expect(f.started, isEmpty, reason: 'o adaptador não arrancou');
  });

  test('o controlador diz quando está à espera da confiança para executar', () async {
    final f = fakeDebugger();
    final ctl = aberto(f.debugger);
    expect(ctl.awaitingExecutionTrust, isFalse);
    unawaited(ctl.debugStart());
    for (var i = 0; i < 200 && !ctl.awaitingExecutionTrust; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(ctl.awaitingExecutionTrust, isTrue);
  });

  test('{"trustExecution": true} dá a confiança para executar (registado) e o depurador arranca', () async {
    final f = fakeDebugger();
    final ctl = aberto(f.debugger);
    final log = <String>[];
    final codigo = await guiao(ctl, '[{"trustExecution": true}, {"debugStart": {"limite": 30}}]', log).run();
    expect(codigo, 0, reason: log.join('\n'));
    expect(f.started, isNotEmpty, reason: 'o adaptador arrancou sem o diálogo');
    expect(ctl.messages.map((m) => m.text).join('\n'), contains('guião'),
        reason: 'fica registado nas Mensagens que foi o guião a dar a confiança');
    await ctl.debugStop();
  });

  test('{"trustExecution": true} é recusado numa build release', () async {
    final f = fakeDebugger();
    final ctl = aberto(f.debugger);
    final log = <String>[];
    final codigo = await guiao(ctl, '[{"trustExecution": true}]', log, release: true).run();
    expect(codigo, 1);
    expect(log.join('\n'), contains('release'));
    expect(await executionTrustedAsync(dir.path, store: ctl.executionTrustStore), isFalse);
  });

  test('{"trustExecution": true} recusa um projeto fora da pasta temporária: a marca não fica e nada se apaga',
      () async {
    // Um projeto do utilizador noutro sítio (aqui, dentro do worktree, fora do TEMP), com artefactos de fora.
    final fora = Directory(p.join(Directory.current.path, '.dart_tool', 'teste_fora_${DateTime.now().microsecondsSinceEpoch}'))
      ..createSync(recursive: true);
    addTearDown(() => fora.deleteSync(recursive: true));
    File(p.join(fora.path, 'lib/forms/form1.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync(initialUserUnit('Form1'));
    File(p.join(fora.path, 'lib/forms/form1.rform'))
        .writeAsStringSync(jsonEncode({'format': 'dartrad-form/1', 'form': newFormModel('Form1').toJson()}));
    final build = Directory(p.join(fora.path, 'build'))..createSync();
    File(p.join(build.path, 'de_fora.txt')).writeAsStringSync('x');
    final f = fakeDebugger();
    final ctl = aberto(f.debugger);
    final proj = RadProject(dir: fora.path, name: 'Fora', forms: ['Form1'], mainForm: 'Form1')..runDevice = 'windows';
    ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    final log = <String>[];
    final codigo = await guiao(ctl, '[{"trustExecution": true}]', log).run();
    expect(codigo, 1);
    expect(log.join('\n'), contains('pasta temporária'));
    expect(await executionTrustedAsync(fora.path, store: ctl.executionTrustStore), isFalse);
    expect(File(p.join(build.path, 'de_fora.txt')).existsSync(), isTrue, reason: 'nada se apagou');
  });

  test('o passo trustExecution só aceita true', () {
    expect(IdeDrive.check('[{"trustExecution": true}]'), isNull);
    expect(IdeDrive.check('[{"trustExecution": "sim"}]'), isNotNull);
    expect(IdeDrive.check('[{"debugStart": {"limite": "x"}}]'), isNotNull);
  });

  testWidgets('o diálogo de confiança pede a janela do IDE à frente ao abrir', (t) async {
    var frente = 0;
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showExecutionTrustDialog(
            context,
            const ExecutionTrustReport(items: [], dartFiles: 0, hidden: false, foreignArtifacts: false),
            'run',
            toFront: () => frente++,
          ),
          child: const Text('abrir'),
        ),
      ),
    ));
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    expect(frente, 1);
  });
}
