// O que uma ferramenta do Flutter disse, numa janela (no ecrã de boas-vindas não há painel Mensagens):
// a falha do Criar projeto (com o código, as últimas linhas da saída e o caminho) e o resultado do
// Flutter doctor. O texto seleciona-se e copia-se, para o mandar a quem ajuda.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/doctor_summary.dart';
import '../core/flutter_check.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// A falha do Criar projeto.
Future<void> showCreateFailureDialog(BuildContext context, ToolFailure f) => _show(
      context,
      title: tr('Não foi possível criar o projeto'),
      head: [
        f.message,
        if (f.code != null) trf('Código de saída: {0}', [f.code]),
        if (f.dir != null) trf('Pasta do projeto: {0}', [f.dir]),
        if (f.path != null) trf('Flutter: {0}', [f.path]),
      ],
      lines: f.lines,
    );

/// Mantém a saída completa para consulta e cópia, mesmo quando o resumo é curto.
Future<void> showDoctorResult(BuildContext context, DoctorResult result) => _show(
      context,
      title: tr('Flutter doctor'),
      fullOutput: true,
      head: [
        doctorSummary(result),
        if (result.code != 0) trf('Código de saída: {0}', [result.code]),
      ],
      lines: result.lines,
    );

Future<void> _show(BuildContext context,
    {required String title, required List<String> head, required List<String> lines, bool fullOutput = false}) {
  final all = [...head, if (lines.isNotEmpty) ...['', ...lines]].join('\n');
  return showIdeDialog<void>(
    context,
    (c) {
      final col = IdeColors.of(c);
      return AlertDialog(
        scrollable: fullOutput,
        title: Text(title),
        content: SizedBox(
          width: 640,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final h in head) Padding(padding: const EdgeInsets.only(bottom: 4), child: SelectableText(h)),
            if (lines.isNotEmpty) ...[
              const SizedBox(height: IdeDims.gap8),
              Text(fullOutput ? tr('Saída completa') : tr('Últimas linhas da saída:'),
                  style: TextStyle(fontSize: IdeDims.font, color: col.textMuted)),
              const SizedBox(height: 4),
              Container(
                constraints: const BoxConstraints(maxHeight: 280),
                decoration: BoxDecoration(color: col.surfaceAlt, border: Border.all(color: col.border)),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(8),
                  child: SelectableText(lines.join('\n'),
                      style: TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.font, color: col.text)),
                ),
              ),
            ],
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Clipboard.setData(ClipboardData(text: all)), child: Text(tr('Copiar'))),
          FilledButton(onPressed: () => Navigator.pop(c), child: Text(tr('OK'))),
        ],
      );
    },
  );
}
