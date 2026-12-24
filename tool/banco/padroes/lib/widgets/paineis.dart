// Widgets "da app" para o caso PanelSectionsScreen de lib/screens/linhas_lista.dart (06/12).
// Ficam noutro ficheiro de propósito: o importador converte um ecrã de cada vez e destes só vê o
// nome e os argumentos, como com os widgets partilhados de uma app a sério. Escritos de raiz; o
// padrão é o de um painel de administração: uma lista com margem própria e secções em cartão.
import 'package:flutter/material.dart';

/// Uma lista que rola, com margem própria (mais em baixo, para um botão flutuante) e os filhos
/// numa coluna centrada, sem espaço entre eles.
class PanelList extends StatelessWidget {
  const PanelList({super.key, required this.children});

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

/// A moldura das páginas do painel: a barra de cima com o título e as ações, e o corpo.
class PanelScaffold extends StatelessWidget {
  const PanelScaffold({super.key, required this.title, required this.body, this.actions});

  final String title;
  final Widget body;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: SafeArea(top: false, child: body),
    );
  }
}

/// Um cartão com título que agrupa campos; o espaço até ao seguinte é a margem de baixo.
class PanelSection extends StatelessWidget {
  const PanelSection({super.key, required this.title, required this.children});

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
