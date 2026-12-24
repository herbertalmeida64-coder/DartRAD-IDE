// Casos reduzidos de formulários que só deixaram de abrir quando o teste de abertura passou a
// dar-lhes dados (05/12/2026: valores de exemplo para ValueNotifier, ColorScheme e Decimal).
// Os ecrãs originais abrem; os formulários importados transbordavam. Cada ecrã é um caso:
//
//  1. FabStateScreen (outra app real, AccountsPage): `floatingActionButton: cond ? null : FAB`.
//     Virava um painel de estados posto à mão no formulário, sem altura (25 de omissão): com o
//     botão à vista, "RenderFlex overflowed by 15 pixels on the bottom".
//  2. ScaledPreviewScreen (material_3_demo, SchemePreview): `FittedBox(child: Container(width:
//     902, …))`. O FittedBox era atravessado e o conteúdo de 902 px ficava com a largura do
//     formulário: "RenderFlex overflowed by 730 pixels on the right".
//  3. TableRowScreen (uma app real, _LinhaItem): uma linha de colunas de largura fixa em que a última
//     célula é `nota == null ? (aviso ? Icon(…) : null) : Tooltip(…)`. O ramo `null` virava um
//     TWidgetHost com 360 de largura no meio da linha: "RenderFlex overflowed … on the right".
//  4. SectionRowsScreen (date_planner, EventDetail; só abriu com dados quando o portão passou a
//     construir a classe de dados dele): uma `CupertinoListSection` numa coluna que não estica
//     (crossAxisAlignment.start). Por ter "List" no nome virava um TScrollBox sem Width nem
//     Height (75×25 de omissão) e a linha lá dentro ficava com 43 px: "RenderFlex overflowed by
//     17 pixels on the right". A secção não rola: é um bloco da página.
import 'package:flutter/cupertino.dart' show CupertinoListSection;
import 'package:flutter/material.dart';

import 'linha_tarefa.dart';

// 1 ------------------------------------------------------------------------------------------

class FabStateScreen extends StatefulWidget {
  const FabStateScreen({super.key});

  @override
  State<FabStateScreen> createState() => _FabStateScreenState();
}

class _FabStateScreenState extends State<FabStateScreen> {
  // (com valor: é o caso em que o botão aparece)
  String? _token = 'abc';
  final _items = <String>['Ana', 'Rui'];

  void _create() => setState(() => _items.add('Nova ${_items.length + 1}'));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contas'),
        actions: [IconButton(onPressed: () => setState(() => _token = null), icon: const Icon(Icons.logout))],
      ),
      floatingActionButton: _token == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: const Text('Nova conta'),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [for (final name in _items) ListTile(title: Text(name))],
      ),
    );
  }
}

// 2 ------------------------------------------------------------------------------------------

class ScaledPreviewScreen extends StatelessWidget {
  const ScaledPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FittedBox(
      fit: BoxFit.fitWidth,
      child: Container(
        width: 902,
        padding: const EdgeInsets.all(16),
        color: scheme.surface,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Esquema'),
            const SizedBox(height: 20),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 208, height: 87, color: scheme.primary, child: const Text('Primary')),
                const SizedBox(width: 5),
                Container(width: 208, height: 87, color: scheme.secondary, child: const Text('Secondary')),
                const SizedBox(width: 5),
                Container(width: 208, height: 87, color: scheme.tertiary, child: const Text('Tertiary')),
                const SizedBox(width: 5),
                Container(width: 216, height: 87, color: scheme.error, child: const Text('Error')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// 3 ------------------------------------------------------------------------------------------

class TableRowScreen extends StatefulWidget {
  const TableRowScreen({super.key});

  @override
  State<TableRowScreen> createState() => _TableRowScreenState();
}

class _TableRowScreenState extends State<TableRowScreen> {
  String? _note;
  bool _warn = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Row(
        children: [
          const SizedBox(width: 90, child: Text('1.2.3')),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() {
                _warn = !_warn;
                _note = _warn ? null : 'a mais';
              }),
              child: const Text('Cabo solar 6 mm', overflow: TextOverflow.ellipsis),
            ),
          ),
          const SizedBox(width: 50, child: Text('m')),
          const SizedBox(width: 120, child: Text('1 000,00')),
          const SizedBox(width: 120, child: Text('2,50 €')),
          const SizedBox(width: 120, child: Text('400,00')),
          const SizedBox(width: 120, child: Text('600,00')),
          SizedBox(
            width: 28,
            child: _note == null
                ? (_warn ? Icon(Icons.warning_amber, size: 18, color: cs.error) : null)
                : Tooltip(message: 'Trabalho a mais: $_note', child: const Icon(Icons.comment_outlined, size: 18)),
          ),
        ],
      ),
    );
  }
}

// 4 ------------------------------------------------------------------------------------------

class SectionRowsScreen extends StatefulWidget {
  const SectionRowsScreen({super.key});

  @override
  State<SectionRowsScreen> createState() => _SectionRowsScreenState();
}

class _SectionRowsScreenState extends State<SectionRowsScreen> {
  final _tasks = <String>['Comprar o pão', 'Pôr a mesa'];
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 0, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Jantar de sábado'),
            CupertinoListSection(
              margin: EdgeInsets.zero,
              decoration: null,
              header: const Text('Tarefas'),
              children: [
                for (final t in _tasks) TaskLine(text: t, editing: _editing),
                TextButton(
                  onPressed: () => setState(() => _editing = !_editing),
                  child: Text(_editing ? 'Feito' : 'Editar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
