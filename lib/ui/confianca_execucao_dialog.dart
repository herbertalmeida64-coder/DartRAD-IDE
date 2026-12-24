// O aviso de confiança para executar um projeto que não foi criado neste PC (reports/desenho-aviso-confianca.md):
// antes de Executar, Compilar e Testes (e no fim de importar), diz que o projeto corre Dart que veio de fora,
// lista o Dart livre dos formulários (as primeiras 50) e diz sempre quantos .dart do projeto não foram verificados.
// O foco começa em Cancelar: um Enter não dá confiança por engano. A confiança guarda-se fora do projeto.
import 'package:flutter/material.dart';

import '../core/confianca_execucao.dart';
import '../core/janela_frente.dart';
import '../l10n/ide_l10n.dart';

String _summary(ExecutionTrustReport r) {
  final parts = <String>[
    if (r.count('code') > 0) trf('{0} ações «Código Dart»', [r.count('code')]),
    if (r.count('expr') > 0) trf('{0} expressões', [r.count('expr')]),
    if (r.count('interpolation') > 0) trf('{0} textos com expressões dentro', [r.count('interpolation')]),
    if (r.count('widget') > 0) trf('{0} widgets escritos à mão', [r.count('widget')]),
  ];
  return parts.isEmpty ? tr('Sem Dart livre nos formulários.') : trf('Encontrámos: {0}.', [parts.join(', ')]);
}

String _kindLabel(String kind) => switch (kind) {
  'code' => tr('Código Dart'),
  'expr' => tr('Expressão'),
  'interpolation' => tr('Texto com expressão'),
  _ => tr('Widget à mão'),
};

String _explain(String action) => switch (action) {
  'build' => tr(
    'Compilá-lo corre código que veio dentro do projeto, incluindo texto dos formulários que parece dados mas é '
    'código. Só avances se confias em quem o fez.',
  ),
  'test' => tr(
    'Correr os testes corre código Dart que veio dentro do projeto, incluindo texto dos formulários que parece '
    'dados mas é código. Só avances se confias em quem o fez.',
  ),
  'import' => tr(
    'O projeto importado traz código Dart de fora, incluindo texto dos formulários que parece dados mas é '
    'código. O código da app de origem fica nos ficheiros .dart das unidades, que a marca não verifica. Se '
    'confias, não se volta a perguntar até um destes ficheiros mudar; se não, pergunta-se no primeiro Executar.',
  ),
  _ => tr(
    'Executá-lo corre código Dart que veio dentro do projeto, incluindo texto dos formulários que parece dados '
    'mas é código. Só avances se confias em quem o fez.',
  ),
};

/// O botão de aceitar: com .dart_tool ou build vindos de fora, diz que o IDE os apaga (é o utilizador que carrega).
String _acceptLabel(String action, bool foreign) {
  if (!foreign) return tr('Executar mesmo assim');
  return switch (action) {
    'build' => tr('Apagar .dart_tool e build e compilar'),
    'test' => tr('Apagar .dart_tool e build e correr os testes'),
    _ => tr('Apagar .dart_tool e build e executar'),
  };
}

/// Mostra o aviso e devolve true só se o utilizador aceitar («Executar mesmo assim»; na importação, «Sim»).
/// [action] é 'run', 'build', 'test' ou 'import'.
/// [toFront] traz a janela do IDE à frente antes de perguntar (o aviso nunca fica escondido atrás de outra janela);
/// nos testes, outro.
Future<bool> showExecutionTrustDialog(BuildContext context, ExecutionTrustReport report, String action,
    {void Function()? toFront}) async {
  (toFront ?? bringIdeWindowToFront)();
  final import = action == 'import';
  final shown = report.items.take(executionTrustListLimit).toList();
  final more = report.items.length - shown.length;
  final r = await showDialog<bool>(
    context: context,
    builder: (context) {
      final theme = Theme.of(context);
      return AlertDialog(
        title: Text(import ? tr('Confias neste projeto?') : tr('Este projeto não foi criado neste PC')),
        content: SizedBox(
          width: 680,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_explain(action)),
              if (report.projectDir.isNotEmpty) ...[
                const SizedBox(height: 4),
                SelectableText(report.projectDir, style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: 8),
              Text(_summary(report)),
              if (report.foreignArtifacts)
                Text(
                  tr('O projeto traz pastas geradas de fora (há .dart_tool/build vindos de fora): o botão apaga-as e o '
                      'IDE faz um pub get antes de executar.'),
                  style: TextStyle(fontWeight: FontWeight.w600, color: theme.colorScheme.error),
                ),
              Text(
                trf('{0} ficheiros .dart do projeto não foram verificados.', [report.dartFiles]),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (report.pathDartFiles > 0)
                Text(
                  trf('{0} ficheiros .dart de dependências path: também não foram verificados.', [report.pathDartFiles]),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              if (report.coveredBuild.isNotEmpty)
                Text(
                  trf('Corre na compilação e fica coberto pela confiança (ficheiros): {0}.', [
                    [for (final e in report.coveredBuild.entries) '${e.key} ${e.value}'].join(', '),
                  ]),
                  style: theme.textTheme.bodySmall,
                ),
              if (report.unpinnedGit.isNotEmpty)
                Text(
                  trf('Dependências git: sem commit fixo no pubspec.lock ({0}): esta confiança não fica guardada, '
                      'pergunta-se de cada vez.', [report.unpinnedGit.join(', ')]),
                  style: TextStyle(fontWeight: FontWeight.w600, color: theme.colorScheme.error),
                ),
              if (report.dependencies.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(tr('Dependências de fora (o pubspec):'), style: theme.textTheme.bodySmall),
                SelectableText(report.dependencies.join('\n'),
                    key: const ValueKey('confianca-dependencias'),
                    style: const TextStyle(fontFamily: 'Consolas', fontSize: 12)),
              ],
              if (shown.isNotEmpty) ...[
                const SizedBox(height: 8),
                Flexible(
                  child: Container(
                    key: const ValueKey('confianca-lista'),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHigh,
                      border: Border.all(color: theme.colorScheme.outlineVariant),
                    ),
                    padding: const EdgeInsets.all(8),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final i in shown)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_kindLabel(i.kind)} — ${i.where}'
                                    '${i.lines > 1 ? trf(' ({0} linhas)', [i.lines]) : ''}'
                                    '${i.truncated ? tr(' (cortado)') : ''}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: i.lines > 1 ? theme.colorScheme.error : null,
                                    ),
                                  ),
                                  SelectableText(i.text, style: const TextStyle(fontFamily: 'Consolas', fontSize: 12)),
                                ],
                              ),
                            ),
                          if (more > 0) Text(trf('e mais {0}', [more])),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                tr(
                  'A confiança cobre os formulários, o .radproj, o dartrad_design, os pubspec, a pasta hook e tudo o '
                  'que corre em windows e android (menos o gerado e os dados), e o mesmo nas dependências path:: se '
                  'algum mudar, volta-se a perguntar. Os ficheiros .dart de lib e test não entram.',
                ),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, false),
            child: Text(import ? tr('Não') : tr('Cancelar')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              import ? (report.foreignArtifacts ? tr('Sim, apagar .dart_tool e build') : tr('Sim')) : _acceptLabel(action, report.foreignArtifacts),
            ),
          ),
        ],
      );
    },
  );
  return r == true;
}
