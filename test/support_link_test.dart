// Apoiar o DartRAD IDE: a entrada do menu Ajuda abre a página de apoios no navegador. O endereço
// é uma constante que fica vazia até haver decisão; com ela vazia, a entrada não aparece.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/supporters.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// [url] null: o endereço por omissão (a constante).
Future<StudioController> _studio(WidgetTester tester, {String? url = ''}) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  if (url != null) ctl.supportUrl = url;
  final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
  ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
  await tester.pumpWidget(
    MaterialApp(
      theme: ideTheme(),
      home: StudioPage(ctl: ctl),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Ajuda'));
  await tester.pumpAndSettle();
  return ctl;
}

void main() {
  test('a constante tem o endereço da página de apoios, e é a omissão do controlador', () {
    expect(kSupportUrl, 'https://buymeacoffee.com/vbcsoftsuite');
    expect(StudioController(settings: StudioSettings(), runtimeSource: '').supportUrl, kSupportUrl);
  });

  testWidgets('com a constante, a entrada aparece por omissão e abre esse endereço (sem abrir o navegador)', (
    tester,
  ) async {
    final opened = <String>[];
    final ctl = await _studio(tester, url: null);
    ctl.openUrl = opened.add;
    await tester.tap(find.text('Apoiar o DartRAD IDE…'));
    await tester.pumpAndSettle();
    expect(opened, ['https://buymeacoffee.com/vbcsoftsuite']);
  });

  testWidgets('com o endereço vazio, a entrada não aparece no menu Ajuda', (tester) async {
    await _studio(tester);
    expect(find.text('Sobre o DartRAD IDE'), findsOneWidget);
    expect(find.text('Apoiar o DartRAD IDE…'), findsNothing);
  });

  testWidgets('com um endereço, a entrada aparece e abre-o no navegador', (tester) async {
    final opened = <String>[];
    final ctl = await _studio(tester, url: 'https://exemplo.test/apoiar');
    ctl.openUrl = opened.add;
    expect(find.text('Apoiar o DartRAD IDE…'), findsOneWidget);
    await tester.tap(find.text('Apoiar o DartRAD IDE…'));
    await tester.pumpAndSettle();
    expect(opened, ['https://exemplo.test/apoiar']);
  });

  testWidgets('fica no fim do menu Ajuda, antes do Sobre o DartRAD IDE', (tester) async {
    await _studio(tester, url: 'https://exemplo.test/apoiar');
    final apoiar = tester.getTopLeft(find.text('Apoiar o DartRAD IDE…')).dy;
    expect(apoiar, greaterThan(tester.getTopLeft(find.text('Licenças de código aberto')).dy));
    expect(apoiar, lessThan(tester.getTopLeft(find.text('Sobre o DartRAD IDE')).dy));
  });
}
