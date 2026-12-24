// TListView, TBlocksView, TImage (imagens da internet), e as correções da
// conversão de uma app real (TRadioGroup/TSwitch que crescem, importImage sem cópias).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TForm f, {Size size = const Size(400, 800)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

class _Aviso {
  _Aviso(this.titulo, this.mes);
  final String titulo, mes;
}

void main() {
  tearDown(() {
    Application.resolveImageUrl = null;
    Application.imageHeaders = null;
  });

  testWidgets('TListView: itens em código, secções, etiqueta, OnItemClick com o data', (tester) async {
    final f = TForm()..titleBar = false;
    final scroll = f.add(TScrollBox()..align = TAlign.alClient);
    final list = scroll.add(TListView());
    final avisos = [_Aviso('Retiro', 'Dezembro'), _Aviso('Ceia', 'Dezembro'), _Aviso('Natal', 'Janeiro')];
    list.items = [
      for (final a in avisos)
        TListItem(title: a.titulo, subtitle: 'Aviso', icon: Icons.campaign, section: a.mes, badge: a.titulo == 'Ceia' ? 'Novo' : '', data: a),
    ];
    _Aviso? clicked;
    list.onItemClick = (s) => clicked = (s as TListView).selectedItem!.data as _Aviso;
    await _show(tester, f);

    expect(find.text('Dezembro'), findsOneWidget, reason: 'uma secção por mês');
    expect(find.text('Janeiro'), findsOneWidget);
    expect(find.text('Novo'), findsOneWidget);
    expect(find.byIcon(Icons.campaign), findsNWidgets(3));
    expect(find.byIcon(Icons.chevron_right), findsNWidgets(3));
    expect(find.byType(ListView), findsNothing, reason: 'num TScrollBox é uma coluna (quem desliza é o TScrollBox)');

    await tester.tap(find.text('Natal'));
    expect(clicked, same(avisos[2]));
    expect(list.itemIndex, 2);

    list.items = [];
    list.emptyText = 'Sem avisos';
    await tester.pumpAndSettle();
    expect(find.text('Sem avisos'), findsOneWidget);
  });

  testWidgets('TListView com altura fixa desliza; Lines do inspetor como itens fixos', (tester) async {
    final f = TForm()..titleBar = false;
    final list = f.add(TListView()
      ..width = 300
      ..height = 200);
    list.lines.assign(['Bíblia;Leitura diária', 'Devocional']);
    await _show(tester, f);
    expect(find.byType(ListView), findsOneWidget);
    expect(find.text('Leitura diária'), findsOneWidget);
    expect(find.text('Devocional'), findsOneWidget);
  });

  testWidgets('TBlocksView: blocos da API e texto simples, com o tema', (tester) async {
    final semantics = tester.ensureSemantics();
    final f = TForm()..titleBar = false;
    final scroll = f.add(TScrollBox()..align = TAlign.alClient);
    final view = scroll.add(TBlocksView());
    view.blocks = [
      {'type': 'heading', 'text': 'O bom pastor'},
      {'type': 'paragraph', 'text': 'O Senhor é o meu pastor.'},
      {'type': 'quote', 'text': 'Nada me faltará.'},
      {'type': 'list', 'items': ['Ler', 'Orar']},
      {'type': 'futuro', 'text': 'Tipo novo vira parágrafo'},
    ];
    await _show(tester, f);
    expect(find.text('O bom pastor'), findsOneWidget);
    expect(tester.getSemantics(find.text('O bom pastor')), isSemantics(isHeader: true));
    expect(tester.widget<Text>(find.text('Nada me faltará.')).style!.fontStyle, FontStyle.italic);
    expect(find.text('Orar'), findsOneWidget);
    expect(find.text('Tipo novo vira parágrafo'), findsOneWidget);
    final ctx = tester.element(find.text('O Senhor é o meu pastor.'));
    expect(tester.widget<Text>(find.text('O Senhor é o meu pastor.')).style!.fontSize, Theme.of(ctx).textTheme.bodyLarge!.fontSize);
    semantics.dispose();

    expect(TBlocksView.parseText(['# T', 'p', '> q', '- a', '- b']), [
      {'type': 'heading', 'text': 'T'},
      {'type': 'paragraph', 'text': 'p'},
      {'type': 'quote', 'text': 'q'},
      {'type': 'list', 'items': ['a', 'b']},
    ]);
  });

  testWidgets('imagens da internet: resolveImageUrl (URL assinado) e cabeçalhos', (tester) async {
    final asked = <String>[];
    Application.resolveImageUrl = (u) async {
      asked.add(u);
      return '$u?token=assinado';
    };
    Application.imageHeaders = (u) => {'apikey': 'demo'};
    final f = TForm()..titleBar = false;
    f.add(TImage()
      ..picture = 'https://exemplo.test/capa.jpg'
      ..fit = TImageFit.ifCover
      ..borderRadius = 12
      ..width = 200
      ..height = 120);
    await _show(tester, f);
    expect(asked, ['https://exemplo.test/capa.jpg']);
    final img = tester.widget<Image>(find.byType(Image));
    final prov = img.image as NetworkImage;
    expect(prov.url, 'https://exemplo.test/capa.jpg?token=assinado');
    expect(prov.headers, {'apikey': 'demo'});
    expect(img.fit, BoxFit.cover);
    expect(find.byType(ClipRRect), findsOneWidget);

    final g = generateFormBase(CompModel.fromJson({
      'type': 'TForm',
      'name': 'Form1',
      'children': [
        {'type': 'TImage', 'name': 'ImgCapa', 'props': {'Fit': 'ifCover', 'BorderRadius': 12}},
      ],
    }));
    expect(g, contains('..fit = TImageFit.ifCover'));
    expect(g, contains('..borderRadius = 12'));
  });

  testWidgets('TRadioGroup e TSwitch crescem num contentor que flui', (tester) async {
    final f = TForm()..titleBar = false;
    final scroll = f.add(TScrollBox()..align = TAlign.alClient);
    final rg = scroll.add(TRadioGroup()
      ..caption = 'Tema'
      ..height = 40); // pequeno de propósito: com AutoSize não conta
    rg.items.assign(['Sistema', 'Claro', 'Escuro']);
    scroll.add(TSwitch()
      ..caption = 'Mostrar a legenda das imagens dos versículos em todas as partilhas'
      ..wordWrap = true
      ..width = 300);
    await _show(tester, f, size: const Size(320, 800));
    final escuro = tester.getRect(find.text('Escuro'));
    final sistema = tester.getRect(find.text('Sistema'));
    expect(escuro.top, greaterThan(sistema.bottom), reason: 'as 3 opções em linhas, todas visíveis');
    final legenda = tester.getRect(find.textContaining('Mostrar a legenda'));
    expect(legenda.height, greaterThan(30), reason: 'WordWrap: o texto passa a várias linhas');
    expect(legenda.top, greaterThan(escuro.bottom));
  });

  test('importImage reaproveita a mesma imagem em vez de criar _1, _2…', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_img');
    addTearDown(() => tmp.delete(recursive: true));
    final src = File('${tmp.path}/logo.png')..writeAsBytesSync([1, 2, 3, 4]);
    final other = File('${tmp.path}/outra/logo.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync([9, 9]);
    final proj = RadProject(dir: '${tmp.path}/proj', name: 'P', forms: ['Form1'], mainForm: 'Form1');
    Directory(proj.dir).createSync();
    final io = ProjectIO(FlutterTool('flutter'), '');
    expect(io.importImage(proj, src.path), 'assets/images/logo.png');
    expect(io.importImage(proj, src.path), 'assets/images/logo.png', reason: 'mesmo conteúdo: a mesma cópia');
    expect(io.importImage(proj, other.path), 'assets/images/logo_1.png', reason: 'conteúdo diferente: outro nome');
    expect(Directory('${proj.dir}/assets/images').listSync().length, 2);
  });

  testWidgets('linhas: o texto ocupa o que sobra e muda de linha; pílulas encolhem ao conteúdo', (tester) async {
    final f = TForm()..titleBar = false;
    final scroll = f.add(TScrollBox()
      ..align = TAlign.alClient
      ..padding = 0
      ..alignItems = TFlowAlign.faStart);
    final row = scroll.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..autoSize = false // linha com a largura toda
      ..width = 300
      ..padding = 0
      ..gap = 8);
    row.add(TIcon()
      ..icon = Icons.event
      ..width = 24
      ..height = 24);
    row.add(TLabel()
      ..caption = 'Válido até 16 de novembro de 2026, às 19h30, no salão paroquial'
      ..wordWrap = true); // Width do inspetor (60) não conta
    final pill = scroll.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 6
      ..borderRadius = 12
      ..color = const Color(0xFFEEDDFF)
      ..width = 300);
    pill.add(TLabel()..caption = 'Fixado');
    await _show(tester, f, size: const Size(300, 600));

    final label = tester.getRect(find.textContaining('Válido até'));
    expect(label.left, closeTo(24 + 8, 0.5));
    expect(label.right, lessThanOrEqualTo(300.5));
    expect(label.width, greaterThan(200), reason: 'ocupa o que sobra, não os 60 do inspetor');
    expect(label.height, greaterThan(20), reason: 'muda de linha');
    final pillRect = tester.getRect(find.ancestor(of: find.text('Fixado'), matching: find.byType(RadFlow)).first);
    expect(pillRect.width, lessThan(150), reason: 'a pílula encolhe ao texto');
  });

  testWidgets('TEdit no modo escuro; Font.Italic; TWidgetHost mostra o widget do código', (tester) async {
    final f = TForm()..titleBar = false;
    f.add(TEdit()
      ..width = 200
      ..height = 32);
    f.add(TLabel()
      ..caption = 'Oração'
      ..fontItalic = true
      ..top = 40
      ..width = 200);
    final host = f.add(TWidgetHost()
      ..top = 80
      ..width = 200
      ..height = 100);
    host.builder = (context) => const Text('widget do app');
    final dark = radTheme(brightness: Brightness.dark);
    await tester.pumpWidget(MaterialApp(theme: dark, home: TFormView(form: f)));
    await tester.pumpAndSettle();
    final deco = tester.widget<TextField>(find.byType(TextField)).decoration!;
    expect(deco.fillColor, dark.colorScheme.surface);
    expect(tester.widget<Text>(find.text('Oração')).style!.fontStyle, FontStyle.italic);
    expect(find.text('widget do app'), findsOneWidget);
  });

  testWidgets('TImage.bytes (imagem em memória) ganha à Picture; Opacity esmaece', (tester) async {
    // PNG de 1×1 píxel.
    final png = Uint8List.fromList(base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgYGD4DwABBAEAwS2OUAAAAABJRU5ErkJggg=='));
    final f = TForm()..titleBar = false;
    final img = f.add(TImage()
      ..picture = 'https://exemplo.test/nao-usada.jpg'
      ..fit = TImageFit.ifCover
      ..width = 100
      ..height = 100
      ..opacity = 0.7);
    img.bytes = png;
    await _show(tester, f);
    final shown = tester.widget<Image>(find.byType(Image));
    expect(shown.image, isA<MemoryImage>());
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 0.7);

    img.bytes = Uint8List.fromList([1, 2, 3]); // não é uma imagem: não mostra nada, não rebenta
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}