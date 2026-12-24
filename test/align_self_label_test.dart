// Numa linha sem AutoSize com AlignSelf (selfRow), um TLabel com AutoSize (flexível, faCenter por
// omissão) fica ao centro da faixa, como o Text numa Row(crossAxisAlignment: center) do Flutter.
// Antes ficava no topo: o Align do rótulo esticava até à altura da linha (uma app real, FormInfoTile,
// o valor à direita a 16,8 em vez de a 486,8).
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _h = 80.0;

Future<void> _janela(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(400, 300);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: home));
  await tester.pumpAndSettle();
}

/// A linha do DartRAD: um ícone com AlignSelf (é o que faz dela uma selfRow), [client] (um alClient,
/// o ramo do maxFlexible) e o rótulo "Valor".
Future<void> _linha(WidgetTester tester, {required bool client}) async {
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 300;
  final row = f.add(TFlowPanel()
    ..direction = TFlowDirection.fdRow
    ..autoSize = false
    ..padding = 0
    ..gap = 0
    ..setBounds(0, 0, 400, _h));
  row.add(TIcon()
    ..icon = Icons.info
    ..alignSelf = TAlignSelf.asCenter
    ..width = 24
    ..height = 24);
  if (client) {
    row.add(TPanel()
      ..bevelOuter = TBevelCut.bvNone
      ..align = TAlign.alClient);
  }
  row.add(TLabel()..caption = 'Valor');
  await _janela(tester, TFormView(form: f));
}

/// A mesma linha no Flutter.
Future<void> _flutter(WidgetTester tester, {required bool client}) => _janela(
  tester,
  Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 400,
        height: _h,
        child: Row(
          children: [
            const Icon(Icons.info, size: 24),
            if (client) const Expanded(child: SizedBox()),
            const Text('Valor'),
          ],
        ),
      ),
    ),
  ),
);

void main() {
  for (final client in [true, false]) {
    testWidgets(client ? 'ao lado de um alClient (o maxFlexible)' : 'sem alClient (o Flexible)', (tester) async {
      await _flutter(tester, client: client);
      final ref = tester.getCenter(find.text('Valor')).dy;
      expect(ref, _h / 2);
      await _linha(tester, client: client);
      expect(tester.getCenter(find.text('Valor')).dy, ref);
    });
  }

  testWidgets('numa caixa de tamanho fixo (fora de um contentor que flui) o rótulo fica como era', (tester) async {
    final f = TForm()
      ..titleBar = false
      ..width = 400
      ..height = 300;
    f.add(TLabel()
      ..caption = 'Topo'
      ..setBounds(0, 0, 200, 80));
    await _janela(tester, TFormView(form: f));
    expect(tester.getTopLeft(find.text('Topo')).dy, 0, reason: 'o Layout tlTop: o texto em cima da caixa');
  });
}
