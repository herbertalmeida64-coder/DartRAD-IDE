// TLabel.MaxLines: no máximo N linhas, com reticências quando o texto não cabe (a pré-visualização
// do Avisos de uma app real: Text(preview, maxLines: 2, overflow: TextOverflow.ellipsis)). Sem a
// propriedade fica como era.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _preview =
    'Este domingo não há culto às 10h: a celebração junta-se à das 18h, no salão grande, com almoço partilhado.';

Future<void> _side(WidgetTester tester, TLabel label, Widget reference) async {
  tester.view.physicalSize = const Size(400, 500);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 200;
  f
      .add(
        TFlowPanel()
          ..padding = 0
          ..gap = 0
          ..setBounds(0, 0, 240, 200),
      )
      .add(label);
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 200, child: TFormView(form: f)),
          Material(child: SizedBox(width: 240, child: reference)),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('MaxLines = 2: duas linhas com reticências, do tamanho do Text com maxLines: 2', (tester) async {
    await _side(
      tester,
      TLabel()
        ..caption = _preview
        ..maxLines = 2
        ..setBounds(0, 0, 240, 20),
      const Text(_preview, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14)),
    );
    final texts = find.text(_preview);
    final ours = tester.renderObject<RenderParagraph>(texts.at(0));
    final theirs = tester.renderObject<RenderParagraph>(texts.at(1));
    expect(ours.didExceedMaxLines, isTrue, reason: 'o texto não cabe: corta com reticências');
    expect(tester.widget<Text>(texts.at(0)).overflow, TextOverflow.ellipsis);
    final line = ours.getFullHeightForCaret(const TextPosition(offset: 0));
    expect(tester.getSize(texts.at(0)).height, closeTo(line * 2, 0.5));
    expect(tester.getSize(texts.at(0)), tester.getSize(texts.at(1)));
    expect(theirs.didExceedMaxLines, isTrue);
  });

  testWidgets('MaxLines = 1 sem WordWrap: uma linha com reticências', (tester) async {
    await _side(
      tester,
      TLabel()
        ..caption = _preview
        ..maxLines = 1
        ..setBounds(0, 0, 240, 20),
      const SizedBox(),
    );
    final p = tester.renderObject<RenderParagraph>(find.text(_preview));
    expect(p.didExceedMaxLines, isTrue);
    expect(tester.getSize(find.text(_preview)).width, lessThanOrEqualTo(240));
  });

  testWidgets('sem MaxLines fica como era (sem limite, sem reticências)', (tester) async {
    await _side(
      tester,
      TLabel()
        ..caption = _preview
        ..wordWrap = true
        ..setBounds(0, 0, 240, 20),
      const SizedBox(),
    );
    final t = tester.widget<Text>(find.text(_preview));
    expect(t.maxLines, isNull);
    expect(t.overflow, TextOverflow.visible);
  });

  test('metadados, ajuda e código gerado (igual sem a propriedade)', () {
    expect(radMeta['TLabel']!.prop('MaxLines')!.def, 0);
    expect(propHelp('TLabel', 'MaxLines', lang: 'pt'), contains('maxLines'));
    expect(propHelp('TLabel', 'MaxLines', lang: 'en'), contains('maxLines'));
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TLabel', name: 'C1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(generateFormBase(form({'MaxLines': 0})), plain);
    expect(generateFormBase(form({'MaxLines': 2})), contains('..maxLines = 2'));
  });
}
