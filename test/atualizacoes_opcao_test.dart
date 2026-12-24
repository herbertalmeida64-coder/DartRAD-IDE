// A procura automática de atualizações (1.0.2): o utilizador escolhe, e vem ligada por omissão. A caixa está no
// primeiro uso (por baixo da escolha do estilo) e em Ferramentas ▸ Opções ▸ Atualizações, com «Procurar agora».
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:dartrad_studio/ui/modern/style_choice.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _caixa = {
  'pt': 'Procurar atualizações automaticamente ao abrir o IDE',
  'en': 'Check for updates automatically when the IDE opens',
};
const _agora = {'pt': 'Procurar agora', 'en': 'Check now'};
const _seccao = {'pt': 'Atualizações', 'en': 'Updates'};

Finder _check(String texto) => find.widgetWithText(CheckboxListTile, texto);

bool _marcada(WidgetTester t, String texto) => t.widget<CheckboxListTile>(_check(texto)).value!;

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('atualizacoesAutomaticas é verdadeira por omissão, e num settings.json antigo (sem a chave)', () {
    expect(StudioSettings().atualizacoesAutomaticas, isTrue);
    final d = Directory.systemTemp.createTempSync('dartrad_atualiza');
    addTearDown(() => d.deleteSync(recursive: true));
    final f = File(p.join(d.path, 'settings.json'))..writeAsStringSync('{"theme": "light"}');
    expect(StudioSettings.load(from: f).atualizacoesAutomaticas, isTrue);
    f.writeAsStringSync(jsonEncode({'atualizacoesAutomaticas': false}));
    expect(StudioSettings.load(from: f).atualizacoesAutomaticas, isFalse);
  });

  for (final lang in ['pt', 'en']) {
    testWidgets('primeiro uso ($lang): a caixa vem marcada e o que se escolhe sai ao continuar', (t) async {
      ideLanguage.value = lang;
      t.view.physicalSize = const Size(1400, 1100);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      bool? auto;
      String? estilo;
      await t.pumpWidget(MaterialApp(
        theme: ideTheme(),
        home: StyleChoicePage(onContinue: (s) => estilo = s, onAutoUpdates: (v) => auto = v),
      ));
      await t.pumpAndSettle();
      expect(_marcada(t, _caixa[lang]!), isTrue);
      await t.tap(_check(_caixa[lang]!));
      await t.pump();
      expect(_marcada(t, _caixa[lang]!), isFalse);
      await t.tap(find.byKey(const ValueKey('style-continue')));
      await t.pump();
      expect(auto, isFalse);
      expect(estilo, 'modern');
    });

    testWidgets('Opções ($lang): a secção Atualizações, a caixa e «Procurar agora»', (t) async {
      ideLanguage.value = lang;
      t.view.physicalSize = const Size(1400, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var procuras = 0;
      bool? auto;
      await t.pumpWidget(MaterialApp(
        theme: ideTheme(),
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () async {
              final r = await showToolOptions(c,
                  flutterPath: 'flutter', language: 'pt', autoUpdates: true, onCheckNow: () async => procuras++);
              auto = r?.autoUpdates;
            },
            child: const Text('abrir'),
          ),
        ),
      ));
      await t.tap(find.text('abrir'));
      await t.pumpAndSettle();
      expect(find.text(_seccao[lang]!), findsOneWidget);
      await t.ensureVisible(_check(_caixa[lang]!));
      expect(_marcada(t, _caixa[lang]!), isTrue);
      await t.tap(find.text(_agora[lang]!));
      await t.pumpAndSettle();
      expect(procuras, 1);
      await t.tap(_check(_caixa[lang]!));
      await t.pump();
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      expect(auto, isFalse);
    });
  }

  testWidgets('Opções sem autoUpdates: a secção não aparece (como antes)', (t) async {
    t.view.physicalSize = const Size(1400, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: ideTheme(),
      home: Builder(
        builder: (c) => TextButton(
            onPressed: () => showToolOptions(c, flutterPath: 'flutter', language: 'pt'), child: const Text('abrir')),
      ),
    ));
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    expect(find.text('Procurar agora'), findsNothing);
  });
}
