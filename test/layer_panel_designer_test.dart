// TLayerPanel no designer (m4-importador-1-1-23): as regras da PASSAGEM-PRODUTO.md, que a Interface
// também usa. Arrastar muda a propriedade da aresta a que a camada está presa (nada salta); uma camada sem
// posição passa a ter a posição e o tamanho medidos; redimensionar muda a aresta puxada ou o tamanho;
// entrar num painel de camadas dá-lhe Layer*; sair dá-lhe outra vez o Left/Top/Width/Height.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/layer_geometry.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _painel = (width: 300.0, height: 200.0);

/// As Layer* de uma camada, com as que não se dão a -1.
Map<String, Object?> _camada({num l = -1, num t = -1, num r = -1, num b = -1, num w = -1, num h = -1}) => {
  'LayerLeft': l,
  'LayerTop': t,
  'LayerRight': r,
  'LayerBottom': b,
  'LayerWidth': w,
  'LayerHeight': h,
};

void main() {
  group('arrastar', () {
    test('presa à esquerda e em cima: muda o LayerLeft e o LayerTop', () {
      final m = layerGeometry(_camada(l: 10, t: 20, w: 50, h: 30), (left: 30, top: 60, width: 50, height: 30), _painel);
      expect(m, {'LayerLeft': 30, 'LayerTop': 60});
    });

    test('presa só à direita (o right: 10 sem largura): muda o LayerRight, não salta', () {
      // Desenhada em 266..290 (24 de largura); vai para 246..270.
      final m = layerGeometry(_camada(r: 10, t: 5), (left: 246, top: 5, width: 24, height: 24), _painel);
      expect(m, {'LayerRight': 30, 'LayerTop': 5});
    });

    test('presa em baixo e à direita: mudam o LayerRight e o LayerBottom', () {
      final m = layerGeometry(_camada(r: 8, b: 8, w: 40, h: 40), (left: 200, top: 100, width: 40, height: 40), _painel);
      expect(m, {'LayerRight': 60, 'LayerBottom': 60});
    });

    test('presa dos dois lados: mudam os dois e a largura fica (um negativo vale: sai pela aresta)', () {
      final m = layerGeometry(_camada(l: 0, r: 0, t: 0, h: 50), (left: 16, top: 0, width: 300, height: 50), _painel);
      expect(m, {'LayerLeft': 16, 'LayerRight': -16, 'LayerTop': 0});
    });

    test('um arrasto que daria exatamente -1 (sem valor) fica a 0', () {
      final m = layerGeometry(_camada(l: 10, t: 10, w: 20, h: 20), (left: -1, top: 10, width: 20, height: 20), _painel);
      expect(m['LayerLeft'], 0);
    });

    test('sem posição: fica posicionada onde se larga, com o tamanho medido', () {
      final m = layerGeometry(_camada(), (left: 40, top: 32, width: 24, height: 24), _painel);
      expect(m, {'LayerLeft': 40, 'LayerTop': 32, 'LayerWidth': 24, 'LayerHeight': 24});
    });

    test('as Layer* que faltam no modelo contam como -1', () {
      final m = layerGeometry(const {}, (left: 40, top: 32, width: 24, height: 24), _painel);
      expect(m, {'LayerLeft': 40, 'LayerTop': 32, 'LayerWidth': 24, 'LayerHeight': 24});
    });

    test('posicionada só na vertical: na horizontal passa a presa à esquerda, onde estava desenhada', () {
      final m = layerGeometry(_camada(t: 10), (left: 138, top: 10, width: 24, height: 24), _painel);
      expect(m, {'LayerLeft': 138, 'LayerTop': 10});
    });
  });

  group('redimensionar', () {
    test('puxar a aresta da direita de uma camada presa à esquerda com largura: muda a largura', () {
      final m = layerGeometry(_camada(l: 10, t: 10, w: 50, h: 30), (left: 10, top: 10, width: 80, height: 30), _painel,
          edgeX: 1);
      expect(m, {'LayerWidth': 80});
    });

    test('puxar a aresta da esquerda de uma camada presa só à direita: muda a largura, a direita fica', () {
      final m = layerGeometry(_camada(r: 10, t: 5), (left: 236, top: 5, width: 54, height: 24), _painel, edgeX: -1);
      expect(m, {'LayerWidth': 54});
    });

    test('puxar a aresta da esquerda de uma camada presa à esquerda com largura: a direita não se mexe', () {
      final m = layerGeometry(_camada(l: 10, t: 10, w: 50, h: 30), (left: 0, top: 10, width: 60, height: 30), _painel,
          edgeX: -1);
      expect(m, {'LayerLeft': 0, 'LayerWidth': 60});
    });

    test('puxar a aresta de baixo de uma camada presa em cima e em baixo: muda o LayerBottom', () {
      final m = layerGeometry(_camada(l: 0, t: 0, r: 0, b: 0), (left: 0, top: 0, width: 300, height: 150), _painel,
          edgeY: 1);
      expect(m, {'LayerBottom': 50});
    });
  });

  group('entrar e sair de um TLayerPanel', () {
    late StudioController ctl;
    late CompModel painel, form;
    setUp(() {
      ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      form = newFormModel('Form1');
      painel = CompModel(type: 'TLayerPanel', name: 'LayerPanel1')
        ..props.addAll({'Left': 0, 'Top': 0, 'Width': 300, 'Height': 200});
      form.children.add(painel);
      painel.parent = form;
      ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
        (root: form, code: initialUserUnit('Form1')),
      ]);
    });

    test('um componente da paleta largado num painel de camadas fica posicionado onde se largou', () {
      final m = ctl.addComponent('TButton', painel, const Offset(40, 24))!;
      expect(m.parent, same(painel));
      expect(m.props['LayerLeft'], 40);
      expect(m.props['LayerTop'], 24);
      expect(m.props['LayerWidth'], m.numProp('Width'));
      expect(m.props['LayerHeight'], m.numProp('Height'));
    });

    test('trazido de fora: as Layer* pelo ponto onde se larga e pelo tamanho; ao sair, o Left/Top/Width/Height', () {
      final b = ctl.addComponent('TButton', form, const Offset(8, 300))!;
      ctl.reparent({b: const Offset(16, 40)}, painel);
      expect(b.parent, same(painel));
      expect([b.props['LayerLeft'], b.props['LayerTop']], [16, 40]);
      expect(b.props['LayerWidth'], b.numProp('Width'));
      ctl.reparent({b: const Offset(24, 320)}, form, sizes: {b: const Size(120, 48)});
      expect(b.parent, same(form));
      expect([b.props['Left'], b.props['Top'], b.props['Width'], b.props['Height']], [24, 320, 120, 48]);
      expect(b.props.keys.where((k) => k.startsWith('Layer')), isEmpty, reason: 'fora do painel não se gravam');
    });

    testWidgets('no designer, arrastar com o rato uma camada presa só à direita muda o LayerRight, sem saltar',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final selo = CompModel(type: 'TIcon', name: 'Icon1')..props.addAll({'LayerRight': 10, 'LayerTop': 8});
      painel.children.add(selo);
      selo.parent = painel;
      ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
        (root: form, code: initialUserUnit('Form1')),
      ]);
      await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
      await tester.pumpAndSettle();
      final runtime = ctl.active!.mirror[selo]! as TControl;
      final layers = ctl.active!.mirror[painel]! as TLayerPanel;
      final antes = layers.layerRectOf(runtime)!;
      expect(antes.right, 300 - 10, reason: 'desenhada presa à direita');
      final g = await tester.startGesture(tester.getCenter(find.byKey(ObjectKey(runtime))));
      await tester.pump();
      await g.moveBy(const Offset(-20, 0));
      await g.moveBy(const Offset(-20, 0));
      await g.up();
      await tester.pumpAndSettle();
      expect(selo.props.containsKey('LayerLeft'), isFalse, reason: 'continua presa à direita');
      final r = selo.props['LayerRight']! as num;
      expect(r, greaterThan(10));
      final depois = layers.layerRectOf(runtime)!;
      expect(depois.right, 300 - r, reason: 'onde se largou');
      expect(depois.width, antes.width, reason: 'o tamanho não muda');
    });

    test('de um painel de camadas para outro: as Layer* velhas saem, e o tamanho é o medido', () {
      final outro = CompModel(type: 'TLayerPanel', name: 'LayerPanel2')
        ..props.addAll({'Left': 0, 'Top': 220, 'Width': 300, 'Height': 200});
      form.children.add(outro);
      outro.parent = form;
      ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
        (root: form, code: initialUserUnit('Form1')),
      ]);
      final b = ctl.addComponent('TButton', painel, const Offset(40, 24))!;
      b.props
        ..remove('LayerLeft')
        ..remove('LayerWidth')
        ..['LayerRight'] = 10
        ..['LayerAlign'] = 'laCenter';
      ctl.reparent({b: const Offset(16, 8)}, outro, sizes: {b: const Size(64, 40)});
      expect(b.parent, same(outro));
      expect(b.props['LayerRight'], isNull, reason: 'a aresta do painel de antes não fica');
      expect(b.props['LayerAlign'], isNull);
      expect([b.props['LayerLeft'], b.props['LayerTop'], b.props['LayerWidth'], b.props['LayerHeight']],
          [16, 8, 64, 40]);
    });

    for (final animado in [false, true]) {
      testWidgets('um fundo da internet no painel (${animado ? 'com' : 'sem'} AnimationDuration): espaço reservado '
          'e as camadas no mesmo sítio', (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final camada = CompModel(type: 'TPanel', name: 'Panel1')
          ..props.addAll({'LayerLeft': 10, 'LayerTop': 20, 'LayerWidth': 50, 'LayerHeight': 30});
        painel.children.add(camada);
        camada.parent = painel;
        if (animado) painel.props['AnimationDuration'] = 200;
        Future<Rect> mede(String fundo) async {
          painel.props['BackgroundPicture'] = fundo;
          ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
            (root: form, code: initialUserUnit('Form1')),
          ]);
          await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(key: UniqueKey(), ctl: ctl)));
          await tester.pumpAndSettle();
          final layers = ctl.active!.mirror[painel]! as TLayerPanel;
          return layers.layerRectOf(ctl.active!.mirror[camada]! as TControl)!;
        }

        final sem = await mede('');
        final com = await mede('https://espiao.example/fundo.png');
        expect(find.text('https://espiao.example/fundo.png'), findsOneWidget, reason: 'o espaço reservado');
        expect(tester.takeException(), isNull);
        expect(com, sem, reason: 'o fundo não mexe nas camadas');
        expect(com, const Rect.fromLTWH(10, 20, 50, 30));
      });
    }

    test('setLayerBounds aplica as regras ao modelo e ao runtime', () {
      final b = ctl.addComponent('TButton', painel, const Offset(40, 24))!;
      b.props
        ..remove('LayerLeft')
        ..remove('LayerWidth')
        ..['LayerRight'] = 10;
      ctl.setLayerBounds(b, (left: 200, top: 24, width: 90, height: b.numProp('Height')), _painel);
      expect(b.props['LayerRight'], 10, reason: 'sem mudar de sítio, nada muda');
      ctl.setLayerBounds(b, (left: 180, top: 24, width: 90, height: b.numProp('Height')), _painel);
      expect(b.props['LayerRight'], 30);
      expect(b.props.containsKey('LayerLeft'), isFalse, reason: 'a aresta a -1 continua a -1');
    });
  });
}
