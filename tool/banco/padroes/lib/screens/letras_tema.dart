// Casos reduzidos das letras do tema: `Theme.of(context).textTheme.headlineSmall` e
// companhia. No Material 3 nenhum destes estilos é negrito: os headline* e o titleLarge têm
// peso 400 e os titleMedium, titleSmall e label*, 500.
//
// Achado da ferramenta de fidelidade: o importador ligava o negrito a todos os title* e
// headline*, e os textos ficavam mais largos do que no original.
//
// 1: os estilos do tema, sem mais nada.
// 2: com `copyWith(fontWeight: …)`: aí o negrito é pedido pelo código, e fica.
import 'package:flutter/material.dart';

/// 1. Os estilos do tema tal como vêm.
class ThemeTextsScreen extends StatelessWidget {
  const ThemeTextsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Letras do tema')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cabeçalho pequeno', style: Theme.of(context).textTheme.headlineSmall),
          Text('Cabeçalho médio', style: Theme.of(context).textTheme.headlineMedium),
          Text('Título grande', style: Theme.of(context).textTheme.titleLarge),
          Text('Título médio', style: Theme.of(context).textTheme.titleMedium),
          Text('Título pequeno', style: Theme.of(context).textTheme.titleSmall),
          Text('Corpo', style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// 2. O negrito pedido pelo código.
class WeightedTextsScreen extends StatelessWidget {
  const WeightedTextsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pesos pedidos')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Título carregado',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          Text(
            'Título seiscentos',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          Text('Título normal', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w400)),
          const Text('Solto carregado', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
