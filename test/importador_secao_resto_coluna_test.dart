// m4-importador-1-3-32: no cupertino_ui (cupertino_sliver_nav_bar.0/.1/.2, FormSliverNavBarExample e App,
// 1, 2 e 3) o SliverFillRemaining tem uma Column com `mainAxisAlignment: spaceEvenly` (o «Drag me up» e o
// CupertinoButton). No Flutter o SliverFillRemaining dá ao filho a altura que sobra da vista, e a coluna
// reparte-a; o conversor fazia a secção ssFill, mas a coluna ficava com a altura do conteúdo, e o botão
// subia 185 a 560 px («CupertinoButton → TButton, altura de linha», 16 vezes em 6 ecrãs em 02d21ddb).
// O filho da secção ssFill passa a encher a secção (alClient), como o runtime já estica um filho alClient.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Iterable<CompModel> _todos(CompModel c) sync* {
  yield c;
  for (final k in c.children) {
    yield* _todos(k);
  }
}

Future<void> _mostra(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

void main() {
  for (final n in [0, 1, 2]) {
    test('cupertino_sliver_nav_bar.$n: o filho da secção que enche o resto da vista enche a secção', () {
      final fonte = File('test/fixtures/cupertino_ui/cupertino_sliver_nav_bar.$n.dart.txt')
          .readAsStringSync()
          .replaceAll('\r\n', '\n');
      final ecra = importFlutterSource(fonte).screens.firstWhere((s) => s.form.name == 'FormSliverNavBarExample');
      final seccoes = _todos(ecra.form).where((c) => c.type == 'TScrollSection' && c.props['Kind'] == 'ssFill').toList();
      expect(seccoes, isNotEmpty, reason: _todos(ecra.form).map((c) => '${c.type} ${c.name}').join('\n'));
      for (final s in seccoes) {
        expect(s.children, hasLength(1), reason: s.name);
        expect(s.children.single.props['Align'], 'alClient', reason: '${s.children.single.name}: ${s.children.single.props}');
      }
    });
  }

  testWidgets('a coluna spaceEvenly da secção que enche o resto põe os filhos onde o Flutter os põe', (tester) async {
    await _mostra(tester, const MaterialApp(
      home: Scaffold(
        body: CustomScrollView(slivers: [
          SliverToBoxAdapter(child: SizedBox(height: 100)),
          SliverFillRemaining(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [Text('Drag me up'), Text('Go to Next Page')],
            ),
          ),
        ]),
      ),
    ));
    final original = [for (final t in ['Drag me up', 'Go to Next Page']) tester.getTopLeft(find.text(t)).dy];

    final f = TForm()
      ..width = 400
      ..height = 1000
      ..titleBar = false;
    final rolo = TScrollBox()
      ..align = TAlign.alClient
      ..padding = 0
      ..gap = 0;
    f.add(rolo);
    rolo.add(TPanel()
      ..height = 100
      ..bevelOuter = TBevelCut.bvNone);
    final secao = TScrollSection()
      ..kind = TSectionKind.ssFill
      ..padding = 0
      ..gap = 0;
    rolo.add(secao);
    final coluna = TFlowPanel()
      ..align = TAlign.alClient
      ..padding = 0
      ..gap = 0
      ..alignItems = TFlowAlign.faCenter
      ..justify = TFlowJustify.fjSpaceEvenly;
    secao.add(coluna);
    for (final t in ['Drag me up', 'Go to Next Page']) {
      coluna.add(TLabel()
        ..caption = t
        ..autoSize = true);
    }
    await _mostra(tester, RadApp(title: 'App', form: f));
    final convertido = [for (final t in ['Drag me up', 'Go to Next Page']) tester.getTopLeft(find.text(t)).dy];
    for (var i = 0; i < 2; i++) {
      expect(convertido[i], moreOrLessEquals(original[i], epsilon: 1), reason: 'linha $i');
    }
  });
}
