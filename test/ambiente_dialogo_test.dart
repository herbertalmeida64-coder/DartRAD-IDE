// m5-ide-1-3-12, fatia 1: Ferramentas ▸ «Preparar o ambiente…» mostra o que a deteção encontrou (Flutter, Git,
// Visual Studio C++, Android SDK, JDK, navegador), em pt e en. O diálogo só APRESENTA: lê uma vez ao abrir e outra
// quando se pede «Verificar de novo»; não instala, não descarrega e não corre nada; o que vem do sistema (caminhos,
// versões) mostra-se como texto e nunca é interpretado.
import 'dart:io';

import 'package:dartrad_studio/core/ambiente.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/environment_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

List<ItemAmbiente> _tudo() => const [
  ItemAmbiente(DevTool.flutter, location: r'C:\flutter\bin\flutter.bat', version: '3.47.8'),
  ItemAmbiente(DevTool.git, location: r'C:\Program Files\Git\cmd\git.exe'),
  ItemAmbiente(DevTool.cpp, location: r'C:\VS\2022\BuildTools', missing: ['Desktop development with C++']),
  ItemAmbiente(DevTool.android),
  ItemAmbiente(DevTool.jdk, location: r'C:\Java\jdk-21', version: '21.0.13'),
  ItemAmbiente(DevTool.browser, location: r'C:\Edge\msedge.exe'),
];

Future<void> _abrir(WidgetTester t, List<ItemAmbiente> Function() ler) async {
  await t.pumpWidget(MaterialApp(
    home: Builder(
      builder: (c) => TextButton(onPressed: () => showEnvironmentDialog(c, read: ler), child: const Text('abrir')),
    ),
  ));
  await t.tap(find.text('abrir'));
  await t.pumpAndSettle();
}

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  testWidgets('mostra as 6 linhas em português, com o caminho de cada uma e o que falta', (t) async {
    await _abrir(t, _tudo);
    expect(find.text('Preparar o ambiente'), findsOneWidget);
    for (final item in _tudo()) {
      expect(find.text(item.describe()), findsOneWidget, reason: item.tool.namePt);
      if (item.location != null) expect(find.text(item.location!), findsOneWidget, reason: item.tool.namePt);
    }
    expect(find.textContaining('Incompleto. Falta (Desktop development with C++)'), findsOneWidget);
    expect(find.textContaining('Android SDK — Falta'), findsOneWidget);
    expect(find.text('Isto só consulta o seu computador: não instala nem altera nada.'), findsOneWidget);
  });

  testWidgets('em inglês traduz o título, o aviso, os botões e as linhas', (t) async {
    ideLanguage.value = 'en';
    await _abrir(t, _tudo);
    expect(find.text('Set up the environment'), findsOneWidget);
    expect(find.text('This only looks at your computer: it installs and changes nothing.'), findsOneWidget);
    expect(find.text('Check again'), findsOneWidget);
    for (final item in _tudo()) {
      expect(find.text(item.describe(english: true)), findsOneWidget, reason: item.tool.namePt);
    }
    expect(find.textContaining('Browser — Present'), findsOneWidget);
  });

  testWidgets('um Flutter antigo aparece com o aviso e a versão mínima', (t) async {
    await _abrir(t, () => const [ItemAmbiente(DevTool.flutter, location: r'C:\flutter\bin\flutter.bat', version: '3.10.0')]);
    expect(find.textContaining('Versão antiga, mínimo $flutterMinimum'), findsOneWidget);
  });

  testWidgets('«Verificar de novo» lê outra vez e só então muda; ao abrir lê uma só vez', (t) async {
    var leituras = 0;
    await _abrir(t, () {
      leituras++;
      return [
        ItemAmbiente(DevTool.git, location: leituras > 1 ? r'C:\Git\cmd\git.exe' : null),
      ];
    });
    expect(leituras, 1);
    expect(find.text('Git — Falta'), findsOneWidget);
    await t.tap(find.text('Verificar de novo'));
    await t.pumpAndSettle();
    expect(leituras, 2);
    expect(find.text('Git — Presente'), findsOneWidget);
    expect(find.text('Git — Falta'), findsNothing);
  });

  testWidgets('o que vem do sistema mostra-se como texto, sem interpretar', (t) async {
    const estranho = r'C:\<b>x</b>\${HOME}\%PATH%\flutter.bat';
    await _abrir(t, () => const [ItemAmbiente(DevTool.flutter, location: estranho, version: '3.47.8')]);
    expect(find.text(estranho), findsOneWidget);
  });

  testWidgets('um caminho de 5 000 caracteres e com controlos mostra-se truncado e limpo (modelo de ameaça da Segurança)', (t) async {
    final enorme = 'C:\\${'a' * 5000}\n\x1b[31mvermelho\x00';
    await _abrir(t, () => [ItemAmbiente(DevTool.flutter, location: enorme, version: '3.47.8')]);
    final textos = [
      for (final w in t.widgetList<EditableText>(find.byType(EditableText))) w.controller.text,
    ];
    expect(textos.where((x) => x.contains('aaaa')), isNotEmpty);
    for (final x in textos) {
      expect(x.length, lessThanOrEqualTo(maxEnvironmentDisplay), reason: 'teto de tamanho');
      expect(x.contains(RegExp(r'[\x00-\x1f\x7f]')), isFalse, reason: 'sem caracteres de controlo');
    }
    expect(textos.any((x) => x.endsWith('…')), isTrue, reason: 'o corte vê-se');
    expect(find.byType(RichText).evaluate().where((e) => (e.widget as RichText).text.toPlainText().contains('<a ')), isEmpty);
  });

  testWidgets('o diálogo não tem botões que lancem ou instalem nada: só Verificar de novo, Copiar e OK', (t) async {
    await _abrir(t, _tudo);
    final botoes = [
      for (final w in t.widgetList(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      )))
        ((w as ButtonStyleButton).child as Text).data,
    ];
    expect(botoes, unorderedEquals(['Verificar de novo', 'Copiar', 'OK']));
  });

  test('Ferramentas ▸ «Preparar o ambiente…» está antes de «Opções…»', () {
    final src = File('lib/ui/studio_page.dart').readAsStringSync();
    final entrada = src.indexOf("tr('Preparar o ambiente…')");
    final opcoes = src.indexOf("tr('Opções…')");
    expect(entrada, greaterThan(0));
    expect(entrada, lessThan(opcoes));
  });
}
