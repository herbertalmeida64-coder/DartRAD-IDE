// m4-importador-1-3-31: o TListSection com FormStyle desenha como a CupertinoFormSection (a secção dos
// formulários do iOS): a CupertinoListSection com hasLeading false (os divisores começam a 20, não depois
// do ícone), o cabeçalho e o rodapé em 13 px com a cor secondaryLabel, e a margem zero. No cupertino_ui
// (cupertino_form_row.0, FormCupertinoFormRowExample e App) a secção saía num painel genérico, com o
// cabeçalho em 16 bold, as linhas afastadas 12 px e sem divisores (~60 dos 78 defeitos de cada ecrã em
// fa245501). Sem FormStyle (a omissão) desenha como antes, a CupertinoListSection.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/cupertino.dart' show CupertinoFormSection, CupertinoListSection, CupertinoListTile;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _ecra(Widget child) => MaterialApp(home: Material(child: SingleChildScrollView(child: child)));

const _linhas = ['Airplane Mode', 'Wi-Fi', 'Bluetooth'];

TFlowContainer _seccao({bool? formStyle, bool inset = false}) {
  final s = createRuntime('TListSection') as TFlowContainer;
  s
    ..setProperty('header', 'Connectivity')
    ..setProperty('footer', 'Fim');
  if (formStyle != null) s.setProperty('formStyle', formStyle);
  if (inset) s.setProperty('insetGrouped', true);
  for (final c in _linhas) {
    s.add(TListTile()
      ..style = TListTileStyle.lsCupertino
      ..caption = c);
  }
  return s;
}

/// O que se compara: a caixa do cabeçalho, do rodapé e de cada linha, o tamanho e a cor da letra do
/// cabeçalho, e onde começam os divisores.
Map<String, Object?> _medidas(WidgetTester tester) {
  final titulo = tester.widget<RichText>(find.descendant(of: find.text('Connectivity'), matching: find.byType(RichText)));
  final lista = tester.widget<CupertinoListSection>(find.byType(CupertinoListSection));
  return {
    'cabecalho': tester.getRect(find.text('Connectivity')),
    'rodape': tester.getRect(find.text('Fim')),
    'linhas': [for (final c in _linhas) tester.getRect(find.text(c))],
    'letra': titulo.text.style?.fontSize,
    'cor': titulo.text.style?.color,
    'divisor': lista.dividerMargin + lista.additionalDividerMargin,
  };
}

void main() {
  for (final inset in [false, true]) {
    testWidgets('com FormStyle${inset ? ' e InsetGrouped' : ''} desenha como a CupertinoFormSection', (tester) async {
      await tester.pumpWidget(_ecra(inset
          ? CupertinoFormSection.insetGrouped(
              header: const Text('Connectivity'),
              footer: const Text('Fim'),
              children: [for (final c in _linhas) CupertinoListTile(title: Text(c))],
            )
          : CupertinoFormSection(
              header: const Text('Connectivity'),
              footer: const Text('Fim'),
              children: [for (final c in _linhas) CupertinoListTile(title: Text(c))],
            )));
      final original = _medidas(tester);
      expect(original['letra'], 13, reason: 'o cabeçalho da CupertinoFormSection tem 13 px');

      await tester.pumpWidget(_ecra(Builder(builder: _seccao(formStyle: true, inset: inset).build)));
      await tester.pumpAndSettle();
      expect(_medidas(tester), original);
    });
  }

  testWidgets('sem FormStyle (a omissão) fica como antes: a CupertinoListSection', (tester) async {
    await tester.pumpWidget(_ecra(CupertinoListSection(
      header: const Text('Connectivity'),
      footer: const Text('Fim'),
      children: [for (final c in _linhas) CupertinoListTile(title: Text(c))],
    )));
    final antes = _medidas(tester);
    for (final formStyle in [null, false]) {
      await tester.pumpWidget(_ecra(Builder(builder: _seccao(formStyle: formStyle).build)));
      await tester.pumpAndSettle();
      expect(_medidas(tester), antes, reason: 'FormStyle $formStyle');
    }
  });

  test('o meta tem o FormStyle, desligado por omissão', () {
    expect(metaOf('TListSection').prop('FormStyle')?.def, false);
    expect(metaOf('TListSection').prop('FormStyle')?.type, PType.boolean);
  });
}
