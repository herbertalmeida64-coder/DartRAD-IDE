// A mensagem «Erro: …» do assistente passa pelo redactKey: uma exceção que traga a chave da API (ou um token)
// não a mostra no ecrã (nota da Segurança, caminho Claude).
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/anthropic_client.dart';
import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

const _chave = 'chave-secreta-1234567890';

/// Um cliente cujo pedido falha com uma exceção que não é da API e que leva a chave no texto.
class _ClienteQueFalha extends ClaudeClient {
  _ClienteQueFalha(String key, String url) : super(apiKey: key, baseUrl: url);

  @override
  Future<ClaudeTurn> stream(
    Map<String, Object?> body, {
    List<String> betas = const [],
    ClaudeListener? listener,
    CancelToken? cancel,
  }) async =>
      throw Exception('ligação recusada com x-api-key: $apiKey e o cabeçalho Authorization: Bearer sk-ant-abcdef1234567890');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('o «Erro: …» do caminho Claude não mostra a chave nem o token que a exceção traga', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_erro_chave');
    addTearDown(() => tmp.delete(recursive: true));
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    final s = AssistantSettings()
      ..provider = 'claude'
      ..storageFile = File('${tmp.path}${Platform.pathSeparator}assistente.json')
      ..apiKeyEnc = 'b64:${base64Encode(utf8.encode(_chave))}';
    final a = Assistant(ctl, s, clientFactory: (k, u) => _ClienteQueFalha(k, u));
    await a.send('olá');
    final erro = a.items.lastWhere((i) => i.kind == ChatKind.error).text;
    expect(erro, startsWith('Erro: '));
    expect(erro, isNot(contains(_chave)));
    expect(erro, isNot(contains('sk-ant-abcdef')));
    expect(erro, contains('***'));
  });
}
