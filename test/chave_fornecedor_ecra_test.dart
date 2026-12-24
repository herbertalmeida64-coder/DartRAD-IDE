// m4-importador-1-1-45: no editor dos fornecedores (assistant_providers_tab.dart), uma chave escrita com
// espaços no meio (o campo de uma linha já tira as quebras de linha na colagem) não se guarda nem se testa: o ecrã diz porquê, com uma frase fixa
// que nunca leva a chave, e nada chega ao disco nem ao testador.
import 'dart:io';

import 'package:dartrad_studio/assistant/agent_bridge.dart';
import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/providers.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/assistant_options.dart';
import 'package:dartrad_studio/ui/assistant_providers_tab.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late AssistantSettings s;
  late int testados;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('chave_ecra_');
    s = AssistantSettings()..storageFile = File('${dir.path}${Platform.pathSeparator}assistente.json');
    testados = 0;
    providerTester = (p) async {
      testados++;
      return (ok: true, toolsOk: p.tools, models: ['deepseek-chat'], error: null);
    };
    s.providers.add(
      CompatProvider(
        id: 'deepseek-1',
        preset: 'deepseek',
        name: 'DeepSeek',
        baseUrl: 'https://api.deepseek.com',
        model: 'deepseek-chat',
      ),
    );
  });
  tearDown(() {
    providerTester = defaultProviderTester;
    dir.deleteSync(recursive: true);
  });

  Future<void> abrirEditor(WidgetTester tester) async {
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
    await tester.tap(find.byKey(const ValueKey('fornecedor-editar-deepseek-1')));
    await tester.pumpAndSettle();
  }

  testWidgets('Guardar com a chave colada em duas partes recusa, diz porquê e não grava nada', (tester) async {
    await abrirEditor(tester);
    await tester.enterText(find.byKey(const ValueKey('fornecedor-chave')), 'sk-SEGREDO-123 sk-OUTRA-456');
    await tester.tap(find.byKey(const ValueKey('fornecedor-guardar')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cole só a chave, numa linha'), findsOneWidget);
    expect(tester.widget<Text>(find.textContaining('Cole só a chave, numa linha')).data, isNot(contains('SEGREDO')));
    expect(s.compatById('deepseek-1')!.hasKey, isFalse);
    final depois = AssistantSettings.load(File(s.storageFile!.path));
    expect(depois.compatById('deepseek-1')?.hasKey ?? false, isFalse, reason: 'no disco também não há chave');
    expect(find.byKey(const ValueKey('fornecedor-guardar')), findsOneWidget, reason: 'o editor continua aberto');
  });

  testWidgets('Testar com espaço no meio da chave recusa e não chama o testador', (tester) async {
    await abrirEditor(tester);
    await tester.enterText(find.byKey(const ValueKey('fornecedor-chave')), 'Bearer sk-SEGREDO-123');
    await tester.tap(find.byKey(const ValueKey('fornecedor-editor-testar')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cole só a chave, numa linha'), findsOneWidget);
    expect(testados, 0);
  });
}
