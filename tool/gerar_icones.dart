// Gera lib/ide/material_icons.g.dart: nome → IconData de todos os ícones
// Material do Flutter SDK (só o IDE precisa disto; o código gerado das apps
// escreve Icons.nome diretamente). Correr depois de atualizar o Flutter:
//   dart run tool/gerar_icones.dart [<pasta do flutter>]
import 'dart:io';

void main(List<String> args) {
  final sdk = args.isNotEmpty
      ? args.first
      : File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path; // .../flutter
  final src = File('$sdk/packages/flutter/lib/src/material/icons.dart');
  if (!src.existsSync()) {
    stderr.writeln('Não encontrei ${src.path}. Uso: dart run tool/gerar_icones.dart <pasta do flutter>');
    exit(2);
  }
  final re = RegExp(r'^\s*static const IconData (\w+) =', multiLine: true);
  final names = {for (final m in re.allMatches(src.readAsStringSync())) m[1]!}.toList()..sort();
  final b = StringBuffer()
    ..writeln('// GERADO por tool/gerar_icones.dart a partir do Flutter SDK. NÃO EDITAR.')
    ..writeln('// ${names.length} ícones Material (com as variantes _outlined, _rounded e _sharp).')
    ..writeln("import 'package:flutter/material.dart';")
    ..writeln()
    ..writeln('const Map<String, IconData> radMaterialIcons = {');
  for (final n in names) {
    b.writeln("  '$n': Icons.$n,");
  }
  b.writeln('};');
  File('lib/ide/material_icons.g.dart').writeAsStringSync(b.toString());
  stdout.writeln('lib/ide/material_icons.g.dart: ${names.length} ícones');
}
