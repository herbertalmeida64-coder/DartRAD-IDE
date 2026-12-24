// No designer, o TDBListView e o TCarousel ligados a um DataSource mostram os campos que vão
// mostrar ({nome}), em vez do texto genérico; o TCarousel com Items mostra o texto do item.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CompModel _form(List<Map<String, Object?>> children) => CompModel.fromJson({
  'type': 'TForm',
  'name': 'Form1',
  'props': {'Caption': 'Lojas', 'Width': 640, 'Height': 470},
  'children': [
    {
      'type': 'TMemTable',
      'name': 'Lojas',
      'props': {'Left': 560, 'Top': 400},
    },
    {
      'type': 'TDataSource',
      'name': 'FonteLojas',
      'props': {'Left': 600, 'Top': 400, 'DataSet': 'Lojas'},
    },
    ...children,
  ],
});

Future<void> _open(WidgetTester tester, CompModel form) async {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1', style: 'material');
  ctl.loadInMemory(proj, [(root: form, code: initialUserUnit('Form1'))]);
  tester.view.physicalSize = const Size(1440, 900);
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

const _generic = 'items em código ou Lines no inspetor';

void main() {
  testWidgets('TDBListView com DataSource: mostra os campos escolhidos', (tester) async {
    await _open(
      tester,
      _form([
        {
          'type': 'TDBListView',
          'name': 'ListaLojas',
          'props': {
            'Left': 16,
            'Top': 16,
            'Width': 296,
            'Height': 200,
            'DataSource': 'FonteLojas',
            'TitleField': 'nome',
            'SubtitleField': 'morada',
          },
        },
      ]),
    );
    expect(find.text(_generic), findsNothing);
    expect(find.text('{nome}'), findsWidgets);
    expect(find.text('{morada}'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TDBListView com DataSource e sem TitleField: diz de onde vêm os dados', (tester) async {
    await _open(
      tester,
      _form([
        {
          'type': 'TDBListView',
          'name': 'ListaLojas',
          'props': {'Left': 16, 'Top': 16, 'Width': 296, 'Height': 200, 'DataSource': 'FonteLojas'},
        },
      ]),
    );
    expect(find.text(_generic), findsNothing);
    expect(find.text('{TitleField}'), findsWidgets);
    expect(find.text('FonteLojas'), findsAtLeastNWidgets(3));
  });

  testWidgets('TDBListView sem DataSource: o texto genérico de sempre', (tester) async {
    await _open(
      tester,
      _form([
        {
          'type': 'TDBListView',
          'name': 'ListaLojas',
          'props': {'Left': 16, 'Top': 16, 'Width': 296, 'Height': 200},
        },
      ]),
    );
    expect(find.text(_generic), findsWidgets);
  });

  testWidgets('TCarousel com DataSource: mostra os campos da imagem e da legenda', (tester) async {
    await _open(
      tester,
      _form([
        {
          'type': 'TCarousel',
          'name': 'Carousel1',
          'props': {
            'Left': 16,
            'Top': 16,
            'Width': 296,
            'Height': 150,
            'DataSource': 'FonteLojas',
            'ImageField': 'foto',
            'TitleField': 'nome',
          },
        },
      ]),
    );
    expect(find.text('{foto}'), findsOneWidget);
    expect(find.text('{nome}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TCarousel com Items: mostra a legenda ou, sem ela, o texto do primeiro item', (tester) async {
    await _open(
      tester,
      _form([
        {
          'type': 'TCarousel',
          'name': 'Carousel1',
          'props': {
            'Left': 16,
            'Top': 16,
            'Width': 296,
            'Height': 150,
            'Items': ['Promoções', 'Novidades'],
          },
        },
        {
          'type': 'TCarousel',
          'name': 'Carousel2',
          'props': {
            'Left': 16,
            'Top': 200,
            'Width': 296,
            'Height': 150,
            'Items': ['https://exemplo.pt/a.jpg | Verão'],
          },
        },
      ]),
    );
    expect(find.text('Promoções'), findsOneWidget);
    expect(find.text('Verão'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
