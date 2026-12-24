// E3 da +15: um projeto com plugins não compila no Windows sem o Modo de programador, que vem desligado.
// Este diálogo explica, em português e em inglês, e tem o botão que abre as definições do Windows. O IDE
// não liga nada sozinho: quem liga é o utilizador, nas definições.
import 'package:flutter/material.dart';

import '../l10n/ide_l10n.dart';

/// Mostra o diálogo do Modo de programador. [openSettings] abre as definições de programador do Windows
/// (ms-settings:developers), pelo lançador do IDE.
Future<void> showDeveloperModeDialog(BuildContext context, {required Future<void> Function() openSettings}) =>
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('developer-mode-dialog'),
        title: Text(tr('Modo de programador do Windows')),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  'Este projeto usa componentes com plugins (por exemplo TOpenDialog, TAudioPlayer, TAudioRecorder ou TMapView). Para compilar uma app com plugins, o Flutter precisa do Modo de programador do Windows, que vem desligado.',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr(
                  'Liga-o em Definições ▸ Sistema ▸ Para programadores ▸ Modo de programador, e depois carrega outra vez em Executar. O DartRAD IDE não muda definições do Windows sozinho.',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('Fechar'))),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await openSettings();
            },
            child: Text(tr('Abrir as definições de programador')),
          ),
        ],
      ),
    );
