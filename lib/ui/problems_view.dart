// O PAINEL PROBLEMAS do Code Insight: uma linha com as contagens e a memória do servidor de
// linguagem, por cima das Mensagens; aberta, a lista dos erros e avisos (um clique abre o ficheiro
// na linha). Só aparece com o Code Insight ligado (ou desligado pelas quedas, para o dizer).
import 'package:flutter/material.dart';

import '../core/lsp_cliente.dart';
import '../ide/code_insight.dart';
import '../ide/controller.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// O texto da linha do painel: contagens e memória.
String problemsSummary(List<CodeProblem> problems, LspState state, int? memoryBytes) {
  final errors = problems.where((x) => x.diagnostic.severity == 1).length;
  final warnings = problems.where((x) => x.diagnostic.severity == 2).length;
  final others = problems.length - errors - warnings;
  final head = switch (state) {
    LspState.starting => tr('Code Insight a arrancar…'),
    LspState.crashed => tr('Code Insight desligado (o servidor caiu duas vezes)'),
    LspState.off => tr('Code Insight parado'),
    LspState.ready => trf('Problemas: {0} erros, {1} avisos, {2} outros', [errors, warnings, others]),
  };
  final mem = memoryBytes == null ? '' : ' · ${trf('servidor {0} MB', [(memoryBytes / (1024 * 1024)).round()])}';
  return '$head$mem';
}

/// A cor de um diagnóstico no painel.
Color problemColor(IdeColors c, int severity) => switch (severity) {
  1 => c.error,
  2 => c.warning,
  _ => c.textMuted,
};

class ProblemsView extends StatefulWidget {
  const ProblemsView({super.key, required this.ctl});
  final StudioController ctl;

  @override
  State<ProblemsView> createState() => _ProblemsViewState();
}

class _ProblemsViewState extends State<ProblemsView> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final ins = widget.ctl.insight;
    if (ins == null || (!ins.enabled && ins.state != LspState.crashed)) return const SizedBox.shrink();
    final c = IdeColors.of(context);
    final problems = ins.problems;
    final style = TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.font, color: c.text);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          key: const ValueKey('problems-bar'),
          onTap: problems.isEmpty ? null : () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Row(
              children: [
                Icon(_open ? Icons.expand_more : Icons.chevron_right, size: 14, color: c.textMuted),
                const SizedBox(width: 4),
                Expanded(child: Text(problemsSummary(problems, ins.state, ins.memoryBytes), style: style)),
              ],
            ),
          ),
        ),
        if (_open && problems.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 140),
            child: ListView.builder(
              itemCount: problems.length,
              itemExtent: 19,
              itemBuilder: (context, i) {
                final pr = problems[i];
                final d = pr.diagnostic;
                final color = problemColor(c, d.severity);
                return InkWell(
                  onTap: () => widget.ctl.openFileAt(pr.path, d.line + 1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      children: [
                        Icon(d.isError ? Icons.error_outline : Icons.warning_amber_outlined, size: 13, color: color),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${widget.ctl.relPath(pr.path)}:${d.line + 1}:${d.column + 1}  ${d.message}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: style.copyWith(color: color),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        Divider(height: 1, color: c.border),
      ],
    );
  }
}
