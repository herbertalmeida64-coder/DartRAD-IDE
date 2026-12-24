// Cria o projeto de exemplo pela linha de comandos (sem abrir o IDE).
//   dart run tool/criar_exemplo.dart <pasta-mae> [Nome] [--galeria] [--classico]
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/project_io.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('Uso: dart run tool/criar_exemplo.dart <pasta-mae> [Nome]');
    exit(64);
  }
  final runtime =
      File.fromUri(Platform.script.resolve('../lib/runtime/dartrad.dart'))
          .readAsStringSync();
  final tool = FlutterTool(FlutterTool.detect(null));
  final io = ProjectIO(tool, runtime);
  final pos = args.where((a) => !a.startsWith('--')).toList();
  final gallery = args.contains('--galeria');
  final (proj, _) = await io.createProject(
    name: pos.length > 1 ? pos[1] : 'Exemplo',
    parentDir: pos[0],
    sample: !gallery,
    gallery: gallery,
    style: args.contains('--classico') ? 'classic' : 'material',
    log: (l, err) => (err ? stderr : stdout).writeln(l),
  );
  stdout.writeln('Projeto criado: ${proj.file}');
}
