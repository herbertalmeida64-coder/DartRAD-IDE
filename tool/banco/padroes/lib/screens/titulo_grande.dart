// Casos reduzidos do título grande do Material 3 (SliverAppBar.large e .medium): no formulário é
// o LargeTitle do TForm, que encolhe para a barra quando a página desliza.
//
// Achado de uma app real (ecrã dos Avisos): o título grande saía um texto de 16 px a negrito, sem barra.
//
// 1: SliverAppBar.large à cabeça de um CustomScrollView.
// 2: SliverAppBar.medium, com o título num parâmetro.
// 3: a página é um widget da app que põe lá o título grande (só se vê `title:` e `slivers:`).
// 4: a barra de cima normal: o conteúdo começa onde começa no original (a AppBar tem 56 px).
import 'package:flutter/material.dart';

import '../widgets/paginas.dart';
import '../widgets/paineis.dart';

const _lines = [
  'Primeira linha',
  'Segunda linha',
  'Terceira linha',
  'Quarta linha',
  'Quinta linha',
  'Sexta linha',
  'Sétima linha',
  'Oitava linha',
  'Nona linha',
  'Décima linha',
  'Décima primeira linha',
  'Décima segunda linha',
];

/// 1. O título grande.
class LargeTitleScreen extends StatelessWidget {
  const LargeTitleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const SliverAppBar.large(title: Text('Avisos')),
          for (final line in _lines)
            SliverToBoxAdapter(
              child: Padding(padding: const EdgeInsets.all(40), child: Text(line)),
            ),
        ],
      ),
    );
  }
}

/// 2. O título médio, com o texto num parâmetro.
class MediumTitleScreen extends StatelessWidget {
  const MediumTitleScreen({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.medium(title: Text(name)),
          for (final line in _lines)
            SliverToBoxAdapter(
              child: Padding(padding: const EdgeInsets.all(40), child: Text(line)),
            ),
        ],
      ),
    );
  }
}

/// 3. A página é um widget da app.
class AppPageTitleScreen extends StatelessWidget {
  const AppPageTitleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BigTitlePage(
        title: 'Estudos',
        slivers: [
          for (final line in _lines)
            SliverToBoxAdapter(
              child: Padding(padding: const EdgeInsets.all(40), child: Text(line)),
            ),
        ],
      ),
    );
  }
}

/// 4. A barra de cima de sempre.
class PlainBarScreen extends StatelessWidget {
  const PlainBarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Igreja')),
      body: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Text('Logo por baixo da barra'), Text('Segunda linha do corpo')],
      ),
    );
  }
}

/// 6. A página usa uma moldura da app (um Scaffold com AppBar, noutro ficheiro): o painel de uma app real.
class PanelBarScreen extends StatelessWidget {
  const PanelBarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PanelScaffold(
      title: 'Painel',
      body: ListView(children: const [Text('Logo por baixo da barra'), Text('Segunda linha do corpo')]),
    );
  }
}

/// A largura dos avisos: um nome para a constante de outro ficheiro (os Avisos de uma app real).
const double _kNoticeWidth = kReadingWidth2;

/// 5. A página da app põe os slivers numa margem (16 dos lados, 8 em cima) e centra-os com a
/// largura máxima em ecrãs largos: os Avisos de uma app real.
class PaddedPageTitleScreen extends StatelessWidget {
  const PaddedPageTitleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PaddedTitlePage(
        title: 'Avisos',
        maxWidth: _kNoticeWidth,
        slivers: [for (final line in _lines) SliverToBoxAdapter(child: Text(line))],
      ),
    );
  }
}
