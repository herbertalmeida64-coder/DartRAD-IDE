// Antes de correr o Flutter (criar projeto, doctor): o flutter.bat existe? E o dart.exe do SDK, que um
// antivírus pode tirar (verificação do setup 1.0.0+12: o Kaspersky retirou-o e o flutter.bat passou a
// dar "'…\dart.exe' is not recognized")? E, quando uma ferramenta falha, o que se mostra ao utilizador.
import 'dart:io';

import 'package:path/path.dart' as p;

/// O que falta para o Flutter [flutterCmd] correr: o flutter.bat (ou o flutter) ou o dart.exe do SDK,
/// com o caminho onde devia estar; null se não falta nada que se possa ver antes de o correr.
({String what, String path})? flutterProblem(String flutterCmd, {Map<String, String>? environment}) {
  final file = _resolve(flutterCmd, environment ?? Platform.environment);
  if (file == null) return (what: p.basename(flutterCmd), path: flutterCmd);
  final cache = p.join(p.dirname(p.dirname(file)), 'bin', 'cache');
  // Só um SDK já instalado (com o carimbo do Dart) tem de ter o dart.exe: um acabado de clonar
  // descarrega-o na primeira vez.
  if (!File(p.join(cache, 'engine-dart-sdk.stamp')).existsSync()) return null;
  final dart = p.join(cache, 'dart-sdk', 'bin', Platform.isWindows ? 'dart.exe' : 'dart');
  return File(dart).existsSync() ? null : (what: p.basename(dart), path: dart);
}

/// O ficheiro de [cmd]: o próprio, se é um caminho, ou o primeiro do PATH com esse nome.
String? _resolve(String cmd, Map<String, String> env) {
  if (p.isAbsolute(cmd) || cmd.contains(p.separator) || cmd.contains('/')) {
    return File(cmd).existsSync() ? cmd : null;
  }
  final path = env['PATH'] ?? env['Path'] ?? '';
  for (final entry in path.split(Platform.isWindows ? ';' : ':')) {
    // O Windows aceita entradas do PATH entre aspas ("C:\Program Files\x").
    final dir = entry.trim().replaceAll('"', '');
    if (dir.isEmpty) continue;
    final f = p.join(dir, cmd);
    if (File(f).existsSync()) return f;
  }
  return null;
}

/// Uma ferramenta que falhou, para o diálogo: a mensagem, o código de saída (se houve), as últimas
/// linhas da saída, a pasta em causa e o caminho do que faltou ou do Flutter usado.
class ToolFailure {
  const ToolFailure({required this.message, this.code, this.lines = const [], this.dir, this.path});
  final String message;
  final int? code;
  final List<String> lines;
  final String? dir;
  final String? path;
}

/// Quantas linhas da saída se guardam para o diálogo.
const toolFailureLines = 20;
