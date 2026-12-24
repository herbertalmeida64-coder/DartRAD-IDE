// Revisão de design 2, inspetor e paleta: referências a componentes (PType.component), a
// lista de ícones (PType.icons), o botão do fluxograma nos eventos e a página Data numa
// janela pequena, também em inglês.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CompModel _dataForm() => CompModel.fromJson({
  'type': 'TForm',
  'name': 'Form1',
  'props': {'Caption': 'Dados', 'Width': 480, 'Height': 320},
  'children': [
    {
      'type': 'TMemTable',
      'name': 'Tabela',
      'props': {'Left': 8, 'Top': 8},
    },
    {
      'type': 'TDataSource',
      'name': 'Fonte',
      'props': {'Left': 48, 'Top': 8, 'DataSet': 'Tabela'},
    },
    {
      'type': 'TDBEdit',
      'name': 'EditNome',
      'props': {'Left': 8, 'Top': 60, 'Width': 200, 'Height': 28, 'DataSource': 'Fonte'},
    },
    {
      'type': 'TDBEdit',
      'name': 'EditOrfao',
      'props': {'Left': 8, 'Top': 100, 'Width': 200, 'Height': 28, 'DataSource': 'Apagada'},
    },
    {
      'type': 'TSegmentedButton',
      'name': 'Vista',
      'props': {
        'Left': 8,
        'Top': 140,
        'Width': 240,
        'Height': 36,
        'Items': ['Mapa', 'Lista'],
        'Icons': ['map'],
      },
    },
  ],
});

StudioController _ctl() {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
    (root: _dataForm(), code: initialUserUnit('Form1')),
  ]);
  return ctl;
}

Future<void> _ide(WidgetTester tester, StudioController ctl, {Size size = const Size(1440, 900)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: ideTheme(),
      home: StudioPage(ctl: ctl),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  testWidgets('inspetor: a referência a um componente mostra o tipo, "(nenhum)" e o que já não existe', (tester) async {
    final ctl = _ctl();
    // Alta o bastante para a linha dos ícones do TSegmentedButton (depois das da letra) caber sem rolar.
    await _ide(tester, ctl, size: const Size(1440, 1100));
    final d = ctl.active!;

    ctl.select(d.root.find('EditNome'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fonte').last);
    await tester.pumpAndSettle();
    expect(find.text('(nenhum)'), findsWidgets);
    expect(find.textContaining(': TDataSource'), findsWidgets, reason: 'a lista aberta diz o tipo');
    await tester.tap(find.text('(nenhum)').last);
    await tester.pumpAndSettle();
    expect(d.root.find('EditNome')!.props['DataSource'] ?? '', '');

    // Um nome que ficou a apontar para nada vem assinalado, não em branco.
    ctl.select(d.root.find('EditOrfao'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Apagada já não existe neste formulário.'), findsOneWidget);

    // A lista de ícones mostra-os na linha e abre o editor próprio.
    ctl.select(d.root.find('Vista'));
    await tester.pumpAndSettle();
    expect(find.text('1 ícone'), findsOneWidget);
    expect(find.byIcon(Icons.map), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('inspetor: o botão do fluxograma abre o editor de fluxogramas', (tester) async {
    final ctl = _ctl();
    await _ide(tester, ctl);
    ctl.select(ctl.active!.root.find('EditNome'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eventos'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Desenhar em fluxograma (sem escrever código)').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Fluxograma de EditNome.'), findsOneWidget);
    expect(find.text('Ainda não há ações'), findsOneWidget);
  });

  for (final lang in ['pt', 'en']) {
    testWidgets('janela pequena ($lang): o IDE com a página Data não transborda', (tester) async {
      ideLanguage.value = lang;
      final ctl = _ctl();
      await _ide(tester, ctl, size: const Size(900, 600));
      await tester.tap(find.text('Data'));
      await tester.pumpAndSettle();
      expect(find.byTooltip(RegExp(r'^TMemTable')), findsOneWidget);
      ctl.select(ctl.active!.root.find('Vista'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
