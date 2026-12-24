// TListTile.ContentPadding: o caso da Equipe de uma app real (os papéis com explicação). O original é um
// CheckboxListTile com contentPadding: EdgeInsets.zero, caixa à esquerda, título e subtítulo; o
// TListTile com ContentPadding = 0 fica com a mesma altura e o texto no mesmo sítio. (Com a letra
// de teste do Flutter os subtítulos partem e as linhas têm 100 px; com a do Windows, 72.)
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _roles = {
  'Administrador': 'Gerencia acessos, configurações e conteúdos.',
  'Editor': 'Cria e altera rascunhos e pede revisão.',
  'Publicador': 'Revê, agenda, publica, retira e arquiva.',
  'Líder de célula': 'Só lê os estudos no aplicativo (não entra no painel).',
};

/// Os quatro papéis num TFlowPanel (coluna que estica) e, por baixo, os do Flutter numa Column.
Future<void> _side(WidgetTester tester, {required double padding}) async {
  tester.view.physicalSize = const Size(400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 480;
  final col = f.add(
    TFlowPanel()
      ..padding = 0
      ..gap = 0
      ..setBounds(0, 0, 400, 480),
  );
  for (final MapEntry(key: title, value: help) in _roles.entries) {
    col.add(
      TListTile()
        ..caption = title
        ..subtitle = help
        ..control = TTileControl.tcCheckBox
        ..controlSide = TTileControlSide.csLeading
        ..contentPadding = padding
        ..setBounds(0, 0, 360, 72),
    );
  }
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 480, child: TFormView(form: f)),
          Builder(
            builder: (context) => Theme(
              data: Theme.of(context)
                  .copyWith(visualDensity: VisualDensity.standard, materialTapTargetSize: MaterialTapTargetSize.padded),
              child: Material(
                child: Column(
                  children: [
                    for (final MapEntry(key: title, value: help) in _roles.entries)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: false,
                        onChanged: (_) {},
                        title: Text(title),
                        subtitle: Text(help),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ContentPadding = 0: a altura e o sítio do texto do CheckboxListTile da Equipe', (tester) async {
    await _side(tester, padding: 0);
    final tiles = find.byType(CheckboxListTile);
    expect(tiles, findsNWidgets(8));
    for (var i = 0; i < 4; i++) {
      expect(tester.getSize(tiles.at(i)).height, tester.getSize(tiles.at(i + 4)).height);
      final title = _roles.keys.elementAt(i);
      final ours = tester.getRect(find.text(title).at(0));
      final theirs = tester.getRect(find.text(title).at(1));
      expect(ours.left, theirs.left, reason: title);
      expect(ours.top - tester.getTopLeft(tiles.at(i)).dy, theirs.top - tester.getTopLeft(tiles.at(i + 4)).dy);
    }
    // A caixa encosta à esquerda, como no original.
    final boxes = find.byType(Checkbox);
    expect(tester.getTopLeft(boxes.at(0)).dx, tester.getTopLeft(boxes.at(4)).dx);
  });

  testWidgets('sem ContentPadding (-1) fica a margem do Flutter, como era: o texto 16 px mais à direita', (
    tester,
  ) async {
    await _side(tester, padding: -1);
    final ours = tester.getRect(find.text('Editor').at(0));
    final theirs = tester.getRect(find.text('Editor').at(1));
    expect(ours.left, theirs.left + 16);
  });

  test('metadados, ajuda e código gerado (igual sem a propriedade)', () {
    expect(radMeta['TListTile']!.prop('ContentPadding')!.def, -1);
    expect(propHelp('TListTile', 'ContentPadding', lang: 'pt'), contains('contentPadding'));
    expect(propHelp('TListTile', 'ContentPadding', lang: 'en'), contains('contentPadding'));
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TListTile', name: 'C1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(plain, isNot(contains('contentPadding')));
    expect(generateFormBase(form({'ContentPadding': -1})), plain);
    expect(generateFormBase(form({'ContentPadding': 0})), contains('..contentPadding = 0'));
  });
}
