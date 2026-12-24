// Um widget "da app" usado pelos casos de lib/screens/titulo_grande.dart. Fica noutro ficheiro
// de propósito: o importador converte um ecrã de cada vez e deste só vê o nome e os argumentos.
// Escrito de raiz; o feitio é o de uma página com o título grande do Material 3 por cima do que
// recebe em `slivers`.
import 'package:flutter/material.dart';

/// Uma página que rola, com o título grande à cabeça.
class BigTitlePage extends StatelessWidget {
  const BigTitlePage({super.key, required this.title, required this.slivers});

  final String title;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar.large(title: Text(title)),
        ...slivers,
      ],
    );
  }
}

/// Uma página que rola, com o título grande e botões na barra (as `actions` da SliverAppBar).
/// (Casos de lib/screens/detalhe_moldura.dart.)
class ActionsTitlePage extends StatelessWidget {
  const ActionsTitlePage({super.key, required this.title, this.actions = const [], required this.slivers});

  final String title;
  final List<Widget> actions;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar.large(title: Text(title), actions: actions),
        ...slivers,
      ],
    );
  }
}

/// A largura de leitura das páginas largas (numa constante, como numa app a sério).
const double kReadingWidth2 = 600;

/// Uma página que rola, com o título grande e o que recebe numa margem: 16 dos lados no
/// telemóvel (mais, para centrar com [maxWidth], em ecrãs largos), 8 em cima e 32 em baixo.
/// (Caso 5.)
class PaddedTitlePage extends StatelessWidget {
  const PaddedTitlePage({super.key, required this.title, required this.slivers, this.maxWidth = 1100});

  final String title;
  final List<Widget> slivers;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar.large(title: Text(title)),
        SliverLayoutBuilder(
          builder: (context, c) {
            final side = ((c.crossAxisExtent - maxWidth) / 2).clamp(16.0, double.infinity);
            return SliverPadding(
              padding: EdgeInsets.fromLTRB(side, 8, side, 32),
              sliver: SliverMainAxisGroup(slivers: slivers),
            );
          },
        ),
      ],
    );
  }
}
