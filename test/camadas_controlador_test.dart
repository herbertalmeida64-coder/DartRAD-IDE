// m4-importador-1-1-23, a parte da Interface: a ordem das camadas (moveLayer) e a Estrutura. As regras do
// arrastar são do Produto (lib/core/layer_geometry.dart, com o test/layer_panel_designer_test.dart); aqui
// fica o largar da paleta como prova de que a Interface e o Produto se ligam. Até o componente do Produto chegar, o painel é um TPanel com o
// tipo do modelo mudado para TLayerPanel. Desde o 46f8a26 do Produto (metadados), é um TLayerPanel de verdade.
import 'dart:ui';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/panels.dart' show StructureView;
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart' hide Offset, Rect;
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StudioController ctl;
  late CompModel panel, layer;

  setUp(() {
    ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: '.', name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    final root = ctl.active!.root;
    panel = ctl.addComponent('TLayerPanel', root, const Offset(0, 0))!;
    ctl.setBounds(panel, const Rect.fromLTWH(0, 0, 400, 300));
    layer = ctl.addComponent('TButton', panel, const Offset(8, 8))!;
    // Uma camada nova começa sem posição (como se viesse do Importador sem Positioned).
    layer.props
      ..removeWhere((k, _) => k.startsWith('Layer'))
      ..['Width'] = 100
      ..['Height'] = 50;
  });

  test('regra 4: um componente posto no painel (da paleta) fica com as Layer* onde se largou', () {
    final novo = ctl.addComponent('TLabel', panel, const Offset(40, 60))!;
    expect(novo.props['LayerLeft'], 40);
    expect(novo.props['LayerTop'], 60);
    expect(novo.props['LayerWidth'], novo.numProp('Width'));
    expect(novo.props['LayerHeight'], novo.numProp('Height'));
  });

  test('regra 4: trazido de outro contentor para o painel, também', () {
    final fora = ctl.addComponent('TLabel', ctl.active!.root, const Offset(500, 10))!;
    ctl.reparent({fora: const Offset(24, 32)}, panel);
    expect(fora.parent, same(panel));
    expect(fora.props['LayerLeft'], 24);
    expect(fora.props['LayerTop'], 32);
  });

  test('subir e descer uma camada muda a ordem dos filhos (a última é a de cima)', () {
    final b = ctl.addComponent('TLabel', panel, const Offset(20, 20))!;
    expect(panel.children, [layer, b]);
    expect(ctl.moveLayer(layer, up: true), isTrue);
    expect(panel.children, [b, layer]);
    expect(ctl.moveLayer(layer, up: true), isFalse, reason: 'já é a de cima');
    expect(ctl.moveLayer(layer, up: false), isTrue);
    expect(panel.children, [layer, b]);
    panel.type = 'TPanel';
    expect(ctl.moveLayer(layer, up: true), isFalse, reason: 'fora de um TLayerPanel não há camadas');
  });

  // Revisão da Segurança ao 8d69656: um modelo inconsistente (o parent certo, mas fora dos children) não
  // pode fazer o removeAt(-1) lançar.
  test('subir uma camada que não está nos filhos do pai (modelo inconsistente): recusa, sem lançar', () {
    ctl.addComponent('TLabel', panel, const Offset(20, 20));
    panel.children.remove(layer);
    expect(layer.parent, same(panel));
    expect(panel.children, isNotEmpty, reason: 'com outra camada, o j = 0 cabia na lista');
    expect(ctl.moveLayer(layer, up: true), isFalse);
    expect(ctl.moveLayer(layer, up: false), isFalse);
  });

  testWidgets('a Estrutura mostra as camadas de cima para baixo, com o rótulo', (t) async {
    ctl.addComponent('TLabel', panel, const Offset(20, 20));
    await t.pumpWidget(MaterialApp(theme: ideTheme(), home: Scaffold(body: StructureView(ctl: ctl))));
    final names = [
      for (final w in t.widgetList<Text>(find.byType(Text)))
        if (w.textSpan != null) w.textSpan!.toPlainText(),
    ];
    final iLabel = names.indexWhere((n) => n.startsWith('Label1'));
    final iButton = names.indexWhere((n) => n.startsWith('Button1'));
    expect(iLabel, lessThan(iButton), reason: 'a de cima (o último filho) primeiro');
    expect(find.textContaining('camada 2 (em cima)', findRichText: true), findsOneWidget);
    expect(find.textContaining('camada 1 (em baixo)', findRichText: true), findsOneWidget);
  });

  testWidgets('na Estrutura, a camada selecionada tem subir e descer', (t) async {
    final b = ctl.addComponent('TLabel', panel, const Offset(20, 20))!;
    ctl.select(layer);
    // Como na app: a Estrutura redesenha quando o controlador avisa.
    await t.pumpWidget(MaterialApp(
      theme: ideTheme(),
      home: Scaffold(body: ListenableBuilder(listenable: ctl, builder: (_, _) => StructureView(ctl: ctl))),
    ));
    expect(find.byKey(const ValueKey('layer-up')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('layer-up')));
    // A linha tem duplo clique: o toque simples decide-se depois do prazo dele.
    await t.pump(const Duration(milliseconds: 400));
    expect(panel.children, [b, layer]);
    ctl.select(ctl.active!.root);
    await t.pump();
    expect(find.byKey(const ValueKey('layer-up')), findsNothing, reason: 'só na camada selecionada');
  });

  test('fora de um TLayerPanel nada muda: o setBounds escreve o Left/Top de sempre', () {
    panel.type = 'TPanel';
    ctl.setBounds(layer, const Rect.fromLTWH(30, 40, 100, 50));
    expect(layer.props['Left'], 30);
    expect(layer.props.keys.where((k) => k.startsWith('Layer')), isEmpty);
  });
}
