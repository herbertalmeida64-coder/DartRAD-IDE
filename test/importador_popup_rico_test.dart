// Fila do Líder (10/12), melhoria de maior peso do relatório de componentes: o PopupMenuButton com
// itens mais ricos deixa de ficar num host. O TPopupMenu (o DropDownMenu de um botão) passa a levar o
// CheckedPopupMenuItem (o Checked do TMenuItem, literal no .rform ou no _updateTexts), o item feito
// de um Row com mainAxisSize e alinhamentos (o ícone e o texto do pilipala) e o
// `position: PopupMenuPosition.under` (o TPopupMenu já abre por baixo do botão).
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

String _screen(String menu) => '''
import 'package:flutter/material.dart';

enum Acao { repor, varias }

class Menu extends StatefulWidget {
  const Menu({super.key});
  @override
  State<Menu> createState() => _MenuState();
}

class _MenuState extends State<Menu> {
  bool varias = false;

  void fazer(Acao a) {}

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('Menu')), body: Column(children: [$menu]));
  }
}
''';

ImportedScreen _import(String menu) => importFlutterSource(_screen(menu)).screens.single;

List<CompModel> _all(ImportedScreen s, String type) => s.form.descendants.where((c) => c.type == type).toList();

void main() {
  test('CheckedPopupMenuItem e PopupMenuDivider: o Checked do TMenuItem (do estado, no _updateTexts)', () {
    final s = _import('''
      PopupMenuButton<Acao>(
        onSelected: fazer,
        itemBuilder: (context) => <PopupMenuEntry<Acao>>[
          const PopupMenuItem<Acao>(value: Acao.repor, child: Text('Repor')),
          const PopupMenuDivider(),
          CheckedPopupMenuItem<Acao>(value: Acao.varias, checked: varias, child: const Text('Várias ações')),
          const CheckedPopupMenuItem<Acao>(value: Acao.varias, checked: true, child: Text('Sempre')),
        ],
      )''');
    expect(s.code, isNot(contains('=> PopupMenuButton<')), reason: 'já não fica num host');
    final items = _all(s, 'TMenuItem');
    expect(items.map((c) => c.props['Caption']), ['Repor', '-', 'Várias ações', 'Sempre']);
    expect(items[3].props['Checked'], isTrue);
    final n = items[2].name[0].toLowerCase() + items[2].name.substring(1);
    expect(s.code, contains('$n.checked = varias;'));
  });

  test('um item com Row(mainAxisSize: min, [Icon, SizedBox, Text]) e o position under', () {
    final s = _import('''
      PopupMenuButton(
        icon: const Icon(Icons.more_vert),
        position: PopupMenuPosition.under,
        itemBuilder: (BuildContext context) => <PopupMenuEntry>[
          PopupMenuItem(
            onTap: () => fazer(Acao.repor),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [Icon(Icons.block, size: 19), SizedBox(width: 10), Text('Bloqueados')],
            ),
          ),
        ],
      )''');
    expect(s.code, isNot(contains('=> PopupMenuButton(')));
    final item = _all(s, 'TMenuItem').single;
    expect(item.props['Caption'], 'Bloqueados');
    expect(item.props['Icon'], 'block');
  });

  test('checked: null é não escolhido; um checked que lê o parâmetro do itemBuilder fica no host', () {
    final nulo = _import('''
      PopupMenuButton<Acao>(
        onSelected: fazer,
        itemBuilder: (context) => const [CheckedPopupMenuItem<Acao>(value: Acao.varias, checked: null, child: Text('A'))],
      )''');
    expect(nulo.code, isNot(contains('.checked = null')));
    expect(_all(nulo, 'TMenuItem').single.props.containsKey('Checked'), isFalse);
    final local = _import('''
      PopupMenuButton<Acao>(
        onSelected: fazer,
        itemBuilder: (ctx) => [CheckedPopupMenuItem<Acao>(value: Acao.varias, checked: ctx.mounted, child: const Text('A'))],
      )''');
    expect(local.code, contains('=> PopupMenuButton<Acao>('));
  });

  test('um checked que lê uma variável do build fica no host', () {
    final s = importFlutterSource(_screen('''
      PopupMenuButton<Acao>(
        onSelected: fazer,
        itemBuilder: (context) => [CheckedPopupMenuItem<Acao>(value: Acao.varias, checked: ligado, child: const Text('A'))],
      )''').replaceFirst('  Widget build(BuildContext context) {\n', '  Widget build(BuildContext context) {\n    final ligado = varias;\n')).screens.single;
    expect(s.code, contains('=> PopupMenuButton<Acao>('));
  });

  test('só o PopupMenuPosition.under exato passa: outro nome que acaba em .under fica no host', () {
    final s = _import('''
      PopupMenuButton(
        position: MinhaPosicao.under,
        itemBuilder: (context) => const [PopupMenuItem(value: 1, child: Text('Um'))],
      )''');
    expect(s.code, contains('=> PopupMenuButton('));
  });

  test('o position over fica no host (o TPopupMenu abre por baixo)', () {
    final s = _import('''
      PopupMenuButton(
        position: PopupMenuPosition.over,
        itemBuilder: (context) => const [PopupMenuItem(value: 1, child: Text('Um'))],
      )''');
    expect(s.code, contains('=> PopupMenuButton('));
  });
}
