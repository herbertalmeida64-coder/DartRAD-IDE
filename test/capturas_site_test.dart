// As capturas do site (11/12): --screenshot --dialog <nome> abre, só no modo de captura e com dados de
// demonstração, as opções das atualizações, o editor de menus, o painel do LaLa com uma conversa e a lista
// flutuante do Code Insight no editor. Nenhuma mostra a pasta do perfil nem a do projeto.
import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/assistant/agent_bridge.dart';
import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/main.dart' show LaunchOptions, captureAskRefusal;
import 'package:dartrad_studio/ui/capture_dialogs.dart';
import 'package:dartrad_studio/ui/code_editor.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _dir = r'C:\Users\ana\Documents\DartRAD\Lojas';

/// Um ambiente com um perfil Demo-… válido do LaLa (o utilizador é falso: o TEMP do teste pode ter o nome da conta).
final Map<String, String> _envDemo = {
  'USERPROFILE': r'C:\Users\ana',
  'USERNAME': 'ana',
  'OPENJARVIS_HOME': (Directory(p.join(Directory.systemTemp.createTempSync('capturas_site_').path, 'LaLa', 'Demo-teste'))
        ..createSync(recursive: true))
      .path,
};
String get _perfil => Platform.environment['USERPROFILE'] ?? r'C:\Users\ana';

Future<(StudioController, AssistantServices)> _ide(WidgetTester t) async {
  t.view.physicalSize = const Size(1600, 1000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  // O painel do LaLa mais largo: a fonte dos testes (Ahem) é mais larga do que a do Windows.
  final ctl = StudioController(settings: StudioSettings()..layout['assistantW'] = 520, runtimeSource: '')
    ..captureMode = true;
  ctl.tool.flutterCmd = '$_perfil\\flutter\\bin\\flutter.bat';
  ctl.loadInMemory(RadProject(dir: _dir, name: 'Lojas', forms: ['Form1'], mainForm: 'Form1'), [
    (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
  ]);
  final services = AssistantServices(Assistant(ctl, AssistantSettings()));
  await t.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl, assistant: services)));
  await t.pumpAndSettle();
  return (ctl, services);
}

List<String> _textos(WidgetTester t) => [
  for (final e in find.byWidgetPredicate((w) => w is RichText).evaluate())
    (e.widget as RichText).text.toPlainText(),
  for (final e in find.byWidgetPredicate((w) => w is EditableText).evaluate())
    (e.widget as EditableText).controller.text,
];

void _semCaminhos(WidgetTester t, String nome) {
  for (final bad in [_perfil, r'C:\Users\ana', _dir]) {
    expect(_textos(t).where((s) => s.toLowerCase().contains(bad.toLowerCase())), isEmpty, reason: '$nome mostra "$bad"');
  }
}

