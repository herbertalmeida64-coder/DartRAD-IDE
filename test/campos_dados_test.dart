// m5-ide-1-3-54. Controlos associados ao registo atual, sem pacotes.
import 'dart:convert';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart' show createRuntime;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_dbcontrols.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a imagem mostra o BLOB e limpa o registo vazio ou desligado', (tester) async {
    final png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAYAAAD0In+KAAAADklEQVR4nGNQSFjwH4QBEEMEP50vWE4AAAAASUVORK5CYII=');
    final table = TMemTable()..setRows([{'foto': png}, {'foto': null}, {'foto': png.toList()}]);
    final source = TDataSource()..dataSet = table;
    final image = createRuntime('TDBImage') as TDBImage;
    image.dataSource = source;
    image.dataField = 'foto';
    await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: image.build))));
    expect((tester.widget<Image>(find.byType(Image)).image as MemoryImage).bytes, png);
    table.next();
    await tester.pumpAndSettle();
    expect(image.bytes, isNull);
    expect(find.byType(Image), findsNothing);
    table.next();
    expect(image.bytes, orderedEquals(png));
    image.dataSource = null;
    expect(image.bytes, isNull);
    expect(table.state, TDataSetState.dsBrowse);
  });

  testWidgets('o grupo grava o valor antes de OnClick e acompanha o cancelamento', (tester) async {
    final table = TMemTable()..setRows([{'estado': 1}, {'estado': 9}]);
    final source = TDataSource()..dataSet = table;
    final control = createRuntime('TDBRadioGroup') as TDBRadioGroup;
    control.dataField = 'estado';
    control.dataSource = source;
    control.items.assign(['Aberto', 'Fechado']);
    control.values.assign(['1', '2']);
    expect(control.itemIndex, 0);
    expect(table.state, TDataSetState.dsBrowse);
    Object? seen;
    control.onClick = (_) => seen = table['estado'];
    await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: control.build))));
    await tester.tap(find.text('Fechado'));
    await tester.pumpAndSettle();
    expect(seen, 2);
    expect(table['estado'], isA<int>());
    expect(table.state, TDataSetState.dsEdit);
    table.cancel();
    expect(control.itemIndex, 0);
    table.next();
    expect(control.itemIndex, -1);
    expect(table.state, TDataSetState.dsBrowse);
  });

  test('a data escreve ISO ou DateTime e segue navegação, edição e limpeza', () {
    final table = TMemTable()..setRows([{'dia': '2026-03-01'}, {'dia': DateTime(2026, 10, 4)}]);
    final source = TDataSource()..dataSet = table;
    final control = createRuntime('TDBDateEdit') as TDBDateEdit;
    control.dataSource = source;
    control.dataField = 'dia';
    expect(control.date, DateTime(2026, 3, 1));
    expect(table.state, TDataSetState.dsBrowse);
    control.date = DateTime(2026, 3, 7);
    expect(table['dia'], '2026-03-07');
    table.post();
    table.next();
    expect(control.dateText, '2026-10-04');
    control.date = DateTime(2026, 10, 5);
    expect(table['dia'], DateTime(2026, 10, 5));
    control.date = null;
    expect(table['dia'], isNull);
    table.cancel();
    expect(control.date, DateTime(2026, 10, 4));
    source.dataSet = null;
    expect(control.date, isNull);
  });

  test('mudar a origem desliga a anterior e descartar não deixa ouvintes', () {
    final first = TMemTable()..setRows([{'estado': 'Aberto'}]);
    final second = TMemTable()..setRows([{'estado': 'Fechado'}]);
    final source = TDataSource()..dataSet = first;
    final control = TDBRadioGroup()
      ..items.assign(['Aberto', 'Fechado'])
      ..dataField = 'estado'
      ..dataSource = source;
    expect(control.itemIndex, 0);
    source.dataSet = second;
    expect(control.itemIndex, 1);
    control.itemIndex = 0;
    expect(first.state, TDataSetState.dsBrowse);
    expect(second['estado'], 'Aberto');
    control.dispose();
    expect(control.dataSource, isNull);
    second.cancel();
  });

  test('a paleta e o gerador ligam os três controlos da unidade dbcontrols', () {
    final form = newFormModel('Form1');
    form.children.add(CompModel(type: 'TDataSource', name: 'Source1')..parent = form);
    for (final type in ['TDBImage', 'TDBRadioGroup', 'TDBDateEdit']) {
      final meta = metaOf(type);
      expect(meta.page, 'Data');
      expect(meta.unit, 'dbcontrols');
      expect(createRuntime(type).className, type);
      form.children.add(CompModel(type: type, name: '${meta.baseName}1')
        ..parent = form
        ..props.addAll({'DataSource': 'Source1', 'DataField': 'campo'}));
    }
    final bytes = encodeForm(form);
    final model = decodeForm(bytes);
    expect(encodeForm(model), bytes);
    final code = generateFormBase(model);
    expect('.dataSource = source1'.allMatches(code), hasLength(3));
    expect("..dataField = 'campo'".allMatches(code), hasLength(3));
  });
}
