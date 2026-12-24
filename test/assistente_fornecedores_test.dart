// m5-ide-1-2-8: o assistente com outros fornecedores, compatíveis com a API de chat da OpenAI
// (ChatGPT, DeepSeek, Gemini, Mistral, Groq, OpenRouter e «Outro», que serve o Ollama e o LM Studio
// locais). Aqui: as predefinições, o URL base seguro, a migração do assistente.json antigo e as chaves.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late File f;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('fornecedores_');
    f = File('${dir.path}/assistente.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Map<String, Object?> disco() => jsonDecode(f.readAsStringSync()) as Map<String, Object?>;

  group('predefinições', () {
    test('as 7, com o URL base da documentação oficial (lida a 09/12/2026)', () {
      final urls = {for (final p in providerPresets) p.id: p.baseUrl};
      expect(urls, {
        'openai': 'https://api.openai.com/v1',
        'deepseek': 'https://api.deepseek.com',
        'gemini': 'https://generativelanguage.googleapis.com/v1beta/openai',
        'mistral': 'https://api.mistral.ai/v1',
        'groq': 'https://api.groq.com/openai/v1',
        'openrouter': 'https://openrouter.ai/api/v1',
        'outro': '',
      });
    });

    test('o Gemini vai marcado (beta); o Outro não pede chave; as outras pedem', () {
      expect(presetById('gemini')!.beta, isTrue);
      expect(presetById('gemini')!.label, contains('(beta)'));
      expect([for (final p in providerPresets) if (p.beta) p.id], ['gemini']);
      expect(presetById('outro')!.keyRequired, isFalse);
      expect([for (final p in providerPresets) if (!p.keyRequired) p.id], ['outro']);
    });

    test('o que cada predefinição aceita está escrito nela, não se adivinha a correr', () {
      expect(presetById('openai')!.tokenParam, 'max_completion_tokens');
      for (final id in ['deepseek', 'gemini', 'mistral', 'groq', 'openrouter', 'outro']) {
        expect(presetById(id)!.tokenParam, 'max_tokens', reason: id);
      }
      // O Ollama não aceita tool_choice: o «Outro» não o manda.
      expect(presetById('outro')!.sendsToolChoice, isFalse);
      // Com tools, tenta-se o streaming em todas até a prova real dizer o contrário.
      expect([for (final p in providerPresets) if (!p.streamWithTools) p.id], isEmpty);
      expect(presetById('nada'), isNull);
    });
  });

  group('URL base', () {
    test('só https, ou http no próprio PC (o Ollama, o LM Studio)', () {
      expect(baseUrlProblem('https://api.openai.com/v1'), isNull);
      expect(baseUrlProblem('http://localhost:11434/v1'), isNull);
      expect(baseUrlProblem('http://127.0.0.1:1234/v1'), isNull);
      expect(baseUrlProblem('http://[::1]:1234/v1'), isNull);
      expect(baseUrlProblem('http://api.exemplo.com/v1'), isNotNull);
      expect(baseUrlProblem('http://192.168.1.5:11434/v1'), isNotNull);
      expect(baseUrlProblem('ftp://x/v1'), isNotNull);
      expect(baseUrlProblem(''), isNotNull);
      expect(baseUrlProblem('nada'), isNotNull);
    });

    test('nunca uma chave nem um utilizador no URL', () {
      expect(baseUrlProblem('https://x.com/v1?key=abc'), isNotNull);
      expect(baseUrlProblem('https://x.com/v1#k'), isNotNull);
      expect(baseUrlProblem('https://user:pass@x.com/v1'), isNotNull);
    });

    test('o host que se mostra no aviso «o código sai deste PC»', () {
      expect(hostOf('https://api.openai.com/v1'), 'api.openai.com');
      expect(isLocalUrl('http://localhost:11434/v1'), isTrue);
      expect(isLocalUrl('https://api.openai.com/v1'), isFalse);
    });
  });

  group('migração do assistente.json antigo', () {
    // Um assistente.json escrito pela versão de antes (sem activeProvider nem providers).
    Map<String, Object?> antigo(String provider) => {
          'provider': provider,
          'jarvisUrl': 'http://127.0.0.1:8765',
          'jarvisRoot': dir.path,
          'jarvisModel': '',
          'libraries': ['Flutter e Dart', 'DartRAD Studio'],
          'model': 'claude-opus-5-5',
          'effort': 'high',
          'allowEdits': true,
          'showThinking': true,
          'baseUrl': 'https://api.anthropic.com',
          'apiKeyEnc': 'dpapi:CHAVE-CLAUDE-CIFRADA',
          'serverEnabled': false,
          'serverPort': 47800,
          'agents': <Object?>[],
        };

    for (final (provider, ativo) in [('jarvis', 'lala'), ('claude', 'claude')]) {
      test('$provider passa a ser o fornecedor $ativo, com a chave do Claude no sítio', () {
        f.writeAsStringSync(jsonEncode(antigo(provider)));
        final s = AssistantSettings.load(f);
        expect(s.activeProvider, ativo);
        expect(s.apiKeyEnc, 'dpapi:CHAVE-CLAUDE-CIFRADA');
        final todos = s.allProviders;
        expect([for (final p in todos.take(2)) p.id], ['lala', 'claude']);
        expect(todos[1].hasKey, isTrue, reason: 'a chave do Claude aparece no fornecedor Claude');
        expect(s.providers, isEmpty);
      });

      test('$provider: quem não mexe nas opções fica exatamente como estava', () {
        f.writeAsStringSync(jsonEncode(antigo(provider)));
        final s = AssistantSettings.load(f);
        s.save();
        expect(disco(), antigo(provider), reason: 'nenhum campo novo, nenhum campo perdido');
      });
    }

    test('um ficheiro estragado ou ausente: a LaLa, como antes', () {
      expect(AssistantSettings.load(f).activeProvider, 'lala');
      f.writeAsStringSync('{ estragado');
      expect(AssistantSettings.load(f).activeProvider, 'lala');
    });
  });

  group('fornecedores compatíveis', () {
    CompatProvider deepseek() => CompatProvider(
        id: 'deepseek-1', preset: 'deepseek', name: 'DeepSeek', baseUrl: 'https://api.deepseek.com', model: 'm');

    test('acrescentar e ativar: grava providers[] e activeProvider; um DartRAD antigo cai na LaLa', () {
      final s = AssistantSettings.load(f)..providers.add(deepseek());
      s.activeProvider = 'deepseek-1';
      s.save();
      expect(disco()['activeProvider'], 'deepseek-1');
      expect((disco()['providers'] as List).single, containsPair('baseUrl', 'https://api.deepseek.com'));
      expect(disco()['provider'], 'jarvis', reason: 'uma versão antiga lê o provider: fica no local');
      final de = AssistantSettings.load(f);
      expect(de.activeProvider, 'deepseek-1');
      expect(de.activeCompat?.preset, 'deepseek');
    });

    test('voltar ao Claude ou à LaLa (também pelo ecrã de hoje, que muda o provider)', () {
      final s = AssistantSettings.load(f)..providers.add(deepseek());
      s.activeProvider = 'deepseek-1';
      s.provider = 'claude';
      expect(s.activeProvider, 'claude');
      s.activeProvider = 'lala';
      expect(s.provider, 'jarvis');
      s.activeProvider = 'deepseek-1';
      s.activeProvider = 'claude';
      s.save();
      expect(disco()['activeProvider'], isNull, reason: 'o Claude e a LaLa vivem no provider, como antes');
      expect(disco()['provider'], 'claude');
    });

    test('um id que não existe não se ativa; apagar o ativo volta à LaLa', () {
      final s = AssistantSettings.load(f)..providers.add(deepseek());
      expect(() => s.activeProvider = 'nada', throwsArgumentError);
      s.activeProvider = 'deepseek-1';
      s.removeProvider('deepseek-1');
      expect(s.activeProvider, 'lala');
      expect(s.providers, isEmpty);
    });

    test('a confirmação do 1.º uso é por fornecedor e volta a pedir-se se o URL base mudar', () {
      final p = deepseek();
      expect(p.needsConfirmation, isTrue);
      p.confirm();
      expect(p.needsConfirmation, isFalse);
      p.baseUrl = 'https://api.deepseek.com/beta';
      expect(p.needsConfirmation, isTrue);
      final local = CompatProvider(id: 'o', preset: 'outro', name: 'Ollama', baseUrl: 'http://localhost:11434/v1', model: 'q');
      expect(local.needsConfirmation, isFalse, reason: 'no próprio PC o código não sai');
    });

    test('a chave fica cifrada no keyEnc e nunca aparece no texto do fornecedor', () async {
      final s = AssistantSettings.load(f)..providers.add(deepseek());
      await s.setProviderKey('deepseek-1', 'sk-SEGREDO-123');
      expect(s.providers.single.keyEnc, isNot(contains('sk-SEGREDO-123')));
      expect(await s.providerKey('deepseek-1'), 'sk-SEGREDO-123');
      expect(f.readAsStringSync(), isNot(contains('sk-SEGREDO-123')));
      expect('${s.providers.single}', isNot(contains(s.providers.single.keyEnc!)));
      await s.setProviderKey('deepseek-1', '');
      expect(s.providers.single.keyEnc, isNull);
    });

    test('as chaves não se leem do ambiente (decisão 7): sem guardada, não há chave', () async {
      final s = AssistantSettings.load(f)..providers.add(deepseek());
      expect(await s.providerKey('deepseek-1'), isNull);
      expect(s.providers.single.hasKey, isFalse);
    });

    test('duas instâncias: um fornecedor acrescentado numa não se perde quando a outra grava', () {
      AssistantSettings.load(f).save();
      final a = AssistantSettings.load(f), b = AssistantSettings.load(f);
      a.providers.add(deepseek());
      a.save();
      b.effort = 'low';
      b.save();
      expect((disco()['providers'] as List).length, 1);
      expect(disco()['effort'], 'low');
    });

    test('um fornecedor com o URL base inseguro no ficheiro não se ativa nem se usa', () {
      f.writeAsStringSync(jsonEncode({
        'activeProvider': 'x',
        'providers': [
          {'id': 'x', 'preset': 'outro', 'name': 'X', 'baseUrl': 'http://api.exemplo.com/v1', 'model': 'm'},
        ],
      }));
      final s = AssistantSettings.load(f);
      expect(s.activeProvider, 'lala');
      expect(s.providers.single.problem, isNotNull);
    });
  });
}
