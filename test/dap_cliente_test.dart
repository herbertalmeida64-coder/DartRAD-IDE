// m5-ide-1-2-1, fatia 1: o DapTransport e o DebugClient contra o adaptador falso
// (test/dap_falso.dart). O teste com o `flutter debug_adapter` verdadeiro só corre no portão
// completo (DARTRAD_DAP_REAL=1).
import 'dart:async';

import 'package:dartrad_studio/core/dap_cliente.dart';
import 'package:dartrad_studio/core/dap_transporte.dart';
import 'package:dartrad_studio/core/jsonrpc_transporte.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dap_falso.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

/// Um cliente ligado a adaptadores falsos; regista as árvores mortas e os processos metidos no job.
({DebugClient client, List<FakeDapProcess> started, List<int> killed, List<int> jobbed, List<Object> jobKills}) fake({
  bool ignoreDisconnect = false,
  List<Map<String, Object?>>? variables,
  bool stopOnEntry = true,
  bool withJob = false,
  int? stoppedThreadId = 1,
  int realThreadId = 1,
  bool holdLaunch = false,
}) {
  final started = <FakeDapProcess>[], killed = <int>[], jobbed = <int>[];
  final jobKills = <Object>[];
  late DebugClient c;
  c = DebugClient(
    flutterExecutable: 'flutter',
    stopGrace: const Duration(milliseconds: 50),
    killTree: (pid) async {
      killed.add(pid);
      for (final f in started) {
        if (f.pid == pid) f.crash(-9); // a árvore morre: a "app" que ficara viva também
      }
    },
    startJob: withJob
        ? (pid) {
            jobbed.add(pid);
            return 'job-$pid';
          }
        : null,
    killJob: (session) {
      jobKills.add(session);
      final pid = int.parse('$session'.substring(4));
      for (final f in started) {
        if (f.pid == pid) f.crash(-9); // o job mata a árvore toda, a app incluída
      }
      return true;
    },
    starter: (exe, args, {workingDirectory}) async {
      expect(args, ['debug_adapter']);
      final f = FakeDapProcess(ignoreDisconnect: ignoreDisconnect, variables: variables, stopOnEntry: stopOnEntry, stoppedThreadId: stoppedThreadId, realThreadId: realThreadId, holdLaunch: holdLaunch);
      started.add(f);
      return f;
    },
  );
  return (client: c, started: started, killed: killed, jobbed: jobbed, jobKills: jobKills);
}

