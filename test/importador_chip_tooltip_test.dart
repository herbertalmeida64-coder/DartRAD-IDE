// As regras do Chip e do Tooltip (fila do Líder, 09/12 22:45, item 3; o código do GPT em
// resposta-gpt-0912-2 como base, lido e adaptado ao conversor e ao runtime do DartRAD):
// - Chip(label: Text('…'), avatar: Icon(Icons.x)?, tooltip: '…'?) → TChip ckLabel com as medidas do
//   Flutter, que o runtime desenha com o Chip do Flutter; o resto (onDeleted, texto dinâmico, estilos)
//   fica no TWidgetHost, como antes;
// - Tooltip: a mensagem literal vai para o Hint do filho; uma mensagem dinâmica vai para o código
//   (`filho.hint = …`); o Hint que o filho já tenha não se perde.
// Com um teste visual (o Chip original e o TChip, píxel a píxel na mesma superfície) e um controlo
// negativo (um fundo diferente tem de dar diferença).
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

String _screen(String body) => """
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.ajuda, required this.nome});
  final String ajuda;
  final String nome;

  @override
  Widget build(BuildContext context) {
    return Column(children: [$body]);
  }
}
""";

ImportedScreen _import(String body) => importFlutterSource(_screen(body)).screens.single;

/// A fração de píxeis com um canal RGBA a mais de [threshold]/255 de diferença.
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

/// Os píxeis de [rect] no ecrã inteiro (o RepaintBoundary à volta da app).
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

const _white = Color(0xFFFFFFFF);

/// O Chip do Flutter [chip] encostado em cima à esquerda, num fundo branco, no tema do DartRAD sem
/// densidade nem área de toque dadas (como numa app Flutter sem tema próprio).
Future<Rect> _original(WidgetTester tester, Widget chip) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: _shot,
      child: MaterialApp(
        theme: radTheme().copyWith(
          visualDensity: VisualDensity.standard,
          materialTapTargetSize: MaterialTapTargetSize.padded,
        ),
        home: Material(color: _white, child: Align(alignment: Alignment.topLeft, child: chip)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return tester.getRect(find.byType(Chip));
}

/// O TChip [chip] num TFlowPanel encostado em cima à esquerda, num formulário branco.
Future<void> _converted(WidgetTester tester, TChip chip) async {
  final f = TForm()
    ..titleBar = false
    ..color = _white
    ..width = 800
    ..height = 600;
  f.add(
    TFlowPanel()
      ..alignItems = TFlowAlign.faStart
      ..padding = 0
      ..gap = 0
      ..setBounds(0, 0, 800, 600),
  ).add(chip);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _shot,
      child: MaterialApp(theme: radTheme(), home: TFormView(form: f)),
    ),
  );
  await tester.pumpAndSettle();
}

