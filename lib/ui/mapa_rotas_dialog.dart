// m7-importador-100-7: o mapa de rotas do projeto no IDE (o rotas.json): cada caminho, o formulário que
// abre, os parâmetros e o nome; um clique abre o formulário no designer. O mapa é do Produto
// (lib/core/route_map.dart) e o importador escreve-o a partir das GoRoute (lib/core/rotas_import.dart).
import 'package:flutter/material.dart';

import '../core/route_map.dart';
import '../ide/controller.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// Mostra o mapa de rotas do projeto aberto em [ctl].
Future<void> showRouteMapDialog(BuildContext context, StudioController ctl) {
  final map = ctl.routeMap();
  return showDialog<void>(
    context: context,
    builder: (context) {
      final c = IdeColors.of(context);
      return AlertDialog(
        key: const ValueKey('route-map-dialog'),
        title: Text(tr('Mapa de rotas')),
        content: SizedBox(
          width: 560,
          child: !map.exists
              ? Text(
                  trf(
                    'O projeto não tem mapa de rotas ({0}, ao lado do .radproj). O importador escreve-o a partir das '
                    'GoRoute de um projeto Flutter; também se pode escrever à mão.',
                    [routesFile],
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final e in map.problems)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('⚠ ${trLinha(e)}', style: TextStyle(color: c.warning)),
                      ),
                    if (map.routes.isEmpty) Text(trf('O {0} não tem rotas.', [routesFile])),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final r in map.routes)
                            ListTile(
                              key: ValueKey('route-${r.path}'),
                              dense: true,
                              title: Text(r.path, style: TextStyle(fontFamily: IdeDims.monoFont)),
                              subtitle: Text(
                                [
                                  '→ ${r.form}',
                                  if (r.params.isNotEmpty) trf('parâmetros: {0}', [r.params.join(', ')]),
                                  if (r.name.isNotEmpty) trf('nome: {0}', [r.name]),
                                ].join('  ·  '),
                              ),
                              onTap: () {
                                if (ctl.openRouteForm(r)) Navigator.of(context).pop();
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('Fechar')))],
      );
    },
  );
}
