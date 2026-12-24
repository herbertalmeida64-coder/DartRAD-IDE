// O duplo clique do designer e da paleta mede o tempo pelo relógio do package clock (o do teste,
// nos testes; o da máquina, na app), não pelo DateTime.now. Com o DateTime.now, o designer_test
// "duplo clique cria o procedimento" falhava quando a máquina estava carregada: entre os dois
// toques passavam mais de 420 ms de verdade, embora o teste só avançasse 50 ms.
//
// Aqui a carga é imitada com um sleep entre os dois toques (o relógio da máquina anda 500 ms, o
// do teste não): com o DateTime.now estes testes falhavam sempre.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

StudioController _ctl() {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
  ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
  return ctl;
}

Future<void> _pump(WidgetTester tester, StudioController ctl) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
  await tester.pumpAndSettle();
}

/// Põe um TButton no formulário e devolve onde tocar nele.
Future<Offset> _button(WidgetTester tester, StudioController ctl) async {
  final o = tester.getTopLeft(find.byType(RadLayout).first);
  ctl.setTool('TButton');
  await tester.tapAt(o + const Offset(16, 16));
  await tester.pumpAndSettle();
  return o + const Offset(30, 30);
}

void main() {
  testWidgets('designer: dois toques a 50 ms do teste são duplo clique, mesmo com a máquina lenta', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final at = await _button(tester, ctl);
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 50));
    sleep(const Duration(milliseconds: 500));
    await tester.tapAt(at);
    await tester.pumpAndSettle();
    expect(ctl.view, EditorView.code);
  });

  testWidgets('designer: dois toques a 500 ms do teste não são duplo clique', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final at = await _button(tester, ctl);
    final before = ctl.view;
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tapAt(at);
    await tester.pumpAndSettle();
    expect(ctl.view, before);
    expect(ctl.active!.root.find('Button1')!.events['OnClick'], isNull);
  });

  testWidgets('paleta: dois toques a 50 ms do teste põem o componente, mesmo com a máquina lenta', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final item = find.byTooltip(RegExp(r'^TButton')).first;
    await tester.tap(item);
    await tester.pump(const Duration(milliseconds: 50));
    sleep(const Duration(milliseconds: 500));
    await tester.tap(item);
    await tester.pumpAndSettle();
    expect(ctl.active!.root.find('Button1'), isNotNull);
    expect(ctl.paletteTool, isNull);
  });
}
