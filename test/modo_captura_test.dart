// Modo de captura (--screenshot): sem caminhos do disco à vista. A barra de estado fica só com o
// nome do projeto e as Mensagens limpas, com a linha de --message. Fora das capturas nada muda.
import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/main.dart';
import 'package:dartrad_studio/ui/capture_dialogs.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _dir = r'C:\Users\ana\Documents\DartRAD\Lojas';

Future<StudioController> _ide(WidgetTester t, {required bool capture}) async {
  t.view.physicalSize = const Size(1440, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '')..captureMode = capture;
  ctl.loadInMemory(RadProject(dir: _dir, name: 'Lojas', forms: ['Form1'], mainForm: 'Form1'), [
    (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
  ]);
  ctl.log('Projeto aberto: $_dir\\Lojas.radproj', MsgKind.success);
  await t.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
  await t.pumpAndSettle();
  return ctl;
}

bool _shows(WidgetTester t, String text) =>
    find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().contains(text)).evaluate().isNotEmpty;

/// Um perfil Demo-… do LaLa (a guarda do modo de captura), com um utilizador falso.
final Map<String, String> _envDemo = {
  'USERPROFILE': r'C:\Users\ana',
  'USERNAME': 'ana',
  'OPENJARVIS_HOME': (Directory('${Directory.systemTemp.createTempSync('modo_captura_').path}\\LaLa\\Demo-teste')
        ..createSync(recursive: true))
      .path,
};

/// Um gerador de teste para o --dialog descricao (no IDE é o modelo): um formulário com LabelTitulo.
Future<String> _geradorDeTeste(String system, String user, {void Function(String)? onText, Object? cancel}) async {
  const r = '{"caption": "Inscrição", "componentes": [{"tipo": "TLabel", "nome": "LabelTitulo", '
      '"propriedades": {"Caption": "Inscrição no retiro"}}], "eventos": []}';
  onText?.call(r);
  return r;
}

void main() {
  test('as opções --screenshot e --message', () {
    final o = LaunchOptions.parse(['--screenshot', 'a.png', '--message', 'A app está a correr.']);
    expect(o.screenshot, 'a.png');
    expect(o.message, 'A app está a correr.');
    expect(LaunchOptions.parse(const []).message, isNull);
    final f = LaunchOptions.parse(['--files', '--open-file', 'pubspec.yaml']);
    expect(f.showFiles, isTrue);
    expect(f.openFile, 'pubspec.yaml');
  });

  test('o estado inicial ("Pronto") sai na língua do IDE, mesmo escolhida depois de o controlador nascer', () {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ideLanguage.value = 'en';
    addTearDown(() => ideLanguage.value = 'pt');
    expect(ctl.status, 'Ready');
  });

  testWidgets('fora das capturas: a barra de estado mostra a pasta e as Mensagens ficam como estão', (t) async {
    final ctl = await _ide(t, capture: false);
    expect(_shows(t, _dir), isTrue);
    expect(ctl.messages.single.text, contains(_dir));
    // (sem a mensagem, a pasta continua na barra de estado)
    ctl.clearMessages();
    await t.pumpAndSettle();
    expect(_shows(t, _dir), isTrue);
  });

  testWidgets('nas capturas: só o nome do projeto, e as Mensagens só com a linha de --message', (t) async {
    final ctl = await _ide(t, capture: true);
    prepareCaptureMessages(ctl, 'A app está a correr.');
    await t.pumpAndSettle();
    expect(_shows(t, _dir), isFalse);
    expect(_shows(t, 'Lojas'), isTrue);
    expect([for (final m in ctl.messages) m.text], ['A app está a correr.']);
    prepareCaptureMessages(ctl, null);
    expect(ctl.messages, isEmpty);
  });

  test('as opções --dialog e --messages-file', () {
    final o = LaunchOptions.parse(['--screenshot', 'a.png', '--dialog', 'modelos', '--messages-file', 'r.txt']);
    expect(o.dialog, 'modelos');
    expect(o.messagesFile, 'r.txt');
    expect(captureDialogsAll, ['fluxograma', 'descricao', 'modelos', 'publicar-android', 'tema-tokens', 'atualizacoes', 'editor-menus', 'lala', 'code-insight']);
  });

  test('guarda: sem --screenshot, --dialog e --messages-file não fazem nada', () {
    expect(captureDialogOf(LaunchOptions.parse(['--dialog', 'modelos'])), isNull);
    expect(captureDialogOf(LaunchOptions.parse(['--screenshot', 'a.png', '--dialog', 'modelos'])), 'modelos');
    expect(captureDialogOf(LaunchOptions.parse(['--screenshot', 'a.png', '--dialog', 'nada'])), isNull);
    expect(captureReportOf(LaunchOptions.parse(['--messages-file', 'r.txt']), read: (_) => 'a\nb'), isEmpty);
    expect(
      captureReportOf(
        LaunchOptions.parse(['--screenshot', 'a.png', '--messages-file', 'r.txt']),
        read: (_) => 'Convertidos 2 de 3\n\nFica em Flutter: X\n',
      ),
      ['Convertidos 2 de 3', 'Fica em Flutter: X'],
    );
    // um ficheiro que não se lê: aviso no stderr e Mensagens vazias, a captura segue
    expect(
      captureReportOf(
        LaunchOptions.parse(['--screenshot', 'a.png', '--messages-file', 'falta.txt']),
        read: (f) => throw FileSystemException('não existe', f),
      ),
      isEmpty,
    );
  });

  testWidgets('nas capturas: o relatório inteiro nas Mensagens, depois da linha de --message', (t) async {
    final ctl = await _ide(t, capture: true);
    prepareCaptureMessages(ctl, 'Projeto convertido.', report: const ['Convertidos 2 de 3', 'Fica em Flutter: X']);
    expect([for (final m in ctl.messages) m.text], ['Projeto convertido.', 'Convertidos 2 de 3', 'Fica em Flutter: X']);
  });

  for (final name in captureDialogsAll.where((n) => !capturePanels.contains(n))) {
    testWidgets('--dialog $name: abre com dados de demonstração e sem caminhos do disco', (t) async {
      final ctl = await _ide(t, capture: true);
      final btn = CompModel(type: 'TButton', name: 'Button1');
      ctl.active!.root.children.add(btn);
      ctl.selectMany([btn]);
      prepareCaptureMessages(ctl, null); // como no arranque da captura
      final ctx = t.element(find.byType(StudioPage));
      // A descrição pede a resposta ao modelo: aqui um gerador de teste (o IDE usa o do assistente).
      unawaited(openCaptureDialog(ctx, ctl, name, generate: _geradorDeTeste, env: _envDemo));
      await t.pumpAndSettle();
      expect(
        find.byType(Dialog).evaluate().isNotEmpty || find.byType(AlertDialog).evaluate().isNotEmpty,
        isTrue,
        reason: 'o diálogo $name abriu',
      );
      for (final bad in [r'C:\Users', _dir]) {
        expect(_shows(t, bad), isFalse, reason: '$name mostra "$bad"');
      }
      if (name == 'descricao') {
        expect(
          find.textContaining('LabelTitulo', findRichText: true).evaluate().isNotEmpty ||
              find
                  .byWidgetPredicate(
                    (w) => w is SelectableText && '${w.data}${w.textSpan?.toPlainText()}'.contains('LabelTitulo'),
                  )
                  .evaluate()
                  .isNotEmpty,
          isTrue,
          reason: 'a pré-visualização feita',
        );
      }
    });
  }
}
