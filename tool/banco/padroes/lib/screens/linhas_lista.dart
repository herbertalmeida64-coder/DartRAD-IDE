// Caso reduzido das linhas de lista (fidelidade do banco todo, 05/12/2026: `ListTile` → `TLabel`,
// 56/72 → 20 px, a causa das alturas de linha em 13 ecrãs). Escrito de raiz.
//
// ListTilesScreen: três ListTile fixos numa lista: com ícone, título, subtítulo e seta; com
// título e um número à direita; só com título. O importador fazia uma linha de TFlowPanel com
// TLabel e TIcon, com outras alturas e margens: os textos de baixo subiam.
import 'package:flutter/material.dart';

import '../widgets/centrados.dart';
import '../widgets/paineis.dart';

class ListTilesScreen extends StatelessWidget {
  const ListTilesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text('Ana'),
            subtitle: const Text('Tesoureira'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),
          const ListTile(title: Text('Rui'), trailing: Text('3')),
          const ListTile(title: Text('Só título')),
          const Text('Fim das linhas'),
        ],
      ),
    );
  }
}

// PlainListScreen e SpacedColumnScreen (mesma medida): os filhos de um ListView, e os da Column
// de um SingleChildScrollView, ficam encostados uns aos outros (ou com o `spacing` da Column).
// O TScrollBox ficava com o Gap de omissão (8): cada texto descia 8 px por linha.

class PlainListScreen extends StatelessWidget {
  const PlainListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [Text('Faturado'), Text('este mês'), Text('Por faturar'), Text('Custos')],
      ),
    );
  }
}

class SpacedColumnScreen extends StatelessWidget {
  const SpacedColumnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [Text('Primeiro'), Text('Segundo'), Text('Terceiro')],
        ),
      ),
    );
  }
}

// NoticeCardScreen (mesma medida, o cartão dos Avisos de uma app real): os espaços entre os filhos são
// 12, 6 e 10, os dois últimos dentro de `if (…) ...[SizedBox, Text]`. O importador punha um Gap
// único de 12 entre todos, e cada grupo condicional ficava com o seu espaço e mais esses 12.
class NoticeCardScreen extends StatelessWidget {
  const NoticeCardScreen({super.key, this.preview = 'Ensaio às 19h', this.when = 'Sábado'});

  final String preview;
  final String when;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Categoria'),
            const SizedBox(height: 12),
            const Text('Título do aviso'),
            if (preview.isNotEmpty) ...[const SizedBox(height: 6), Text(preview)],
            if (when.isNotEmpty) ...[const SizedBox(height: 10), Text(when)],
            const Text('Fim do cartão'),
          ],
        ),
      ),
    );
  }
}

// StudyCardsScreen (mesma medida, os cartões dos Estudos de uma app real): o conteúdo do cartão é uma
// variável do build (`final content = Padding(…)`) dentro de um InkWell. O importador não via o
// Padding através da variável e punha mais 12 de margem no cartão (antes, a de omissão, 8).
class StudyCard extends StatelessWidget {
  const StudyCard({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.all(14),
      child: Row(children: [Expanded(child: Text(title))]),
    );
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(onTap: () {}, child: content),
    );
  }
}

class StudyCardsScreen extends StatelessWidget {
  const StudyCardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: const [
          StudyCard(title: 'Estudo de Marcos'),
          StudyCard(title: 'Estudo de Rute'),
          Text('Fim dos estudos'),
        ],
      ),
    );
  }
}

// PillScreen (mesma medida, a pílula "Encerrado" dos Avisos de uma app real): Container com padding de
// 10 na horizontal e 5 na vertical à volta de uma linha que encolhe. O importador punha 10 nos
// quatro lados: a pílula ficava 10 px mais alta e o que vinha a seguir descia.
class PillScreen extends StatelessWidget {
  const PillScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(99)),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [Icon(Icons.event_busy, size: 16), SizedBox(width: 4), Text('Encerrado')],
            ),
          ),
          const Text('Depois da pílula'),
        ],
      ),
    );
  }
}

