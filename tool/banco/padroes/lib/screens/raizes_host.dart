// Casos reduzidos das raízes de host que só dependem do importador (05/12/2026): filhos gerados
// em código e listas com construtor que ficavam num TWidgetHost sem ser de propósito. Escritos de
// raiz com o mesmo feitio dos originais (não são código das apps). Cada ecrã é um caso, com teste
// de comportamento em test/comportamento/raizes_host_test.dart, que o compara com o original:
//
//  1. SpacedFieldsScreen (form_app: autofill, form_widgets, sign_in_http):
//     `...[A, B, C].expand((widget) => [widget, const SizedBox(height: 24)])`, cada filho
//     seguido de um espaço. A lista é fixa; só o espaço é que vem de uma função.
//  2. MappedTilesScreen (platform_channels, HomePage): `children: demos.map((d) => Tile(d)).toList()`,
//     os filhos não são uma lista escrita, são uma coleção passada por um map.
//  3. PreludeBuilderScreen (dois projetos reais: importação e glossário): ListView.builder cujo
//     itemBuilder tem um corpo com variáveis antes do return (`final a = an[i]; return …;`).
//  4. IndexedLinksScreen (app real, Música): `for (var i = 0; i < links.length; i++) Botão(i)`, um
//     ciclo com índice numa lista de filhos.
//  5. WrappedLinksScreen (app real, Música, o grupo de links): o mesmo ciclo dentro de um Wrap, em
//     que cada item é um de dois botões (`if (c) A(i) else B(i)`) e um deles troca de feitio com
//     um ternário. Este fica num host DE PROPÓSITO: num Wrap cada item tem a largura do conteúdo,
//     e um item de vários virava um painel de estados com largura fixa (um botão por linha).
//  6. WrappedTagsScreen: o mesmo grupo com `for (final x in xs)`, que já se convertia antes do
//     caso 5 e tinha o mesmo defeito. Também fica num host de propósito.
import 'package:flutter/material.dart';

// 1 ------------------------------------------------------------------------------------------

class SpacedFieldsScreen extends StatefulWidget {
  const SpacedFieldsScreen({super.key});

  @override
  State<SpacedFieldsScreen> createState() => _SpacedFieldsScreenState();
}

class _SpacedFieldsScreenState extends State<SpacedFieldsScreen> {
  bool _news = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...[
              const Text('Preenche os teus dados.'),
              const Text('Nome e apelido'),
              Row(
                children: [
                  const Text('Receber novidades'),
                  Switch(value: _news, onChanged: (v) => setState(() => _news = v)),
                ],
              ),
              Text(_news ? 'Vais receber novidades' : 'Sem novidades'),
              // (como o seletor de data do form_app: o nome e o valor à esquerda, o botão à direita)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [Text('Data'), Text('5 de dezembro')],
                  ),
                  TextButton(onPressed: () {}, child: const Text('Mudar')),
                ],
              ),
            ].expand((widget) => [widget, const SizedBox(height: 24)]),
          ],
        ),
      ),
    );
  }
}

// 2 ------------------------------------------------------------------------------------------

class _Demo {
  const _Demo(this.name, this.detail);

  final String name;
  final String detail;
}

class MappedTilesScreen extends StatefulWidget {
  const MappedTilesScreen({super.key});

  @override
  State<MappedTilesScreen> createState() => _MappedTilesScreenState();
}

