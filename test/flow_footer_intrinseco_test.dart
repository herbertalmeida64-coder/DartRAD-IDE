// m4-importador-1-3-24. Com os textos completos, a largura mínima dos cinco
// filhos decide se o Scaffold reserva a altura de uma linha ou de uma coluna.
import 'dart:io';
import 'dart:typed_data';

import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';

const _texts = ['Column count is infinite', 'Make columns fixed', 'Row count is infinite', 'Make rows fixed'];

TForm _table() {
  final form = TForm()
    ..autoScroll = false
    ..titleBar = false;
  final footer = form.add(TFlowPanel()..footer = TFlowFooter.ffEnd);
  for (final i in [0, 2]) {
    if (i == 2) {
      footer.add(TFlowPanel()
        ..autoSize = false
        ..padding = 0
        ..setBounds(0, 0, 10, 10));
    }
    footer.add(TLabel()
      ..caption = _texts[i]
      ..autoSize = true
      ..parentFont = true
      ..fontItalic = true);
    footer.add(TButton()
      ..caption = _texts[i + 1]
      ..style = TButtonStyle.bsFilled
      ..autoSize = true
      ..flutterMetrics = true
      ..onClick = (_) {});
  }
  return form;
}

void main() {
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    final artifacts = root == null
        ? File(Platform.resolvedExecutable).parent.parent.parent
        : Directory('$root/bin/cache/artifacts');
    final roboto = FontLoader('Roboto');
    for (final weight in ['regular', 'medium', 'bold', 'italic', 'light', 'black', 'thin']) {
      final font = File('${artifacts.path}/material_fonts/roboto-$weight.ttf');
      roboto.addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
    }
    await roboto.load();
  });

  testWidgets('a largura natural só se aplica às ações de texto diretas do rodapé ativo', (tester) async {
    final form = TForm()..titleBar = false;
    final panel = form.add(TFlowPanel()..align = TAlign.alClient);
    final button = panel.add(TButton()
      ..caption = 'Ação direta'
      ..style = TButtonStyle.bsFilled
      ..autoSize = true
      ..flutterMetrics = true);
    panel.add(TFlowPanel()..contentWidth = true).add(TButton()
      ..caption = 'Ação agrupada'
      ..style = TButtonStyle.bsText
      ..autoSize = true
      ..flutterMetrics = true);
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    Text label(String text) => tester.widget<Text>(find.text(text));
    expect(label('Ação direta').overflow, TextOverflow.ellipsis);
    panel.footer = TFlowFooter.ffCenter;
    await tester.pumpAndSettle();
    expect(label('Ação direta').maxLines, isNull);
    expect(label('Ação direta').overflow, isNull);
    expect(label('Ação agrupada').overflow, TextOverflow.ellipsis);
    button.icon = Icons.add;
    await tester.pumpAndSettle();
    expect(label('Ação direta').overflow, TextOverflow.ellipsis);
    button.icon = null;
    panel.footer = TFlowFooter.ffNone;
    await tester.pumpAndSettle();
    expect(label('Ação direta').overflow, TextOverflow.ellipsis);
  });

  for (final size in [const Size(400, 1000), const Size(1280, 900)]) {
    testWidgets('larguras mínimas e reserva do rodapé da tabela infinita em $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);

      Future<List<Object>> measure(Widget page) async {
        await tester.pumpWidget(MaterialApp(home: page));
        await tester.pumpAndSettle();
        final bar = tester.renderObject<RenderBox>(find.byType(OverflowBar));
        final widths = <double>[];
        bar.visitChildren((child) {
          widths.add((child as RenderBox).getMinIntrinsicWidth(double.infinity));
        });
        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        return [
          widths,
          tester.getRect(find.byWidget(scaffold.body!)),
          tester.getRect(find.byType(OverflowBar)),
          for (final text in _texts) tester.getRect(find.text(text)),
        ];
      }

      final expected = await measure(Scaffold(
        body: const SizedBox.expand(),
        persistentFooterButtons: [
          for (final i in [0, 2]) ...[
            if (i == 2) const SizedBox.square(dimension: 10),
            Text(_texts[i], style: const TextStyle(fontStyle: FontStyle.italic)),
            FilledButton(onPressed: () {}, child: Text(_texts[i + 1])),
          ],
        ],
      ));
      final actual = await measure(TFormView(form: _table()));
      debugPrint('$size Flutter: $expected, DartRAD: $actual');
      expect(actual, expected);
    });
  }
}
