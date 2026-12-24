// +15, ponto 4 (3.ª verificação da 1.0.0+14): o Assistente abria por cima do inspetor num projeto novo e
// dizia "O LaLa não está a responder…" sem o LaLa instalado; as Mensagens diziam "1 avisos".
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/studio_page.dart' show warningsBadgeLabel;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('numa instalação nova o Assistente começa fechado (não tapa o inspetor)', () {
    expect(StudioSettings().showAssistant, isFalse);
    final tmp = Directory.systemTemp.createTempSync('pormenores_15_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final f = File('${tmp.path}${Platform.pathSeparator}settings.json')..writeAsStringSync('{}');
    expect(StudioSettings.load(from: f).showAssistant, isFalse, reason: 'sem a chave, fechado');
  });

  test('"1 aviso" no singular, "2 avisos" no plural', () {
    expect(warningsBadgeLabel(1), '1 aviso');
    expect(warningsBadgeLabel(2), '2 avisos');
  });

  test('sem o Ollama, o painel diz como o ligar (e nada da ponte nem do LaLa instalado)', () async {
    final tmp = Directory.systemTemp.createTempSync('pormenores_15_lala_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: tmp.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    final s = AssistantSettings()..storageFile = File('${tmp.path}${Platform.pathSeparator}assistente.json');
    // Sem biblioteca (o LaLa não está instalado) e sem ponte a responder.
    final a = Assistant(ctl, s,
        lalaOllamaUrl: 'http://127.0.0.1:1/v1');
    expect(await a.refreshJarvis(), isFalse);
    expect(a.jarvisError, contains('Ollama'));
    expect(a.jarvisError, isNot(contains('ponte')));
  });
}
