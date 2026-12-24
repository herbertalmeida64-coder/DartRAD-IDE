// Atrito 9 de uma app real: a página de licenças da app, sem ir buscar o showLicensePage do Flutter à mão.
// showLicenses() abre a página pelo radNavigatorKey, com o nome da app, e a licença do runtime do DartRAD
// entra na lista.
import 'dart:async';

import 'package:dartrad_studio/core/runtime_license.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/foundation.dart' show LicenseRegistry;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _app(WidgetTester tester) async {
  await tester.pumpWidget(MaterialApp(navigatorKey: radNavigatorKey, home: const Scaffold(body: Text('Início'))));
}

void main() {
  tearDown(() => Application.title = 'DartRAD');

  testWidgets('abre a página de licenças com o nome da aplicação', (tester) async {
    Application.title = 'Tenda';
    await _app(tester);
    unawaited(showLicenses(version: '1.2.3'));
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
    expect(find.text('Tenda'), findsWidgets);
    expect(find.text('1.2.3'), findsOneWidget);
  });

  testWidgets('o texto legal e o nome dados mandam sobre os de omissão', (tester) async {
    await _app(tester);
    unawaited(showLicenses(name: 'Outra', legalese: '© Alguém'));
    await tester.pumpAndSettle();
    expect(find.text('Outra'), findsWidgets);
    expect(find.text('© Alguém'), findsOneWidget);
  });

  test('a licença do runtime do DartRAD está no registo de licenças', () async {
    registerDartRadLicense();
    final pacotes = <String>{};
    await for (final l in LicenseRegistry.licenses) {
      pacotes.addAll(l.packages);
    }
    expect(pacotes, contains('DartRAD runtime'));
  });

  test('registar duas vezes não duplica a licença', () async {
    registerDartRadLicense();
    registerDartRadLicense();
    var vezes = 0;
    await for (final l in LicenseRegistry.licenses) {
      if (l.packages.contains('DartRAD runtime')) vezes++;
    }
    expect(vezes, 1);
  });

  test('o texto da licença na página é IGUAL ao LICENSE-RUNTIME.txt que vai no pacote', () async {
    // A constante do runtime e a que o IDE escreve em lib/rad de cada projeto são o mesmo texto.
    expect(radRuntimeLicenseText, kRuntimeLicense);
    registerDartRadLicense();
    final texto = StringBuffer();
    await for (final l in LicenseRegistry.licenses) {
      if (!l.packages.contains('DartRAD runtime')) continue;
      for (final par in l.paragraphs) {
        texto.write('${par.text} ');
      }
    }
    String plano(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();
    expect(plano(texto.toString()), plano(kRuntimeLicense));
    expect(texto.toString(), contains('SPDX-License-Identifier: MIT'));
    expect(texto.toString(), contains('Copyright (c) 2026 VBC SoftSuite'));
  });
}
