// m4-importador-1-3-29 (teste de aceitação para o runtime do Produto): no material_ui
// (navigation_rail.0.dart, FormNavRailExample e FormNavigationRailExampleApp, 29 defeitos cada em
// fa245501) os três SegmentedButton estão numa Column ao centro, ao lado da NavigationRail. No
// Flutter ficam ao centro da coluna; no DartRAD ficavam encostados à esquerda dela (x −41 a 400×1000,
// x −481 a 1280×900). O conversor já dá o certo (TSegmentedButton com FlutterMetrics numa coluna
// faCenter, parte 1): o desvio é do runtime. Com FlutterMetrics, o _flutterBar põe a barra num
// `Align(centerLeft)` sem widthFactor, e esse Align enche a largura toda da coluna que não estica
// (a barra fica à esquerda). Com `widthFactor: 1` o Align fica com a largura da barra e a coluna
// centra-a, como no Flutter (parte 2, medida numa sonda: 526,5 / 561,8 nos dois). Só com as Medidas
// Material 3 (m3Metrics, que os projetos convertidos ligam): sem ela fica o desenho de antes, a barra no
// início da coluna (parte 3), para os projetos que já existem não mudarem.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _primeiro = ['None', 'Selected', 'All'];
const _segundo = ['Top', 'Center', 'Bottom'];

Iterable<CompModel> _todos(CompModel c) sync* {
  yield c;
  for (final k in c.children) {
    yield* _todos(k);
  }
}

Future<void> _mostra(WidgetTester tester, Widget app, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

/// A página como o conversor a escreve: uma linha com a faixa (aqui um painel de 81) e a coluna
/// ao centro com os botões segmentados.
TForm _pagina({required bool m3}) {
  final f = TForm()
    ..m3Metrics = m3
    ..width = 400
    ..height = 800
    ..titleBar = false;
  final linha = TFlowPanel()
    ..align = TAlign.alClient
    ..direction = TFlowDirection.fdRow
    ..gap = 0
    ..padding = 0;
  f.add(linha);
  linha.add(TPanel()
    ..width = 81
    ..alignSelf = TAlignSelf.asStretch
    ..bevelOuter = TBevelCut.bvNone);
  final coluna = TFlowPanel()
    ..width = 360
    ..align = TAlign.alClient
    ..justify = TFlowJustify.fjCenter
    ..gap = 0
    ..padding = 0
    ..alignItems = TFlowAlign.faCenter;
  linha.add(coluna);
  for (final (itens, largura) in const [(_primeiro, 368.0), (_segundo, 317.0)]) {
    coluna.add(TSegmentedButton()
      ..width = largura
      ..items.assign(itens)
      ..flutterMetrics = true);
  }
  return f;
}

Widget _original({CrossAxisAlignment cross = CrossAxisAlignment.center}) {
  Widget barra(List<String> t) => SegmentedButton<int>(
        segments: [for (final (i, s) in t.indexed) ButtonSegment(value: i, label: Text(s))],
        selected: const {0},
        onSelectionChanged: (_) {},
      );
  return MaterialApp(
    home: Scaffold(
      body: Row(children: [
        const SizedBox(width: 81),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: cross,
            children: [barra(_primeiro), barra(_segundo)],
          ),
        ),
      ]),
    ),
  );
}

void main() {
  test('parte 1: o conversor põe os três SegmentedButton, com FlutterMetrics, na coluna ao centro', () {
    final fonte = File('test/fixtures/material_ui/navigation_rail.0.dart.txt').readAsStringSync().replaceAll('\r\n', '\n');
    final ecra = importFlutterSource(fonte).screens.firstWhere((s) => s.form.name == 'FormNavRailExample');
    final botoes = _todos(ecra.form).where((c) => c.type == 'TSegmentedButton').toList();
    expect(botoes, hasLength(3));
    for (final b in botoes) {
      expect(b.props['FlutterMetrics'], isTrue, reason: b.name);
      expect(b.parent?.props['AlignItems'], 'faCenter', reason: '${b.name} está numa coluna ao centro');
      expect(b.parent?.props['Direction'], isNot('fdRow'), reason: b.name);
    }
  });

  for (final size in const [Size(400, 1000), Size(1280, 900)]) {
    testWidgets('parte 2: a ${size.width.toInt()}×${size.height.toInt()} os botões segmentados ficam ao centro '
        'da coluna, como no Flutter', (tester) async {
      await _mostra(tester, _original(), size);
      final original = {for (final t in [_primeiro.first, _segundo.first]) t: tester.getTopLeft(find.text(t)).dx};

      await _mostra(tester, RadApp(title: 'App', form: _pagina(m3: true)), size);
      for (final MapEntry(key: t, value: x) in original.entries) {
        expect(tester.getTopLeft(find.text(t)).dx, moreOrLessEquals(x, epsilon: 0.5), reason: '«$t»');
      }
    });

    testWidgets('parte 3: a ${size.width.toInt()}×${size.height.toInt()}, sem as Medidas Material 3, fica o desenho '
        'de antes (a barra no início da coluna)', (tester) async {
      await _mostra(tester, _original(cross: CrossAxisAlignment.start), size);
      final antes = {for (final t in [_primeiro.first, _segundo.first]) t: tester.getTopLeft(find.text(t)).dx};

      await _mostra(tester, RadApp(title: 'App', form: _pagina(m3: false)), size);
      for (final MapEntry(key: t, value: x) in antes.entries) {
        expect(tester.getTopLeft(find.text(t)).dx, moreOrLessEquals(x, epsilon: 0.5), reason: '«$t»');
      }
    });
  }
}
