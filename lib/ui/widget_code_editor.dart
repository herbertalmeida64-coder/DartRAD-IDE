// O editor do WidgetCode de um TWidgetHost (m5-ide-1-2-3): várias linhas, com o realce do Dart, e
// validado pelo analisador (só parse, igual com o Code Insight desligado). Com erros não se grava: o
// erro aparece por baixo. Vazio grava-se (o host fica sem código, como antes).
import 'package:flutter/material.dart';

import '../core/host_args.dart';
import '../ide/code_highlight.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// Abre o editor com [code]; devolve o código novo, ou null se cancelado.
Future<String?> showWidgetCodeEditor(BuildContext context, String title, String code) {
  final tc = DartCodeController(text: code);
  return showIdeDialog<String>(
    context,
    owned: [tc],
    (c) => StatefulBuilder(builder: (c, setState) {
      final col = IdeColors.of(c);
      final text = tc.text.replaceAll('\r', '');
      final read = text.trim().isEmpty ? null : hostArgs(text);
      final error = read?.error;
      final detail = read?.detail;
      return AlertDialog(
        title: Text(trf('Código do host — {0}', [title])),
        content: SizedBox(
          width: 640,
          height: 360,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: TextField(
                controller: tc,
                autofocus: true,
                maxLines: null,
                expands: true,
                onChanged: (_) => setState(() {}),
                textAlignVertical: TextAlignVertical.top,
                style: TextStyle(
                    fontFamily: IdeDims.monoFont, fontSize: IdeDims.fontLarge, height: 1.4, color: col.text),
              ),
            ),
            const SizedBox(height: IdeDims.gap8),
            if (error != null)
              Text(trf('Não se grava: {0}', [detail == null ? tr(error) : '${tr(error)}  $detail']),
                  style: TextStyle(fontSize: IdeDims.font, color: col.error))
            else
              IdeNote(tr('Uma só expressão Flutter. Os literais editam-se também no inspetor.')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Cancelar'))),
          FilledButton(
            onPressed: error == null ? () => Navigator.pop(c, text) : null,
            child: Text(tr('OK')),
          ),
        ],
      );
    }),
  );
}
