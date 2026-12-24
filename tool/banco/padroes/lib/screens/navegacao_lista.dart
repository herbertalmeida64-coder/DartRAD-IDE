// Caso reduzido do AppShell de um projeto real: a barra de navegação com os destinos de um `for`
// sobre uma lista da classe (não se converte num TNavigationBar e perdia-se inteira) e um botão
// flutuante com texto guardado numa variável com uma condição (num host de 120, saía pela
// direita).
import 'package:flutter/material.dart';

import '../widgets/estado.dart';

/// Um widget da app à volta do Scaffold (o UnsplashNotice do desktop_photo_search): a barra de
/// título e o botão flutuante perdiam-se.
class WrappedScaffoldScreen extends StatelessWidget {
  const WrappedScaffoldScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return NoticeFrame(
      child: Scaffold(
        appBar: AppBar(title: const Text('Fotografias')),
        body: const Center(child: Text('Procura com o botão')),
        floatingActionButton: FloatingActionButton(
          onPressed: () {},
          tooltip: 'Procurar',
          child: const Icon(Icons.search),
        ),
      ),
    );
  }
}

class ListNavShellScreen extends StatelessWidget {
  const ListNavShellScreen({super.key, this.hasOwnFab = false});
  final bool hasOwnFab;

  static const _tabs = [
    (icon: Icons.home_outlined, label: 'Início'),
    (icon: Icons.event_outlined, label: 'Agenda'),
    (icon: Icons.more_horiz, label: 'Mais'),
  ];

  @override
  Widget build(BuildContext context) {
    final fab = hasOwnFab
        ? null
        : FloatingActionButton.extended(
            onPressed: () {},
            icon: const Icon(Icons.add),
            label: const Text('Novo atendimento'),
          );
    return Scaffold(
      body: const Center(child: Text('Conteúdo')),
      floatingActionButton: fab,
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (_) {},
        destinations: [
          for (final t in _tabs) NavigationDestination(icon: Icon(t.icon), label: t.label),
        ],
      ),
    );
  }
}