// SidePaddingScreen (mesma medida; os Estudos, os papéis da Equipe e as Integrações de uma app real):
//  - um cartão com Padding(symmetric(horizontal: 14, vertical: 12)) (saía 14 nos quatro lados);
//  - CheckboxListTile com contentPadding: EdgeInsets.zero (não cabia no TListTile: 64 contra 72);
//  - ListTile com contentPadding: EdgeInsets.zero e um subtítulo em coluna (fica na linha de
//    TFlowPanel: tinha 12 nos quatro lados e 2 entre o título e o subtítulo).
class SidePaddingScreen extends StatefulWidget {
  const SidePaddingScreen({super.key});

  @override
  State<SidePaddingScreen> createState() => _SidePaddingScreenState();
}

class _SidePaddingScreenState extends State<SidePaddingScreen> {
  bool _editor = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: [
          const Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [Expanded(child: Text('Estudo da semana'))]),
            ),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _editor,
            title: const Text('Editor'),
            subtitle: const Text('Pode publicar avisos'),
            onChanged: (v) => setState(() => _editor = v ?? false),
          ),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Correio'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text('Ligado'), Text('Verificado hoje')],
            ),
          ),
          const Text('Fim das margens'),
        ],
      ),
    );
  }
}

// OneSpacerScreen (mesma medida; o +12 das alturas de linha): um só SizedBox(height: 12) entre
// o primeiro filho e o segundo, e os seguintes encostados. O importador fazia do espaçador o Gap
// da lista toda: os dois textos de baixo ficavam também 12 px afastados.
class OneSpacerScreen extends StatelessWidget {
  const OneSpacerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Text('Cabeçalho'),
          SizedBox(height: 12),
          Text('Período: trimestre'),
          Text('Datas pedidas: 0'),
          Text('Fim'),
        ],
      ),
    );
  }
}

// TopPaddingListScreen (mesma medida; o FormSeries): um ListView com fromLTRB(16, 8, 16, 24),
// 8 em cima e 24 em baixo. Com o PaddingVertical do maior lado, o conteúdo descia 16 px.
class TopPaddingListScreen extends StatelessWidget {
  const TopPaddingListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: const [Text('Primeira linha'), Text('Segunda linha')],
      ),
    );
  }
}

// CenterBodyScreen (mesma medida; padroes/FormFab e FormMessages): Center(child: Text) como o
// corpo da página. No Flutter o texto fica ao meio do ecrã; o convertido punha-o em cima.
class CenterBodyScreen extends StatelessWidget {
  const CenterBodyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Sem contas')));
  }
}

// SpacersInAppListScreen (calibração da Interface, 06/12: o Sobre de uma app real): uma lista da app
// (CenteredList, noutro ficheiro) com espaçadores escritos de alturas diferentes. O contentor
// convertido ficava com o Gap 12 de omissão E com os espaçadores: cada espaço com +12.
class SpacersInAppListScreen extends StatelessWidget {
  const SpacersInAppListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CenteredList(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Nome da app'),
          const Text('Versão 1.0'),
          const SizedBox(height: 12),
          const Text('Sobre o conteúdo'),
          const SizedBox(height: 16),
          const Text('Atribuições'),
          const SizedBox(height: 4),
          const Text('Ícones'),
          const SizedBox(height: 16),
          FilledButton(onPressed: () {}, child: const Text('Licenças')),
        ],
      ),
    );
  }
}

// PanelSectionsScreen (a administração de uma app real, 06/12): uma lista da app com margem própria
// (fromLTRB(12, 12, 12, 96)) e secções em cartão da app com `...children` e margem só em baixo.
// O contentor convertido ficava com 16 de margem e Gap 12 (entre as secções e dentro delas).
class PanelSectionsScreen extends StatelessWidget {
  const PanelSectionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PanelList(
        children: [
          PanelSection(
            title: 'Senha',
            children: [
              const Text('Mínimo de oito caracteres'),
              FilledButton(onPressed: () {}, child: const Text('Salvar')),
            ],
          ),
          const PanelSection(title: 'Biometria', children: [Text('Desligada')]),
        ],
      ),
    );
  }
}
