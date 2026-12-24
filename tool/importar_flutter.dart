// Importa ecrãs Flutter (widgets escritos à mão) para um projeto DartRAD.
//   dart run tool/importar_flutter.dart [--substituir] <pasta do projeto> <ecra.dart> [<outro.dart> ...]
// --substituir: um ecrã que já tinha sido importado atualiza o formulário que veio dele (a versão
// anterior fica em importacao_anterior/); sem a opção, a versão nova fica em reimportacao/.
// A pasta pode ser um projeto DartRAD (tem .radproj) ou um projeto Flutter
// qualquer (fica em modo adotado: o main.dart não é tocado). Escreve o relatório
// importacao_AAAAMMDD_HHMM.md na pasta do projeto.
import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:path/path.dart' as p;

Future<void> main(List<String> arguments) async {
  final replace = arguments.contains('--substituir');
  final args = [
    for (final a in arguments)
      if (a != '--substituir') a,
  ];
  if (args.length < 2) {
    stderr.writeln('Uso: dart run tool/importar_flutter.dart <pasta do projeto> <ecra.dart> [...]');
    exit(64);
  }
  final dartrad = p.dirname(p.dirname(Platform.script.toFilePath()));
  final io = ProjectIO(
    FlutterTool(FlutterTool.detect(null)),
    File(p.join(dartrad, 'lib', 'runtime', 'dartrad.dart')).readAsStringSync(),
    unitSources: ProjectIO.unitSourcesFrom(dartrad),
  );
  final dir = args.first;
  final radproj = Directory(dir).listSync().whereType<File>().where((f) => f.path.endsWith('.radproj')).firstOrNull;
  final (proj, forms) = radproj != null ? await io.openProject(radproj.path) : await io.adoptProject(dir);
  final files = [for (final f in args.skip(1)) p.absolute(f)];
  final report = await importScreensIntoProject(io, proj, forms, files, replaceExisting: replace);
  stdout.writeln(report);
  stdout.writeln('Projeto: ${proj.file}');
}
