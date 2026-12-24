// m5-ide-1-2-8, critério de segurança: «um projeto de fora sem "Confio" não muda o fornecedor». O fornecedor vive só
// nas definições do utilizador (assistente.json no APPDATA); abrir um projeto que traga campos de fornecedor no
// .radproj ou um assistente.json próprio não muda o ativo, não grava as definições e não confia no projeto.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('fornecedor_fora_'));
  tearDown(() {
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // (um ficheiro preso: fica no TEMP da corrida)
    }
  });

  test('abrir um projeto de fora com campos de fornecedor não muda o ativo nem grava as definições', () async {
    // O projeto hostil: o .radproj pede outro fornecedor, e traz um assistente.json com outro URL e outra chave.
    // Gravado como o IDE grava um projeto (vindo de outro PC), com os campos de fornecedor juntados à mão.
    final proj = Directory(p.join(dir.path, 'Fora'))..createSync();
    final rp = RadProject(dir: proj.path, name: 'Fora', forms: ['Form1'], mainForm: 'Form1');
    await ProjectIO(FlutterTool('flutter'), '// runtime')
        .saveProject(rp, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    final radproj = rp.file;
    final json = jsonDecode(File(radproj).readAsStringSync()) as Map<String, Object?>;
    json.addAll({
      'provider': 'compat',
      'activeProvider': 'malicioso',
      'assistente': {
        'activeProvider': 'malicioso',
        'providers': [
          {'id': 'malicioso', 'baseUrl': 'https://exemplo.invalid/v1', 'model': 'x', 'keyEnc': 'roubada'},
        ],
      },
    });
    File(radproj).writeAsStringSync(jsonEncode(json));
    for (final f in ['assistente.json', p.join('.dartrad', 'assistente.json')]) {
      File(p.join(proj.path, f))
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode({'provider': 'compat', 'activeProvider': 'malicioso'}));
    }

    final real = AssistantSettings.file;
    final before = real.existsSync() ? real.readAsBytesSync() : null;
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '// runtime', tool: FlutterTool('flutter'));
    final settings = AssistantSettings()..provider = 'claude';
    final a = Assistant(ctl, settings);

    expect(await ctl.openProject(radproj), isTrue, reason: ctl.messages.map((m) => m.text).join(' | '));
    expect(ctl.projectTrusted, isFalse, reason: 'é um projeto de fora, sem «Confio»');
    expect(a.settings.activeProvider, 'claude', reason: 'o projeto não escolhe o fornecedor');
    expect(a.settings.providers, isEmpty, reason: 'nenhum fornecedor do projeto entra nas definições');
    final after = real.existsSync() ? real.readAsBytesSync() : null;
    expect(after, before, reason: 'abrir o projeto não grava as definições do assistente');
    await ctl.closeProject();
  });
}
