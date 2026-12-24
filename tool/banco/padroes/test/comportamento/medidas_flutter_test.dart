// Testes de COMPORTAMENTO dos formulários importados de lib/screens/medidas_flutter.dart (as
// medidas dos botões e dos campos do Flutter). Correm no portão (tool/portao.dart), na cópia da
// fixture, depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem,
// por isso não entram na análise nem na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado a 400 px e compara onde começa cada
// texto (esquerda e cimo). Foram escritos antes de o importador ligar o FlutterMetrics e o
// LabelText, e falhavam: os textos dos botões ficavam mais acima e mais à esquerda, e o rótulo
// do campo noutro sítio.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_extended_fab.dart';
import 'package:padroes/forms/form_helper_field.dart';
import 'package:padroes/forms/form_metrics_buttons.dart';
import 'package:padroes/forms/form_metrics_fields.dart';
import 'package:padroes/forms/form_segments_counter.dart';
import 'package:padroes/forms/form_tonal_buttons.dart';
import 'package:padroes/forms/form_wide_field.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/medidas_flutter.dart';

Widget _form(TForm form) => Material(child: form.widget());

/// Abre [home] num ecrã de 400×800 e devolve, para cada texto, onde começa (esquerda, cimo).
Future<Map<String, Offset>> _measure(WidgetTester tester, Widget home, List<String> texts) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final out = <String, Offset>{for (final t in texts) t: tester.getTopLeft(find.text(t).first)};
  await tester.pumpWidget(const SizedBox());
  return out;
}

void _same(Map<String, Offset> form, Map<String, Offset> original) {
  for (final t in original.keys) {
    expect(form[t]!.dx, closeTo(original[t]!.dx, 1), reason: '"$t" à esquerda: ${form[t]} contra ${original[t]}');
    expect(form[t]!.dy, closeTo(original[t]!.dy, 1), reason: '"$t" em cima: ${form[t]} contra ${original[t]}');
  }
}

void main() {
  testWidgets('1. os botões do Material têm as margens e a altura do Flutter', (tester) async {
    const texts = ['Texto', 'Cheio', 'Elevado', 'Contorno', 'Fim dos botões'];
    final original = await _measure(tester, const MetricsButtonsScreen(), texts);
    // (no original: o texto do TextButton a 16 + 12, o dos outros a 16 + 24; 48 por botão)
    expect(original['Texto']!.dx, 28);
    expect(original['Cheio']!.dx, 40);
    expect(original['Fim dos botões']!.dy, 16 + 4 * 48);
    _same(await _measure(tester, _form(TFormMetricsButtons()), texts), original);
  });

  testWidgets('2. o labelText fica no rótulo do campo, com a altura do Flutter', (tester) async {
    const texts = ['Nome', 'Procurar', 'Fim dos campos'];
    final original = await _measure(tester, const MetricsFieldsScreen(), texts);
    _same(await _measure(tester, _form(TFormMetricsFields()), texts), original);
  });

  testWidgets('3. os botões tonais: o texto, o ícone e a cor do original', (tester) async {
    Future<List<Object?>> run(Widget home) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      Color? fill(String t) {
        final m = find.ancestor(of: find.text(t), matching: find.byType(Material)).first;
        return tester.widget<Material>(m).color;
      }

      final out = <Object?>[
        find.text('Ler a política completa').evaluate().length,
        find.byIcon(Icons.open_in_new).evaluate().length,
        fill('Ler a política completa')?.toARGB32(),
        fill('Mais tarde')?.toARGB32(),
      ];
      await tester.pumpWidget(const SizedBox());
      return out;
    }

    final original = await run(const TonalButtonsScreen());
    expect(original.sublist(0, 2), [1, 1]);
    expect(await run(_form(TFormTonalButtons())), original);
  });

  testWidgets('4. o segmentado e o campo com contador têm a altura do Flutter', (tester) async {
    const texts = ['Claro', 'Depois dos segmentos', 'Mensagem', 'Depois do campo'];
    final original = await _measure(tester, const SegmentsCounterScreen(), texts);
    final form = await _measure(tester, _form(TFormSegmentsCounter()), texts);
    for (final t in texts) {
      expect(form[t]!.dy, closeTo(original[t]!.dy, 1), reason: '"$t" em cima: ${form[t]} contra ${original[t]}');
    }
  });

  testWidgets('5. o texto de ajuda com interpolação aparece, com a altura do Flutter', (tester) async {
    const texts = ['Nova senha', 'Mínimo 8 caracteres', 'Depois do campo'];
    final original = await _measure(tester, const HelperFieldScreen(), texts);
    final form = await _measure(tester, _form(TFormHelperField()), texts);
    for (final t in texts) {
      expect(form[t]!.dy, closeTo(original[t]!.dy, 1), reason: '"$t" em cima: ${form[t]} contra ${original[t]}');
    }
  });

  testWidgets('6. um campo numa coluna que não estica ocupa a largura toda, a 1280 px', (tester) async {
    Future<List<double>> widths(Widget home) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      final out = [
        for (final t in ['Nova senha', 'Repita a senha'])
          tester.getSize(find.ancestor(of: find.text(t), matching: find.byType(TextField))).width,
      ];
      await tester.pumpWidget(const SizedBox());
      return out;
    }

    final original = await widths(const WideFieldScreen());
    expect(original, everyElement(closeTo(1280 - 32, 1)));
    final form = await widths(_form(TFormWideField()));
    for (var i = 0; i < 2; i++) {
      expect(form[i], closeTo(original[i], 1), reason: 'largura do campo ${i + 1}: $form contra $original');
    }
  });

  testWidgets('7. o FloatingActionButton.extended tem 56 de altura', (tester) async {
    Future<double> height(Widget home) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      final box = find.ancestor(
        of: find.text('Nova conta'),
        matching: find.byWidgetPredicate((w) => w is FloatingActionButton || w is ButtonStyleButton),
      );
      final h = tester.getSize(box.first).height;
      await tester.pumpWidget(const SizedBox());
      return h;
    }

    final original = await height(const ExtendedFabScreen());
    expect(original, 56);
    expect(await height(_form(TFormExtendedFab())), closeTo(original, 1));
  });

  testWidgets('8. o botão flutuante tem o sítio, o tamanho e o ícone de 24 do original', (tester) async {
    // (escrito antes do bsFab, e falhava: o TButton cheio tinha 80 ou 176 de largura e o ícone 18)
    Future<(Rect, Size)> measure(Widget home) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      final box = find.ancestor(
        of: find.text('Nova conta'),
        matching: find.byWidgetPredicate((w) => w is FloatingActionButton || w is ButtonStyleButton),
      );
      final out = (tester.getRect(box.first), tester.getSize(find.byIcon(Icons.add).first));
      await tester.pumpWidget(const SizedBox());
      return out;
    }

    final original = await measure(const ExtendedFabScreen());
    final form = await measure(_form(TFormExtendedFab()));
    expect(form.$2, original.$2, reason: 'o ícone');
    expect(form.$1.right, closeTo(original.$1.right, 1), reason: 'direita: ${form.$1} contra ${original.$1}');
    expect(form.$1.bottom, closeTo(original.$1.bottom, 1), reason: 'baixo: ${form.$1} contra ${original.$1}');
    expect(form.$1.width, closeTo(original.$1.width, 2), reason: 'largura: ${form.$1} contra ${original.$1}');
  });
}
