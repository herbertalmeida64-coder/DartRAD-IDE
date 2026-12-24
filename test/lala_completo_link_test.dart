// lala-ide-1-4-6 (P4, parte do IDE): o IDE já não arranca o LaLa completo (sem «Ligar», sem startJarvis) e as Opções
// do LaLa têm uma ligação para a página dele («O LaLa completo, com voz, instala-se à parte»): pt
// https://lala.vbcsoftsuite.com/pt/, en https://lala.vbcsoftsuite.com/. O endereço só se abre ao clicar.
import 'dart:io';

import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/assistant_options.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('o IDE já não arranca a ponte do LaLa: sem startJarvis nem «Ligar»', () {
    final assistant = File('lib/assistant/assistant.dart').readAsStringSync();
    final opcoes = File('lib/ui/assistant_options.dart').readAsStringSync();
    expect(assistant, isNot(contains('startJarvis')));
    expect(assistant, isNot(contains('lalaInstalled')));
    expect(opcoes, isNot(contains('startJarvis')));
    expect(opcoes, isNot(contains("tr('Ligar')")));
    expect(opcoes, isNot(contains('"Ligar"')));
  });

  test('o endereço da página do LaLa depende da língua do IDE', () {
    final antes = ideLanguage.value;
    addTearDown(() => ideLanguage.value = antes);
    ideLanguage.value = 'pt';
    expect(lalaCompletoUri().toString(), 'https://lala.vbcsoftsuite.com/pt/');
    ideLanguage.value = 'en';
    expect(lalaCompletoUri().toString(), 'https://lala.vbcsoftsuite.com/');
  });

  testWidgets('a ligação mostra o texto, não abre nada sozinha e abre a página ao clicar', (tester) async {
    final antes = ideLanguage.value;
    addTearDown(() => ideLanguage.value = antes);
    ideLanguage.value = 'pt';
    final abertos = <Uri>[];
    final hook = openLalaPage;
    openLalaPage = (u) async => abertos.add(u);
    addTearDown(() => openLalaPage = hook);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: LalaCompletoLink())));
    expect(find.text('O LaLa completo, com voz, instala-se à parte. Ver a página do LaLa'), findsOneWidget);
    expect(abertos, isEmpty);
    await tester.tap(find.byType(LalaCompletoLink));
    await tester.pump();
    expect(abertos.map((u) => u.toString()), ['https://lala.vbcsoftsuite.com/pt/']);

    ideLanguage.value = 'en';
    await tester.pump();
    expect(find.text('The full LaLa, with voice, installs separately. See the LaLa page'), findsOneWidget);
  });
}
