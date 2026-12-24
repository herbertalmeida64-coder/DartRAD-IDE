// Caso reduzido do Board e dos Avisos do padroes: uma `SliverAppBar(title: Text(…))` simples (sem
// .large nem .medium) à cabeça de uma CustomScrollView. No Flutter é uma barra de 56 com o título
// a 16 da margem, na letra titleLarge (22); convertida, ficava um rótulo de 16 em negrito encostado
// ao canto, e o que vinha por baixo subia 33.
import 'package:flutter/material.dart';

class SliverBarScreen extends StatelessWidget {
  const SliverBarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(title: Text('Quadro')),
          SliverToBoxAdapter(child: Text('Primeira linha')),
        ],
      ),
    );
  }
}
