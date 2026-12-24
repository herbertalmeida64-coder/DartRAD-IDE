// Widgets "da app" usados pelos casos 3, 4 e 5 de lib/screens/musica_tenda.dart. Ficam noutro
// ficheiro de propósito: o importador converte um ecrã de cada vez e destes só vê o nome e os
// argumentos, como acontece com os widgets partilhados de uma app a sério (a largura máxima
// está cá dentro). Escritos de raiz; o padrão é o de uma lista de leitura centrada e de uma
// barra de abas centrada.
import 'package:flutter/material.dart';

/// Largura máxima de leitura: em ecrãs largos o conteúdo fica centrado com esta largura.
const double kReadingWidth = 720;

/// Uma lista que rola, com o conteúdo centrado e limitado a [maxWidth] (por omissão, a largura
/// de leitura).
class CenteredList extends StatelessWidget {
  const CenteredList({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
    this.maxWidth = kReadingWidth,
  });

  final List<Widget> children;
  final EdgeInsets padding;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // A margem dos lados cresce com a largura: o que passa de maxWidth, a dividir por 2.
        final side = constraints.maxWidth > maxWidth ? (constraints.maxWidth - maxWidth) / 2 : 0.0;
        return ListView(
          padding: padding + EdgeInsets.symmetric(horizontal: side),
          children: children,
        );
      },
    );
  }
}

/// Um bloco centrado no topo, com 560 de largura no máximo.
class CenteredBar extends StatelessWidget {
  const CenteredBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
    );
  }
}

/// A barra das abas centrada, com 560 de largura no máximo e uma faixa de fundo com 4 de margem
/// por dentro (as abas ficam com 552). Vai no `bottom` da AppBar, como uma TabBar normal.
class CenteredTabs extends StatelessWidget implements PreferredSizeWidget {
  const CenteredTabs({super.key, required this.tabs});

  final List<Widget> tabs;

  @override
  Size get preferredSize => const Size.fromHeight(62);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            height: 48,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TabBar(tabs: tabs),
          ),
        ),
      ),
    );
  }
}
