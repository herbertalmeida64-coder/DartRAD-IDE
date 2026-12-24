// Exportar o tema do projeto para lib/app/tema.dart, para o código escrito à mão o usar. A escrita é
// protegida: a 1.ª linha leva o SHA-256 do resto, e um ficheiro que o programador tenha editado (ou que
// não saiu daqui) nunca se escreve por cima.
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/dart.dart' show DartSha256;
import 'package:path/path.dart' as p;

import 'atomic_write.dart';
import 'codegen.dart' show themeStatements;
import 'model.dart';

const _mark = '// GERADO pelo DartRAD IDE (tema). Editado à mão, o IDE já não o escreve por cima. sha256:';

/// O resultado de [exportThemeDart]. Sem [written], [current] é o que está no disco (editado à mão) e
/// [proposed] o que se ia escrever, para os mostrar lado a lado.
typedef ThemeExport = ({bool written, String path, String proposed, String? current});

String _hash(String body) => const DartSha256()
    .hashSync(utf8.encode(body.replaceAll('\r\n', '\n')))
    .bytes
    .map((b) => b.toRadixString(16).padLeft(2, '0'))
    .join();

/// O texto do tema.dart de [proj].
String themeDartSource(RadProject proj) {
  final lines = themeStatements(proj);
  final body = StringBuffer()
    ..writeln('// ignore_for_file: unused_import')
    ..writeln("import 'package:flutter/material.dart';")
    ..writeln("import '../rad/dartrad.dart';")
    ..writeln()
    ..writeln('/// Aplica o tema do projeto à aplicação (o main.dart gerado já o faz no arranque).')
    ..writeln('void aplicarTema() {')
    ..writeAll(lines.map((l) => '$l\n'))
    ..writeln('}')
    ..writeln()
    ..writeln('/// O tema do projeto num modo, para um `Theme(data: …)`. Aplica-o antes.')
    ..writeln('ThemeData temaDoProjeto(Brightness brightness) {')
    ..writeln('  aplicarTema();')
    ..writeln('  return radTheme(brightness: brightness);')
    ..writeln('}');
  return '$_mark${_hash('$body')}\n$body';
}

/// Se [text] saiu daqui e ninguém lhe mexeu.
bool isUntouchedThemeDart(String text) {
  var t = text.startsWith('﻿') ? text.substring(1) : text;
  t = t.replaceAll('\r\n', '\n');
  final end = t.indexOf('\n');
  if (end < 0 || !t.startsWith(_mark)) return false;
  return t.substring(_mark.length, end).trim() == _hash(t.substring(end + 1));
}

/// Escreve lib/app/tema.dart em [proj]. Não escreve por cima de um ficheiro editado à mão. Lança
/// [FileSystemException] se o caminho tiver uma ligação (escrevia fora do projeto).
ThemeExport exportThemeDart(RadProject proj) {
  final path = p.join(proj.dir, 'lib', 'app', 'tema.dart');
  for (final part in [p.join(proj.dir, 'lib'), p.join(proj.dir, 'lib', 'app'), path]) {
    if (FileSystemEntity.typeSync(part, followLinks: false) == FileSystemEntityType.link) {
      throw FileSystemException('o caminho é uma ligação: o tema não foi gravado', part);
    }
  }
  final proposed = themeDartSource(proj);
  final file = File(path);
  final current = file.existsSync() ? file.readAsStringSync() : null;
  if (current != null && !isUntouchedThemeDart(current)) {
    return (written: false, path: path, proposed: proposed, current: current);
  }
  file.parent.createSync(recursive: true);
  writeTextAtomic(path, proposed, projectRoot: proj.dir, followLinks: false);
  return (written: true, path: path, proposed: proposed, current: current);
}
