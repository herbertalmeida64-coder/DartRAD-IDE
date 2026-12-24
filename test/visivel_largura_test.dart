// Visibilidade por largura (m4-importador-1-1-2, peça 2): um painel com VisibleFromWidth só aparece
// com a janela a partir dessa largura, e com VisibleUntilWidth só abaixo dela. 0 = sem limite.
// Escondido, deixa o lugar, como com Visible = False.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TLabel _label(String text) => TLabel()
  ..caption = text
  ..width = 200
  ..height = 20;

/// Uma coluna com o título, o painel largo (só em janelas largas), o estreito e o rodapé.
(TForm, TFlowPanel, TPanel, TPanel) _screen({double from = 600, double until = 600}) {
  final f = TForm()
    ..width = 400
    ..height = 600
    ..titleBar = false;
  final col = f.add(TFlowPanel()
    ..align = TAlign.alClient
    ..padding = 0
    ..gap = 8);
  col.add(_label('Título'));
  final largo = col.add(TPanel()
    ..height = 40
    ..visibleFromWidth = from);
  largo.add(_label('Largo'));
  final estreito = col.add(TPanel()
    ..height = 40
    ..visibleUntilWidth = until);
  estreito.add(_label('Estreito'));
  col.add(_label('Rodapé'));
  return (f, col, largo, estreito);
}

Future<void> _show(WidgetTester tester, TForm f, double width) async {
  tester.view.physicalSize = Size(width, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a partir da largura aparece o largo; abaixo dela, o estreito', (tester) async {
    final (f, _, _, _) = _screen();
    await _show(tester, f, 800);
    expect(find.text('Largo'), findsOneWidget);
    expect(find.text('Estreito'), findsNothing);
    await _show(tester, f, 400);
    expect(find.text('Largo'), findsNothing);
    expect(find.text('Estreito'), findsOneWidget);
  });

  testWidgets('na largura exata conta o VisibleFromWidth (os dois não se sobrepõem)', (tester) async {
    final (f, _, _, _) = _screen();
    await _show(tester, f, 600);
    expect(find.text('Largo'), findsOneWidget);
    expect(find.text('Estreito'), findsNothing);
  });

  testWidgets('mudar o tamanho da janela troca os painéis sem código', (tester) async {
    final (f, _, _, _) = _screen();
    await _show(tester, f, 800);
    expect(find.text('Largo'), findsOneWidget);
    tester.view.physicalSize = const Size(400, 600);
    await tester.pumpAndSettle();
    expect(find.text('Largo'), findsNothing);
    expect(find.text('Estreito'), findsOneWidget);
  });

  testWidgets('escondido, não deixa lugar nem espaço a mais no contentor que flui', (tester) async {
    final (f, _, _, _) = _screen();
    await _show(tester, f, 400);
    final titulo = tester.getRect(find.text('Título'));
    final estreito = tester.getTopLeft(find.text('Estreito'));
    // Título (20) + Gap (8): o largo, escondido, não acrescenta outro Gap.
    expect(estreito.dy - titulo.top, 28);
  });

  testWidgets('num formulário com posições (sem fluir), o painel também se esconde', (tester) async {
    final f = TForm()
      ..width = 400
      ..height = 600
      ..titleBar = false;
    f.add(TPanel()
      ..setBounds(0, 0, 200, 40)
      ..visibleFromWidth = 900).add(_label('Largo'));
    await _show(tester, f, 800);
    expect(find.text('Largo'), findsNothing);
    await _show(tester, f, 1000);
    expect(find.text('Largo'), findsOneWidget);
  });

  testWidgets('0 é sem limite, e o Visible = False ganha à largura', (tester) async {
    final (f, _, largo, estreito) = _screen(from: 0, until: 0);
    await _show(tester, f, 800);
    expect(find.text('Largo'), findsOneWidget);
    expect(find.text('Estreito'), findsOneWidget);
    largo.visible = false;
    await tester.pumpAndSettle();
    expect(find.text('Largo'), findsNothing);
    expect(estreito.visibleFromWidth, 0);
  });

  testWidgets('os dois limites juntos: só entre eles', (tester) async {
    final f = TForm()
      ..width = 400
      ..height = 600
      ..titleBar = false;
    f.add(TPanel()
      ..setBounds(0, 0, 200, 40)
      ..visibleFromWidth = 500
      ..visibleUntilWidth = 900).add(_label('Meio'));
    await _show(tester, f, 400);
    expect(find.text('Meio'), findsNothing);
    await _show(tester, f, 700);
    expect(find.text('Meio'), findsOneWidget);
    await _show(tester, f, 900);
    expect(find.text('Meio'), findsNothing);
  });

  test('metadados, ajuda e código gerado', () {
    for (final type in ['TPanel', 'TFlowPanel', 'TGridPanel']) {
      for (final prop in ['VisibleFromWidth', 'VisibleUntilWidth']) {
        expect(radMeta[type]!.prop(prop)?.def, 0, reason: '$type.$prop');
        expect(propHelp(type, prop, lang: 'pt'), isNotEmpty, reason: '$type.$prop pt');
        expect(propHelp(type, prop, lang: 'en'), isNotEmpty, reason: '$type.$prop en');
      }
    }
    final form = newFormModel('Form1');
    final p = CompModel(type: 'TFlowPanel', name: 'PainelLargo', props: {'VisibleFromWidth': 720});
    form.children.add(p);
    p.parent = form;
    expect(generateFormBase(form), contains('..visibleFromWidth = 720'));
    p.props['VisibleUntilWidth'] = 1280;
    expect(generateFormBase(form), contains('..visibleUntilWidth = 1280'));
  });

  testWidgets('o título grande vai para a lista que se vê, não para a escondida pela largura', (tester) async {
    final f = TForm()
      ..caption = 'Estudos'
      ..width = 400
      ..height = 500
      ..largeTitle = TLargeTitle.ltLarge;
    TScrollBox lista(String nome) {
      final box = TScrollBox()
        ..align = TAlign.alClient
        ..padding = 0
        ..gap = 0;
      for (var i = 0; i < 30; i++) {
        box.add(TLabel()
          ..caption = '$nome $i'
          ..autoSize = false
          ..setBounds(0, 0, 200, 50));
      }
      return box;
    }

    f.add(lista('largo')..visibleFromWidth = 900);
    f.add(lista('estreito')..visibleUntilWidth = 900);
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RadApp(title: 'App', form: f));
    await tester.pumpAndSettle();
    expect(find.text('estreito 0'), findsOneWidget);
    expect(find.text('largo 0'), findsNothing);
    expect(find.byKey(const ValueKey('rad-large-title')), findsOneWidget,
        reason: 'o título grande fica no topo da lista estreita, a que está à vista');
  });
}
