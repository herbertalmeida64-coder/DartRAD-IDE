// A compatibilidade do TChart: um gráfico sem as propriedades novas (Series, XAxisKind, YAxis*,
// ReferenceLines, LegendPosition) desenha píxel a píxel o que desenhava antes. As imagens em
// test/goldens/tchart/ saíram do runtime do master 1956cde, antes de existirem as propriedades novas;
// os formulários são .rform (o formato dartrad-form/1) lidos como o designer os lê.
import 'dart:convert';

import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um .rform com um TChart (e o que mais se queira nas props do gráfico).
String _rform(Map<String, Object?> chartProps) => jsonEncode({
  'format': 'dartrad-form/1',
  'form': {
    'type': 'TForm',
    'name': 'Form1',
    'props': {'TitleBar': false, 'Width': 380, 'Height': 260},
    'children': [
      {
        'type': 'TChart',
        'name': 'Chart1',
        'props': {'Left': 10, 'Top': 10, 'Width': 360, 'Height': 240, 'Title': 'Ofertas', ...chartProps},
      },
    ],
  },
});

/// O mesmo caminho do designer: modelo, componente de runtime e propriedades uma a uma.
TForm _build(String rform) {
  final root = decodeForm(rform);
  final form = createRuntime(root.type) as TForm;
  void apply(CompModel m, TComponent rt) {
    rt.name = m.name;
    for (final d in m.meta.props) {
      if (d.designOnly) continue;
      rt.setProperty(d.dart, jsonToRuntime(d, m.props[d.key]));
    }
  }

  apply(root, form);
  for (final k in root.children) {
    final c = createRuntime(k.type);
    apply(k, c);
    form.add(c);
  }
  return form;
}

const _values = ['Jan=12', 'Fev=-3', 'Mar=20', 'Abr=7,5'];

/// Os gráficos de hoje: cada tipo com os Values, e as variações que já existiam.
final Map<String, Map<String, Object?>> _casos = {
  for (final k in TChartKind.values) 'tipo_${k.name}': {'Kind': k.name, 'Values': _values},
  'sem_valores': {'Kind': 'ckBar', 'Values': _values, 'ShowValues': false},
  'cor_teal': {'Kind': 'ckLine', 'Values': _values, 'SeriesColor': 'clTeal'},
  'area_so_positivos': {
    'Kind': 'ckArea',
    'Values': ['A=3', 'B=9', 'C=6'],
  },
  'circular_sem_legenda': {'Kind': 'ckDonut', 'Values': _values, 'ShowLegend': false},
  'vazio': {'Kind': 'ckBar'},
};

const _chavesNovas = [
  'Series',
  'XAxisKind',
  'XAxisFormat',
  'YAxisMin',
  'YAxisMax',
  'YAxisFormat',
  'ReferenceLines',
  'LegendPosition',
];

void main() {
  for (final e in _casos.entries) {
    testWidgets('TChart ${e.key}: desenha igual ao runtime de antes (píxel a píxel)', (tester) async {
      tester.view.physicalSize = const Size(380, 260);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final form = _build(_rform(e.value));
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: radTheme(),
          home: RepaintBoundary(key: key, child: TFormView(form: form)),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(find.byKey(key), matchesGoldenFile('goldens/tchart/${e.key}.png'));
    });
  }

  test('um .rform antigo, lido e gravado de novo, não ganha chaves novas', () {
    for (final e in _casos.entries) {
      final antes = _rform(e.value);
      final depois = encodeForm(decodeForm(antes));
      final props = (jsonDecode(depois)['form']['children'][0]['props'] as Map).keys.toSet();
      expect(props.intersection(_chavesNovas.toSet()), isEmpty, reason: e.key);
      expect(props, (jsonDecode(antes)['form']['children'][0]['props'] as Map).keys.toSet(), reason: e.key);
    }
  });

  test('as propriedades novas existem na meta com os valores por omissão que reproduzem o de hoje', () {
    final m = radMeta['TChart']!;
    for (final k in _chavesNovas) {
      final d = m.prop(k);
      expect(d, isNotNull, reason: k);
      expect(d!.def, anyOf(isEmpty, 'akCategory', 'lpAuto'), reason: k);
    }
  });
}