class _MappedTilesScreenState extends State<MappedTilesScreen> {
  final List<_Demo> _demos = [
    const _Demo('Contador', 'MethodChannel'),
    const _Demo('Imagem', 'BasicMessageChannel'),
    const _Demo('Acelerómetro', 'EventChannel'),
  ];
  String _opened = 'nenhum';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Aberto: $_opened'),
          TextButton(
            onPressed: () => setState(() => _demos.add(const _Demo('Bateria', 'MethodChannel 2'))),
            child: const Text('Juntar um'),
          ),
          Expanded(
            child: ListView(
              children: _demos
                  .map(
                    (demo) => ListTile(
                      title: Text(demo.name),
                      subtitle: Text(demo.detail),
                      onTap: () => setState(() => _opened = demo.name),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// 3 ------------------------------------------------------------------------------------------

class _Finding {
  const _Finding(this.code, this.text, this.cells);

  final String code;
  final String text;
  final List<String> cells;
}

class PreludeBuilderScreen extends StatefulWidget {
  const PreludeBuilderScreen({super.key});

  @override
  State<PreludeBuilderScreen> createState() => _PreludeBuilderScreenState();
}

class _PreludeBuilderScreenState extends State<PreludeBuilderScreen> {
  final List<_Finding> _findings = [
    const _Finding('A1', 'Total difere', ['B4', 'B9']),
    const _Finding('A2', 'Linha sem código', []),
    const _Finding('A3', 'Unidade em falta', ['D7']),
  ];

  @override
  Widget build(BuildContext context) {
    final an = _findings;
    return Scaffold(
      body: Column(
        children: [
          Text('${an.length} achados'),
          TextButton(onPressed: () => setState(() => _findings.removeAt(0)), child: const Text('Resolver o primeiro')),
          Expanded(
            child: ListView.builder(
              itemCount: an.length,
              itemBuilder: (_, i) {
                final a = an[i];
                final where = a.cells.isEmpty ? 'sem células' : a.cells.join(', ');
                return ListTile(dense: true, title: Text('${a.code} — ${a.text}'), subtitle: Text(where));
              },
            ),
          ),
        ],
      ),
    );
  }
}

// 4 ------------------------------------------------------------------------------------------

class IndexedLinksScreen extends StatefulWidget {
  const IndexedLinksScreen({super.key});

  @override
  State<IndexedLinksScreen> createState() => _IndexedLinksScreenState();
}

class _IndexedLinksScreenState extends State<IndexedLinksScreen> {
  static const _links = ['Hino 12', 'Hino 40', 'Hino 7'];
  int? _open;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Hinos de domingo'),
          for (var i = 0; i < _links.length; i++)
            TextButton(onPressed: () => setState(() => _open = i), child: Text('${i + 1}. ${_links[i]}')),
          Text(_open == null ? 'Nenhum aberto' : 'Aberto: ${_links[_open!]}'),
        ],
      ),
    );
  }
}

// 5 ------------------------------------------------------------------------------------------

class WrappedLinksScreen extends StatefulWidget {
  const WrappedLinksScreen({super.key});

  @override
  State<WrappedLinksScreen> createState() => _WrappedLinksScreenState();
}

class _WrappedLinksScreenState extends State<WrappedLinksScreen> {
  static const _links = ['A', 'B', 'C'];
  int? _playing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _links.length; i++)
                  // Os dois primeiros tocam aqui; o último abre fora.
                  if (i < 2)
                    _PlayHere(name: _links[i], selected: _playing == i, onTap: () => setState(() => _playing = i))
                  else
                    _OpenOutside(name: _links[i]),
              ],
            ),
            Text(_playing == null ? 'Nada a tocar' : 'A tocar: ${_links[_playing!]}'),
          ],
        ),
      ),
    );
  }
}

class _PlayHere extends StatelessWidget {
  const _PlayHere({required this.name, required this.selected, required this.onTap});

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = Text('Ouvir $name');
    final icon = Icon(selected ? Icons.graphic_eq : Icons.play_circle_outline);
    return selected
        ? FilledButton.icon(onPressed: onTap, icon: icon, label: label)
        : FilledButton.tonalIcon(onPressed: onTap, icon: icon, label: label);
  }
}

class _OpenOutside extends StatelessWidget {
  const _OpenOutside({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(onPressed: () {}, icon: const Icon(Icons.open_in_new), label: Text('Abrir $name'));
  }
}

// 6 ------------------------------------------------------------------------------------------

class WrappedTagsScreen extends StatefulWidget {
  const WrappedTagsScreen({super.key});

  @override
  State<WrappedTagsScreen> createState() => _WrappedTagsScreenState();
}

class _WrappedTagsScreenState extends State<WrappedTagsScreen> {
  static const _links = ['A', 'B', 'C'];
  String? _playing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final link in _links)
                  // Os dois primeiros tocam aqui; o último abre fora.
                  if (link != 'C')
                    _PlayHere(name: link, selected: _playing == link, onTap: () => setState(() => _playing = link))
                  else
                    _OpenOutside(name: link),
              ],
            ),
            Text(_playing == null ? 'Nada a tocar' : 'A tocar: $_playing'),
          ],
        ),
      ),
    );
  }
}
