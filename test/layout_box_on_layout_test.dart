// OnLayout do TLayoutBox (1-1-25 B1): o código põe medidas nos componentes pelas restrições da caixa
// (o c.maxWidth de um LayoutBuilder). A assinatura está na PASSAGEM-PRODUTO.md: o primeiro corre dentro
// do layout (o primeiro frame já sai certo), os seguintes depois do frame em que as restrições mudam, com
// uma guarda contra o ciclo; não corre no designer; vazio por omissão.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _app(WidgetTester tester, TForm f, {Size size = const Size(400, 700)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'T', form: f));
}

class _Design implements RadDesignDelegate {
  @override
  Widget wrap(TComponent component, Widget child) => child;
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

void main() {
  testWidgets('o primeiro OnLayout corre dentro do layout: o primeiro frame já tem as medidas', (tester) async {
    final f = TForm()..titleBar = false;
    final box = TLayoutBox()
      ..width = 320
      ..height = 400;
    final filho = TPanel()..height = 10;
    box.add(filho);
    f.add(box);
    box.onLayout = (_) => filho.height = box.layoutMaxWidth / 4;
    await _app(tester, f); // um só frame
    expect(tester.takeException(), isNull);
    expect(box.layoutMaxWidth, 320);
    expect(box.layoutMaxHeight, 400);
    expect(tester.getSize(find.byKey(ObjectKey(filho))).height, 80);
  });

  testWidgets('só volta a correr quando as restrições mudam', (tester) async {
    final f = TForm()..titleBar = false;
    final box = TLayoutBox()..align = TAlign.alClient;
    f.add(box);
    var n = 0;
    box.onLayout = (_) => n++;
    await _app(tester, f);
    await tester.pumpAndSettle();
    expect(n, 1);
    expect(box.layoutMaxWidth, 400);
    box.color = Colors.red; // redesenha, mas as restrições são as mesmas
    await tester.pumpAndSettle();
    expect(n, 1);
    tester.view.physicalSize = const Size(600, 700);
    await tester.pumpAndSettle();
    expect(n, 2);
    expect(box.layoutMaxWidth, 600);
  });

  testWidgets('um componente fora da caixa mudado no primeiro OnLayout atualiza-se no frame seguinte, sem erro',
      (tester) async {
    final f = TForm()..titleBar = false;
    final titulo = TLabel()
      ..caption = 'antes'
      ..width = 200;
    final box = TLayoutBox()
      ..top = 40
      ..width = 300
      ..height = 200;
    f.add(titulo);
    f.add(box);
    box.onLayout = (_) => titulo.caption = 'largura ${box.layoutMaxWidth.round()}';
    await _app(tester, f);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.text('largura 300'), findsOneWidget);
  });

  testWidgets('guarda contra o ciclo: no máximo 2 vezes em frames seguidos, e um aviso na consola', (tester) async {
    final avisos = <String>[];
    final antes = debugPrint;
    debugPrint = (String? m, {int? wrapWidth}) => avisos.add(m ?? '');
    final f = TForm()..titleBar = false;
    final box = TLayoutBox()
      ..width = 100
      ..height = 100;
    f.add(box);
    var n = 0;
    box.onLayout = (_) {
      n++;
      box.width = box.width + 10; // muda as próprias restrições: sem a guarda, não parava
    };
    try {
      await _app(tester, f);
      for (var i = 0; i < 6; i++) {
        await tester.pump();
      }
    } finally {
      debugPrint = antes; // o Flutter exige que volte ainda dentro do teste
    }
    expect(tester.takeException(), isNull);
    expect(n, 2);
    expect(avisos.where((m) => m.contains('OnLayout')), hasLength(1));
  });

  testWidgets('mudanças de fora em frames seguidos (a janela a redimensionar) correm todas e acaba no último tamanho',
      (tester) async {
    final f = TForm()..titleBar = false;
    final box = TLayoutBox()..align = TAlign.alClient;
    final filho = TPanel()..height = 10;
    box.add(filho);
    f.add(box);
    var n = 0;
    box.onLayout = (_) {
      n++;
      filho.height = box.layoutMaxWidth / 10; // mexe dentro da caixa: não muda as restrições dela
    };
    await _app(tester, f);
    for (final w in [410.0, 420.0, 430.0, 440.0, 450.0]) {
      tester.view.physicalSize = Size(w, 700);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(n, 6);
    expect(box.layoutMaxWidth, 450);
    expect(tester.getSize(find.byKey(ObjectKey(filho))).height, 45);
  });

  testWidgets('não corre no designer', (tester) async {
    final box = TLayoutBox()
      ..width = 300
      ..height = 200;
    var n = 0;
    box.onLayout = (_) => n++;
    await tester.pumpWidget(MaterialApp(
      home: RadDesign(
        delegate: _Design(),
        child: Builder(builder: (context) => SizedBox(width: 300, height: 200, child: box.build(context))),
      ),
    ));
    await tester.pumpAndSettle();
    expect(n, 0);
  });

  test('vazio por omissão: um formulário sem handler não muda (o código e o .rform)', () {
    final form = newFormModel('Form1');
    final c = CompModel(type: 'TLayoutBox', name: 'LayoutBox1');
    form.children.add(c);
    c.parent = form;
    expect(generateFormBase(form), isNot(contains('onLayout')));
    expect(encodeForm(form), isNot(contains('OnLayout')));
  });
}
