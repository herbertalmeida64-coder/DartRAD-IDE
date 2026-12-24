// m5-ide-1-3-71 (D1-bis): o `flutter devices --machine` que passa do tempo morre COM A ÁRVORE (o flutter.bat lança o
// dart.exe como filho: matar só o cmd deixava-o órfão, a ocupar RAM), e o tempo do FlutterTool é MENOR que o do
// controlador (para matar sempre o de dentro).
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('o tempo do FlutterTool é menor que o do controlador', () {
    final tool = FlutterTool('flutter');
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: tool);
    expect(tool.devicesTimeout, lessThan(ctl.webDevicesTimeout));
    expect(tool.devicesTimeout, const Duration(seconds: 12));
    expect(ctl.webDevicesTimeout, const Duration(seconds: 15));
  });

  test('um Flutter que dorme: devices() devolve [] ao fim do tempo e o filho desaparece', () async {
    if (!Platform.isWindows) return markTestSkipped('só no Windows (flutter.bat e taskkill)');
    final tmp = Directory.systemTemp.createTempSync('devices_tempo_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    // Um «dormente» com nome único (uma cópia do ping.exe): o flutter.bat falso lança-o como filho.
    final nome = 'dartrad_dormente_${DateTime.now().microsecondsSinceEpoch}';
    final sono = p.join(tmp.path, '$nome.exe');
    File(p.join(Platform.environment['SystemRoot'] ?? r'C:\Windows', 'System32', 'PING.EXE')).copySync(sono);
    final bat = File(p.join(tmp.path, 'flutter.bat'))..writeAsStringSync('@echo off\r\n"$sono" -n 120 127.0.0.1 > nul\r\n');
    final tool = FlutterTool(bat.path)..devicesTimeout = const Duration(seconds: 2);
    final antes = DateTime.now();
    final lista = await tool.devices();
    expect(lista, isEmpty);
    expect(DateTime.now().difference(antes), lessThan(const Duration(seconds: 15)));
    // Dá um instante ao Windows para o fim dos processos e confere que o dormente já não existe.
    var vivos = 1;
    for (var i = 0; i < 20 && vivos > 0; i++) {
      final r = await Process.run('tasklist', ['/FI', 'IMAGENAME eq $nome.exe', '/FO', 'CSV', '/NH']);
      vivos = '${r.stdout}'.toLowerCase().split('\n').where((l) => l.contains(nome)).length;
      if (vivos > 0) await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    expect(vivos, 0, reason: 'o filho do flutter.bat ficou órfão');
  });
}