void main() {
  group('DapTransport', () {
    test('pedido e resposta (body), recusa (success: false), eventos e fecho', () async {
      final toAdapter = StreamController<List<int>>();
      final toClient = StreamController<List<int>>();
      final dap = DapTransport(toClient.stream, toAdapter);
      final dec = FrameDecoder();
      toAdapter.stream.listen((b) {
        for (final m in dec.add(b)) {
          final ok = m['command'] != 'mau';
          toClient.add(
            encodeFrame({
              'seq': 1,
              'type': 'response',
              'request_seq': m['seq'],
              'command': m['command'],
              'success': ok,
              if (ok) 'body': {'eco': m['command']},
              if (!ok) 'message': 'não',
            }),
          );
        }
      });
      final events = <String>[];
      dap.events.listen((e) => events.add(e.event));
      expect(await dap.request('bom'), {'eco': 'bom'});
      await expectLater(dap.request('mau'), throwsA(isA<DapError>().having((e) => e.message, 'message', 'não')));
      toClient.add(
        encodeFrame({
          'seq': 2,
          'type': 'event',
          'event': 'output',
          'body': {'output': 'x'},
        }),
      );
      await settle();
      expect(events, ['output']);
      final pending = StreamController<List<int>>();
      final dap2 = DapTransport(pending.stream, StreamController<List<int>>());
      final waiting = dap2.request('x', null, const Duration(seconds: 5));
      await pending.close();
      await expectLater(waiting, throwsA(isA<DapClosed>()));
    });

    test('quem responde aos pedidos do adaptador falha: recusa-se, sem erro solto', () async {
      final toAdapter = StreamController<List<int>>();
      final toClient = StreamController<List<int>>();
      DapTransport(toClient.stream, toAdapter).onRequest = (c, a) => throw StateError('falhou');
      final dec = FrameDecoder();
      final got = <Map<String, Object?>>[];
      toAdapter.stream.listen((b) => got.addAll(dec.add(b)));
      toClient.add(encodeFrame({'seq': 6, 'type': 'request', 'command': 'runInTerminal', 'arguments': {}}));
      await settle();
      expect(got.single['success'], isFalse);
      expect(got.single['request_seq'], 6);
    });

    test('um pedido do adaptador sem quem responda é recusado (não fica pendurado)', () async {
      final toAdapter = StreamController<List<int>>();
      final toClient = StreamController<List<int>>();
      DapTransport(toClient.stream, toAdapter);
      final dec = FrameDecoder();
      final got = <Map<String, Object?>>[];
      toAdapter.stream.listen((b) => got.addAll(dec.add(b)));
      toClient.add(encodeFrame({'seq': 5, 'type': 'request', 'command': 'runInTerminal', 'arguments': {}}));
      await settle();
      expect(got.single['success'], isFalse);
      expect(got.single['request_seq'], 5);
    });
  });

  group('DebugClient: sessão', () {
    test('arranca: initialize, launch, os pontos de paragem antes do configurationDone, e entra no job', () async {
      final f = fake();
      await f.client.start('/proj', 'windows', {
        '/proj/lib/forms/form1.dart': [12, 20],
      });
      final a = f.started.single;
      expect(a.commands.take(4), ['initialize', 'launch', 'setBreakpoints', 'configurationDone']);
      final launch = a.received.firstWhere((m) => m['command'] == 'launch')['arguments']! as Map;
      expect(launch['toolArgs'], ['-d', 'windows']);
      expect(f.jobbed, isEmpty, reason: 'sem job (fora do Windows): fica o kill da árvore');
      await settle();
      expect(f.client.state, DebugState.paused);
      expect(f.client.stopReason, 'entry');
      await f.client.dispose();
    });

    test('condição 1: Parar faz disconnect e mata a árvore toda, mesmo que a app fique viva', () async {
      final f = fake(ignoreDisconnect: true);
      await f.client.start('/proj', 'windows', const {});
      final a = f.started.single;
      await f.client.stop();
      expect(a.commands, contains('disconnect'));
      expect(f.killed, [a.pid]);
      expect(a.exited, isTrue, reason: 'não fica nada vivo');
      expect(f.client.state, DebugState.off);
    });

    test('com job (Windows): o adaptador entra no job da sessão e o Parar mata-o pelo killJobTree', () async {
      final f = fake(ignoreDisconnect: true, withJob: true);
      await f.client.start('/proj', 'windows', const {});
      final a = f.started.single;
      expect(f.jobbed, [a.pid]);
      await f.client.stop();
      expect(f.jobKills, ['job-${a.pid}']);
      expect(f.killed, isEmpty, reason: 'com job não é preciso o taskkill');
      expect(a.exited, isTrue);
    });

    test('com job: o adaptador cai sozinho e o job mata o que ficou (a app)', () async {
      final f = fake(withJob: true);
      await f.client.start('/proj', 'windows', const {});
      f.started.single.crash();
      await settle();
      expect(f.jobKills, hasLength(1));
      expect(f.client.state, DebugState.off);
    });

    test('condição 1: fechar o IDE (dispose) para e mata a árvore', () async {
      final f = fake();
      await f.client.start('/proj', 'windows', const {});
      await f.client.dispose();
      expect(f.started.single.exited, isTrue);
      expect(f.killed, [f.started.single.pid]);
    });

    test('o adaptador cai sozinho: a sessão fecha e o que tenha ficado (a app) morre pelo job', () async {
      final f = fake(withJob: true);
      await f.client.start('/proj', 'windows', const {});
      f.started.single.crash();
      await settle();
      expect(f.client.state, DebugState.off);
      expect(f.jobKills, hasLength(1));
    });

    test('o adaptador cai sozinho sem job: nada se mata pelo PID (já não é dele, pode ser de outro)', () async {
      final f = fake();
      await f.client.start('/proj', 'windows', const {});
      f.started.single.crash();
      await settle();
      expect(f.client.state, DebugState.off);
      expect(f.killed, isEmpty);
    });

    test('a app termina (evento terminated): fecha a sessão sem órfãos', () async {
      final f = fake();
      await f.client.start('/proj', 'windows', const {});
      f.started.single.event('terminated');
      await settle();
      expect(f.client.state, DebugState.off);
      expect(f.started.single.exited, isTrue);
    });

    test('um só depurador de cada vez: arrancar outra vez para o primeiro', () async {
      final f = fake();
      await Future.wait([f.client.start('/a', 'windows', const {}), f.client.start('/b', 'windows', const {})]);
      expect(f.started, hasLength(2));
      expect(f.started.first.exited, isTrue);
      expect(f.started.last.exited, isFalse);
      await f.client.dispose();
    });
  });

  group('DebugClient: Parar durante o arranque', () {
    test('o Parar não espera pelo build: mata já, sem erro solto nem aviso de falha', () async {
      final f = fake(holdLaunch: true, stopOnEntry: false);
      final out = <String>[];
      f.client.onOutput = out.add;
      final starting = f.client.start('/proj', 'windows', const {});
      await settle();
      expect(f.client.state, DebugState.starting);
      await f.client.stop().timeout(const Duration(seconds: 5));
      expect(f.client.state, DebugState.off);
      expect(f.started.last.exited, isTrue);
      expect(f.killed, isNotEmpty);
      await starting.timeout(const Duration(seconds: 5));
      expect(out.where((o) => o.contains('não arrancou')), isEmpty);
      await f.client.dispose();
    });
  });

  group('DebugClient: parado', () {
    test('continuar duas vezes seguidas manda um só continue (não salta o ponto seguinte)', () async {
      final f = fake();
      await f.client.start('/proj', 'windows', const {});
      await settle();
      expect(f.client.state, DebugState.paused);
      unawaited(f.client.resume());
      unawaited(f.client.resume());
      await settle();
      expect(f.started.last.commands.where((c) => c == 'continue'), hasLength(1));
      expect(f.client.state, DebugState.running);
      await f.client.dispose();
    });

    for (final (what, stopped) in [('sem threadId', null), ('com outro threadId', 9)]) {
      test('o stopped $what: a pilha vem do fio que o adaptador lista, e os passos seguem-no', () async {
        final f = fake(stoppedThreadId: stopped, realThreadId: 3);
        await f.client.start('/proj', 'windows', const {});
        await settle();
        expect(f.client.state, DebugState.paused);
        final frames = await f.client.stack();
        expect(frames, isNotEmpty, reason: 'a pilha não pode vir vazia com a app parada');
        expect(frames.first.line, 12);
        expect(f.started.last.commands, contains('threads'));
        await f.client.stepOver();
        await settle();
        final step = f.started.last.received.lastWhere((m) => m['command'] == 'next');
        expect((step['arguments'] as Map)['threadId'], 3);
        await f.client.dispose();
      });
    }

    test('passos, pilha, âmbitos e variáveis', () async {
      final f = fake();
      await f.client.start('/proj', 'windows', const {});
      await settle();
      await f.client.stepOver();
      await settle();
      expect(f.client.stopReason, 'step');
      final frames = await f.client.stack();
      expect(frames.first.name, 'TForm1.button1Click');
      expect(frames.first.line, 12);
      final scopes = await f.client.scopes(frames.first.id);
      expect(scopes.single.name, 'Locals');
      final vars = await f.client.variables(scopes.single.reference);
      expect(vars.map((v) => (v.name, v.value, v.reference)), [('n', '3', 0), ('cliente', 'Cliente', 101)]);
      await f.client.resume();
      await settle();
      expect(f.client.state, DebugState.running);
      expect(await f.client.stack(), isEmpty, reason: 'a correr não há pilha');
      await f.client.pause();
      await settle();
      expect(f.client.stopReason, 'pause');
      await f.client.dispose();
    });

    test('condição 5: as variáveis são texto cortado, sem caracteres de controlo', () async {
      final long = 'x' * 5000;
      final f = fake(
        variables: [
          {'name': 'grande', 'value': long, 'type': 'String', 'variablesReference': 0},
          {'name': 'controlo', 'value': 'a\u0007b\u001bc\nd', 'type': 'String', 'variablesReference': 0},
          {'name': 'numero', 'value': 42, 'variablesReference': 0},
        ],
      );
      await f.client.start('/proj', 'windows', const {});
      await settle();
      final v = await f.client.variables(100);
      expect(v[0].value.length, maxVariableText + 1);
      expect(v[0].value, endsWith('…'));
      expect(v[1].value, 'abc\nd');
      expect(v[2].value, '42');
      expect(f.started.single.commands, isNot(contains('evaluate')), reason: 'nunca se avalia nada');
      await f.client.dispose();
    });

    test('sem sessão: os passos não fazem nada e os pontos ficam para o arranque', () async {
      final f = fake();
      await f.client.stepOver();
      expect(await f.client.stack(), isEmpty);
      expect(await f.client.setBreakpoints('/proj/lib/forms/form1.dart', [3]), [3]);
      expect(f.started, isEmpty);
    });
  });

  group('LOW da revisão do depurador', () {
    test('um dispositivo começado por "-" não arranca (não vira uma opção do flutter)', () async {
      final f = fake();
      final out = <String>[];
      f.client.onOutput = out.add;
      await f.client.start('/proj', '--machine', const {});
      expect(f.started, isEmpty);
      expect(f.client.state, DebugState.off);
      expect(out.join(), contains('--machine'));
    });
  });
}
