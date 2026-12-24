// Casos reduzidos de dois defeitos do código copiado (o que o importador não converte e deixa
// num TWidgetHost, a mostrar o código original).
//
// 1 e 2: vários filhos gerados em código ficam num host com uma coluna à volta; essa coluna
// tem de alinhar os filhos como a coluna (ou a lista) de onde vieram.
// 3: um ecrã que chama o próprio `build` (para se embrulhar no que lhe falta); o formulário não
// tem `build`.
import 'package:flutter/material.dart';

/// 1. Uma coluna que estica os filhos, com horas geradas por um ciclo que não começa em 0 (o
/// importador não o converte). No original as horas ficam encostadas à esquerda, como o título.
class StretchHoursScreen extends StatelessWidget {
  const StretchHoursScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Horas')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [const Text('Manhã'), for (var h = 8; h < 11; h++) Text('$h:00')],
        ),
      ),
    );
  }
}

/// 2. O mesmo numa lista que rola (uma lista também estica os filhos).
class ListHoursScreen extends StatelessWidget {
  const ListHoursScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Horas')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [const Text('Noite'), for (var h = 20; h < 23; h++) Text('$h:00')],
      ),
    );
  }
}

/// 3. Um ecrã com separadores que, aberto sozinho, traz o DefaultTabController dele: embrulha-se
/// e chama o próprio `build` por baixo.
class SelfTabsScreen extends StatelessWidget {
  const SelfTabsScreen({super.key, this.tabs = const [Tab(text: 'Um'), Tab(text: 'Dois')]});

  final List<Widget> tabs;

  @override
  Widget build(BuildContext context) {
    if (DefaultTabController.maybeOf(context) == null) {
      return DefaultTabController(
        length: tabs.length,
        child: Builder(builder: build),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Separadores'),
        bottom: TabBar(tabs: tabs),
      ),
      body: const Center(child: Text('Corpo')),
    );
  }
}
