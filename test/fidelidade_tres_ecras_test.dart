// Os ecrãs que falharam a fidelidade de 11/12 (m4-importador-1-1-1, zero exceções de fidelidade),
// no runtime:
// - app real FormRodape: a CelNum (`SizedBox(width: largura, child: Text(…))`) vira um TLabel com a
//   largura dada e sem AutoSize; sem altura dada ficava com a de omissão (25) em vez da do texto (20),
//   e cada linha da tabela descia 5;
// - app real FormLinkTile: um ListTile(dense) sozinho, que não cabe no TListTile (o subtítulo com
//   maxLines), ficava a encher a página com o conteúdo ao meio (y 480 em vez de 16), e com as letras
//   do ListTile normal (16 e 14) e o subtítulo na cor do texto, em vez de 13, 12 e onSurfaceVariant.
// - app real FormBannerMarca: a linha do logo e da coluna dos textos é uma camada (não posicionada) de
//   um TLayerPanel (o Stack do original): a camada ficava com a largura do conteúdo, que numa linha com
//   um Expanded são só as margens (48), e os textos ficavam com 0 a 19 px. No Flutter, uma Row com um
//   Expanded num Stack ocupa a largura toda que o Stack lhe deixa.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _janela(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: home));
  await tester.pumpAndSettle();
}

TForm _form() => TForm()
  ..titleBar = false
  ..width = 400
  ..height = 600;

void main() {
  testWidgets('FormRodape: um TLabel com a largura dada e sem altura fica com a altura do texto', (tester) async {
    final f = _form();
    final row = f.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 0
      ..gap = 0
      ..width = 360);
    row.add(TLabel()
      ..caption = 'TOTAL + EW'
      ..align = TAlign.alClient
      ..wordWrap = true);
    final cel = row.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 0
      ..contentWidth = true);
    cel.add(TLabel()
      ..caption = '2,00 €'
      ..fontLineHeight = 20.02
      ..alignment = TAlignment.taRightJustify
      ..wordWrap = true
      ..autoSize = false
      ..width = 130);
    await _janela(tester, TFormView(form: f));
    final label = find.text('2,00 €');
    expect(label, findsOneWidget);
    // (a linha do Text no Flutter: 20, a do estilo; não os 25 de omissão do TLabel)
    expect(tester.getSize(find.ancestor(of: label, matching: find.byType(SizedBox)).first).height, lessThan(21));
  });

  test('FormLinkTile: um ListTile(dense) sozinho fica em cima, com as letras e a cor do denso', () {
    const src = '''
import 'package:flutter/material.dart';

class LinkTile extends StatelessWidget {
  const LinkTile({super.key, required this.label, required this.url});
  final String label;
  final String url;
  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    title: Text(label),
    subtitle: Text(url, maxLines: 1, overflow: TextOverflow.ellipsis),
    trailing: IconButton(tooltip: 'Abrir', icon: const Icon(Icons.open_in_new), onPressed: () {}),
    onTap: () {},
  );
}
''';
    final s = importFlutterSource(src).screens.firstWhere((x) => x.className == 'LinkTile');
    final form = s.form;
    // (a linha do ListTile não enche a página: vai numa coluna que enche, do tamanho dela, em cima)
    final top = form.children.single;
    expect(top.props['Align'], 'alClient', reason: '${form.toJson()}');
    final tile = top.children.single;
    expect(tile.props['Direction'], 'fdRow', reason: '${form.toJson()}');
    expect(tile.props['Align'], isNot('alClient'), reason: '${form.toJson()}');
    final labels = [for (final c in form.descendants) if (c.type == 'TLabel') c];
    expect(labels.map((l) => l.props['Font.Size']), [13, 12], reason: '${form.toJson()}');
    expect(labels.last.props['Font.Color'], 'clOnSurfaceVariant');
  });

  // (MEDIUM 1 da revisão: um rótulo do designer com AutoSize = false e Height = 25, o valor de
  // omissão, não escrevia a altura no .g.dart e passava a ter a do texto; a altura dada escreve-se)
  test('o .g.dart escreve a altura de um TLabel que a tem, mesmo a de omissão (25)', () {
    final f = newFormModel('Form1');
    final l = CompModel(type: 'TLabel', name: 'Label1')
      ..props.addAll({'Caption': 'Total', 'AutoSize': false, 'Width': 120, 'Height': 25})
      ..parent = f;
    f.children.add(l);
    final code = generateFormBase(f);
    expect(code, contains('height = 25'), reason: code);
  });

  testWidgets('FormBannerMarca: uma linha com um alClient numa camada do TLayerPanel ocupa a largura toda', (tester) async {
    final f = _form();
    final layers = f.add(TLayerPanel()
      ..align = TAlign.alClient);
    final row = layers.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 24
      ..paddingVertical = 0
      ..gap = 20
      ..width = 360);
    row.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 0
      ..contentWidth = true
      ..width = 360);
    final col = row.add(TFlowPanel()
      ..direction = TFlowDirection.fdColumn
      ..padding = 0
      ..gap = 0
      ..alignItems = TFlowAlign.faStart
      ..align = TAlign.alClient);
    col.add(TLabel()..caption = 'Nome');
    await _janela(tester, TFormView(form: f));
    // (o Stack de 400: a linha fica com 400, e a coluna com 400 − 48 − 20 = 332 menos o logo vazio)
    expect(tester.getSize(find.byType(RadFlow).first).width, greaterThan(300));
    expect(tester.getTopLeft(find.text('Nome')).dx, lessThan(100));
    final colBox = tester.getSize(find.ancestor(of: find.text('Nome'), matching: find.byType(RadFlow)).first);
    expect(colBox.width, greaterThan(250), reason: 'a coluna dos textos ficou com $colBox');
  });

  // (LOW da revisão: com a largura sem limite, a linha com um alClient recebia largura infinita e o Flutter
  // lançava «RenderFlex children have non-zero flex but incoming width constraints are unbounded»)
  testWidgets('a camada em linha com um alClient, numa largura sem limite, fica com a do conteúdo', (tester) async {
    final layers = TLayerPanel();
    final row = layers.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 8
      ..gap = 8);
    row.add(TLabel()..caption = 'A');
    row.add(TLabel()
      ..caption = 'B'
      ..align = TAlign.alClient);
    await tester.pumpWidget(
      MaterialApp(
        theme: radTheme(),
        home: Material(
          child: UnconstrainedBox(
            constrainedAxis: Axis.vertical,
            child: Builder(builder: (context) => layers.build(context)),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('B'), findsOneWidget);
  });
}

