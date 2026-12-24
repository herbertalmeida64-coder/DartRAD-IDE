// Secções do TScrollBox no designer (1-1-17, fatia 2): o cabeçalho desenha-se aberto, à largura
// toda (como na app, sem o Padding do TScrollBox), com uma etiqueta do tamanho e das opções; cada
// secção tem uma faixa com o nome e o Kind; fora de um TScrollBox, os dois avisam.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Como o designer: uma moldura (aqui, uma chave com o nome) em cada componente.
class _Design implements RadDesignDelegate {
  @override
  Widget wrap(TComponent component, Widget child) => KeyedSubtree(key: ValueKey('c-${component.name}'), child: child);

  @override
  ImageProvider? resolveImage(String path) => null;

  @override
  Widget webImagePlaceholder(String url) => const SizedBox();

  @override
  void userChanged(TComponent component, String prop) {}

  @override
  void select(TComponent component) {}

  @override
  TComponent? createComponent(String className) => null;

  @override
  List<String> problemsOf(TComponent component) => const [];
}

Finder _c(String name) => find.byKey(ValueKey('c-$name'));

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(400, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: RadDesign(
        delegate: _Design(),
        child: Align(
          alignment: Alignment.topLeft,
          // Como o designer: o formulário pelo RadLayout.
          child: SizedBox(width: 400, height: 700, child: RadLayout(container: f)),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

TForm _form() => TForm()
  ..name = 'Form1'
  ..titleBar = false
  ..width = 400
  ..height = 700;

TScrollBox _rolo(TForm f) => f.add(TScrollBox()
  ..name = 'Rolo'
  ..align = TAlign.alClient
  ..padding = 16
  ..gap = 10);

void main() {
  testWidgets('o designer mostra o título flexível em baixo no cabeçalho aberto', (tester) async {
    final f = _form();
    _rolo(f).add(TScrollHeader()
      ..name = 'Cabeca'
      ..caption = 'Viagens'
      ..expandedHeight = 200
      ..setProperty('flexibleTitle', true));
    await _show(tester, f);
    final header = tester.getRect(_c('Cabeca'));
    expect(header.height, 200);
    expect(find.text('Viagens'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Viagens')).dy, greaterThan(header.top + 100));
    expect(find.textContaining('FlexibleTitle'), findsOneWidget);
  });

  testWidgets('o cabeçalho, aberto e à largura toda; o resto com o Padding, e o Gap só entre os de baixo', (tester) async {
    final f = _form();
    _rolo(f)
      ..add(TScrollHeader()
        ..name = 'Cabeca'
        ..caption = 'Título'
        ..kind = TScrollHeaderKind.shLarge
        ..pinned = true)
      ..add(TScrollSection()
        ..name = 'Sec1'
        ..add(TLabel()
          ..name = 'L1'
          ..caption = 'Um'))
      ..add(TLabel()
        ..name = 'Solto'
        ..caption = 'Solto');
    await _show(tester, f);
    final cabeca = tester.getRect(_c('Cabeca'));
    final rolo = tester.getRect(_c('Rolo'));
    expect(cabeca.height, radHeaderLargeExpanded);
    expect(cabeca.left, rolo.left);
    expect(cabeca.width, rolo.width);
    final sec = tester.getRect(_c('Sec1'));
    expect(sec.left - rolo.left, 16);
    expect(sec.top - cabeca.bottom, 16, reason: 'o Padding de cima, sem Gap a seguir ao cabeçalho');
    expect(tester.getRect(_c('Solto')).top - sec.bottom, 10, reason: 'o Gap entre os de baixo');
  });

  testWidgets('a etiqueta do cabeçalho diz o tamanho e as opções ligadas', (tester) async {
    final f = _form();
    _rolo(f).add(TScrollHeader()
      ..name = 'Cabeca'
      ..caption = 'Título'
      ..kind = TScrollHeaderKind.shMedium
      ..pinned = true
      ..snap = true);
    await _show(tester, f);
    expect(find.text('shMedium · Pinned · Floating · Snap'), findsOneWidget);
    expect(find.textContaining('fora de um TScrollBox'), findsNothing);
  });

  testWidgets('cada secção tem uma faixa com o nome e o Kind', (tester) async {
    final f = _form();
    _rolo(f)
      ..add(TScrollSection()
        ..name = 'Bloco'
        ..add(TLabel()..caption = 'a'))
      ..add(TScrollSection()
        ..name = 'Lista'
        ..kind = TSectionKind.ssList
        ..add(TLabel()..caption = 'b'));
    await _show(tester, f);
    expect(find.text('Bloco · ssBox (um bloco)'), findsOneWidget);
    expect(find.text('Lista · ssList (lista preguiçosa)'), findsOneWidget);
    expect(find.textContaining('fora de um TScrollBox'), findsNothing);
  });

  testWidgets('fora de um TScrollBox, o cabeçalho e a secção avisam', (tester) async {
    final f = _form()
      ..add(TScrollHeader()
        ..name = 'Cabeca'
        ..caption = 'Título'
        ..setBounds(0, 0, 400, 112))
      ..add(TScrollSection()
        ..name = 'Sec'
        ..setBounds(0, 200, 400, 100)
        ..add(TLabel()..caption = 'x'));
    await _show(tester, f);
    expect(find.textContaining('fora de um TScrollBox'), findsNWidgets(2));
  });

  testWidgets('na app não há etiqueta nem faixa', (tester) async {
    final f = _form();
    _rolo(f)
      ..add(TScrollHeader()
        ..name = 'Cabeca'
        ..caption = 'Título'
        ..pinned = true)
      ..add(TScrollSection()
        ..name = 'Sec1'
        ..add(TLabel()..caption = 'Um'));
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pinned'), findsNothing);
    expect(find.textContaining('ssBox'), findsNothing);
  });
}
