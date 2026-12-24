// m5-ide-1-3-69: um aviso visível (pt e en) quando o pedido do formulário mais o max_tokens passa do contexto do
// servidor local (o Ollama lê-se do /api/ps, com o /api/show de recurso). Antes, o servidor descartava o pedido de
// sistema em silêncio («context shift»). O aviso não impede de gerar. Nunca se lê nada fora do próprio PC.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/anthropic_client.dart' show CancelToken;
import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/contexto_servidor.dart';
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/assistant/providers.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/form_description_dialog.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um «Ollama» de mentira: /api/ps e /api/show com o que o teste mandar (null = 404).
class _FakeOllama {
  late HttpServer server;
  Object? ps;
  Object? show;
  final caminhos = <String>[];

  String get origem => 'http://127.0.0.1:${server.port}';
  String get baseUrl => '$origem/v1';

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      await req.drain<void>();
      caminhos.add('${req.method} ${req.uri.path}');
      final corpo = switch (req.uri.path) {
        '/api/ps' => ps,
        '/api/show' => show,
        _ => null,
      };
      if (corpo == null) {
        req.response.statusCode = 404;
      } else {
        req.response.headers.contentType = ContentType.json;
        req.response.write(corpo is String ? corpo : jsonEncode(corpo));
      }
      await req.response.close();
    });
  }
}

