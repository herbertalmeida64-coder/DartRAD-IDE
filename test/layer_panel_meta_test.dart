// TLayerPanel (m4-importador-1-1-23), primeiro passo: os metadados e as propriedades, sem o desenho,
// para o Importador e a Interface compilarem contra eles. A assinatura está na PASSAGEM-PRODUTO.md.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter_test/flutter_test.dart';

const _layerChild = ['LayerLeft', 'LayerTop', 'LayerRight', 'LayerBottom', 'LayerWidth', 'LayerHeight'];

void main() {
  test('o TLayerPanel está nos metadados: página Layout, contentor de posição livre', () {
    final m = radMeta['TLayerPanel']!;
    expect(m.page, 'Layout');
    expect(m.baseName, 'LayerPanel');
    expect(m.container, isTrue);
    expect(m.flow, isFalse, reason: 'as camadas têm posição; não é um contentor que flui');
    expect(m.prop('Alignment')?.enumType, 'TLayerAlign');
    expect(m.prop('Alignment')?.def, 'laTopLeft');
    expect(m.prop('Fit')?.enumType, 'TLayerFit');
    expect(m.prop('Fit')?.def, 'lfLoose');
    expect(m.prop('ClipLayers')?.type, PType.boolean);
    expect(m.prop('ClipLayers')?.def, true);
    // A caixa dos painéis.
    for (final k in ['BorderRadius', 'BorderColor', 'Elevation', 'Margin', 'BackgroundPicture', 'BackgroundFit']) {
      expect(m.prop(k), isNotNull, reason: k);
    }
  });

  test('os valores dos enums são os da assinatura, iguais no meta e no runtime', () {
    expect(radEnumNames['TLayerAlign'], [
      'laInherit', 'laTopLeft', 'laTopCenter', 'laTopRight', 'laCenterLeft', 'laCenter', 'laCenterRight', //
      'laBottomLeft', 'laBottomCenter', 'laBottomRight',
    ]);
    expect(radEnumNames['TLayerFit'], ['lfLoose', 'lfExpand']);
    expect(runtimeEnums['TLayerAlign']!.map((e) => e.name), radEnumNames['TLayerAlign']);
    expect(runtimeEnums['TLayerFit']!.map((e) => e.name), radEnumNames['TLayerFit']);
  });

  test('cada controlo tem as propriedades da camada: números com -1 = sem valor, e o LayerAlign', () {
    final m = radMeta['TLabel']!;
    for (final k in _layerChild) {
      expect(m.prop(k)?.type, PType.number, reason: k);
      expect(m.prop(k)?.def, -1, reason: k);
    }
    expect(m.prop('LayerAlign')?.enumType, 'TLayerAlign');
    expect(m.prop('LayerAlign')?.def, 'laInherit');
  });

  test('no runtime: as omissões, e o TControl diz se é uma camada posicionada', () {
    final p = TLayerPanel();
    expect(p.className, 'TLayerPanel');
    expect(p.alignment, TLayerAlign.laTopLeft);
    expect(p.fit, TLayerFit.lfLoose);
    expect(p.clipLayers, isTrue);
    final c = TLabel();
    expect([c.layerLeft, c.layerTop, c.layerRight, c.layerBottom, c.layerWidth, c.layerHeight], everyElement(-1));
    expect(c.layerAlign, TLayerAlign.laInherit);
    expect(c.layerPositioned, isFalse);
    c.layerRight = 10;
    expect(c.layerPositioned, isTrue, reason: 'o right: 10 sem largura existe');
    expect(createRuntime('TLayerPanel'), isA<TLayerPanel>());
  });

  test('o código gerado: só as propriedades da camada que foram escritas; um formulário sem elas não muda', () {
    final form = newFormModel('Form1');
    final painel = CompModel(type: 'TLayerPanel', name: 'LayerPanel1')..props.addAll({'Fit': 'lfExpand'});
    final fundo = CompModel(type: 'TLabel', name: 'Label1')..props.addAll({'Caption': 'X'});
    final selo = CompModel(type: 'TLabel', name: 'Label2')
      ..props.addAll({'Caption': 'Y', 'LayerRight': 10, 'LayerTop': 8, 'LayerAlign': 'laCenter'});
    form.children.add(painel);
    painel.parent = form;
    for (final k in [fundo, selo]) {
      painel.children.add(k);
      k.parent = painel;
    }
    final code = generateFormBase(form);
    expect(code, contains('TLayerPanel()'));
    expect(code, contains('..fit = TLayerFit.lfExpand'));
    expect(code, contains('..layerRight = 10'));
    expect(code, contains('..layerTop = 8'));
    expect(code, contains('..layerAlign = TLayerAlign.laCenter'));
    expect(code, isNot(contains('layerLeft')), reason: 'a -1 não se escreve');
    expect(code, isNot(contains('layerWidth')));
    // Um formulário sem o componente nem as propriedades novas não ganha nada com elas.
    final antigo = newFormModel('Form2');
    final l = CompModel(type: 'TLabel', name: 'Label1')..props.addAll({'Caption': 'X'});
    antigo.children.add(l);
    l.parent = antigo;
    final codigo = generateFormBase(antigo);
    expect(codigo.toLowerCase(), isNot(contains('layer')));
    expect(encodeForm(antigo).toLowerCase(), isNot(contains('layer')));
  });
}