void _view(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('Chip → TChip ckLabel', () {
    test('o rótulo literal, o avatar e a dica passam; as medidas são as do Flutter', () {
      final s = _import(
        "const Chip(label: Text('Novo')), "
        "Chip(label: const Text('Fixado'), avatar: const Icon(Icons.push_pin), tooltip: 'Fixado no topo')",
      );
      final chips = s.form.descendants.where((c) => c.type == 'TChip').toList();
      expect(chips.map((c) => c.props['Caption']), ['Novo', 'Fixado']);
      expect(chips.map((c) => c.props['Kind']), everyElement('ckLabel'));
      expect(chips.map((c) => c.props['FlutterMetrics']), everyElement(isTrue));
      expect(chips[1].props['Icon'], 'push_pin');
      expect(chips[1].props['Hint'], 'Fixado no topo');
      expect(chips.map((c) => c.props['Enabled']), everyElement(isNull), reason: 'um Chip não se desliga');
      expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), isEmpty);
    });

    test('o que o TChip não mostra fica no TWidgetHost (onDeleted, rótulo dinâmico, estilo)', () {
      final s = _import(
        "Chip(label: const Text('Apagar'), onDeleted: () {}), "
        'Chip(label: Text(nome)), '
        "Chip(label: const Text('Cor'), backgroundColor: Colors.red)",
      );
      expect(s.form.descendants.where((c) => c.type == 'TChip'), isEmpty);
      expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), hasLength(3));
    });

    testWidgets('visual: o TChip desenha o Chip do Flutter, e um fundo diferente nota-se', (tester) async {
      _view(tester);
      final rect = await _original(tester, const Chip(label: Text('Novo')));
      final original = await _pixels(tester, rect);
      // (o controlo negativo: um chip com o mesmo tamanho e outro fundo; um rótulo com as mesmas
      // letras não serve, porque a letra dos testes desenha cada letra como um quadrado)
      final otherRect = await _original(tester, const Chip(label: Text('Novo'), backgroundColor: Colors.amber));
      final other = await _pixels(tester, otherRect);

      await _converted(
        tester,
        TChip()
          ..kind = TChipKind.ckLabel
          ..flutterMetrics = true
          ..caption = 'Novo',
      );
      expect(tester.getRect(find.byType(Chip)), rect, reason: 'o mesmo sítio e o mesmo tamanho');
      final converted = await _pixels(tester, rect);

      expect(_fractionDifferent(original, converted), lessThanOrEqualTo(0.005));
      // (o controlo negativo: a mesma comparação vê o fundo errado)
      expect(otherRect.size, rect.size);
      expect(_fractionDifferent(original, other), greaterThan(0.005));
    });

    testWidgets('sem as medidas do Flutter, a etiqueta continua a do DartRAD', (tester) async {
      _view(tester);
      await _converted(
        tester,
        TChip()
          ..kind = TChipKind.ckLabel
          ..caption = 'Novo',
      );
      expect(find.byType(Chip), findsNothing);
      expect(find.text('Novo'), findsOneWidget);
    });
  });

  group('Tooltip', () {
    test('a mensagem literal vai para o Hint do filho', () {
      final s = _import("Tooltip(message: 'Ajuda', child: const Text('Olá'))");
      final label = s.form.descendants.singleWhere((c) => c.type == 'TLabel');
      expect(label.props['Hint'], 'Ajuda');
    });

    test('a mensagem dinâmica vai para o código do formulário', () {
      final s = _import("Tooltip(message: ajuda, child: const Text('Olá'))");
      final label = s.form.descendants.singleWhere((c) => c.type == 'TLabel');
      expect(label.props['Hint'], isNull);
      expect(s.code, contains('${label.name[0].toLowerCase()}${label.name.substring(1)}.hint = ajuda;'));
    });

    test('uma mensagem anulável leva ?? \'\' no código (o padroes/FormInfoSection do curto do e5e7b4d)', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class InfoSection extends StatelessWidget {
  const InfoSection({super.key, this.tooltipMessage});
  final String? tooltipMessage;

  @override
  Widget build(BuildContext context) {
    return Tooltip(message: tooltipMessage, child: const Text('Olá'));
  }
}
""").screens.single;
      final label = s.form.descendants.singleWhere((c) => c.type == 'TLabel');
      expect(s.code, contains("${label.name[0].toLowerCase()}${label.name.substring(1)}.hint = tooltipMessage ?? '';"));
    });

    // O completo do 653a40d: «sem tipo, fica no host» baixou a cobertura do gallery (a mensagem
    // vinha do GalleryLocalizations, sem tipo) e uma expressão composta deu erros no invoiceninja
    // (`c ? a : b ?? ''` e um `localization.x` sem a promoção do `!` do original). Só um nome
    // simples com tipo vai para o código; o resto atravessa sem a dica, como no master.
    test('uma mensagem sem tipo conhecido atravessa sem a dica (não fica no host)', () {
      final s = _import("Tooltip(message: textoDe(nome), child: const Text('Olá'))");
      expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), isEmpty);
      expect(s.form.descendants.where((c) => c.type == 'TLabel'), hasLength(1));
      expect(s.code, isNot(contains('.hint = ')));
    });

    test('uma mensagem composta (condicional, de outro objeto) atravessa sem a dica', () {
      final s = _import(
        "Tooltip(message: nome.isEmpty ? ajuda : nome, child: const Text('A')), "
        "Tooltip(message: ajuda.trim(), child: const Text('B'))",
      );
      expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), isEmpty);
      expect(s.code, isNot(contains('.hint = ')));
    });

    test('o runtime não usa expressões switch no _flutterChip (projetos com Dart antigo, o photobooth)', () {
      final src = File('lib/runtime/dartrad.dart').readAsStringSync();
      final start = src.indexOf('Widget _flutterChip(');
      final end = src.indexOf(RegExp(r'\r?\n  \}\r?\n'), start);
      expect(start, greaterThan(0));
      expect(src.substring(start, end), isNot(contains('switch (')));
    });

    test('o Hint que o filho já tem não se perde', () {
      final s = _import(
        "Tooltip(message: 'Fora', child: ActionChip(label: const Text('A'), tooltip: 'Dentro', onPressed: () {}))",
      );
      final chip = s.form.descendants.singleWhere((c) => c.type == 'TChip');
      expect(chip.props['Hint'], 'Dentro');
    });

    testWidgets('o Hint mostra-se como o Tooltip do Flutter; sem Hint, nada', (tester) async {
      _view(tester);
      Future<void> open(String hint) async {
        final f = TForm()
          ..titleBar = false
          ..width = 800
          ..height = 600;
        f.add(
          TLabel()
            ..caption = 'Olá'
            ..hint = hint
            ..setBounds(10, 10, 100, 20),
        );
        await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
        await tester.pumpAndSettle();
      }

      await open('Ajuda');
      expect(find.byTooltip('Ajuda'), findsOneWidget);
      await tester.longPress(find.text('Olá'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda'), findsOneWidget);

      // (o controlo negativo: sem Hint não há Tooltip nem texto)
      await open('');
      expect(find.byType(Tooltip), findsNothing);
      await tester.longPress(find.text('Olá'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda'), findsNothing);
    });
  });
}
