// Casos reduzidos dos achados de uma app real no ecrã da Música (validação de marco, 05/12/2026).
// Escritos de raiz com o mesmo padrão do original (não são código da app). Cada ecrã é um caso:
//
//  1. PlayingLinksScreen (MusicScreen, _LinkGroup): num cartão, uma variável local `int? playing`
//     atribuída num ciclo e depois testada (`if (playing != null && …) ...[ … links[playing] … ]`).
//     O importador punha `links[playing!]` também fora de closures, onde o Dart já promove a
//     variável: aviso unnecessary_non_null_assertion. (Dentro de uma closure o `!` faz falta: a
//     variável é atribuída, e aí o Dart não a promove.)
//
// Os três seguintes são do ecrã largo (1280 px), cada um com teste de comportamento em
// test/comportamento/musica_tenda_test.dart, que compara com o ecrã original:
//
//  2. WideTitleScreen: o Scaffold não é a raiz do build (está dentro de um
//     DefaultTabController), por isso o título da AppBar vira um TLabel por cima do corpo. No
//     original o título começa em x=16; no formulário começava em x=0, sem margem. E a TabBar
//     do Flutter reparte a largura pelas abas (duas abas de 640); no formulário ficavam
//     encostadas à esquerda, cada uma com a largura do texto.
//  3. CenteredBoxScreen: `Align(topCenter) > ConstrainedBox(maxWidth: 560)`, escrito no ecrã e
//     dentro de um widget da app (CenteredBar). O conteúdo fica centrado com 560 no máximo; no
//     formulário ficava com os 360 de omissão, ou a largura toda.
//  4. ReadingListScreen: um widget da app (CenteredList, noutro ficheiro) que centra por
//     LayoutBuilder, com a margem calculada pela largura: (largura − 720) / 2. No formulário
//     virava um TScrollBox com o conteúdo encostado à esquerda.
//  5. CenteredTabsScreen: a barra das abas é um widget da app (CenteredTabs, noutro ficheiro)
//     que centra a TabBar com 560 de largura no máximo e 4 de margem por dentro: a 1280 px as
//     abas vão de x=364 a x=916. No formulário ficavam encostadas à esquerda.
import 'package:flutter/material.dart';

import '../widgets/centrados.dart';

// 1 ------------------------------------------------------------------------------------------

class PlayingLinksScreen extends StatefulWidget {
  const PlayingLinksScreen({super.key});

  @override
  State<PlayingLinksScreen> createState() => _PlayingLinksScreenState();
}

class _PlayingLinksScreenState extends State<PlayingLinksScreen> {
  String? _open;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Hinos de domingo'),
          _LinkRow(
            links: const ['Hino 12', 'Hino 40'],
            slot: 'domingo',
            open: _open,
            onOpen: (key) => setState(() => _open = key),
          ),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.links, required this.slot, required this.open, required this.onOpen});

  final List<String> links;
  final String slot;
  final String? open;
  final ValueChanged<String?> onOpen;

  @override
  Widget build(BuildContext context) {
    // Qual dos links deste grupo está aberto (se algum).
    int? playing;
    for (var i = 0; i < links.length; i++) {
      if (open == '$slot#$i') playing = i;
    }
    final playingTitle = playing == null ? null : _titleOf(links[playing]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < links.length; i++)
              TextButton(onPressed: () => onOpen('$slot#$i'), child: Text(links[i])),
          ],
        ),
        if (playing != null && playingTitle != null) ...[
          const SizedBox(height: 8),
          _Player(
            key: ValueKey('$slot#$playing'),
            link: links[playing],
            title: playingTitle,
            onClose: () => onOpen(null),
          ),
        ],
      ],
    );
  }
}

String? _titleOf(String link) => link.isEmpty ? null : 'A tocar: $link';

class _Player extends StatefulWidget {
  const _Player({super.key, required this.link, required this.title, required this.onClose});

  final String link;
  final String title;
  final VoidCallback onClose;

  @override
  State<_Player> createState() => _PlayerState();
}

class _PlayerState extends State<_Player> {
  bool _paused = false;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(_paused ? 'Em pausa: ${widget.link}' : widget.title)),
        IconButton(
          onPressed: () => setState(() => _paused = !_paused),
          icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
        ),
        IconButton(onPressed: widget.onClose, icon: const Icon(Icons.close)),
      ],
    );
  }
}

// 2 ------------------------------------------------------------------------------------------

class WideTitleScreen extends StatelessWidget {
  const WideTitleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Música'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Esta semana'),
              Tab(text: 'Arquivo'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            // (encostado ao cimo da página, para se medir onde acaba a faixa das abas)
            Align(alignment: Alignment.topCenter, child: Text('Hinos desta semana')),
            Center(child: Text('Semanas passadas')),
          ],
        ),
      ),
    );
  }
}

// 3 ------------------------------------------------------------------------------------------

class CenteredBoxScreen extends StatelessWidget {
  const CenteredBoxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // (a) escrito aqui
          Padding(
            padding: const EdgeInsets.all(16),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Row(
                  children: [
                    const Expanded(child: Text('Hino 12')),
                    const Text('3:45'),
                  ],
                ),
              ),
            ),
          ),
          // (b) dentro de um widget da app
          CenteredBar(
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Hino 40')),
                  const Text('4:10'),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// 4 ------------------------------------------------------------------------------------------

class ReadingListScreen extends StatelessWidget {
  const ReadingListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CenteredList(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Hinos desta semana'),
          Row(
            children: [
              const Expanded(child: Text('Hino 7')),
              const Text('2:30'),
            ],
          ),
        ],
      ),
    );
  }
}

// 5 ------------------------------------------------------------------------------------------

class CenteredTabsScreen extends StatelessWidget {
  const CenteredTabsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Música'),
          bottom: const CenteredTabs(
            tabs: [
              Tab(text: 'Esta semana'),
              Tab(text: 'Arquivo'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            // (encostado ao cimo da página, para se medir onde acaba a faixa das abas)
            Align(alignment: Alignment.topCenter, child: Text('Hinos desta semana')),
            Center(child: Text('Semanas passadas')),
          ],
        ),
      ),
    );
  }
}