Map<String, Object?> _ps(String modelo, int? contexto) => {
  'models': [
    {'name': 'outro:1b', 'model': 'outro:1b', 'context_length': 999999},
    {'name': modelo, 'model': modelo, 'context_length': ?contexto},
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  tearDown(() => ideLanguage.value = 'pt');

  group('ler o contexto', () {
    test('o /api/ps dá o contexto do modelo carregado (pelo nome); sem ele, null', () {
      expect(ollamaLoadedContext(jsonEncode(_ps('qwen3:4b', 4096)), 'qwen3:4b'), 4096);
      expect(ollamaLoadedContext(jsonEncode(_ps('qwen3:4b', null)), 'qwen3:4b'), isNull);
      expect(ollamaLoadedContext(jsonEncode(_ps('qwen3:4b', 4096)), 'llama3:8b'), isNull);
      expect(ollamaLoadedContext('não é json', 'qwen3:4b'), isNull);
      expect(ollamaLoadedContext('{"models": "x"}', 'qwen3:4b'), isNull);
    });

    test('o /api/show dá o num_ctx dos parâmetros (o contexto máximo do modelo não serve)', () {
      expect(ollamaConfiguredContext('{"parameters": "stop \\"<x>\\"\\nnum_ctx                        8192"}'), 8192);
      expect(ollamaConfiguredContext('{"parameters": "stop x", "model_info": {"qwen3.context_length": 40960}}'), isNull);
      expect(ollamaConfiguredContext('{"parameters": 5}'), isNull);
      expect(ollamaConfiguredContext('lixo'), isNull);
    });
  });

  group('o aviso', () {
    test('um contexto de 4096 não chega para um pedido de 9000 caracteres mais 16000 tokens de resposta', () {
      final w = serverContextWarning(contextTokens: 4096, requestChars: 9000, maxTokens: 16000);
      expect(w, isNotNull);
      expect(w, contains('4096'));
      expect(w, contains('num_ctx'));
    });

    test('cabe: sem aviso; contexto desconhecido: sem aviso', () {
      expect(serverContextWarning(contextTokens: 131072, requestChars: 9000, maxTokens: 16000), isNull);
      expect(serverContextWarning(contextTokens: null, requestChars: 9000, maxTokens: 16000), isNull);
      expect(serverContextWarning(contextTokens: 0, requestChars: 9000, maxTokens: 16000), isNull);
    });

    test('a estimativa é pelo menos um token por 3 caracteres, arredondado para cima', () {
      expect(estimateTokens(0), 0);
      expect(estimateTokens(3), 1);
      expect(estimateTokens(4), 2);
      expect(estimateTokens(9000), 3000);
    });

    test('em inglês o aviso sai em inglês', () {
      ideLanguage.value = 'en';
      final w = serverContextWarning(contextTokens: 4096, requestChars: 9000, maxTokens: 16000)!;
      expect(w, contains('4096'));
      expect(w, contains('num_ctx'));
      expect(RegExp(r'\b(contexto|pedido|resposta|servidor)\b').hasMatch(w), isFalse, reason: w);
    });
  });

  group('readOllamaContext', () {
    late _FakeOllama ollama;
    setUp(() async {
      ollama = _FakeOllama();
      await ollama.start();
    });
    tearDown(() => ollama.server.close(force: true));

    test('lê o /api/ps primeiro', () async {
      ollama.ps = _ps('qwen3:4b', 4096);
      expect(await readOllamaContext(ollama.baseUrl, 'qwen3:4b'), 4096);
      expect(ollama.caminhos, ['GET /api/ps']);
    });

    test('o modelo ainda não está carregado: recorre ao /api/show', () async {
      ollama.ps = {'models': []};
      ollama.show = {'parameters': 'num_ctx 8192'};
      expect(await readOllamaContext(ollama.baseUrl, 'qwen3:4b'), 8192);
      expect(ollama.caminhos, ['GET /api/ps', 'POST /api/show']);
    });

    test('um servidor que não é o Ollama (404 em tudo) dá null, sem erro', () async {
      expect(await readOllamaContext(ollama.baseUrl, 'qwen3:4b'), isNull);
    });

    test('vai direto, sem proxy: um HTTP_PROXY do ambiente que não exclua o loopback não desvia o pedido', () async {
      ollama.ps = _ps('qwen3:4b', 4096);
      // Um proxy que não existe: se o cliente o usasse, o pedido falhava; DIRECT chega ao servidor do teste.
      final lido = await HttpOverrides.runZoned(
        () => readOllamaContext(ollama.baseUrl, 'qwen3:4b'),
        findProxyFromEnvironment: (url, environment) => 'PROXY 127.0.0.1:9',
      );
      expect(lido, 4096);
      expect(ollama.caminhos, ['GET /api/ps']);
    });

    test('só o próprio PC: um endereço da nuvem não se consulta', () async {
      expect(await readOllamaContext('https://api.openai.com/v1', 'gpt-x'), isNull);
    });
  });

  group('o assistente', () {
    late _FakeOllama ollama;
    late Directory tmp;
    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('dartrad_ctxsrv');
      ollama = _FakeOllama();
      await ollama.start();
    });
    tearDown(() async {
      await ollama.server.close(force: true);
      await tmp.delete(recursive: true);
    });

    Assistant assistente() {
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      ctl.loadInMemory(RadProject(dir: tmp.path, name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
      final p = CompatProvider(id: 'local-1', preset: 'outro', name: 'Ollama', baseUrl: ollama.baseUrl, model: 'qwen3:4b');
      final s = AssistantSettings()
        ..storageFile = File('${tmp.path}${Platform.pathSeparator}assistente.json')
        ..providers.add(p);
      s.activeProvider = 'local-1';
      return Assistant(ctl, s);
    }

    final user = formSpecUserPrompt('um ecrã de inscrição', 'FormA');

    test('contexto de 4096: avisa, com o número', () async {
      ollama.ps = _ps('qwen3:4b', 4096);
      final w = await assistente().formRequestWarning(formSpecSystemPrompt(), user);
      expect(w, isNotNull);
      expect(w, contains('4096'));
    });

    test('contexto grande: sem aviso', () async {
      ollama.ps = _ps('qwen3:4b', 131072);
      expect(await assistente().formRequestWarning(formSpecSystemPrompt(), user), isNull);
    });

    test('um pedido que não é o do formulário não se verifica nem consulta o servidor', () async {
      ollama.ps = _ps('qwen3:4b', 4096);
      expect(await assistente().formRequestWarning('sistema', 'u'), isNull);
      expect(ollama.caminhos, isEmpty);
    });

    test('servidor sem /api/ps nem /api/show: sem aviso e sem erro', () async {
      expect(await assistente().formRequestWarning(formSpecSystemPrompt(), user), isNull);
    });
  });

  testWidgets('o diálogo mostra o aviso e gera na mesma', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var gerou = false;
    Future<String> gera(String system, String user, {void Function(String)? onText, CancelToken? cancel}) async {
      gerou = true;
      return '{"componentes": []}';
    }

    await tester.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showFormFromDescriptionDialog(
              context,
              defaultName: 'Form2',
              existing: const ['Form1'],
              engine: 'Ollama',
              generate: gera,
              requestWarning: (system, user) async => 'O contexto do servidor é de 4096 tokens.',
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('descricao')), 'Inscrição');
    await tester.pump();
    await tester.tap(find.text('Gerar'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('aviso-contexto')), findsOneWidget);
    expect(find.textContaining('4096 tokens'), findsOneWidget);
    expect(gerou, isTrue);
  });

  testWidgets('o diálogo diz «A verificar o contexto do servidor…» enquanto espera', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final espera = Completer<String?>();
    Future<String> gera(String system, String user, {void Function(String)? onText, CancelToken? cancel}) async =>
        '{"componentes": []}';

    await tester.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showFormFromDescriptionDialog(
              context,
              defaultName: 'Form2',
              existing: const ['Form1'],
              engine: 'Ollama',
              generate: gera,
              requestWarning: (system, user) => espera.future,
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('descricao')), 'Inscrição');
    await tester.pump();
    await tester.tap(find.text('Gerar'));
    await tester.pump();
    expect(find.byKey(const ValueKey('a-verificar-contexto')), findsOneWidget);
    espera.complete(null);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('a-verificar-contexto')), findsNothing);
    expect(find.byKey(const ValueKey('aviso-contexto')), findsNothing);
  });
}
