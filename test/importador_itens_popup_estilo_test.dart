import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart' show RadApp, TPopupMenu;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('o menu do histórico conserva as medidas dos dois itens e o toque', (tester) async {
    // Duas linhas de guozhigq_pilipala/lib/pages/history/widgets/item.dart.
    final ecra = importFlutterSource('''
import 'package:flutter/material.dart';
class Historico extends StatelessWidget {
  const Historico({super.key});
  void guardar() {}
  void remover() {}
  @override
  Widget build(BuildContext context) => Scaffold(body: PopupMenuButton<String>(
    icon: const Icon(Icons.more_vert),
    position: PopupMenuPosition.under,
    onSelected: (String type) {},
    itemBuilder: (context) => [
      PopupMenuItem<String>(height: 35, value: 'later', onTap: guardar, child: const Row(children: [
        Icon(Icons.watch_later_outlined, size: 16), SizedBox(width: 6), Text('稍后再看', style: TextStyle(fontSize: 13)),
      ])),
      PopupMenuItem<String>(height: 35, value: 'delete', onTap: remover, child: const Row(children: [
        Icon(Icons.close_outlined, size: 16), SizedBox(width: 6), Text('删除记录', style: TextStyle(fontSize: 13)),
      ])),
    ],
  ));
}
''').screens.single;
    final menus = ecra.form.descendants.where((c) => c.type == 'TPopupMenu');
    expect(menus, hasLength(1));
    final menu = menus.single;
    expect(menu.children.map((c) => c.props['Caption']), ['稍后再看', '删除记录']);
    for (final (item, acao) in [(menu.children.first, 'guardar'), (menu.children.last, 'remover')]) {
      expect(item.events['OnClick'], isNotEmpty);
      expect(ecra.code, contains('$acao();'));
    }
    expect(ecra.form.descendants.any((c) => c.props['DropDownMenu'] == menu.name), isTrue);
    final doc = FormDoc(root: ecra.form, code: ecra.code);
    addTearDown(doc.code.dispose);
    addTearDown(doc.codeFocus.dispose);
    final popup = doc.mirror[menu]! as TPopupMenu;
    final toques = <String>[];
    for (final item in popup.items) {
      item.onClick = (_) => toques.add(item.caption);
    }
    await tester.pumpWidget(RadApp(title: 'Histórico', form: doc.mirrorForm));
    await tester.pumpAndSettle();
    final fecho = popup.popup(40, 100);
    await tester.pumpAndSettle();
    final primeiro = find.text('稍后再看'), segundo = find.text('删除记录');
    final icone = find.byIcon(Icons.watch_later_outlined);
    expect(tester.getSize(icone), const Size(16, 16));
    expect(tester.getTopLeft(primeiro).dx - tester.getTopRight(icone).dx, closeTo(6, 0.1));
    expect(tester.getCenter(segundo).dy - tester.getCenter(primeiro).dy, closeTo(35, 0.1));
    final estilo = DefaultTextStyle.of(tester.element(primeiro)).style.merge(tester.widget<Text>(primeiro).style);
    expect(estilo.fontSize, 13);
    await tester.tap(segundo);
    await tester.pumpAndSettle();
    await fecho;
    expect(toques, ['删除记录']);
  });

  test('o host conserva as duas ações quando onSelected e onTap têm efeito', () {
    final ecra = importFlutterSource('''
import 'package:flutter/material.dart';
class Pagina extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    onSelected: (escolha) { debugPrint(escolha); },
    itemBuilder: (_) => [
      PopupMenuItem<String>(value: 'a', onTap: () => debugPrint('toque'), child: const Text('A')),
    ],
  );
}
''').screens.single;
    expect(ecra.form.descendants.where((c) => c.type == 'TPopupMenu'), isEmpty);
    expect(ecra.code, contains("debugPrint('toque')"));
  });
}
