// Sonda do importador: converte um ecrã Flutter e mostra o que ficou em TWidgetHost e o que
// rever, sem tocar em nenhum projeto. [saída.dart] grava a unidade gerada.
//   dart run tool/sonda_importacao.dart <ecra.dart> [saida.dart]
import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';

void main(List<String> args) {
  final src = File(args[0]).readAsStringSync();
  final r = importFlutterSource(src, sourceImport: '../x.dart');
  final out = StringBuffer();
  for (final s in r.screens) {
    stdout.writeln('=== ${s.className} → ${s.form.name}: ${s.converted} conv, ${s.hosted} hosts');
    for (final l in s.code.split('\n')) {
      if (l.contains('.builder = (context)')) stdout.writeln('HOST: ${l.trim()}');
    }
    for (final t in s.todos) {
      stdout.writeln('TODO: $t');
    }
    if (args.length > 1) out.writeln(s.code);
  }
  if (args.length > 1) File(args[1]).writeAsStringSync(out.toString());
}
