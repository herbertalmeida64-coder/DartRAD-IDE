// lala-1-1-7: os eventos vêm só em esqueleto (componente e evento, sem corpo) e o modelo local por omissão é o qwen3:4b.
// Nenhum teste descarrega modelos: só se lê e escreve o assistente.json numa pasta temporária.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/assistant/jarvis.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('eventos só em esqueleto', () {
    test('o esquema pede componente e evento, sem codigo', () {
      final s = formSpecSchema(types: ['TButton']);
      final ev = ((s['properties'] as Map)['eventos'] as Map)['items'] as Map;
      expect((ev['properties'] as Map).keys, ['componente', 'evento']);
      expect(ev['required'], ['componente', 'evento']);
      expect(jsonEncode(s), isNot(contains('codigo')));
    });

    test('o pedido não fala de codigo nos dois modos', () {
      for (final pares in [false, true]) {
        final p = formSpecSystemPrompt(pares: pares);
        expect(p, isNot(contains('codigo')));
        expect(p, contains('"evento": "OnClick"'));
      }
    });

    test('a leitura liga o procedimento vazio e ignora um codigo que venha', () {
      const resp = '''
{"caption": "T", "componentes": [{"tipo": "TButton", "nome": "BtnGravar", "propriedades": {"Caption": "Gravar"}}],
 "eventos": [{"componente": "BtnGravar", "evento": "OnClick", "codigo": "showSnackBar('x';"}]}''';
      final r = parseFormSpec(resp, formName: 'Form1');
      final btn = r.root.find('BtnGravar')!;
      expect(btn.events['OnClick'], 'btnGravarClick');
      expect(r.code, contains('void btnGravarClick(TComponent sender) {'));
      expect(r.code, isNot(contains('showSnackBar')));
      expect(r.warnings.join('\n'), isNot(contains('não compila')));
      expect(r.errors, isEmpty);
    });
  });

  group('modelo local por omissão', () {
    late Directory dir;
    late File f;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('lala117_');
      f = File('${dir.path}/assistente.json');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('é o qwen3:4b, sem ficheiro', () {
      expect(kJarvisModelPadrao, 'qwen3:4b');
      expect(AssistantSettings().jarvisModel, 'qwen3:4b');
      expect(AssistantSettings.load(f).jarvisModel, 'qwen3:4b');
    });

    test('um assistente.json antigo sem modelo escolhido passa ao qwen3:4b', () {
      f.writeAsStringSync(jsonEncode({'jarvisModel': ''}));
      expect(AssistantSettings.load(f).jarvisModel, 'qwen3:4b');
      f.writeAsStringSync(jsonEncode({'provider': 'lala'}));
      expect(AssistantSettings.load(f).jarvisModel, 'qwen3:4b');
    });

    test('um modelo escolhido não é mexido', () {
      f.writeAsStringSync(jsonEncode({'jarvisModel': 'qwen3.5:9b'}));
      expect(AssistantSettings.load(f).jarvisModel, 'qwen3.5:9b');
    });

    test('depois de gravado, o vazio («o da ponte») escolhido fica', () {
      (AssistantSettings.load(f)..jarvisModel = '').save();
      expect(AssistantSettings.load(f).jarvisModel, '');
    });
  });

  group('modelo que não está instalado', () {
    const frase = 'O modelo qwen3:4b não está instalado na LaLa; instala-o ou escolhe outro nas Opções';
    test('a resposta «modelo não encontrado» da ponte dá a frase clara', () {
      for (final e in [
        JarvisError(404, 'model "qwen3:4b" not found, try pulling it first'),
        JarvisError(500, "model 'qwen3:4b' not found"),
        JarvisError(404, 'modelo não encontrado: qwen3:4b'),
      ]) {
        expect(e.friendly, startsWith(frase), reason: e.message);
        expect(e.friendly, isNot(contains('Jarvis')));
        expect(e.friendly, isNot(contains('pull')));
      }
    });
    test('sem o nome na resposta, usa o modelo pedido', () {
      expect(JarvisError(404, 'modelo não encontrado', model: 'qwen3:4b').friendly, startsWith(frase));
    });
    test('os outros erros ficam como estavam', () {
      expect(JarvisError(500, 'falhou').friendly, 'Erro do LaLa (500): falhou');
    });
  });
}
