// As camadas (m4-importador-1-1-23): o Stack com Positioned passa ao TLayerPanel do Produto, pela
// assinatura final da PASSAGEM-PRODUTO.md: Alignment (TLayerAlign, laTopLeft), Fit (lfLoose/lfExpand),
// ClipLayers (True = Clip.hardEdge, a omissão); por camada LayerLeft/Top/Right/Bottom/Width/Height (-1 =
// sem valor, a omissão) e LayerAlign (laInherit). Casos reduzidos escritos por nós a partir das formas
// dos 17 Stack dos corpora (wonderous 8, photobooth 6, invoiceninja 3). O que não couber fica host.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _screen(String stack) => importFlutterSource("""
import 'package:flutter/material.dart';

class CamadasPage extends StatelessWidget {
  const CamadasPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(body: $stack);
}
""").screens.single;

CompModel _layers(ImportedScreen s) => s.form.descendants.firstWhere((c) => c.type == 'TLayerPanel');

void main() {
  test('o fundo que enche com camadas Positioned (a forma do photobooth)', () {
    final s = _screen('''Stack(fit: StackFit.expand, children: [
      Image.asset('assets/fundo.jpg'),
      Positioned(left: 50, bottom: 80, child: Image.asset('assets/caixa.png', height: 150)),
      Positioned(right: -50, top: 40, child: Image.asset('assets/circulo.png', height: 150)),
    ])''');
    final l = _layers(s);
    expect(l.props['Fit'], 'lfExpand');
    expect(l.props.containsKey('ClipLayers'), isFalse, reason: 'o hardEdge do Stack é a omissão');
    expect(l.children, hasLength(3));
    final caixa = l.children[1].props, circulo = l.children[2].props;
    expect([caixa['LayerLeft'], caixa['LayerBottom']], [50, 80]);
    expect(caixa.containsKey('LayerTop'), isFalse, reason: 'sem valor: a omissão (-1)');
    expect([circulo['LayerRight'], circulo['LayerTop']], [-50, 40], reason: 'os negativos passam como estão');
    expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), isEmpty);
  });

  test('o PositionedDirectional (a forma do invoiceninja), largura e altura, o Clip.none e o fill', () {
    final s = _screen('''Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
      PositionedDirectional(top: -110, end: -90, child: Container(width: 340, height: 340, color: Colors.white)),
      Positioned(left: 0, top: 0, width: 120, height: 40, child: Text('A')),
      Positioned.fill(child: Text('B')),
      Align(alignment: Alignment.topRight, child: Text('C')),
    ])''');
    final l = _layers(s);
    expect(l.props['ClipLayers'], isFalse);
    expect(l.props['Alignment'], 'laBottomCenter');
    expect(l.props.containsKey('Fit'), isFalse, reason: 'lfLoose é a omissão');
    final a = l.children[0].props, b = l.children[1].props, f = l.children[2].props, c = l.children[3].props;
    expect([a['LayerTop'], a['LayerRight']], [-110, -90], reason: 'o end é a direita (LTR)');
    expect([b['LayerWidth'], b['LayerHeight']], [120, 40]);
    expect([f['LayerLeft'], f['LayerTop'], f['LayerRight'], f['LayerBottom']], [0, 0, 0, 0]);
    expect(c['LayerAlign'], 'laTopRight');
    expect(l.children[3].type, 'TLabel', reason: 'o Align vira a propriedade da camada');
  });

  test('o tamanho escrito do filho e a altura do painel (a revisão)', () {
    final s = _screen('''Stack(children: [
      Positioned(top: 10, left: 0, child: SizedBox(width: 100, height: 50, child: Text('S'))),
      Positioned(top: 0, left: 0, height: 90, child: Text('H')),
    ])''');
    final l = _layers(s);
    expect([l.children[0].props['LayerWidth'], l.children[0].props['LayerHeight']], [100, 50]);
    expect(l.props['Height'], 90, reason: 'o maior top + height das camadas');
  });

  test('camadas cujos filhos convertem com props não nulas não lançam (PORTÃO 8b1321a, causa A)', () {
    // (as props de um filho vinham de um literal inferido como Map<String, Object>: o addAll das
    // Layer* lançava "_Map<String, Object?> is not a subtype of Map<String, Object>"; a forma do
    // result_card do compass_app)
    final s = _screen('''Stack(fit: StackFit.expand, children: [
      Image.network('https://x/y.png', fit: BoxFit.fitHeight),
      Positioned(bottom: 12.0, left: 12.0, right: 12.0, child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text('NOME'), const SizedBox(height: 6), Wrap(spacing: 4.0, children: [Text('a')])],
      )),
      Positioned.fill(child: Material(color: Colors.transparent, child: InkWell(onTap: () {}))),
    ])''');
    final l = _layers(s);
    final coluna = l.children[1].props;
    expect([coluna['LayerLeft'], coluna['LayerRight'], coluna['LayerBottom']], [12, 12, 12]);
    expect(coluna.length, greaterThan(3), reason: 'as props do filho ficam, com as Layer* por cima');
    expect(l.children[2].props['LayerTop'], 0, reason: 'o fill');
    for (final st in [
      '''Stack(children: [
        Positioned(top: 0, left: 0, child: Icon(Icons.home)),
        Positioned(top: 0, right: 0, child: SizedBox(width: 40, height: 40)),
        Positioned(bottom: 0, left: 0, child: ElevatedButton(onPressed: () {}, child: Text('B'))),
        Positioned(bottom: 0, right: 0, child: Card(child: Text('C'))),
        Positioned(top: 8, left: 8, child: Container(color: Colors.red, child: Text('D'))),
        Positioned(top: 8, right: 8, child: Padding(padding: EdgeInsets.all(4), child: Text('E'))),
      ])''',
    ]) {
      expect(() => _screen(st), returnsNormally, reason: st);
    }
  });

  test('o curto do degrau 6: um AnimatedPositioned, e uma camada sem largura com um widget da app, ficam host', () {
    // (o FormAnimatedPositionedDemo do animations e o FormFloat do padroes: "Incorrect use of
    // ParentDataWidget"; o FormTiltedCards do compass: "BoxConstraints forces an infinite width")
    final a = _screen('''Stack(children: [
      AnimatedPositioned(top: 10, left: 10, duration: const Duration(seconds: 1), child: Text('A')),
    ])''');
    expect(a.form.descendants.where((c) => c.type == 'TLayerPanel'), isEmpty);
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class Cartao extends StatelessWidget {
  const Cartao({super.key, required this.largura});
  final double largura;

  @override
  Widget build(BuildContext context) => SizedBox(width: largura, height: 100, child: const Card());
}

class CartasPage extends StatelessWidget {
  const CartasPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(body: Stack(children: [
    Positioned(left: 0, child: Cartao(largura: 200)),
    Positioned(right: 0, child: Cartao(largura: 180)),
  ]));
}
""").screens.singleWhere((x) => x.className == 'CartasPage');
    expect(s.form.descendants.where((c) => c.type == 'TLayerPanel'), isEmpty);
    // (com a largura escrita na camada, ou as duas arestas, converte-se)
    final b = _screen("Stack(children: [Positioned(left: 0, right: 0, child: Text('B'))])");
    expect(b.form.descendants.where((c) => c.type == 'TLayerPanel'), hasLength(1));
  });

  test('o que não cabe fica host: um valor calculado, o Positioned.fromRect, um alinhamento sem nome', () {
    for (final st in [
      "Stack(children: [Positioned(top: MediaQuery.of(context).size.height * 0.2, child: Text('X'))])",
      "Stack(children: [Positioned.fromRect(rect: Rect.zero, child: Text('Y'))])",
      "Stack(alignment: Alignment(0.2, 0.4), children: [Positioned(top: 0, child: Text('W'))])",
      // (a revisão) só o -1 exato é o "sem valor" do TLayerPanel
      "Stack(children: [Positioned(left: -1, child: Text('U'))])",
    ]) {
      final s = _screen(st);
      expect(s.form.descendants.where((c) => c.type == 'TLayerPanel'), isEmpty, reason: st);
      expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), isNotEmpty, reason: st);
    }
  });
}
