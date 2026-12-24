// m5-ide-1-3-76: o TSwitch tem um estilo iOS (swCupertino: o CupertinoSwitch do Flutter), com a propriedade Style no
// meta e a ajuda pt/en (o conversor continua a pôr o CupertinoSwitch num host de 59 × 39, o tamanho dele no Flutter: m4-importador-1-3-34). Os formulários já
// gravados não mudam (o Style por omissão é swMaterial e não se grava).
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<TForm> _show(WidgetTester tester, TSwitch s) async {
  final f = TForm()..titleBar = false;
  f.add(s
    ..caption = 'Avisos'
    ..width = 200);
  tester.view.physicalSize = const Size(400, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
  await tester.pumpAndSettle();
  return f;
}

void main() {
  testWidgets('por omissão desenha o Switch do Material (nada muda)', (tester) async {
    await _show(tester, TSwitch());
    expect(find.byType(Switch), findsOneWidget);
    expect(find.byType(CupertinoSwitch), findsNothing);
  });

  testWidgets('swCupertino desenha o CupertinoSwitch e o toque liga e desliga', (tester) async {
    final s = TSwitch()..style = TSwitchStyle.swCupertino;
    var cliques = 0;
    s.onClick = (_) => cliques++;
    await _show(tester, s);
    expect(find.byType(CupertinoSwitch), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    expect(s.checked, isTrue);
    expect(cliques, 1);
  });

  test('o meta tem o Style (swMaterial por omissão) e a ajuda pt e en', () {
    final p = metaOf('TSwitch').props.firstWhere((x) => x.key == 'Style');
    expect(p.def, 'swMaterial');
    expect(p.enumType, 'TSwitchStyle');
    expect(radEnumNames['TSwitchStyle'], ['swMaterial', 'swCupertino']);
    expect(propHelp('TSwitch', 'Style'), contains('CupertinoSwitch'));
    expect(propHelp('TSwitch', 'Style', lang: 'en'), contains('CupertinoSwitch'));
  });

  test('um TSwitch gravado antes não ganha o Style', () {
    final c = CompModel(type: 'TSwitch', name: 'Switch1')..props['Checked'] = true;
    expect(c.toJson()['props'], isNot(contains('Style')));
  });
}
