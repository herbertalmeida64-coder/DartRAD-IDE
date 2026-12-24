// Casos reduzidos de uma página da app com título grande e botões na barra (`actions:`), no
// formulário e dentro de uma moldura com ramos de estado.
//
// Achado de uma app real (Detalhe do aviso): a página do detalhe é um widget privado com estado e com
// returns antecipados (a carregar, retirado), que vira uma moldura (TFrame); o ramo do aviso é
// uma página com o título grande e o botão de partilhar na barra. O título grande saía um texto
// parado no topo (−80 na medida) e o botão de partilhar não saía.
//
// 1: a página com título grande e um botão na barra, no formulário.
// 2: a mesma página no último ramo de uma moldura; o primeiro ramo é um Scaffold com a barra
//    pequena.
import 'package:flutter/material.dart';

import '../widgets/paginas.dart';

const _lines = ['Primeira linha', 'Segunda linha', 'Terceira linha'];

/// 1. A página da app com o botão de partilhar na barra.
class ActionsPageScreen extends StatelessWidget {
  const ActionsPageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ActionsTitlePage(
        title: 'Avisos',
        actions: [IconButton(tooltip: 'Partilhar', icon: const Icon(Icons.share), onPressed: () {})],
        slivers: [
          for (final line in _lines)
            SliverToBoxAdapter(
              child: Padding(padding: const EdgeInsets.all(16), child: Text(line)),
            ),
        ],
      ),
    );
  }
}

/// 2. O ecrã põe a vista do detalhe, que tem estado e um ramo à espera.
class FramedDetailScreen extends StatelessWidget {
  const FramedDetailScreen({super.key});

  @override
  Widget build(BuildContext context) => const _DetailView();
}

class _DetailView extends StatefulWidget {
  const _DetailView();

  @override
  State<_DetailView> createState() => _DetailViewState();
}

class _DetailViewState extends State<_DetailView> {
  bool _loading = false;

  void _reload() => setState(() => _loading = true);

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Avisos')),
        body: const Center(child: Text('A carregar')),
      );
    }
    return Scaffold(
      body: ActionsTitlePage(
        title: 'Avisos',
        actions: [IconButton(tooltip: 'Partilhar', icon: const Icon(Icons.share), onPressed: _reload)],
        slivers: [
          for (final line in _lines)
            SliverToBoxAdapter(
              child: Padding(padding: const EdgeInsets.all(16), child: Text(line)),
            ),
        ],
      ),
    );
  }
}
