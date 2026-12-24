// Casos reduzidos de linhas de ListTile que não cabem num TListTile (um widget da app à direita,
// um subtítulo que é uma coluna) e ficam uma linha de painel, e de um ConstrainedBox com altura
// mínima à volta de uma Row.
//
// Achado de uma app real (Integrações, "Últimas execuções"): o ListTile do Material 3 tem 8 de margem em
// cima e em baixo e uma altura mínima (56 numa linha, 72 em duas, 88 em três); a linha de painel
// tinha 14 fixos em cima e em baixo e ficava 5 a 6 px mais alta por linha quando o conteúdo
// passava dos 72 (o subtítulo em coluna: 80 no original).
//
// 1: linhas com título, subtítulo e pílula de estado à direita (uma com o subtítulo em coluna, de
//    duas linhas, e uma só com o título).
// 2: ConstrainedBox(constraints: BoxConstraints(minHeight: 72)) à volta de uma Row.
import 'package:flutter/material.dart';

import '../widgets/estado.dart';

/// 1. As linhas das execuções.
class PanelTileRowsScreen extends StatelessWidget {
  const PanelTileRowsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Execuções')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('sync_public'),
            subtitle: Text('Início: 10:00 · Processados: 12'),
            trailing: StatusPill(label: 'Concluído'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('send_push'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text('Início: 11:00 · Tentativas: 2'), Text('Erro: falhou o envio')],
            ),
            trailing: StatusPill(label: 'Falhou'),
          ),
          ListTile(contentPadding: EdgeInsets.zero, title: Text('cleanup'), trailing: StatusPill(label: 'Na fila')),
          Text('Fim da lista'),
        ],
      ),
    );
  }
}

/// 2. Uma linha com altura mínima dada por um ConstrainedBox.
class MinHeightRowScreen extends StatelessWidget {
  const MinHeightRowScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Altura mínima')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: const Row(children: [Icon(Icons.info_outline), SizedBox(width: 16), Text('Linha de 72')]),
          ),
          const Text('Depois da linha'),
        ],
      ),
    );
  }
}
