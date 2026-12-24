// lala-ide-1-4-5 (interface do painel do LaLa, opção C): o estado e a lista de modelos vêm do Ollama (127.0.0.1:11434,
// /api/tags), não da ponte. Sem o Ollama, o painel diz como o ligar e não oferece «Ligar o LaLa» nem fala da ponte.
// Os 2 LOW da Segurança: a frase do raciocínio já não fala do «limite da ponte», e o texto do erro do Ollama local
// tem um limite de tamanho.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/agent_bridge.dart';
import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/assistant_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'openai_compat_test.dart' show FakeOpenAi, Resposta, fim, texto;

/// Um «Ollama» mínimo: só o /api/tags.
class FakeTags {
  late HttpServer server;
  String corpo = jsonEncode({
    'models': [
      {'name': 'qwen3:8b'},
      {'name': 'llama3:latest'},
    ],
  });
  int pedidos = 0;
  String get url => 'http://127.0.0.1:${server.port}/v1';

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      pedidos++;
      req.response.headers.contentType = ContentType.json;
      req.response.write(req.uri.path == '/api/tags' ? corpo : '{}');
      await req.response.close();
    });
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late Directory tmp;
  late FakeTags tags;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dartrad_lala_ui');
    tags = FakeTags();
    await tags.start();
  });
  tearDown(() async {
    await tags.server.close(force: true);
    await tmp.delete(recursive: true);
  });

  Assistant assistente({String? ollama}) {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: tmp.path, name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    final s = AssistantSettings()..storageFile = File('${tmp.path}${Platform.pathSeparator}assistente.json');
    return Assistant(
      ctl,
      s,
      lalaOllamaUrl: ollama ?? tags.url,
    );
  }

  Future<String> urlFechada() async {
    final fechado = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final porta = fechado.port;
    await fechado.close();
    return 'http://127.0.0.1:$porta/v1';
  }

  test('o estado do LaLa vem do Ollama (/api/tags), sem ponte', () async {
    final a = assistente();
    expect(await a.refreshJarvis(), isTrue);
    expect(a.jarvisStatus!.models, ['qwen3:8b', 'llama3:latest']);
    expect(a.jarvisError, isNull);
    expect(tags.pedidos, 1);
  });

  test('sem o Ollama: sem estado e a mensagem diz como o ligar, sem falar da ponte', () async {
    final a = assistente(ollama: await urlFechada());
    expect(await a.refreshJarvis(), isFalse);
    expect(a.jarvisStatus, isNull);
    expect(a.jarvisError, contains('Ollama'));
    expect(a.jarvisError, isNot(contains('ponte')));
    expect(a.jarvisError, isNot(contains('LaLa remoto')));
  });

  test('uma resposta que não é a lista de modelos do Ollama não conta como ligado', () async {
    tags.corpo = '<html>não sou o Ollama</html>';
    final a = assistente();
    expect(await a.refreshJarvis(), isFalse);
    expect(a.jarvisStatus, isNull);
  });

  testWidgets('o painel sem o Ollama: «Tentar de novo», nada de «Ligar o LaLa» nem de ponte', (tester) async {
    // (o IO verdadeiro corre em runAsync: no relógio falso do testWidgets nunca acabaria)
    final a = assistente(ollama: await tester.runAsync(urlFechada));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: AssistantPanel(services: AssistantServices(a)))));
    await tester.runAsync(a.refreshJarvis);
    await tester.pump();
    expect(find.text('Tentar de novo'), findsOneWidget);
    expect(find.text('Ligar o LaLa'), findsNothing);
    expect(find.textContaining('ponte'), findsNothing);
    expect(find.textContaining('Ollama'), findsWidgets);
    await tester.pump(const Duration(seconds: 3)); // o limite de tempo da consulta do initState (relógio falso)
  });

  testWidgets('o painel com o Ollama: os modelos vêm do Ollama e nenhum texto fala da ponte', (tester) async {
    final a = assistente();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: AssistantPanel(services: AssistantServices(a)))));
    await tester.runAsync(a.refreshJarvis);
    await tester.pump();
    expect(a.jarvisStatus?.models, contains('qwen3:8b'));
    expect(find.textContaining('ponte'), findsNothing);
    expect(find.textContaining('Ligar o LaLa'), findsNothing);
    await tester.pump(const Duration(seconds: 3)); // idem
  });

  test('só raciocínio: a frase já não fala do «limite da ponte»', () async {
    final api = FakeOpenAi();
    await api.start();
    addTearDown(() => api.server.close(force: true));
    api.respostas.add(Resposta.sse([texto('<think>a pensar sem fim'), fim('stop')]));
    final a = assistente(ollama: api.url);
    await a.send('Olá');
    final erro = a.items.where((i) => i.kind == ChatKind.error).single.text;
    expect(erro, contains('raciocínio'));
    expect(erro, isNot(contains('ponte')));
  });

  test('o erro do Ollama local tem um limite de tamanho', () async {
    final api = FakeOpenAi();
    await api.start();
    addTearDown(() => api.server.close(force: true));
    api.respostas.add(Resposta.json({'error': {'message': 'x' * 5000}}, status: 500));
    final a = assistente(ollama: api.url);
    await a.send('Olá');
    final erro = a.items.where((i) => i.kind == ChatKind.error).single.text;
    expect(erro.length, lessThan(400));
  });
}
