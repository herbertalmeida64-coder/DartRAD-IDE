import 'package:dartrad_studio/core/codegen.dart' show generateFormBase;
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart' show fieldName;
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart' show RadApp, TIconButton, TPopupMenu, radTheme;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('o botão de 24 px do histórico mantém o ícone de 14 px e abre o menu ao toque',
      (tester) => _compararBotao(tester, paddingZero: true));
  testWidgets('o botão compacto sem padding explícito conserva a área de ícone do Flutter',
      (tester) => _compararBotao(tester, paddingZero: false));
}

Widget _menuOriginal(BuildContext context, {required bool paddingZero, required VoidCallback aoEscolher}) {
  final icone = Icon(Icons.more_vert_outlined, color: Theme.of(context).colorScheme.outline, size: 14);
  List<PopupMenuEntry<String>> itens(BuildContext _) =>
      [PopupMenuItem(value: 'pause', onTap: aoEscolher, child: const Text('删除记录'))];
  if (paddingZero) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero, tooltip: '功能菜单', position: PopupMenuPosition.under,
      icon: icone, itemBuilder: itens,
    );
  }
  return PopupMenuButton<String>(
    tooltip: '功能菜单', position: PopupMenuPosition.under, icon: icone, itemBuilder: itens,
  );
}

Future<void> _compararBotao(WidgetTester tester, {required bool paddingZero}) async {
  final ecra = importFlutterSource('''
import 'package:flutter/material.dart';
class Historico extends StatelessWidget {
  void remover() {}
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: SizedBox(
    width: 24, height: 24,
    child: PopupMenuButton<String>(
      ${paddingZero ? 'padding: EdgeInsets.zero,' : ''} tooltip: '功能菜单', position: PopupMenuPosition.under,
      icon: Icon(Icons.more_vert_outlined, color: Theme.of(context).colorScheme.outline, size: 14),
      itemBuilder: (_) => [PopupMenuItem(value: 'pause', onTap: remover, child: const Text('删除记录'))],
    ),
  )));
}
''').screens.single;
  final doc = FormDoc(root: ecra.form, code: ecra.code);
  addTearDown(doc.code.dispose);
  addTearDown(doc.codeFocus.dispose);
  addTearDown(tester.view.reset);
  final menu = ecra.form.descendants.singleWhere((c) => c.type == 'TPopupMenu');
  final gatilho = ecra.form.descendants.singleWhere((c) => c.type == 'TIconButton');
  if (paddingZero) {
    expect(gatilho.props['Padding'], 0, reason: 'EdgeInsets.zero no botão importado');
  } else {
    expect(gatilho.props.containsKey('Padding'), isFalse);
  }
  expect(gatilho.props['DropDownMenu'], menu.name);
  expect(generateFormBase(ecra.form), contains('${fieldName(gatilho.name)}.dropDownMenu = ${fieldName(menu.name)};'));
  expect(menu.children.single.events['OnClick'], isNotEmpty);
  expect(ecra.code, contains('remover();'));
  final popup = doc.mirror[menu]! as TPopupMenu;
  // FormDoc guarda o nome durante o desenho. Na aplicação, o código gerado acima liga o objeto.
  (doc.mirror[gatilho]! as TIconButton).dropDownMenu = popup;
  var toques = 0;
  var escolhasOriginais = 0;
  popup.items.single.onClick = (_) => toques++;
  final icon = find.byIcon(Icons.more_vert_outlined);
  final botao = find.byTooltip('功能菜单');
  Color? tinta() => tester.widget<Icon>(icon).color ?? IconTheme.of(tester.element(icon)).color;
  for (final tamanho in [const Size(400, 1000), const Size(1280, 900)]) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = tamanho;
    await tester.pumpWidget(MaterialApp(theme: radTheme(), home: Scaffold(body: Center(child: SizedBox.square(
      dimension: 24,
      child: Builder(builder: (context) => _menuOriginal(
        context, paddingZero: paddingZero, aoEscolher: () => escolhasOriginais++,
      )),
    )))));
    await tester.pumpAndSettle();
    final caixa = tester.getSize(botao);
    final area = tester.getSize(icon);
    final centro = tester.getCenter(icon) - tester.getCenter(botao);
    final cor = tinta();
    if (paddingZero) {
      expect(area, const Size.square(14));
    }
    expect(tester.widget<Icon>(icon).size, 14);
    expect(caixa, const Size.square(24));
    final antesOriginal = escolhasOriginais;
    await tester.tap(botao);
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除记录'));
    await tester.pumpAndSettle();
    expect(escolhasOriginais, antesOriginal + 1);
    await tester.pumpWidget(RadApp(title: 'Histórico', form: doc.mirrorForm));
    await tester.pumpAndSettle();
    final botaoMaterial = find.ancestor(of: icon, matching: find.byType(IconButton));
    expect(tester.widget<IconButton>(botaoMaterial).padding, paddingZero ? EdgeInsets.zero : null);
    expect(tester.widget<Icon>(icon).size, 14);
    expect(tinta(), cor);
    expect(tester.getSize(botao), caixa);
    expect(tester.getSize(icon), area);
    expect(tester.getCenter(icon) - tester.getCenter(botao), centro);
    final antes = toques;
    await tester.tap(botao);
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除记录'));
    await tester.pumpAndSettle();
    expect(toques, antes + 1);
    expect(tester.takeException(), isNull);
  }
}
