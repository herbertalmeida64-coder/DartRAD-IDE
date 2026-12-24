// m5-ide-1-2-8: o ecrã dos fornecedores em Ferramentas ▸ Assistente (a Interface). O modelo e as
// funções são do Produto (lib/assistant/providers.dart, AssistantSettings); aqui só o ecrã: a lista
// com um ativo, Acrescentar/Editar/Apagar, a chave só escrita, o Testar, o aviso sempre visível e a
// confirmação no 1.º uso e quando o URL base muda.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/agent_bridge.dart';
import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/openai_compat_client.dart' show testCompatProvider;
import 'package:dartrad_studio/assistant/providers.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/assistant_options.dart';
import 'package:dartrad_studio/ui/assistant_providers_tab.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'openai_compat_test.dart' show FakeOpenAi, Resposta, fim, texto;

const _aviso = 'Com este fornecedor, o código e as descrições que envias saem deste PC para';

void main() {
  late Directory dir;
  late AssistantSettings s;
  late List<CompatProvider> testados;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('fornecedores_ecra_');
    s = AssistantSettings()..storageFile = File('${dir.path}${Platform.pathSeparator}assistente.json');
    testados = [];
    providerTester = (p) async {
      testados.add(p);
      return (ok: true, toolsOk: p.tools, models: ['deepseek-chat', 'deepseek-reasoner'], error: null);
    };
  });
  tearDown(() {
    providerTester = defaultProviderTester;
    dir.deleteSync(recursive: true);
  });

  Map<String, Object?> disco() => jsonDecode(File(s.storageFile!.path).readAsStringSync()) as Map<String, Object?>;

  Future<void> abrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    final services = AssistantServices(Assistant(ctl, s));
    await tester.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: Builder(
          builder: (context) =>
              TextButton(onPressed: () => showAssistantOptions(context, services), child: const Text('abrir')),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  CompatProvider deepseek({String url = 'https://api.deepseek.com', bool tools = true, String? confirmado}) =>
      CompatProvider(
        id: 'deepseek-1',
        preset: 'deepseek',
        name: 'DeepSeek',
        baseUrl: url,
        model: 'deepseek-chat',
        tools: tools,
        confirmedBaseUrl: confirmado,
      );

  Future<void> escolher(WidgetTester tester, String id) async {
    await tester.tap(find.byKey(ValueKey('fornecedor-$id')));
    await tester.pumpAndSettle();
  }

  testWidgets('o separador Fornecedor abre primeiro: a LaLa, o Claude e os compatíveis, com um só ativo', (
    tester,
  ) async {
    s.providers.add(deepseek());
    await abrir(tester);
    for (final id in ['lala', 'claude', 'deepseek-1']) {
      expect(find.byKey(ValueKey('fornecedor-$id')), findsOneWidget, reason: id);
    }
    expect(find.byType(RadioListTile<String>), findsNWidgets(3));
    expect(tester.widget<RadioGroup<String>>(find.byType(RadioGroup<String>)).groupValue, 'lala');
    // Com a LaLa, nada sai do PC: sem aviso.
    expect(find.textContaining(_aviso), findsNothing);
  });

  testWidgets('o Claude ativo mostra o aviso, sempre, com o host', (tester) async {
    s.activeProvider = 'claude';
    await abrir(tester);
    expect(find.textContaining('$_aviso api.anthropic.com'), findsOneWidget);
  });

  testWidgets('1.º uso: pede a confirmação com o mesmo texto; Não deixa a LaLa, Sim ativa e grava', (tester) async {
    s.providers.add(deepseek());
    await abrir(tester);

    await escolher(tester, 'deepseek-1');
    expect(find.byKey(const ValueKey('fornecedor-confirmar')), findsOneWidget);
    expect(find.textContaining('$_aviso api.deepseek.com'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('fornecedor-confirmar-nao')));
    await tester.pumpAndSettle();
    expect(s.activeProvider, 'lala');
    expect(s.compatById('deepseek-1')!.confirmedBaseUrl, isNull);

    await escolher(tester, 'deepseek-1');
    await tester.tap(find.byKey(const ValueKey('fornecedor-confirmar-sim')));
    await tester.pumpAndSettle();
    expect(s.activeProvider, 'deepseek-1');
    expect(s.compatById('deepseek-1')!.confirmedBaseUrl, 'https://api.deepseek.com');
    expect(disco()['activeProvider'], 'deepseek-1');
    // O aviso fica à vista enquanto este for o ativo.
    expect(find.byKey(const ValueKey('fornecedor-aviso')), findsOneWidget);
    expect(find.textContaining('$_aviso api.deepseek.com'), findsOneWidget);

    // Voltar a ele depois de já confirmado não pergunta outra vez.
    await escolher(tester, 'lala');
    await escolher(tester, 'deepseek-1');
    expect(find.byKey(const ValueKey('fornecedor-confirmar')), findsNothing);
    expect(s.activeProvider, 'deepseek-1');
  });

  testWidgets('um «Outro» no próprio PC não pede confirmação nem mostra aviso', (tester) async {
    s.providers.add(
      CompatProvider(
        id: 'outro-1',
        preset: 'outro',
        name: 'Ollama',
        baseUrl: 'http://localhost:11434/v1',
        model: 'qwen3',
      ),
    );
    await abrir(tester);
    await escolher(tester, 'outro-1');
    expect(find.byKey(const ValueKey('fornecedor-confirmar')), findsNothing);
    expect(s.activeProvider, 'outro-1');
    expect(find.textContaining(_aviso), findsNothing);
  });

  testWidgets('Acrescentar: o id é a predefinição e um número; o URL base só se escreve no «Outro»', (tester) async {
    await abrir(tester);
    await tester.tap(find.byKey(const ValueKey('fornecedor-acrescentar')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('fornecedor-predefinicao')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DeepSeek').last);
    await tester.pumpAndSettle();
    final url = tester.widget<TextField>(find.byKey(const ValueKey('fornecedor-url')));
    expect(url.enabled, isFalse);
    expect(url.controller!.text, 'https://api.deepseek.com');
    await tester.enterText(find.byKey(const ValueKey('fornecedor-modelo')), 'deepseek-chat');
    await tester.tap(find.byKey(const ValueKey('fornecedor-guardar')));
    await tester.pumpAndSettle();

    final p = s.compatById('deepseek-1')!;
    expect(p.preset, 'deepseek');
    expect(p.name, 'DeepSeek');
    expect(p.model, 'deepseek-chat');
    expect(p.tools, isTrue);
    expect(find.byKey(const ValueKey('fornecedor-deepseek-1')), findsOneWidget);
    // Acrescentar não o ativa.
    expect(s.activeProvider, 'lala');

    // O «Outro» deixa escrever o URL e recusa um inseguro.
    await tester.tap(find.byKey(const ValueKey('fornecedor-acrescentar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('fornecedor-predefinicao')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(presetById('outro')!.label).last);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(const ValueKey('fornecedor-url'))).enabled, isTrue);
    await tester.enterText(find.byKey(const ValueKey('fornecedor-url')), 'http://servidor.lan:11434/v1');
    await tester.pump();
    expect(find.text(baseUrlProblem('http://servidor.lan:11434/v1')!), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('fornecedor-guardar')));
    await tester.pumpAndSettle();
    expect(s.providers.length, 1, reason: 'um URL inseguro não se grava');
    await tester.enterText(find.byKey(const ValueKey('fornecedor-url')), 'http://localhost:11434/v1');
    await tester.enterText(find.byKey(const ValueKey('fornecedor-modelo')), 'qwen3');
    await tester.tap(find.byKey(const ValueKey('fornecedor-guardar')));
    await tester.pumpAndSettle();
    expect(s.compatById('outro-1')!.baseUrl, 'http://localhost:11434/v1');
  });

  testWidgets('a chave escreve-se e guarda-se cifrada, e nunca se mostra de volta', (tester) async {
    s.providers.add(deepseek());
    await abrir(tester);
    await tester.tap(find.byKey(const ValueKey('fornecedor-editar-deepseek-1')));
    await tester.pumpAndSettle();
    final chave = tester.widget<TextField>(find.byKey(const ValueKey('fornecedor-chave')));
    expect(chave.obscureText, isTrue);
    expect(chave.controller!.text, isEmpty);
    await tester.enterText(find.byKey(const ValueKey('fornecedor-chave')), 'sk-SEGREDO-123');
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const ValueKey('fornecedor-guardar')));
      for (var i = 0; i < 100 && !s.compatById('deepseek-1')!.hasKey; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    await tester.pumpAndSettle();
    expect(s.compatById('deepseek-1')!.hasKey, isTrue);
    expect(await tester.runAsync(() => s.providerKey('deepseek-1')), 'sk-SEGREDO-123');
    expect(File(s.storageFile!.path).readAsStringSync(), isNot(contains('sk-SEGREDO-123')));

    // Ao editar outra vez, o campo vem vazio (só diz que há chave).
    await tester.tap(find.byKey(const ValueKey('fornecedor-editar-deepseek-1')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(const ValueKey('fornecedor-chave'))).controller!.text, isEmpty);
    expect(find.textContaining('sk-SEGREDO'), findsNothing);
  });

  testWidgets('mudar o URL base do ativo volta a pedir a confirmação', (tester) async {
    s.providers.add(
      CompatProvider(
        id: 'outro-1',
        preset: 'outro',
        name: 'Servidor',
        baseUrl: 'https://a.exemplo.pt/v1',
        model: 'm',
        confirmedBaseUrl: 'https://a.exemplo.pt/v1',
      ),
    );
    s.activeProvider = 'outro-1';
    await abrir(tester);
    await tester.tap(find.byKey(const ValueKey('fornecedor-editar-outro-1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('fornecedor-url')), 'https://b.exemplo.pt/v1');
    await tester.tap(find.byKey(const ValueKey('fornecedor-guardar')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('fornecedor-confirmar')), findsOneWidget);
    expect(find.textContaining('$_aviso b.exemplo.pt'), findsWidgets);
    // Recusar deixa a LaLa ativa: o código não vai para o URL novo sem o sim.
    await tester.tap(find.byKey(const ValueKey('fornecedor-confirmar-nao')));
    await tester.pumpAndSettle();
    expect(s.activeProvider, 'lala');
    expect(s.compatById('outro-1')!.baseUrl, 'https://b.exemplo.pt/v1');
  });

  testWidgets('sem ferramentas, o ecrã di-lo', (tester) async {
    s.providers.add(deepseek(tools: false, confirmado: 'https://api.deepseek.com'));
    s.activeProvider = 'deepseek-1';
    await abrir(tester);
    expect(find.byKey(const ValueKey('fornecedor-sem-ferramentas')), findsOneWidget);
  });

  testWidgets('Testar a ligação: diz se as ferramentas servem e o modelo escolhe-se da lista', (tester) async {
    // Já confirmado: um de fora por confirmar pergunta antes de testar (ver o grupo do testador verdadeiro).
    s.providers.add(deepseek(confirmado: 'https://api.deepseek.com'));
    await abrir(tester);
    await tester.tap(find.byKey(const ValueKey('fornecedor-testar-deepseek-1')));
    await tester.pumpAndSettle();
    expect(testados.single.id, 'deepseek-1');
    expect(find.byKey(const ValueKey('fornecedor-estado-ok')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('fornecedor-editar-deepseek-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('fornecedor-editor-testar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('fornecedor-modelos')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('deepseek-reasoner').last);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byKey(const ValueKey('fornecedor-modelo'))).controller!.text,
      'deepseek-reasoner',
    );
    await tester.tap(find.byKey(const ValueKey('fornecedor-guardar')));
    await tester.pumpAndSettle();
    expect(s.compatById('deepseek-1')!.model, 'deepseek-reasoner');
  });

  testWidgets('um teste que falha mostra o erro; o testador verdadeiro não manda a chave sem a confirmação', (
    tester,
  ) async {
    s.providers.add(deepseek(confirmado: 'https://api.deepseek.com'));
    providerTester = (p) async =>
        (ok: false, toolsOk: false, models: const <String>[], error: 'HTTP 401: chave errada');
    await abrir(tester);
    await tester.tap(find.byKey(const ValueKey('fornecedor-testar-deepseek-1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('HTTP 401: chave errada'), findsOneWidget);

    // O verdadeiro (a 2.ª parte do Produto): um fornecedor de fora por confirmar nem chega à rede.
    expect(defaultProviderTester, same(testCompatProvider));
    final r = await defaultProviderTester(deepseek());
    expect(r.ok, isFalse);
    expect(r.error, contains('Confirma'));
  });

  group('o Testar a ligação verdadeiro, contra o FakeOpenAi local', () {
    late FakeOpenAi api;
    setUp(() async {
      HttpOverrides.global = null; // os testes do Flutter trocam o HttpClient por um falso (400)
      api = FakeOpenAi();
      await api.start();
      providerTester = defaultProviderTester;
    });
    tearDown(() async => api.server.close(force: true));

    CompatProvider local() => CompatProvider(id: 'outro-1', preset: 'outro', name: 'Ollama', baseUrl: api.url, model: 'q');

    // Espera pelo resultado no ecrã, não por um tempo fixo: no Windows a chave
    // passa pelo DPAPI (dois PowerShell), que com o conjunto inteiro em
    // paralelo pode levar vários segundos antes de o pedido sair.
    final resultado = find.textContaining('Ligação OK');
    Future<void> esperar(WidgetTester tester, Future<void> Function() acao) async {
      await tester.runAsync(acao);
      final limite = DateTime.now().add(const Duration(seconds: 60));
      while (resultado.evaluate().isEmpty && DateTime.now().isBefore(limite)) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    testWidgets('na lista: liga, as ferramentas servem e os modelos contam-se', (tester) async {
      s.providers.add(local());
      api.respostas.addAll([
        Resposta.json({
          'data': [
            {'id': 'q'},
          ],
        }),
        Resposta.sse([texto('OK'), fim('stop')]),
      ]);
      await abrir(tester);
      await esperar(tester, () => tester.tap(find.byKey(const ValueKey('fornecedor-testar-outro-1'))));
      expect(find.textContaining('Ligação OK, com ferramentas (1 modelos)'), findsOneWidget);
      expect(api.pedidos.map((p) => p.caminho), ['/v1/models', '/v1/chat/completions']);
    });

    testWidgets('no editor: a chave escrita (ainda por gravar) vai no pedido, sem se gravar', (tester) async {
      s.providers.add(local());
      api.respostas.addAll([
        Resposta.json({'data': <Object?>[]}),
        Resposta.sse([texto('OK'), fim('stop')]),
      ]);
      await abrir(tester);
      await tester.tap(find.byKey(const ValueKey('fornecedor-editar-outro-1')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('fornecedor-chave')), 'sk-escrita-agora');
      await esperar(tester, () => tester.tap(find.byKey(const ValueKey('fornecedor-editor-testar'))));
      expect(resultado, findsOneWidget);
      expect(api.pedidos, isNotEmpty);
      expect(api.pedidos.first.headers.value('authorization'), 'Bearer sk-escrita-agora');
      expect(s.compatById('outro-1')!.keyEnc, isNull, reason: 'testar não grava a chave');
    });

    testWidgets('no editor: um URL de fora por confirmar pergunta antes; Não, e nada sai', (tester) async {
      s.providers.add(CompatProvider(
          id: 'outro-1', preset: 'outro', name: 'X', baseUrl: 'https://api.exemplo.invalid/v1', model: 'q',
          keyEnc: 'b64:${base64Encode(utf8.encode('k'))}'));
      await abrir(tester);
      await tester.tap(find.byKey(const ValueKey('fornecedor-editar-outro-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('fornecedor-editor-testar')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('fornecedor-confirmar')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('fornecedor-confirmar-nao')));
      await tester.pumpAndSettle();
      expect(api.pedidos, isEmpty);
      expect(s.compatById('outro-1')!.confirmedBaseUrl, isNull);
    });

    testWidgets('na lista: um de fora por confirmar pergunta antes de testar; Não, e nada sai', (tester) async {
      s.providers.add(CompatProvider(
          id: 'outro-1', preset: 'outro', name: 'X', baseUrl: 'https://api.exemplo.invalid/v1', model: 'q'));
      await abrir(tester);
      await tester.tap(find.byKey(const ValueKey('fornecedor-testar-outro-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('fornecedor-confirmar')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('fornecedor-confirmar-nao')));
      await tester.pumpAndSettle();
      expect(s.compatById('outro-1')!.confirmedBaseUrl, isNull);
      expect(api.pedidos, isEmpty);
    });
  });

  testWidgets('Apagar o ativo volta à LaLa', (tester) async {
    s.providers.add(deepseek(confirmado: 'https://api.deepseek.com'));
    s.activeProvider = 'deepseek-1';
    await abrir(tester);
    await tester.tap(find.byKey(const ValueKey('fornecedor-apagar-deepseek-1')));
    await tester.pumpAndSettle();
    expect(s.compatById('deepseek-1'), isNull);
    expect(s.activeProvider, 'lala');
    expect(find.byKey(const ValueKey('fornecedor-deepseek-1')), findsNothing);
  });
}
