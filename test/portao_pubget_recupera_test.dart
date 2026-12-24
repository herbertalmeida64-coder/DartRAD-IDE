import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/banco_importacao.dart';

void main() {
  test('só conta 60 segundos seguidos, sem contar o portão nem o seu lançador', () async {
    const self = '12 11 dartvm.exe\n11 10 dart.exe\n10 0 cmd.exe';
    expect(machineBusy(self, 12), isFalse);
    for (final name in ['dart.exe', 'dartaotruntime.exe', 'dartvm.exe', 'flutter_tester.exe', 'flutter.bat']) {
      expect(machineBusy('$self\n13 12 $name', 12), isTrue);
    }
    expect(machineBusy('', 12), isTrue);
    var time = Duration.zero;
    expect(await waitForQuietMachine(
      busy: () async => time.inSeconds == 59,
      sleep: (step) async => time += step,
      elapsed: () => time,
    ), isTrue);
    expect(time.inSeconds, 120);
  });

  test('o exemplo oficial conserva --offline nas duas tentativas', () async {
    var calls = 0;
    final result = await gatePubGet((args) async {
      expect(args, ['pub', 'get', '--offline']);
      return ProcessResult(++calls, calls == 1 ? 69 : 0, '', 'SocketException');
    }, const ['pub', 'get'], offline: true, waitForIdle: () async => true);
    expect(calls, 2);
    expect(result.result.exitCode, 0);
    expect(result.offline, isTrue);
  });

  test('o primeiro pub get falha, espera pela máquina e repete antes de converter', () async {
    final dir = Directory.systemTemp.createTempSync('pubget_recupera_');
    addTearDown(() => dir.deleteSync(recursive: true));
    Directory('${dir.path}/origem/lib').createSync(recursive: true);
    File('${dir.path}/origem/pubspec.yaml').writeAsStringSync('name: exemplo\nenvironment:\n  sdk: ^3.13.0\n');
    final steps = <String>[];
    final result = await runProject(
      ProjectIO(FlutterTool('flutter'), '// runtime'),
      '${dir.path}/origem',
      '${dir.path}/copia',
      'date_planner',
      false,
      execute: false,
      gateTypes: true,
      waitForIdle: () async {
        steps.add('livre');
        return true;
      },
      getPackages: (args) async {
        steps.add(args.join(' '));
        return steps.length == 1
            ? ProcessResult(1, 1, '', 'Could not determine engine revision.')
            : ProcessResult(2, 0, 'Got dependencies!', '');
      },
    );
    expect(steps, ['pub get --no-precompile', 'livre', 'pub get --no-precompile']);
    expect(result['tiposResolvidos'], isTrue);
    expect(result['ecras'], isNotNull);
    expect(result['naoMedido'], isNull);
    final log = File('${dir.path}/copia/_pubget0.log').readAsStringSync();
    expect(log, contains('Could not determine engine revision.'));
    expect(log, contains('tentativa 2 (código 0)'));
  });
}
