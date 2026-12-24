// Modo de captura (--screenshot): a pasta do perfil do utilizador (%USERPROFILE%) nunca aparece no
// ecrã; troca-se por «C:\Users\utilizador». Fora das capturas o IDE mostra o caminho verdadeiro.
import 'dart:io';

import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String get _perfil => Platform.environment['USERPROFILE'] ?? r'C:\Users\ana';

Future<StudioController> _boasVindas(WidgetTester t, {required bool capture}) async {
  t.view.physicalSize = const Size(1440, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '')..captureMode = capture;
  ctl.tool.flutterCmd = '$_perfil\\flutter\\bin\\flutter.bat';
  await t.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
  await t.pumpAndSettle();
  return ctl;
}

List<String> _textos(WidgetTester t) => find
    .byWidgetPredicate((w) => w is RichText)
    .evaluate()
    .map((e) => (e.widget as RichText).text.toPlainText())
    .toList();

bool _temPerfil(WidgetTester t) =>
    _textos(t).any((s) => s.toLowerCase().contains(_perfil.toLowerCase()));

void main() {
  test('hideUserProfile troca a pasta do perfil (sem olhar a maiúsculas) e deixa o resto', () {
    const home = r'C:\Users\exemplo';
    expect(hideUserProfile(r'C:\Users\exemplo\flutter\bin\flutter.bat', home: home),
        r'C:\Users\utilizador\flutter\bin\flutter.bat');
    expect(hideUserProfile(r'c:\users\EXEMPLO\x', home: home), r'C:\Users\utilizador\x');
    expect(hideUserProfile(r'C:\flutter\bin\flutter.bat', home: home), r'C:\flutter\bin\flutter.bat');
    expect(hideUserProfile('flutter', home: home), 'flutter');
    expect(hideUserProfile(r'C:\Users\exemplot\x', home: home), r'C:\Users\exemplot\x');
  });

  testWidgets('no modo de captura nenhum texto das boas-vindas mostra o %USERPROFILE% verdadeiro', (t) async {
    await _boasVindas(t, capture: true);
    expect(_temPerfil(t), isFalse, reason: _textos(t).join(' | '));
    expect(_textos(t).any((s) => s.contains(r'C:\Users\utilizador\flutter')), isTrue);
  });

  testWidgets('fora das capturas o rodapé mostra o caminho verdadeiro do Flutter', (t) async {
    await _boasVindas(t, capture: false);
    expect(_temPerfil(t), isTrue);
  });
}
