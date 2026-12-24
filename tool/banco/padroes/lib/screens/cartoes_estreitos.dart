// Caso reduzido dos cartões do material_3_demo: `SizedBox(width: cardWidth, child: Card(…))` com a
// largura numa constante, dentro de um Wrap. Duas faltas: a largura só contava escrita em número, e
// o cartão, numa linha, convertia-se como linha que encolhe ao conteúdo, com a coluna de dentro a
// 360. O cartão ficava largo e o botão no canto de cima saía da janela.
import 'package:flutter/material.dart';

const double cardWidth = 115;

class NarrowCardsScreen extends StatelessWidget {
  const NarrowCardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Wrap(
        children: [
          SizedBox(
            width: cardWidth,
            child: Card(
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: IconButton(icon: const Icon(Icons.more_vert), onPressed: () {}),
                  ),
                  const Text('Elevado'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
