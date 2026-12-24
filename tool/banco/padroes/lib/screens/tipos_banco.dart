// Casos reduzidos dos tipos em falta que o importador punha no código gerado do banco
// (05/12/2026). Dos 21 que o portão contava nos 17 projetos, 8 vinham do original (um campo
// declarado assim, uma página genérica copiada para um host, a palavra dentro de um texto) e
// 13 era o importador que os punha. São estes dois feitios:
//
//  1. NewsTabScreen (platform_design, 9): constantes `static const` SEM tipo na classe do
//     StatefulWidget (`static const title = 'News'`). Viravam "parâmetros do widget" sem tipo
//     no formulário, que ninguém usa: o State lê-as por `NewsTabScreen.title`.
//  2. TripSummaryScreen (compass_app, 4): variáveis do build declaradas por um padrão de objeto
//     (`final TripConfig(:continent, :guests) = config;`). O padrão não diz o tipo; quem o sabe
//     é o analisador.
import 'package:flutter/material.dart';

// 1 ------------------------------------------------------------------------------------------

class NewsTabScreen extends StatefulWidget {
  static const title = 'Notícias';
  static const tabIcon = Icon(Icons.library_books);

  const NewsTabScreen({super.key});

  @override
  State<NewsTabScreen> createState() => _NewsTabScreenState();
}

class _NewsTabScreenState extends State<NewsTabScreen> {
  static const _itemsLength = 3;

  int _read = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(NewsTabScreen.title)),
      body: Column(
        children: [
          NewsTabScreen.tabIcon,
          Text('Lidas: $_read de $_itemsLength'),
          TextButton(
            onPressed: () => setState(() => _read = (_read + 1) % (_itemsLength + 1)),
            child: const Text('Ler'),
          ),
        ],
      ),
    );
  }
}

// 2 ------------------------------------------------------------------------------------------

class TripConfig {
  const TripConfig({this.continent, this.guests, this.nights = 1});

  final String? continent;
  final int? guests;
  final int nights;
}

class TripSummaryScreen extends StatelessWidget {
  const TripSummaryScreen({super.key, this.config = const TripConfig(continent: 'Europa', guests: 2)});

  final TripConfig config;

  @override
  Widget build(BuildContext context) {
    final TripConfig(:continent, :guests, :nights) = config;
    if (continent == null || guests == null) {
      return const Scaffold(body: Center(child: Text('Escolhe o destino')));
    }
    return Scaffold(
      body: Column(
        children: [Text('Destino: $continent'), Text('Pessoas: ${guests + 0}'), Text('Noites: ${nights * 1}')],
      ),
    );
  }
}
