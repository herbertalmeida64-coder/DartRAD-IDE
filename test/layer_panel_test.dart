// TLayerPanel (m4-importador-1-1-23): o desenho das camadas, fiel ao Stack do Flutter.
// Os filhos ficam uns por cima dos outros (o primeiro por baixo); uma camada com Layer* é um Positioned
// (o right: 10 sem largura existe), sem elas fica no Alignment do painel ou no LayerAlign dela.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Abre [f] numa app de 400 × 700, com o painel em (0, 0) e 300 × 200.
Future<TLayerPanel> _abre(WidgetTester tester, void Function(TLayerPanel p) poe) async {
  tester.view.physicalSize = const Size(400, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()..titleBar = false;
  final p = TLayerPanel()
    ..width = 300
    ..height = 200;
  poe(p);
  f.add(p);
  await tester.pumpWidget(RadApp(title: 'T', form: f));
  await tester.pumpAndSettle();
  return p;
}

/// O retângulo de [c] relativo ao painel.
Rect _onde(WidgetTester tester, TLayerPanel p, TControl c) {
  final painel = tester.getRect(find.byKey(ObjectKey(p)));
  return tester.getRect(find.byKey(ObjectKey(c))).shift(-painel.topLeft);
}

TIcon _icone() => TIcon()..icon = Icons.star;

void main() {
  testWidgets('as camadas pela ordem, o primeiro por baixo, num Stack', (tester) async {
    final a = TPanel(), b = _icone();
    final p = await _abre(tester, (p) {
      p.add(a);
      p.add(b);
    });
    final stack = tester.widget<Stack>(find.byKey(ObjectKey(p)));
    expect(stack.children, hasLength(2));
    expect(stack.alignment, AlignmentDirectional.topStart);
    expect(stack.fit, StackFit.loose);
    expect(stack.clipBehavior, Clip.hardEdge);
  });

  testWidgets('Positioned: LayerLeft, LayerTop, LayerWidth e LayerHeight dão o retângulo', (tester) async {
    final c = TPanel()
      ..layerLeft = 10
      ..layerTop = 20
      ..layerWidth = 50
      ..layerHeight = 30;
    final p = await _abre(tester, (p) => p.add(c));
    expect(_onde(tester, p, c), const Rect.fromLTWH(10, 20, 50, 30));
  });

  testWidgets('o right: 10 sem largura: presa à direita, com o tamanho do conteúdo', (tester) async {
    final c = _icone()
      ..layerRight = 10
      ..layerTop = 5;
    final p = await _abre(tester, (p) => p.add(c));
    expect(_onde(tester, p, c), const Rect.fromLTWH(300 - 10 - 24, 5, 24, 24));
  });

  testWidgets('os quatro a 0 enchem o painel (o Positioned.fill)', (tester) async {
    final c = TPanel()
      ..layerLeft = 0
      ..layerTop = 0
      ..layerRight = 0
      ..layerBottom = 0;
    final p = await _abre(tester, (p) => p.add(c));
    expect(_onde(tester, p, c), const Rect.fromLTWH(0, 0, 300, 200));
  });

  testWidgets('sem posição: no Alignment do painel, com o tamanho do conteúdo', (tester) async {
    final c = _icone();
    final p = await _abre(tester, (p) {
      p.alignment = TLayerAlign.laCenter;
      p.add(c);
    });
    expect(_onde(tester, p, c), const Rect.fromLTWH(138, 88, 24, 24));
  });

  testWidgets('sem posição, com LayerAlign: um Align à volta dela', (tester) async {
    final c = _icone()..layerAlign = TLayerAlign.laBottomRight;
    final p = await _abre(tester, (p) => p.add(c));
    expect(_onde(tester, p, c), const Rect.fromLTWH(276, 176, 24, 24));
  });

  testWidgets('Fit = lfExpand: as camadas sem posição enchem o painel; as posicionadas não', (tester) async {
    final fundo = TPanel(), selo = _icone()
      ..layerLeft = 4
      ..layerTop = 4;
    final p = await _abre(tester, (p) {
      p.fit = TLayerFit.lfExpand;
      p.add(fundo);
      p.add(selo);
    });
    expect(_onde(tester, p, fundo), const Rect.fromLTWH(0, 0, 300, 200));
    expect(_onde(tester, p, selo), const Rect.fromLTWH(4, 4, 24, 24));
  });

  testWidgets('ClipLayers = False: não corta; uma camada escondida não se desenha', (tester) async {
    final escondida = _icone()..visible = false;
    final p = await _abre(tester, (p) {
      p.clipLayers = false;
      p.add(escondida);
    });
    expect(tester.widget<Stack>(find.byKey(ObjectKey(p))).clipBehavior, Clip.none);
    expect(find.byKey(ObjectKey(escondida)), findsNothing);
  });

  testWidgets('Left, Right e Width todos dados (do inspetor ou do .rform): mandam o Left e o Right, sem erro',
      (tester) async {
    final c = TPanel()
      ..layerLeft = 10
      ..layerRight = 20
      ..layerWidth = 999
      ..layerTop = 0
      ..layerBottom = 0
      ..layerHeight = 5;
    final p = await _abre(tester, (p) => p.add(c));
    expect(tester.takeException(), isNull);
    expect(_onde(tester, p, c), const Rect.fromLTWH(10, 0, 270, 200));
  });

  testWidgets('uma camada cujo conteúdo não sabe o tamanho (um TMemo) não fica com 0', (tester) async {
    final c = TMemo();
    final p = await _abre(tester, (p) => p.add(c));
    expect(tester.takeException(), isNull);
    final r = _onde(tester, p, c);
    expect(r.width, greaterThan(0));
    expect(r.height, greaterThan(0));
  });

  testWidgets('inserir uma camada por baixo não refaz o estado das outras', (tester) async {
    final edit = TEdit()
      ..layerLeft = 0
      ..layerTop = 0
      ..layerWidth = 200
      ..layerHeight = 48;
    final p = await _abre(tester, (p) => p.add(edit));
    final antes = tester.state(find.byType(EditableText));
    p.insert(0, TPanel());
    await tester.pumpAndSettle();
    expect(identical(tester.state(find.byType(EditableText)), antes), isTrue);
  });

  testWidgets('LayerWidth e LayerHeight negativos (um .rform de fora) contam como sem valor; o top: -4 vale',
      (tester) async {
    final c = _icone()
      ..layerLeft = 10
      ..layerTop = -4
      ..layerWidth = -50
      ..layerHeight = -7;
    final p = await _abre(tester, (p) => p.add(c));
    expect(tester.takeException(), isNull, reason: 'o painel desenha-se');
    expect(_onde(tester, p, c), const Rect.fromLTWH(10, -4, 24, 24), reason: 'o tamanho do conteúdo');
    expect((TPanel()..layerWidth = -50).layerPositioned, isFalse, reason: 'só um tamanho negativo: sem posição');
  });

  testWidgets('mudar uma propriedade de camada redesenha', (tester) async {
    final c = TPanel()
      ..layerLeft = 0
      ..layerTop = 0
      ..layerWidth = 40
      ..layerHeight = 40;
    final p = await _abre(tester, (p) => p.add(c));
    c.layerLeft = 100;
    await tester.pump();
    expect(_onde(tester, p, c).left, 100);
  });
}
