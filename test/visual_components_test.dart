// Componentes visuais da parte E: lista com rótulo e pesquisa, botões segmentados com
// ícones e várias escolhas, abas com ícone, carrossel, gráfico e mapa.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_map.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TForm f, {Size size = const Size(400, 800)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: TFormView(form: f),
    ),
  );
  await tester.pumpAndSettle();
}

TForm _form() => TForm()..titleBar = false;

void main() {
  testWidgets('TComboBox com Label e Searchable: DropdownMenu que filtra', (tester) async {
    final f = _form();
    final combo = f.add(
      TComboBox()
        ..setBounds(10, 10, 300, 60)
        ..label = 'País'
        ..searchable = true,
    );
    combo.items.assign(['Portugal', 'Brasil', 'Angola']);
    var changes = 0;
    combo.onChange = (_) => changes++;
    await _show(tester, f);
    expect(find.byType(DropdownMenu<int>), findsOneWidget);
    expect(find.text('País'), findsWidgets);
    await tester.tap(find.byType(DropdownMenu<int>));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Bra');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Brasil').last);
    await tester.pumpAndSettle();
    expect(combo.itemIndex, 1);
    expect(combo.text, 'Brasil');
    expect(changes, 1);
  });

  testWidgets('TSegmentedButton: ícones e várias escolhas', (tester) async {
    final f = _form();
    final seg = f.add(
      TSegmentedButton()
        ..setBounds(10, 10, 360, 44)
        ..multiSelect = true
        ..icons = [Icons.wb_sunny, null, Icons.nightlight],
    );
    seg.items.assign(['Manhã', 'Tarde', 'Noite']);
    seg.selectedIndexes = {0};
    await _show(tester, f);
    expect(find.byIcon(Icons.nightlight), findsOneWidget);
    await tester.tap(find.text('Noite'));
    await tester.pumpAndSettle();
    expect(seg.selectedIndexes, {0, 2});
    expect(seg.selectedItems, ['Manhã', 'Noite']);
    await tester.tap(find.text('Manhã'));
    await tester.pumpAndSettle();
    expect(seg.selectedItems, ['Noite']);
  });

  testWidgets('TTabSheet com Icon: o ícone aparece no separador', (tester) async {
    final f = _form();
    final pc = f.add(TPageControl()..setBounds(0, 0, 380, 300));
    pc.add(
      TTabSheet()
        ..caption = 'Início'
        ..icon = Icons.home,
    );
    pc.add(TTabSheet()..icon = Icons.settings); // só o ícone
    await _show(tester, f);
    expect(find.byIcon(Icons.home), findsOneWidget);
    expect(find.byIcon(Icons.settings), findsOneWidget);
    expect(find.text('Início'), findsOneWidget);
  });

  testWidgets('TCarousel: Items com legenda, pontos, toque e deslizar', (tester) async {
    final f = _form();
    final car = f.add(TCarousel()..setBounds(0, 0, 380, 220));
    car.items.assign(['https://x.pt/a.jpg | Retiro', 'https://x.pt/b.jpg', '', 'https://x.pt/c.jpg | Natal']);
    expect([for (final i in car.effectiveItems) i.caption], ['Retiro', '', 'Natal']);
    expect(car.effectiveItems[1].imageUrl, 'https://x.pt/b.jpg');
    var taps = 0, changes = 0;
    car.onItemClick = (_) => taps++;
    car.onChange = (_) => changes++;
    await _show(tester, f);
    expect(find.text('Retiro'), findsOneWidget);
    await tester.tap(find.text('Retiro'));
    expect(taps, 1);
    expect(car.selectedItem!.caption, 'Retiro');
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(car.itemIndex, 1);
    expect(changes, 1);
  });

  test('TCarousel e TChart com dados (TDataSource)', () async {
    final t = TMemTable()
      ..jsonData =
          '[{"mes": "Jan", "ofertas": 120, "foto": "https://x.pt/1.jpg"}, '
          '{"mes": "Fev", "ofertas": "95,5", "foto": "https://x.pt/2.jpg"}]';
    await t.open();
    final ds = TDataSource()..dataSet = t;
    final car = TCarousel()
      ..dataSource = ds
      ..imageField = 'foto'
      ..titleField = 'mes';
    expect([for (final i in car.effectiveItems) i.caption], ['Jan', 'Fev']);
    final chart = TChart()
      ..dataSource = ds
      ..labelField = 'mes'
      ..valueField = 'ofertas';
    expect(chart.points, [('Jan', 120.0), ('Fev', 95.5)]);
  });

  test('TChart: Values rótulo=valor (vírgula decimal e só números)', () {
    final c = TChart();
    c.values.assign(['Jan=12', 'Fev = 7,5', '', '3']);
    expect(c.points, [('Jan', 12.0), ('Fev', 7.5), ('', 3.0)]);
  });

  testWidgets('TChart: todos os tipos desenham-se sem erros (com e sem valores)', (tester) async {
    for (final k in TChartKind.values) {
      final f = _form();
      final c = f.add(
        TChart()
          ..setBounds(0, 0, 360, 240)
          ..kind = k
          ..title = 'Ofertas',
      );
      c.values.assign(['Jan=12', 'Fev=-3', 'Mar=20']);
      await _show(tester, f);
      expect(tester.takeException(), isNull, reason: '$k');
      expect(find.text('Ofertas'), findsOneWidget);
      c.values.assign([]);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$k vazio');
    }
  });

  test('TMapView: Markers e marcadores pelos dados', () async {
    final m = TMapView();
    m.markers.assign(['38.7223, -9.1393, Lisboa, centro', 'lixo', '41.15,-8.61']);
    expect(m.effectiveMarkers.length, 2);
    expect(m.effectiveMarkers.first.title, 'Lisboa, centro');
    expect(m.effectiveMarkers.last.latitude, 41.15);
    final t = TMemTable()..jsonData = '[{"lat": 38.5, "lng": "-9.0", "nome": "A"}, {"lat": null, "lng": 1}]';
    await t.open();
    m
      ..dataSource = (TDataSource()..dataSet = t)
      ..latitudeField = 'lat'
      ..longitudeField = 'lng'
      ..titleField = 'nome';
    expect(m.effectiveMarkers.single.title, 'A');
    m.moveTo(40, -8, zoom: 10); // antes de o mapa estar pronto: só guarda
    expect((m.latitude, m.longitude, m.zoom), (40.0, -8.0, 10.0));
  });

  test('código gerado: Icons dos botões segmentados e unidade map', () {
    final form = newFormModel('Form1');
    form.children.addAll([
      CompModel(
        type: 'TSegmentedButton',
        name: 'Seg1',
        props: {
          'Items': ['A', 'B'],
          'Icons': ['light_mode', ''],
        },
      ),
      CompModel(type: 'TMapView', name: 'MapView1'),
    ]);
    for (final c in form.children) {
      c.parent = form;
    }
    final code = generateFormBase(form);
    expect(code, contains('..icons = [Icons.light_mode, null]'));
    expect(code, contains("import '../rad/dartrad_map.dart';"));
    expect(unitsUsedBy(['TMapView']), contains('map'));
  });

  testWidgets('designer: os componentes novos põem-se no formulário sem erros', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
    ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    await tester.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: StudioPage(ctl: ctl),
      ),
    );
    await tester.pumpAndSettle();
    final root = ctl.active!.root;
    var y = 0.0;
    for (final t in ['TCarousel', 'TChart', 'TMapView']) {
      expect(ctl.addComponent(t, root, Offset(8, y += 60)), isNotNull, reason: t);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: t);
    }
    expect(radMeta['TMapView']!.unit, 'map');
  });
}
