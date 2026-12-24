// O gancho de fecho do --dartrad-drive: o que se regista com radDriveOnClose corre antes do io.exit
// do guião (um leitor de áudio vivo faz o processo sair com 127 se for cortado de repente).
import 'dart:async';

import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_audio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Motor implements RadAudioEngine {
  final log = <String>[];
  @override
  Future<Duration?> load(String url, Map<String, String>? headers) async =>
      const Duration(seconds: 1);
  @override
  Future<void> play() async => log.add('play');
  @override
  Future<void> pause() async => log.add('pause');
  bool stopFalha = false;
  @override
  Future<void> stop() async {
    log.add('stop');
    if (stopFalha) throw StateError('stop');
  }
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Stream<Duration> get positions => const Stream.empty();
  @override
  Stream<Duration?> get durations => const Stream.empty();
  @override
  Stream<(bool, bool)> get states => const Stream.empty();
  @override
  Future<void> dispose() async => log.add('dispose');
}

void main() {
  final linhas = <String>[];
  setUp(linhas.clear);
  tearDown(() => radDriveRunCloseHooks(log: (_) {}));

  test(
    'corre os ganchos pela ordem de registo e depois não corre mais',
    () async {
      final ordem = <int>[];
      radDriveOnClose(() async => ordem.add(1));
      radDriveOnClose(() async => ordem.add(2));
      await radDriveRunCloseHooks(log: linhas.add);
      expect(ordem, [1, 2]);
      await radDriveRunCloseHooks(log: linhas.add);
      expect(ordem, [1, 2]);
    },
  );

  test('um gancho que falha não impede os outros e fica no registo sem o tipo do erro', () async {
    final ordem = <int>[];
    radDriveOnClose(() async => throw StateError('rebentou'));
    radDriveOnClose(() async => ordem.add(2));
    await radDriveRunCloseHooks(log: linhas.add);
    expect(ordem, [2]);
    expect(linhas.single, startsWith('FECHO'));
    expect(linhas.single, contains('rebentou'));
  });

  test(
    'um gancho que não acaba é cortado pelo limite e os seguintes correm',
    () async {
      final ordem = <int>[];
      radDriveOnClose(() => Completer<void>().future);
      radDriveOnClose(() async => ordem.add(2));
      final antes = DateTime.now();
      await radDriveRunCloseHooks(
        log: linhas.add,
        timeout: const Duration(milliseconds: 100),
      );
      expect(
        DateTime.now().difference(antes),
        lessThan(const Duration(seconds: 2)),
      );
      expect(ordem, [2]);
      expect(linhas.single, contains('limite'));
    },
  );

  test('o limite total corta o fecho mesmo com vários ganchos pendurados', () async {
    for (var i = 0; i < 5; i++) {
      radDriveOnClose(() => Completer<void>().future);
    }
    final antes = DateTime.now();
    await radDriveRunCloseHooks(
      log: linhas.add,
      timeout: const Duration(milliseconds: 200),
      total: const Duration(milliseconds: 300),
    );
    expect(DateTime.now().difference(antes), lessThan(const Duration(milliseconds: 900)));
    expect(linhas, hasLength(5));
  });

  test('quem se desregista não corre', () async {
    final ordem = <int>[];
    final sair = radDriveOnClose(() async => ordem.add(1));
    sair();
    await radDriveRunCloseHooks(log: linhas.add);
    expect(ordem, isEmpty);
  });

  testWidgets(
    'o leitor de áudio vivo é parado e libertado pelo gancho; um destruído não é libertado duas vezes',
    (tester) async {
      final vivo = _Motor();
      final morto = _Motor();
      final motores = [vivo, morto];
      TAudioPlayer.engineFactory = () => motores.removeAt(0);
      final a = TAudioPlayer()..url = 'https://media.test/a.mp3';
      final b = TAudioPlayer()..url = 'https://media.test/b.mp3';
      await tester.runAsync(() async {
        await a.play();
        await b.play();
        b.destroying();
        await radDriveRunCloseHooks(log: linhas.add);
      });
      expect(vivo.log, containsAllInOrder(['play', 'stop', 'dispose']));
      expect(morto.log.where((l) => l == 'dispose').length, 1);
      expect(linhas, isEmpty);
      a.destroying();
      expect(vivo.log.where((l) => l == 'dispose').length, 1);
    },
  );

  testWidgets('se o stop falha o dispose corre na mesma', (tester) async {
    final motor = _Motor()..stopFalha = true;
    TAudioPlayer.engineFactory = () => motor;
    final a = TAudioPlayer()..url = 'https://media.test/a.mp3';
    await tester.runAsync(() async {
      await a.play();
      await radDriveRunCloseHooks(log: linhas.add);
    });
    expect(motor.log, contains('dispose'));
    expect(linhas.single, startsWith('FECHO'));
  });
}
