// Grava num ficheiro de texto o catálogo exato que o DartRAD manda ao modelo no
// "Novo formulário a partir de descrição" (formSpecCatalog), para medir os modelos
// do LaLa com o mesmo pedido. Não abre o IDE nem usa a rede.
//   dart run tool/form_spec_catalog.dart --saida <ficheiro>
// O catálogo vem do código do assistente, que importa o dart:ui: o `dart run` não o carrega,
// por isso isto lança `flutter test tool/catalogo_formularios/gravar_catalogo_test.dart`.
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:path/path.dart' as p;

import 'appdata_isolado.dart';

const _usage = 'Uso: dart run tool/form_spec_catalog.dart --saida <ficheiro>';

/// O ficheiro de saída pedido, absoluto, ou null se os argumentos estão errados.
String? formSpecCatalogOutput(List<String> args) {
  if (args.length != 2 || args[0] != '--saida' || args[1].trim().isEmpty) return null;
  // O Flutter parte o --dart-define nas vírgulas: o nome chegaria cortado.
  if (args[1].contains(',')) return null;
  return p.absolute(args[1]);
}

Future<void> main(List<String> args) async {
  final out = formSpecCatalogOutput(args);
  if (out == null) {
    stderr.writeln(_usage);
    exit(64);
  }
  final isolatedExit = await relaunchIsolated(args);
  if (isolatedExit != null) exit(isolatedExit);
  final root = p.dirname(p.dirname(Platform.script.toFilePath()));
  final runner = p.join('tool', 'catalogo_formularios', 'gravar_catalogo_test.dart');
  final code = await FlutterTool(FlutterTool.detect(null)).exec(
    ['test', '--no-pub', runner, '--dart-define=FORM_SPEC_SAIDA=$out'],
    root,
    (line, isError) => (isError ? stderr : stdout).writeln(line),
  );
  if (code != 0 || !File(out).existsSync()) {
    stderr.writeln('O catálogo não foi gravado (flutter test saiu com $code).');
    exit(code == 0 ? 1 : code);
  }
  stdout.writeln('Catálogo gravado em $out');
}
