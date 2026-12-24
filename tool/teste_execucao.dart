// Teste manual do ciclo Executar (F9) → reinício a quente → Parar,
// com o mesmo FlutterTool que o IDE usa.
//   dart run tool/teste_execucao.dart <pasta-do-projeto>
import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';

Future<void> main(List<String> args) async {
  final tool = FlutterTool(FlutterTool.detect(null));
  final sw = Stopwatch()..start();
  final ready = Completer<void>();
  final restarted = Completer<void>();
  final reloaded = Completer<void>();
  final exited = Completer<int>();
  String t() => '[${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)}s]';

  await tool.startRun(args[0], 'windows', (line, err) {
    stdout.writeln('${t()} ${err ? 'ERR ' : ''}$line');
    if (line.contains('Flutter run key commands') && !ready.isCompleted) ready.complete();
    if (line.contains('Restarted application') && !restarted.isCompleted) restarted.complete();
    if (line.contains('Reloaded') && !reloaded.isCompleted) reloaded.complete();
  }, exited.complete);

  await ready.future.timeout(const Duration(minutes: 6));
  stdout.writeln('${t()} >>> a enviar R (reinício a quente)');
  tool.hotRestart();
  await restarted.future.timeout(const Duration(seconds: 60));
  stdout.writeln('${t()} >>> a enviar r (recarregamento a quente)');
  tool.hotReload();
  await reloaded.future.timeout(const Duration(seconds: 60));
  stdout.writeln('${t()} >>> a parar');
  await tool.stop();
  final code = await exited.future.timeout(const Duration(seconds: 20));
  stdout.writeln('${t()} terminou com código $code; isRunning=${tool.isRunning}');
}
