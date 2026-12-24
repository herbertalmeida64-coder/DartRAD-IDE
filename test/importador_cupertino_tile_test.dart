// Fase 2 (variantes literais), DECISÃO B do Líder (10/12): o CupertinoListTile passa a um TListTile
// com o Style lsCupertino (desenhado pelo CupertinoListTile do Flutter) quando os ícones são do
// Material, ou quando o único ícone do Cupertino é o trailing CupertinoIcons.forward, que passa à
// propriedade nova Chevron (o indicador de «abrir» do iOS, que também serve a quem desenha à mão).
// Com um leading do Cupertino fica no host, com nota: os CupertinoIcons nas propriedades de ícone
// são uma peça da 1.1.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

String _screen(String tile) => '''
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class Definicoes extends StatefulWidget {
  const Definicoes({super.key});
  @override
  State<Definicoes> createState() => _DefinicoesState();
}

class _DefinicoesState extends State<Definicoes> {
  double size = 1;
  bool dark = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [
      $tile,
    ]));
  }
}
''';

ImportedScreen _import(String tile) => importFlutterSource(_screen(tile)).screens.single;

List<CompModel> _all(ImportedScreen s, String type) => s.form.descendants.where((c) => c.type == type).toList();

double _fractionDifferent(Uint8List a, Uint8List b, {int threshold = 8}) {
  if (a.length != b.length || a.isEmpty) throw ArgumentError('Dimensões incompatíveis.');
  var n = 0;
  for (var i = 0; i < a.length; i += 4) {
    for (var c = 0; c < 4; c++) {
      if ((a[i + c] - b[i + c]).abs() > threshold) {
        n++;
        break;
      }
    }
  }
  return n / (a.length ~/ 4);
}

final _shot = GlobalKey();

Future<Uint8List> _pixels(WidgetTester tester, Rect rect) async {
  final boundary = _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    } finally {
      image.dispose();
    }
  });
  final width = boundary.size.width.round();
  final out = BytesBuilder();
  for (var y = rect.top.round(); y < rect.bottom.round(); y++) {
    final start = (y * width + rect.left.round()) * 4;
    out.add(bytes!.buffer.asUint8List(bytes.offsetInBytes + start, rect.width.round() * 4));
  }
  return out.toBytes();
}

