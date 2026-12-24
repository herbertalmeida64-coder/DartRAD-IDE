// P4 da 1.3 (model.dart): as FormatException do .rform e do .radproj vêm com marcas; o RadError
// leva o erro inteiro como valor e o trf traduz as duas partes.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/l10n/marcas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('um nome de componente inválido no .rform dá um erro com marcas, em pt como antes', () {
    Object? erro;
    try {
      decodeForm(jsonEncode({
        'form': {'name': '1x', 'type': 'Form', 'props': {}, 'children': []}
      }));
    } on FormatException catch (e) {
      erro = e;
    }
    expect(erro, isA<ComMarcas>());
    expect((erro! as FormatException).message, 'nome de componente inválido no .rform: "1x"');
  });

  test('em pt, o RadError com o erro dentro não leva «FormatException: »', () async {
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final dir = Directory.systemTemp.createTempSync('p4_model_pt_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final f = File(p.join(dir.path, 'a.radproj'))
      ..writeAsStringSync(jsonEncode({'name': 'a', 'mainForm': 'Main', 'forms': ['Main'], 'runDevice': 'x y'}));
    Object? erro;
    try {
      await io.openProject(f.path);
    } on RadError catch (e) {
      erro = e;
    }
    expect((erro! as RadError).message, 'Projeto inválido (${f.path}): dispositivo inválido no .radproj: "x y"');
  });

  test('em inglês, o projeto com um runDevice inválido sai todo em inglês', () async {
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final dir = Directory.systemTemp.createTempSync('p4_model_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final f = File(p.join(dir.path, 'a.radproj'))
      ..writeAsStringSync(jsonEncode({'name': 'a', 'mainForm': 'Main', 'forms': ['Main'], 'runDevice': 'x y'}));
    Object? erro;
    try {
      await io.openProject(f.path);
    } on RadError catch (e) {
      erro = e;
    }
    expect(erro, isA<RadError>());
    ideLanguage.value = 'en';
    expect(trf('Não foi possível abrir o projeto: {0}', [erro]),
        'Could not open the project: Invalid project (${f.path}): invalid device in the .radproj: "x y"');
  });

  test('os erros do model.dart têm todos inglês', () {
    expect(
        missingTranslations('en', const [
          'o nome de um componente tem de ser texto',
          'nome de componente inválido no .rform: "{0}"',
          'o tipo de um componente tem de ser um identificador',
          'o .rform tem um campo em falta ou do tipo errado',
          'falta um campo ou tem o tipo errado (name, mainForm, forms, runDevice)',
          'nome inválido no .radproj: "{0}"',
          'dispositivo inválido no .radproj: "{0}"',
          'A lista de ficheiros da app não é válida.',
        ]),
        isEmpty);
  });
}
