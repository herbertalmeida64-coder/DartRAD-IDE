// Widgets "da app" usados pelos casos de lib/screens/larguras_tenda.dart. Ficam noutro ficheiro
// de propósito: o importador converte um ecrã de cada vez e destes só vê o nome e os argumentos,
// como acontece com os widgets partilhados de uma app a sério. Escritos de raiz; o feitio é o de
// um painel de administração (lista com largura máxima, secções com título, pílulas de estado)
// e de um logótipo com tamanho próprio.
import 'package:flutter/material.dart';

/// Uma lista que rola, com o conteúdo ao centro e 820 de largura no máximo.
class WideList extends StatelessWidget {
  const WideList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ],
    );
  }
}

/// Um cartão com título, que agrupa o que vem a seguir.
class TitledSection extends StatelessWidget {
  const TitledSection({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Uma pílula com um estado: tem a largura do texto (com a letra dela, esteja onde estiver).
class StatePill extends StatelessWidget {
  const StatePill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: const TextStyle(fontSize: 12, letterSpacing: 0)),
    );
  }
}

/// Um logótipo redondo com [size] de lado. Com mais espaço do que isso, fica com o tamanho dele;
/// obrigado a uma largura (um pai que estica), cresce com ela, como uma imagem.
class RoundLogo extends StatelessWidget {
  const RoundLogo({super.key, this.size = 150});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: size, maxHeight: size),
      child: AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