void _view(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

const _box = Rect.fromLTWH(0, 0, 360, 72);

Future<void> _original(WidgetTester tester, Widget tile) async {
  await tester.pumpWidget(RepaintBoundary(
    key: _shot,
    child: MaterialApp(
      theme: radTheme(),
      home: Material(
        color: Colors.white,
        // (numa coluna, como numa app: com o Align a linha esticava à altura toda)
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [SizedBox(width: _box.width, child: tile)],
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _converted(WidgetTester tester, TListTile tile) async {
  final f = TForm()
    ..titleBar = false
    ..color = Colors.white
    ..width = 800
    ..height = 600;
  f.add(
    TFlowPanel()
      ..alignItems = TFlowAlign.faStretch
      ..padding = 0
      ..gap = 0
      ..setBounds(0, 0, _box.width, 600),
  ).add(tile);
  await tester.pumpWidget(RepaintBoundary(
    key: _shot,
    child: MaterialApp(theme: radTheme(), home: TFormView(form: f)),
  ));
  await tester.pumpAndSettle();
}

void main() {
  group('importador', () {
    test('título e o forward do iOS: TListTile lsCupertino com Chevron e o OnClick', () {
      final s = _import("CupertinoListTile(title: const Text('Sobre'), trailing: const Icon(CupertinoIcons.forward), onTap: () {})");
      expect(s.code, isNot(contains('=> CupertinoListTile(')), reason: 'já não fica num host');
      final t = _all(s, 'TListTile').single;
      expect(t.props['Style'], 'lsCupertino');
      expect(t.props['Chevron'], isTrue);
      expect(t.props['Caption'], 'Sobre');
      expect(t.props.containsKey('TrailingIcon'), isFalse);
      expect(t.events['OnClick'], isNotNull);
    });

    test('subtítulo, um ícone do Material à esquerda e o CupertinoListTileChevron', () {
      final s = _import(
        "const CupertinoListTile(title: Text('Conta'), subtitle: Text('Dados'), leading: Icon(Icons.person), "
        'trailing: CupertinoListTileChevron())',
      );
      final t = _all(s, 'TListTile').single;
      expect(t.props['Subtitle'], 'Dados');
      expect(t.props['Icon'], 'person');
      expect(t.props['Chevron'], isTrue);
    });

    test('um texto à direita calculado vai para o _updateTexts', () {
      final s = _import(r"CupertinoListTile(title: const Text('Letra'), trailing: Text('${(size * 100).toStringAsFixed(0)}%'))");
      final t = _all(s, 'TListTile').single;
      final n = t.name[0].toLowerCase() + t.name.substring(1);
      expect(s.code, contains("$n.trailingText = '\${(size * 100).toStringAsFixed(0)}%';"));
    });

    test('um leading do Cupertino fica no host, com a nota da 1.1; um controlo à direita também fica', () {
      final s = _import("const CupertinoListTile(title: Text('Info'), leading: Icon(CupertinoIcons.info))");
      expect(_all(s, 'TListTile'), isEmpty);
      expect(s.todos.where((t) => t.contains('CupertinoIcons')), isNotEmpty);
      // (uma nota só por linha: o motivo vai na nota do host, não numa segunda; o portão do lote 8 contava
      // duas por cada CupertinoListTile do cupertino_gallery)
      expect(s.todos.where((t) => t.contains('CupertinoListTile')), hasLength(1), reason: s.todos.join('\n'));
      // (e o relatório dos hosts por raiz leva o mesmo motivo, não «sem regra de conversão»: o LOW da Segurança)
      expect(s.hostRoots.map((r) => r.cause), everyElement(contains('CupertinoIcons')));
      // (a forma do cupertino_gallery, que vai pelo host estruturado, cuja nota não levava o motivo: o portão
      // do lote 45 voltou a contar duas notas por linha)
      final g = _import(
        "CupertinoListSection.insetGrouped(children: [CupertinoListTile(title: Text('Title'), subtitle: Text('Subtitle'), "
        "leading: Icon(CupertinoIcons.person), trailing: Icon(CupertinoIcons.forward))])",
      );
      expect(g.todos.where((t) => t.contains('CupertinoListTile')), hasLength(1), reason: g.todos.join('\n'));
      expect(g.todos.where((t) => t.contains('CupertinoIcons')), hasLength(1), reason: g.todos.join('\n'));
      final sw = _import(
        "CupertinoListTile(title: const Text('Escuro'), trailing: CupertinoSwitch(value: dark, onChanged: (v) => setState(() => dark = v)))",
      );
      expect(_all(sw, 'TListTile'), isEmpty);
    });
  });

  group('runtime', () {
    test('o Style (TListTileStyle) e o Chevron estão no meta e na ajuda', () {
      expect(radEnumNames['TListTileStyle'], ['lsMaterial', 'lsCupertino']);
      final keys = metaOf('TListTile').props.map((p) => p.key).toSet();
      expect(keys, containsAll(['Style', 'Chevron']));
      for (final k in ['Style', 'Chevron']) {
        expect(propHelp('TListTile', k), isNotEmpty, reason: k);
        expect(propHelp('TListTile', k, lang: 'en'), isNotEmpty, reason: k);
      }
    });

    testWidgets('Chevron num TListTile do Material: o indicador do iOS à direita', (tester) async {
      _view(tester);
      await _converted(tester, TListTile()
        ..caption = 'Sobre'
        ..chevron = true);
      expect(find.byType(CupertinoListTileChevron), findsOneWidget);
    });

    testWidgets('lsCupertino: tocar corre o OnClick', (tester) async {
      _view(tester);
      var n = 0;
      final t = TListTile()
        ..style = TListTileStyle.lsCupertino
        ..caption = 'Sobre'
        ..chevron = true;
      t.onClick = (_) => n++;
      await _converted(tester, t);
      expect(find.byType(CupertinoListTile), findsOneWidget);
      await tester.tap(find.text('Sobre'));
      await tester.pumpAndSettle();
      expect(n, 1);
    });

    testWidgets('píxeis: o lsCupertino desenha-se como o CupertinoListTile (≤ 0,5 %), e o Material não', (tester) async {
      _view(tester);
      await _original(tester, const CupertinoListTile(
        title: Text('Conta'),
        subtitle: Text('Dados'),
        leading: Icon(Icons.person),
        trailing: CupertinoListTileChevron(),
      ));
      final original = await _pixels(tester, _box);
      TListTile tile(TListTileStyle style) => TListTile()
        ..style = style
        ..caption = 'Conta'
        ..subtitle = 'Dados'
        ..icon = Icons.person
        ..chevron = true;
      await _converted(tester, tile(TListTileStyle.lsCupertino));
      expect(_fractionDifferent(original, await _pixels(tester, _box)), lessThanOrEqualTo(0.005));
      await _converted(tester, tile(TListTileStyle.lsMaterial));
      expect(_fractionDifferent(original, await _pixels(tester, _box)), greaterThan(0.02));
    });
  });
}
