// Casos reduzidos dos menus que abrem no toque de um botão: o PopupMenuButton e o MenuAnchor
// do Flutter passam a um TPopupMenu no formulário, com um TMenuItem por item, e a um botão com
// DropDownMenu a apontar para ele.
//
// 1: PopupMenuButton com onSelected e um item que só aparece com uma condição.
// 2: PopupMenuButton com ícone, itens com onTap, ícone e texto, e um item desligado.
// 3: PopupMenuButton com um texto no lugar do ícone e o onSelected num método.
// 4: MenuAnchor com um botão que abre e fecha o menu, um item desligado e itens dentro de itens.
// 5: o onSelected é um switch-expressão.
// 6: o que não tem equivalente e fica como estava, num TWidgetHost.
import 'package:flutter/material.dart';

/// 1. Os três pontos, com `onSelected`. O item "Arquivar" só aparece a quem é administrador.
class MenuPopupScreen extends StatefulWidget {
  const MenuPopupScreen({super.key});

  @override
  State<MenuPopupScreen> createState() => _MenuPopupScreenState();
}

class _MenuPopupScreenState extends State<MenuPopupScreen> {
  String _last = 'nada';
  bool _admin = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ficha')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PopupMenuButton<String>(
            onSelected: (v) => setState(() => _last = v),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'editar', child: Text('Editar')),
              const PopupMenuItem(value: 'apagar', child: Text('Apagar')),
              const PopupMenuDivider(),
              if (_admin) const PopupMenuItem(value: 'arquivar', child: Text('Arquivar')),
            ],
          ),
          Text('Última: $_last'),
          TextButton(onPressed: () => setState(() => _admin = true), child: const Text('Sou administrador')),
        ],
      ),
    );
  }
}

/// 2. Um ícone próprio e uma dica; cada item tem o seu `onTap`, com um ícone e um texto (numa
/// Row ou num ListTile); o último está desligado.
class MenuTapScreen extends StatefulWidget {
  const MenuTapScreen({super.key});

  @override
  State<MenuTapScreen> createState() => _MenuTapScreenState();
}

class _MenuTapScreenState extends State<MenuTapScreen> {
  String _order = 'nenhuma';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lista')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PopupMenuButton<void>(
            icon: const Icon(Icons.sort),
            tooltip: 'Ordenar',
            itemBuilder: (context) => [
              PopupMenuItem(
                onTap: () => setState(() => _order = 'nome'),
                child: const Row(children: [Icon(Icons.sort_by_alpha), SizedBox(width: 8), Text('Por nome')]),
              ),
              PopupMenuItem(
                onTap: () => setState(() => _order = 'data'),
                child: const ListTile(leading: Icon(Icons.schedule), title: Text('Por data')),
              ),
              const PopupMenuItem(enabled: false, child: Text('Por tamanho')),
            ],
          ),
          Text('Ordem: $_order'),
        ],
      ),
    );
  }
}

/// 3. Um texto no lugar do ícone, o `onSelected` num método e a lista devolvida com `return`.
class MenuChildScreen extends StatefulWidget {
  const MenuChildScreen({super.key});

  @override
  State<MenuChildScreen> createState() => _MenuChildScreenState();
}

class _MenuChildScreenState extends State<MenuChildScreen> {
  int _n = 0;

  void _pick(int v) => setState(() => _n = v);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escolha')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PopupMenuButton<int>(
            onSelected: _pick,
            itemBuilder: (context) {
              return [
                const PopupMenuItem(value: 1, child: Text('Um')),
                const PopupMenuItem(value: 2, child: Text('Dois')),
              ];
            },
            child: const Text('Opções'),
          ),
          Text('Escolha: $_n'),
        ],
      ),
    );
  }
}

/// 4. MenuAnchor: o botão só abre e fecha o menu. Um item com ícone, um desligado (sem
/// `onPressed`) e um SubmenuButton com um item lá dentro. Por baixo, o mesmo com um IconButton.
class MenuAnchorScreen extends StatefulWidget {
  const MenuAnchorScreen({super.key});

