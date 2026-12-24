// Segunda lista de lacunas de uma app real: OnSubmit, TCheckBox em várias linhas com semântica,
// linha com alClient ao lado de um flexível, chaves nos contentores que fluem,
// Application.imageLoader + TImage.OnError/ErrorText, Selectable, ExcludeSemantics, cores.
import 'dart:typed_data';

import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _app(WidgetTester tester, TForm f, {Size size = const Size(360, 700)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'T', form: f));
  await tester.pumpAndSettle();
}

// PNG 1x1 transparente.
final _png = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05,
  0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  testWidgets('TEdit.OnSubmit: Enter corre o evento', (tester) async {
    final f = TForm()..titleBar = false;
    var n = 0;
    f.add(TEdit()
      ..width = 200
      ..onSubmit = (_) => n++);
    await _app(tester, f);
    await tester.showKeyboard(find.byType(TextField));
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pump();
    expect(n, 1);
  });

  testWidgets('TCheckBox num contentor que flui: várias linhas e "marcada" para o leitor de ecrã', (tester) async {
    final f = TForm()..titleBar = false;
    final col = f.add(TScrollBox()..align = TAlign.alClient);
    final cb = col.add(TCheckBox()
      ..caption = 'Aceito os termos de utilização e a política de privacidade da Igreja Anglicana Tenda');
    col.add(TLabel()..caption = 'Depois');
    await _app(tester, f, size: const Size(300, 600));
    final rect = tester.getRect(find.byType(Text).first);
    expect(rect.height, greaterThan(30), reason: 'muda de linha');
    cb.checked = true;
    await tester.pump();
    expect(
      find.byWidgetPredicate((w) => w is Semantics && w.properties.checked == true && w.properties.label!.startsWith('Aceito')),
      findsOneWidget,
    );
  });

  testWidgets('linha: alClient ao lado de um TLabel AutoSize fica com o resto (não metade)', (tester) async {
    final f = TForm()..titleBar = false;
    final row = f.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 0
      ..gap = 0
      ..autoSize = false
      ..width = 360
      ..height = 40);
    row.add(TLabel()..caption = 'Nome');
    final edit = row.add(TEdit()..align = TAlign.alClient);
    await _app(tester, f);
    final w = tester.getSize(find.byType(TextField)).width;
    expect(w, greaterThan(250), reason: 'o TEdit leva quase tudo');
    expect(edit.align, TAlign.alClient);
  });

  testWidgets('mostrar um filho escondido não troca o estado dos irmãos (chaves)', (tester) async {
    final f = TForm()..titleBar = false;
    final col = f.add(TScrollBox()..align = TAlign.alClient);
    final a = col.add(TEdit()..text = 'A');
    final hidden = col.add(TLabel()
      ..caption = 'Escondido'
      ..visible = false);
    final b = col.add(TEdit()..text = 'B');
    await _app(tester, f);
    final stateB = tester.state(find.byType(TextField).last);
    hidden.visible = true;
    await tester.pumpAndSettle();
    expect(identical(tester.state(find.byType(TextField).last), stateB), isTrue);
    expect(a.text, 'A');
    expect(b.text, 'B');
  });

  testWidgets('Application.imageLoader dá os bytes; sem imagem, ErrorText e OnError', (tester) async {
    addTearDown(() => Application.imageLoader = null);
    Application.imageLoader = (url) async => url.contains('boa') ? _png : throw Exception('não há');
    final f = TForm()..titleBar = false;
    var erros = 0;
    f.add(TImage()
      ..picture = 'https://demo.tenda/boa.png'
      ..width = 50
      ..height = 50);
    f.add(TImage()
      ..picture = 'https://demo.tenda/ma.png'
      ..errorText = 'Sem capa'
      ..onError = (_) {
        erros++;
      }
      ..top = 60
      ..width = 80
      ..height = 50);
    await _app(tester, f);
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget, reason: 'a boa veio por bytes');
    expect(find.text('Sem capa'), findsOneWidget);
    expect(erros, 1);
  });

  testWidgets('TLabel.Selectable, ExcludeSemantics e as cores novas', (tester) async {
    final f = TForm()..titleBar = false;
    f.add(TLabel()
      ..caption = '{"chave": 1}'
      ..selectable = true
      ..width = 200);
    f.add(TIcon()
      ..icon = Icons.star
      ..excludeSemantics = true
      ..top = 40);
    await _app(tester, f);
    expect(find.byType(SelectionArea), findsOneWidget);
    expect(find.byType(ExcludeSemantics), findsWidgets);
    final s = Theme.of(tester.element(find.byType(Scaffold))).colorScheme;
    expect(radResolveColor(clSurfaceContainerHighest), s.surfaceContainerHighest);
    expect(radNamedColors['clSurfaceContainerLowest'], clSurfaceContainerLowest);
  });

  testWidgets('OnCreate já pode usar o context (Theme.of, InheritedWidgets) sem rebentar', (tester) async {
    final f = TForm()..titleBar = false;
    final label = f.add(TLabel()..width = 300);
    Color? primary;
    f.onCreate = (_) {
      primary = Theme.of(f.context).colorScheme.primary; // no initState isto dava erro
      label.caption = 'Criado';
    };
    await _app(tester, f);
    expect(tester.takeException(), isNull);
    expect(primary, isNotNull);
    expect(find.text('Criado'), findsOneWidget);
  });
}
