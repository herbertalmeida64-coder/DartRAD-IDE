// m4-importador-1-1-48: o FormSchemePreview do material_3_demo continua a falhar a fidelidade com o FittedBox já
// convertido (TFlowPanel com ScaleContent csScaleDown, 902 px de desenho): 24 textos fora da vista, os das ColorBox,
// que ficam em TWidgetHost dentro do painel escalado. Hipótese: o host tem a medida do desenho e não acompanha a
// escala do painel. Este teste separa a hipótese: um painel de 902 px com csScaleDown numa janela de 400, com uma
// linha de quatro caixas de 208 px — em TLabel (a referência) e em TWidgetHost (o caso do SchemePreview).
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// O formulário de 400 px com o painel escalado; [host] põe as caixas em TWidgetHost, senão em TLabel.
TForm _form({required bool host}) {
  final f = TForm()
    ..width = 400
    ..height = 400
    ..titleBar = false;
  final escala = f.add(TFlowPanel()
    ..align = TAlign.alTop
    ..width = 902
    ..padding = 0
    ..gap = 0
    ..scaleContent = TContentScale.csScaleDown);
  final linha = escala.add(TFlowPanel()
    ..direction = TFlowDirection.fdRow
    ..width = 902
    ..padding = 0
    ..gap = 5);
  for (var k = 1; k <= 4; k++) {
    if (host) {
      linha.add(TWidgetHost()
        ..width = 208
        ..height = 87
        ..builder = (_) => SizedBox(width: 208, height: 87, child: Text('Caixa $k')));
    } else {
      linha.add(TLabel()
        ..width = 208
        ..height = 87
        ..caption = 'Caixa $k');
    }
  }
  return f;
}

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(400, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

void main() {
  for (final host in [false, true]) {
    testWidgets('as quatro caixas de 208 px ficam dentro da janela de 400 (${host ? 'TWidgetHost' : 'TLabel'})', (tester) async {
      await _show(tester, _form(host: host));
      for (var k = 1; k <= 4; k++) {
        final r = tester.getRect(find.text('Caixa $k'));
        expect(r.right, lessThanOrEqualTo(400.5), reason: 'Caixa $k: $r (a escala de 902 para 400 é 0,44)');
      }
      expect(tester.takeException(), isNull);
    });
  }
}
