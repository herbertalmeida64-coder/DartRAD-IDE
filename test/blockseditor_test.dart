// O TBlocksEditor (m4-importador-1-1-42): o editor de blocos com ID estável e versão. O JSON vem de fora e não
// é confiável: lê-se com tetos, e um documento de uma versão mais nova só se lê e guarda-se como veio.
import 'dart:convert';

import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_inputs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TBlocksEditor e) async {
  tester.view.physicalSize = const Size(420, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 420
    ..height = 700;
  f.add(e..setBounds(10, 10, 380, 640));
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

String _doc(List<Map<String, Object?>> blocks) => jsonEncode({'version': 1, 'blocks': blocks});

void main() {
  group('o JSON', () {
    test('lê o documento e a lista simples; IDs em falta, repetidos ou maus reatribuem-se', () {
      final d = radParseBlocks(jsonEncode([
        {'type': 'heading', 'text': 'A'},
        {'id': 'b5', 'type': 'paragraph', 'text': 'B'},
        {'id': 'b5', 'type': 'quote', 'text': 'C'},
        {'id': 'não serve!', 'type': 'paragraph', 'text': 'D'},
        'isto não é um bloco',
      ]));
      expect(d.blocks.map((b) => b['id']), ['b6', 'b5', 'b7', 'b8']);
      expect(d.blocks.map((b) => b['type']), ['heading', 'paragraph', 'quote', 'paragraph']);
      expect(d.newer, isFalse);
      final doc = radParseBlocks(_doc([
        {'id': 'x1', 'type': 'heading', 'text': 'T'},
      ]));
      expect(doc.blocks.single['id'], 'x1', reason: 'um ID que serve fica');
    });

    test('ida e volta sem mudar os IDs nem a ordem', () {
      final antes = <Map<String, Object?>>[
        {'id': 'b2', 'type': 'heading', 'text': 'T'},
        {'id': 'b1', 'type': 'list', 'items': ['um', 'dois']},
        {'id': 'b9', 'type': 'image', 'url': 'https://a.pt/x.png', 'caption': 'L'},
      ];
      final volta = radParseBlocks(radBlocksToJson(antes));
      expect(volta.blocks, antes);
      expect(volta.version, 1);
    });

    test('uma versão mais nova guarda-se como veio e não se lê', () {
      const texto = '{"version": 2, "blocks": [{"id": "z", "type": "novo", "x": 1}], "extra": true}';
      final d = radParseBlocks(texto);
      expect(d.newer, isTrue);
      expect(d.raw, texto);
      expect(d.blocks, isEmpty);
    });

    test('JSON mau, vazio e sem blocos', () {
      expect(radParseBlocks('').blocks, isEmpty);
      expect(radParseBlocks('{não é json').problem, isNotNull);
      expect(radParseBlocks('{"version": 1}').problem, isNotNull);
      expect(radParseBlocks('"texto"').problem, isNotNull);
    });

    test('os tetos: blocos, texto, itens e legenda; só ficam os campos do tipo', () {
      final muitos = [
        for (var i = 0; i < 300; i++) {'type': 'paragraph', 'text': 'x'},
      ];
      expect(radParseBlocks(jsonEncode(muitos)).blocks, hasLength(200));
      expect(radParseBlocks(jsonEncode(muitos), maxBlocks: 5000).blocks, hasLength(300));
      expect(radParseBlocks(jsonEncode(muitos), maxBlocks: 10).blocks, hasLength(10));
      final b = radParseBlocks(jsonEncode([
        {'type': 'paragraph', 'text': 'a' * 30000, 'perigo': '<script>'},
        {'type': 'list', 'items': List.filled(300, 'i' * 2000)},
        {'type': 'image', 'url': 'https://a.pt/${'u' * 3000}', 'caption': 'c' * 900},
      ])).blocks;
      expect((b[0]['text'] as String).length, 20000);
      expect(b[0].containsKey('perigo'), isFalse);
      expect((b[1]['items'] as List).length, 200);
      expect(((b[1]['items'] as List).first as String).length, 1000);
      expect((b[2]['url'] as String).length, 2000);
      expect((b[2]['caption'] as String).length, 500);
    });

    test('um JSON enorme não se descodifica; um objeto num item não vira texto', () {
      final grande = '[${List.filled(300000, '{"type":"paragraph","text":"x"}').join(',')}]';
      expect(grande.length, greaterThan(2000000));
      expect(radParseBlocks(grande).problem, contains('grande'));
      final d = radParseBlocks(jsonEncode([
        {'type': 'list', 'items': [{'a': 'x' * 100000}, 5, true, 'ok']},
      ]));
      expect(d.blocks.single['items'], ['', '5', 'true', 'ok']);
    });

    test('só se aceitam imagens http e https com servidor', () {
      for (final bom in ['https://a.pt/x.png', 'http://a.pt/x.png']) {
        expect(radImageUrlOk(bom), isTrue, reason: bom);
      }
      for (final mau in ['javascript:alert(1)', 'file:///C:/x.png', 'data:image/png;base64,AA', 'https://', '//a.pt/x.png', 'x.png', '']) {
        expect(radImageUrlOk(mau), isFalse, reason: mau);
      }
    });

    test('a validação diz o bloco e o que falha', () {
      final p = radValidateBlocks([
        {'id': 'b1', 'type': 'paragraph', 'text': ''},
        {'id': 'b2', 'type': 'list', 'items': <Object?>[]},
        {'id': 'b3', 'type': 'list', 'items': ['a', '']},
        {'id': 'b4', 'type': 'image', 'url': 'javascript:x', 'caption': ''},
        {'id': 'b5', 'type': 'video'},
        {'id': 'b6', 'type': 'quote', 'text': 'ok'},
      ], allowed: {'paragraph', 'list', 'image', 'video'});
      expect(p, hasLength(6));
      expect(p[0], contains('b1'));
      expect(p.any((x) => x.contains('b5') && x.contains('video')), isTrue);
      expect(p.any((x) => x.contains('b6') && x.contains('AllowedTypes')), isTrue);
      expect(radValidateBlocks([
        {'id': 'b1', 'type': 'heading', 'text': 'T'},
      ]), isEmpty);
    });
  });

  group('o componente', () {
    testWidgets('mostra um cartão por bloco com o formulário do tipo', (tester) async {
      final e = TBlocksEditor()
        ..valueJson = _doc([
          {'id': 'b1', 'type': 'heading', 'text': 'Olá'},
          {'id': 'b2', 'type': 'list', 'items': ['um', 'dois']},
          {'id': 'b3', 'type': 'image', 'url': 'https://a.pt/x.png', 'caption': 'L'},
        ])
        ..showPreview = false;
      await _show(tester, e);
      expect(find.text('Título'), findsOneWidget);
      expect(find.text('Lista'), findsOneWidget);
      expect(find.text('Imagem'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Olá'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'um\ndois'), findsOneWidget);
      expect(e.isValid, isTrue);
    });

    testWidgets('escrever num bloco muda o JSON sem mudar o ID e corre o OnChange', (tester) async {
      var mudou = 0;
      final e = TBlocksEditor()
        ..valueJson = _doc([
          {'id': 'b1', 'type': 'heading', 'text': 'Olá'},
        ])
        ..showPreview = false
        ..onChange = (_) => mudou++;
      await _show(tester, e);
      await tester.enterText(find.widgetWithText(TextField, 'Olá'), 'Adeus');
      await tester.pump();
      expect(e.blocks.single, {'id': 'b1', 'type': 'heading', 'text': 'Adeus'});
      expect(mudou, 1);
    });

    testWidgets('subir, descer e apagar mexem na ordem e guardam os IDs', (tester) async {
      final e = TBlocksEditor()
        ..valueJson = _doc([
          {'id': 'b1', 'type': 'paragraph', 'text': 'um'},
          {'id': 'b2', 'type': 'paragraph', 'text': 'dois'},
          {'id': 'b3', 'type': 'paragraph', 'text': 'três'},
        ])
        ..showPreview = false;
      await _show(tester, e);
      await tester.tap(find.byTooltip('Subir').at(2));
      await tester.pumpAndSettle();
      expect(e.blocks.map((b) => b['id']), ['b1', 'b3', 'b2']);
      await tester.tap(find.byTooltip('Descer').first);
      await tester.pumpAndSettle();
      expect(e.blocks.map((b) => b['id']), ['b3', 'b1', 'b2']);
      await tester.tap(find.byTooltip('Apagar').at(1));
      await tester.pumpAndSettle();
      expect(e.blocks.map((b) => b['id']), ['b3', 'b2']);
    });

    testWidgets('acrescentar usa o ID seguinte, respeita AllowedTypes e MaxBlocks', (tester) async {
      final e = TBlocksEditor()
        ..valueJson = _doc([
          {'id': 'b4', 'type': 'paragraph', 'text': 'um'},
        ])
        ..showPreview = false
        ..maxBlocks = 2;
      e.allowedTypes.assign(['heading', 'image', 'inventado']);
      await _show(tester, e);
      await tester.tap(find.byTooltip('Acrescentar um bloco'));
      await tester.pumpAndSettle();
      expect(find.text('Parágrafo'), findsOneWidget, reason: 'só o cartão: o menu não oferece o que não é permitido');
      expect(find.text('Citação'), findsNothing);
      await tester.tap(find.text('Título').last);
      await tester.pumpAndSettle();
      expect(e.blocks.map((b) => b['id']), ['b4', 'b5']);
      expect(e.blocks.last['type'], 'heading');
      // No teto: o botão fica desligado.
      await tester.tap(find.byTooltip('Acrescentar um bloco'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(e.blocks, hasLength(2));
    });

    testWidgets('ReadOnly e versão mais nova: sem botões nem edição', (tester) async {
      final e = TBlocksEditor()
        ..valueJson = _doc([
          {'id': 'b1', 'type': 'paragraph', 'text': 'x'},
        ])
        ..readOnly = true
        ..showPreview = false;
      await _show(tester, e);
      expect(find.byTooltip('Apagar'), findsNothing);
      expect(find.byTooltip('Acrescentar um bloco'), findsNothing);
      final novo = TBlocksEditor()..valueJson = '{"version": 3, "blocks": []}';
      await _show(tester, novo);
      expect(find.textContaining('versão mais nova'), findsOneWidget);
      expect(novo.valueJson, '{"version": 3, "blocks": []}');
    });

    testWidgets('a pré-visualização não descarrega imagens por omissão: mostra o endereço', (tester) async {
      final e = TBlocksEditor()
        ..valueJson = _doc([
          {'id': 'b1', 'type': 'image', 'url': 'http://127.0.0.1/rastreio.png', 'caption': 'L'},
        ]);
      await _show(tester, e);
      expect(find.byType(RadNetworkImage), findsNothing);
      final rich = tester.widgetList<RichText>(find.byType(RichText)).map((r) => r.text.toPlainText()).join('|');
      expect(rich, contains('[imagem] http://127.0.0.1/rastreio.png (L)'));
    });

    testWidgets('com PreviewImages ligado, a imagem http descarrega-se; o que não é http(s) nunca', (tester) async {
      final e = TBlocksEditor()
        ..previewImages = true
        ..valueJson = _doc([
          {'id': 'b1', 'type': 'image', 'url': 'https://exemplo.pt/a.png', 'caption': ''},
          {'id': 'b2', 'type': 'image', 'url': 'httpx://exemplo.pt/b.png', 'caption': ''},
          {'id': 'b3', 'type': 'image', 'url': 'http://', 'caption': ''},
        ]);
      await _show(tester, e);
      tester.takeException();
      expect(find.byType(RadNetworkImage), findsOneWidget);
    });

    testWidgets('o TBlocksView só descarrega endereços http(s) com servidor', (tester) async {
      tester.view.physicalSize = const Size(420, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final f = TForm()
        ..titleBar = false
        ..width = 420
        ..height = 700;
      f.add(TBlocksView()
        ..setBounds(0, 0, 400, 600)
        ..blocks = [
          {'type': 'image', 'url': 'httpx://a.pt/x.png'},
          {'type': 'image', 'url': 'javascript:alert(1)'},
          {'type': 'image', 'url': 'http:'},
        ]);
      await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
      await tester.pumpAndSettle();
      expect(find.byType(RadNetworkImage), findsNothing);
    });

    testWidgets('a pré-visualização mostra o texto dos blocos', (tester) async {
      final e = TBlocksEditor()
        ..valueJson = _doc([
          {'id': 'b1', 'type': 'quote', 'text': 'Uma citação visível'},
        ]);
      await _show(tester, e);
      final rich = tester.widgetList<RichText>(find.byType(RichText)).map((r) => r.text.toPlainText());
      expect(rich.where((t) => t.contains('Uma citação visível')).length, greaterThanOrEqualTo(1));
    });
  });

  test('o inspetor tem o componente, as propriedades e a ajuda em pt e en', () {
    final m = radMeta['TBlocksEditor']!;
    expect(m.unit, 'inputs');
    expect(
      m.props.map((p) => p.key),
      containsAll(['ValueJson', 'AllowedTypes', 'ReadOnly', 'MaxBlocks', 'ShowPreview', 'PreviewImages']),
    );
    for (final lang in ['pt', 'en']) {
      for (final p in m.props.where((p) => !p.designOnly)) {
        expect(propHelp('TBlocksEditor', p.key, lang: lang), isNotNull, reason: '${p.key} $lang');
      }
      for (final e in m.events) {
        expect(eventHelp('TBlocksEditor', e, lang: lang), isNotNull, reason: '$e $lang');
      }
    }
  });
}