  @override
  State<MenuAnchorScreen> createState() => _MenuAnchorScreenState();
}

class _MenuAnchorScreenState extends State<MenuAnchorScreen> {
  String _picked = 'nada';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Âncora')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MenuAnchor(
            builder: (context, controller, child) {
              return FilledButton.tonal(
                onPressed: () {
                  if (controller.isOpen) {
                    controller.close();
                  } else {
                    controller.open();
                  }
                },
                child: const Text('Mostrar menu'),
              );
            },
            menuChildren: [
              MenuItemButton(
                leadingIcon: const Icon(Icons.people_alt_outlined),
                onPressed: () => setState(() => _picked = 'Pessoas'),
                child: const Text('Pessoas'),
              ),
              const MenuItemButton(child: Text('Desligado')),
              SubmenuButton(
                menuChildren: [
                  MenuItemButton(onPressed: () => setState(() => _picked = 'Dentro'), child: const Text('Dentro')),
                ],
                child: const Text('Mais'),
              ),
            ],
          ),
          MenuAnchor(
            builder: (context, controller, child) => IconButton(
              icon: const Icon(Icons.more_horiz),
              onPressed: () => controller.isOpen ? controller.close() : controller.open(),
            ),
            menuChildren: [
              MenuItemButton(onPressed: () => setState(() => _picked = 'Partilhar'), child: const Text('Partilhar')),
            ],
          ),
          Text('Escolhido: $_picked'),
        ],
      ),
    );
  }
}

/// 5. O `onSelected` é um switch-expressão: cada item corre o ramo do seu `value`.
class MenuSwitchScreen extends StatefulWidget {
  const MenuSwitchScreen({super.key});

  @override
  State<MenuSwitchScreen> createState() => _MenuSwitchScreenState();
}

class _MenuSwitchScreenState extends State<MenuSwitchScreen> {
  final List<String> _lines = ['Linha 1'];

  void _add() => setState(() => _lines.add('Linha ${_lines.length + 1}'));

  void _clear() => setState(() => _lines.clear());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Linhas')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PopupMenuButton<String>(
            tooltip: 'Ações',
            onSelected: (v) => switch (v) {
              'juntar' => _add(),
              _ => _clear(),
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'juntar', child: Text('Juntar linha')),
              const PopupMenuItem(value: 'limpar', child: Text('Limpar tudo')),
            ],
          ),
          Text('Linhas: ${_lines.length}'),
        ],
      ),
    );
  }
}

/// 6. O que não tem equivalente num TMenuItem e fica como estava: itens gerados em código, um
/// item com outro widget lá dentro, um item com visto próprio e um menu deslocado.
class MenuHostScreen extends StatefulWidget {
  const MenuHostScreen({super.key});

  @override
  State<MenuHostScreen> createState() => _MenuHostScreenState();
}

class _MenuHostScreenState extends State<MenuHostScreen> {
  static const _sizes = ['Pequeno', 'Médio', 'Grande'];
  String _size = 'Médio';
  bool _bold = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sem equivalente')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.format_size),
            onSelected: (v) => setState(() => _size = v),
            itemBuilder: (_) => [for (final s in _sizes) PopupMenuItem(value: s, child: Text(s))],
          ),
          PopupMenuButton<bool>(
            icon: const Icon(Icons.format_bold),
            onSelected: (v) => setState(() => _bold = v),
            itemBuilder: (_) => [CheckedPopupMenuItem(value: !_bold, checked: _bold, child: const Text('Negrito'))],
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.palette_outlined),
            offset: const Offset(0, 40),
            onSelected: (v) => setState(() => _size = v),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'Enorme',
                child: Chip(label: Text('Enorme')),
              ),
            ],
          ),
          Text('Tamanho: $_size${_bold ? ', a negrito' : ''}'),
        ],
      ),
    );
  }
}
