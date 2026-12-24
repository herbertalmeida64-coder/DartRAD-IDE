// O F2 no editor (m5-ide-1-2-5): pede o nome novo e, antes de aplicar, mostra a lista dos ficheiros e
// o número de alterações. Aplica tudo ou nada; Editar ▸ Desfazer a mudança de nome repõe tudo.
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../ide/controller.dart';
import '../ide/symbol_rename.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// F2 sobre o nome em [offset] de [code].
Future<void> showSymbolRename(BuildContext context, StudioController ctl, TextEditingController code, int offset) async {
  final prep = await ctl.prepareSymbolRename(code, offset);
  final name = prep.name;
  if (name == null) {
    ctl.log(prep.refusal ?? tr('Este nome não se pode mudar aqui.'), MsgKind.warning);
    return;
  }
  if (!context.mounted) return;
  final newName = await _askName(context, name);
  if (newName == null || newName == name || !context.mounted) return;
  final plan = await ctl.planSymbolRename(code, offset, newName);
  final refused = plan.refusal;
  if (refused != null) {
    ctl.log(refused, MsgKind.warning);
    return;
  }
  if (!context.mounted) return;
  final root = ctl.project?.dir ?? '';
  final ok = await showIdeDialog<bool>(
    context,
    (c) => AlertDialog(
      key: const ValueKey('f2-confirmar'),
      title: Text(trf('Mudar "{0}" para "{1}"', [name, newName])),
      content: SizedBox(
        width: 560,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(trf('{0} alterações em {1} ficheiro(s):', [plan.changes, plan.files.length])),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final e in plan.files.entries)
                    Text('${p.relative(e.key, from: root)}  (${e.value.length})'),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancelar'))),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Mudar'))),
      ],
    ),
  );
  if (ok == true) ctl.applySymbolRename(plan);
}

/// A caixa do nome novo: começa com o atual e só aceita um identificador Dart válido.
Future<String?> _askName(BuildContext context, String current) {
  final tc = TextEditingController(text: current)
    ..selection = TextSelection(baseOffset: 0, extentOffset: current.length);
  return showIdeDialog<String>(
    context,
    owned: [tc],
    (c) => StatefulBuilder(
      builder: (c, setState) {
        final v = tc.text.trim();
        final ok = isDartIdentifier(v);
        return AlertDialog(
          key: const ValueKey('f2-nome'),
          title: Text(trf('Mudar o nome de "{0}"', [current])),
          content: SizedBox(
            width: 420,
            child: TextField(
              key: const ValueKey('f2-nome-campo'),
              controller: tc,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              onSubmitted: ok ? (_) => Navigator.pop(c, v) : null,
              decoration: InputDecoration(
                labelText: tr('Nome novo'),
                errorText: ok || v.isEmpty ? null : tr('Não é um nome válido em Dart.'),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Cancelar'))),
            FilledButton(onPressed: ok ? () => Navigator.pop(c, v) : null, child: Text(tr('Seguinte'))),
          ],
        );
      },
    ),
  );
}

/// Ctrl+. sobre [offset] de [code]: a lista das correções (só quickfix e organizar os import); só se
/// aplica a que o utilizador escolher, e não há "corrigir tudo".
Future<void> showQuickFixes(BuildContext context, StudioController ctl, TextEditingController code, int offset) async {
  final list = await ctl.codeActionsAt(code, offset);
  if (!context.mounted) return;
  if (list.isEmpty) {
    ctl.log(tr('Sem correções para aqui.'), MsgKind.info);
    return;
  }
  final chosen = await showIdeDialog<CodeActionItem>(
    context,
    (c) => AlertDialog(
      key: const ValueKey('ctrl-ponto'),
      title: Text(tr('Correções rápidas')),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final a in list)
              TextButton(
                style: TextButton.styleFrom(alignment: Alignment.centerLeft),
                onPressed: () => Navigator.pop(c, a),
                child: Text(a.title),
              ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Cancelar')))],
    ),
  );
  if (chosen != null) await ctl.applyCodeAction(chosen);
}
