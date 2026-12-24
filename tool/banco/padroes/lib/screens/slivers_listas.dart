// Casos reduzidos de listas de slivers dentro de uma página que já rola (um CustomScrollView):
// `SliverList.separated` e `SliverList.builder`, com um título entre as duas. A página é uma
// só área que rola e cada lista tem a altura dos seus cartões.
//
// Achado de uma app real (ecrã dos Avisos): cada lista saía num TScrollBox dentro do TScrollBox da
// página, sem altura própria. Viam-se tiras finas dos cartões e o título de baixo por cima da
// primeira lista. Os testes de então tinham um cartão por lista e só procuravam os textos.
//
// 1: duas listas com 3 cartões cada e um título entre elas.
// 2: o mesmo com a lista dentro de um SliverPadding e os cartões com a margem do Card.
import 'package:flutter/material.dart';

class _Notice {
  const _Notice(this.title, this.body);
  final String title;
  final String body;
}

const _current = [
  _Notice('Culto de domingo', 'Reunião de todos os grupos no salão grande, às dez da manhã.'),
  _Notice('Ensaio do coro', 'Quarta-feira à noite.'),
  _Notice('Bazar de Natal', 'Traz o que puderes dar e chama os vizinhos para virem também.'),
];

const _previous = [
  _Notice('Retiro de jovens', 'Foi no último fim de semana do mês passado, na serra.'),
  _Notice('Limpeza do adro', 'Obrigado a todos.'),
  _Notice('Festa da colheita', 'As fotografias estão na entrada, ao lado do quadro dos avisos.'),
];

/// 1. Duas listas e um título entre elas, numa página com slivers.
class SliverNoticesScreen extends StatefulWidget {
  const SliverNoticesScreen({super.key});

  @override
  State<SliverNoticesScreen> createState() => _SliverNoticesScreenState();
}

class _SliverNoticesScreenState extends State<SliverNoticesScreen> {
  final _now = [..._current];
  final _before = [..._previous];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Avisos')),
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(
            child: Padding(padding: EdgeInsets.all(12), child: Text('Atuais')),
          ),
          SliverList.separated(
            itemCount: _now.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => Container(
              color: Colors.amber,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(_now[i].title), const SizedBox(height: 8), Text(_now[i].body)],
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: Padding(padding: EdgeInsets.all(12), child: Text('Anteriores')),
          ),
          SliverList.builder(
            itemCount: _before.length,
            itemBuilder: (context, i) => Container(
              color: Colors.teal,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(_before[i].title), const SizedBox(height: 8), Text(_before[i].body)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 2. A lista dentro de um SliverPadding, com cartões (Card) e um título por baixo.
class SliverPaddedNoticesScreen extends StatefulWidget {
  const SliverPaddedNoticesScreen({super.key});

  @override
  State<SliverPaddedNoticesScreen> createState() => _SliverPaddedNoticesScreenState();
}

class _SliverPaddedNoticesScreenState extends State<SliverPaddedNoticesScreen> {
  final _now = [..._current];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Avisos com margem')),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.separated(
              itemCount: _now.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) => Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [Text(_now[i].title), const SizedBox(height: 8), Text(_now[i].body)],
                  ),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: Padding(padding: EdgeInsets.all(12), child: Text('Fim dos avisos')),
          ),
        ],
      ),
    );
  }
}

// 3: SliverFillRemaining(child: ListView(children: […])) depois de um título (o padrão do
//    cupertino_gallery). O ListView saía num TScrollBox dentro do da página, com a altura de
//    omissão: as linhas a partir da terceira ficavam cortadas ("fora da vista" na medida).
class FillRemainingListScreen extends StatelessWidget {
  const FillRemainingListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: Text('Galeria')),
          SliverFillRemaining(
            child: ListView(
              children: const [
                ListTile(title: Text('Botão')),
                ListTile(title: Text('Caixa')),
                ListTile(title: Text('Data')),
                ListTile(title: Text('Lista')),
                ListTile(title: Text('Rádio')),
                ListTile(title: Text('Texto')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// 4: Center(child: ConstrainedBox(maxWidth: 640, child: ListView(…))) como página (o padrão do
//    outra app real, FormConnection). O ListView saía num TScrollBox dentro do painel do centro,
//    com a altura de omissão: os campos e os botões ficavam cortados.
class CenteredListPageScreen extends StatelessWidget {
  const CenteredListPageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const TextField(decoration: InputDecoration(labelText: 'URL')),
              const TextField(decoration: InputDecoration(labelText: 'Token')),
              FilledButton(onPressed: () {}, child: const Text('Guardar')),
              const Text('Onde está o token?'),
            ],
          ),
        ),
      ),
    );
  }
}

// 5: uma secção da app com título (TitledSection(title:, child: ListView(…))) como página (o
//    padrão do AdminScaffold de uma app real). A secção é atravessada (o título por cima e o filho) e o
//    ListView saía num TScrollBox com a altura de omissão: as linhas de baixo ficavam cortadas.
class TitledSection extends StatelessWidget {
  const TitledSection({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title),
        Expanded(child: child),
      ],
    );
  }
}

class TitledListPageScreen extends StatelessWidget {
  const TitledListPageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TitledSection(
        title: 'Senha e biometria',
        child: ListView(
          children: const [
            ListTile(title: Text('Nova senha')),
            ListTile(title: Text('Confirmar')),
            ListTile(title: Text('Biometria')),
            ListTile(title: Text('Guardar')),
          ],
        ),
      ),
    );
  }
}

// 6: a mesma secção com um carregador (FutureBuilder) entre ela e a lista (o padrão das
//    Integrações de uma app real). O carregador vira um painel de estados e a lista é feita em código
//    num cartão: tanto o painel como a lista ficavam com a altura de omissão.
class LoadedListPageScreen extends StatelessWidget {
  const LoadedListPageScreen({super.key});

  Future<List<String>> _load() async => const ['Correio', 'Pagamentos', 'Mapas', 'Avisos'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TitledSection(
        title: 'Integrações',
        child: FutureBuilder<List<String>>(
          future: _load(),
          builder: (context, snap) {
            if (!snap.hasData) return const LinearProgressIndicator();
            return ListView(children: [for (final t in snap.data!) ListTile(title: Text(t))]);
          },
        ),
      ),
    );
  }
}
