// O diálogo de confiança dos dados de desenho (1-1-20): antes de a pré-visualização correr o
// dartrad_design/dados.dart (código do utilizador), mostra-o por inteiro e pede que se confie nele.
// A confiança guarda-se fora do projeto com o hash do ficheiro; se ele mudar, pergunta-se outra vez.
import 'package:flutter/material.dart';

import '../l10n/ide_l10n.dart';

/// Mostra o [source] do dados.dart e pergunta se o utilizador confia nele. O foco começa em
/// Cancelar (um Enter não dá confiança por engano). Devolve true só com "Confio neste ficheiro".
Future<bool> showDesignDataTrustDialog(BuildContext context, String source) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (context) {
      final theme = Theme.of(context);
      return AlertDialog(
        title: Text(tr('Confiar nos dados de desenho?')),
        content: SizedBox(
          width: 640,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(
                'A pré-visualização corre este ficheiro do projeto (dartrad_design/dados.dart) com as permissões '
                'da tua conta. Confia só se o escreveste ou o leste.',
              )),
              const SizedBox(height: 8),
              Flexible(
                child: Container(
                  key: const ValueKey('dados-desenho-fonte'),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHigh,
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: SingleChildScrollView(
                    child: SelectableText(source, style: const TextStyle(fontFamily: 'Consolas', fontSize: 12)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(tr('Se o ficheiro mudar, volta-se a perguntar.'), style: theme.textTheme.bodySmall),
              Text(
                tr('A confiança cobre também o resto da pasta dartrad_design, o pubspec.yaml, o pubspec.lock e o '
                    'pubspec_overrides.yaml, e, num workspace do pub, os mesmos três da raiz do workspace: se algum '
                    'mudar, aparecer ou desaparecer, volta-se a perguntar. Não cobre o código dos pacotes path: (uma '
                    'mudança nele não volta a perguntar).'),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(autofocus: true, onPressed: () => Navigator.pop(context, false), child: Text(tr('Cancelar'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Confio neste ficheiro'))),
        ],
      );
    },
  );
  return r == true;
}