Future<void> _abrir(WidgetTester t, StudioController ctl, AssistantServices s, String nome) async {
  final ctx = t.element(find.byType(StudioPage));
  unawaited(openCaptureDialog(ctx, ctl, nome, assistant: s.assistant, env: _envDemo));
  await t.pumpAndSettle();
}

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  testWidgets('--dialog lala sem --ask: o painel abre vazio, sem nenhuma conversa inventada', (t) async {
    final (ctl, s) = await _ide(t);
    await _abrir(t, ctl, s, 'lala');
    expect(s.assistant.items.where((i) => i.kind == ChatKind.user || i.kind == ChatKind.assistant), isEmpty);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  });

  testWidgets('--dialog descricao: a pré-visualização sai do gerador do assistente (o modelo), não de uma resposta gravada', (t) async {
    final (ctl, s) = await _ide(t);
    var chamadas = 0;
    final ctx = t.element(find.byType(StudioPage));
    unawaited(openCaptureDialog(ctx, ctl, 'descricao', assistant: s.assistant, env: _envDemo, generate: (system, user, {onText, cancel}) async {
      chamadas++;
      const r = '{"caption": "Teste", "componentes": [{"tipo": "TLabel", "nome": "LabelDoModelo", "propriedades": {"Caption": "x"}}], "eventos": []}';
      onText?.call(r);
      return r;
    }));
    await t.pumpAndSettle();
    expect(chamadas, 1, reason: 'a descrição foi ao gerador');
    var pronta = false;
    unawaited(captureReady().then((_) => pronta = true));
    await t.pump();
    expect(pronta, isTrue, reason: 'a captura só se tira depois de o modelo responder');
    expect(find.textContaining('LabelDoModelo', findRichText: true), findsWidgets);
    expect(find.textContaining('LabelTitulo', findRichText: true), findsNothing, reason: 'nada da resposta gravada antiga');
  });

  testWidgets('--dialog descricao: enquanto o modelo não responde, a captura espera', (t) async {
    final (ctl, s) = await _ide(t);
    final resposta = Completer<String>();
    final ctx = t.element(find.byType(StudioPage));
    unawaited(openCaptureDialog(ctx, ctl, 'descricao', assistant: s.assistant, env: _envDemo,
        generate: (system, user, {onText, cancel}) => resposta.future));
    await t.pump();
    await t.pump();
    var pronta = false;
    unawaited(captureReady().then((_) => pronta = true));
    await t.pump(const Duration(seconds: 5));
    expect(pronta, isFalse, reason: 'o modelo ainda não respondeu');
    resposta.complete('{"caption": "X", "componentes": [], "eventos": []}');
    await t.pumpAndSettle();
    expect(pronta, isTrue);
  });

  for (final nome in ['lala', 'descricao']) {
    testWidgets('--dialog $nome: sem um OPENJARVIS_HOME Demo-…, recusa e não fala com o LaLa', (t) async {
      final (ctl, s) = await _ide(t);
      var chamadas = 0;
      final ctx = t.element(find.byType(StudioPage));
      unawaited(openCaptureDialog(ctx, ctl, nome, assistant: s.assistant,
          env: const {'USERPROFILE': r'C:\Users\ana', 'USERNAME': 'ana'},
          generate: (system, user, {onText, cancel}) async {
            chamadas++;
            return '{}';
          }));
      await t.pumpAndSettle();
      expect(chamadas, 0, reason: 'o modelo não foi chamado');
      expect(find.byType(Dialog), findsNothing);
      expect(find.textContaining('Pergunta ao LaLa', findRichText: true), findsNothing, reason: 'o painel não abriu');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 30));
    });
  }

  test('--ask no modo de captura: recusado sem um OPENJARVIS_HOME Demo-…', () {
    final o = LaunchOptions.parse(['--screenshot', 'a.png', '--ask', 'pergunta']);
    expect(captureAskRefusal(o, const {'USERPROFILE': r'C:\Users\ana', 'USERNAME': 'ana'}), isNotNull);
    expect(captureAskRefusal(o, _envDemo), isNull);
    // fora das capturas, o --ask não muda
    expect(captureAskRefusal(LaunchOptions.parse(['--ask', 'pergunta']), const {}), isNull);
  });

  test('as capturas do site estão na lista do --dialog', () {
    expect(captureDialogsAll, containsAll(['atualizacoes', 'editor-menus', 'lala', 'code-insight']));
  });

  for (final lang in ['pt', 'en']) {
    testWidgets('--dialog atualizacoes ($lang): as Opções com a secção Atualizações à vista', (t) async {
      ideLanguage.value = lang;
      final (ctl, s) = await _ide(t);
      await _abrir(t, ctl, s, 'atualizacoes');
      final caixa = find.byKey(const ValueKey('auto-updates'));
      expect(caixa, findsOneWidget);
      expect(t.widget<CheckboxListTile>(caixa).value, isTrue);
      expect(caixa.hitTestable(), findsOneWidget, reason: 'a caixa tem de estar à vista na captura');
      expect(find.byKey(const ValueKey('options-check-updates')).hitTestable(), findsOneWidget);
      _semCaminhos(t, 'atualizacoes');
    });

    testWidgets('--dialog editor-menus ($lang): o editor de menus com um menu de demonstração', (t) async {
      ideLanguage.value = lang;
      final (ctl, s) = await _ide(t);
      final antes = ctl.active!.root.children.length;
      await _abrir(t, ctl, s, 'editor-menus');
      expect(find.byType(Dialog).evaluate().isNotEmpty || find.byType(AlertDialog).evaluate().isNotEmpty, isTrue);
      expect(_textos(t).any((x) => x.contains(lang == 'en' ? 'Open' : 'Abrir')), isTrue, reason: _textos(t).join(' | '));
      expect(ctl.active!.root.children.length, antes, reason: 'o menu de demonstração não entra no formulário');
      _semCaminhos(t, 'editor-menus');
    });

    testWidgets('--dialog lala ($lang): o painel aberto com a conversa que o --ask teve com o modelo, tal e qual', (t) async {
      ideLanguage.value = lang;
      final (ctl, s) = await _ide(t);
      // O que o --ask deixou (no IDE, a.send(pergunta) acaba antes do --dialog): aqui, uma conversa feita à mão.
      s.assistant.items
        ..add(ChatItem(ChatKind.user, 'Pergunta feita pelo --ask'))
        ..add(ChatItem(ChatKind.assistant, 'Resposta que saiu do modelo'));
      final antes = [for (final i in s.assistant.items) '${i.kind}:${i.text}'];
      await _abrir(t, ctl, s, 'lala');
      expect([for (final i in s.assistant.items) '${i.kind}:${i.text}'], antes,
          reason: 'a captura não acrescenta nem muda nada na conversa');
      expect(find.textContaining('Pergunta feita pelo', findRichText: true), findsWidgets, reason: 'o painel está à vista');
      _semCaminhos(t, 'lala');
      // O painel pergunta pelo estado do LaLa com um temporizador: desmonta-se e deixa-se correr.
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 30));
    });

    testWidgets('--dialog code-insight ($lang): o editor de código com a lista flutuante aberta', (t) async {
      ideLanguage.value = lang;
      final (ctl, s) = await _ide(t);
      await _abrir(t, ctl, s, 'code-insight');
      expect(ctl.view, EditorView.code);
      final ed = t.state<CodeEditorState>(find.byType(CodeEditor).first);
      expect(ed.suggestions, isNotEmpty, reason: 'a lista flutuante está aberta');
      _semCaminhos(t, 'code-insight');
    });
  }
}
