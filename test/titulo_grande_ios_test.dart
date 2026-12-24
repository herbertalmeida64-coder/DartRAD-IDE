// m5-ide-1-3-75: a página do iOS (PageStyle = psCupertino) pode ter o título grande da CupertinoNavigationBar.large
// (96 px: 44 da barra e 52 do título), pela propriedade IosLargeTitle do formulário. Sem ela, a barra continua a ter
// 44 px e os formulários já gravados não mudam.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, {required bool large}) async {
  final f = TForm()
    ..caption = 'Definições'
    ..pageStyle = TPageStyle.psCupertino;
  if (large) f.iosLargeTitle = true;
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sem IosLargeTitle a barra do iOS tem 44 px (nada muda)', (tester) async {
    await _show(tester, large: false);
    expect(tester.getSize(find.byType(CupertinoNavigationBar)).height, 44);
  });

  testWidgets('com IosLargeTitle a barra do iOS tem 96 px e o título aparece em grande', (tester) async {
    await _show(tester, large: true);
    expect(tester.getSize(find.byType(CupertinoNavigationBar)).height, 96);
    expect(find.text('Definições'), findsWidgets);
  });

  test('o meta tem o IosLargeTitle (falso por omissão) e a ajuda pt e en; o formulário gravado não o ganha', () {
    final p = metaOf('TForm').props.firstWhere((x) => x.key == 'IosLargeTitle');
    expect(p.def, false);
    expect(propHelp('TForm', 'IosLargeTitle'), contains('96'));
    expect(propHelp('TForm', 'IosLargeTitle', lang: 'en'), contains('96'));
    final c = CompModel(type: 'TForm', name: 'Form1');
    expect(c.toJson()['props'], isNot(contains('IosLargeTitle')));
  });
}
