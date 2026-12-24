// Projeto ▸ Adicionar ficheiro à app (atrito 6, 1.2): escolhe um ficheiro (áudio, dados ou documento) e a pasta,
// e MOSTRA o nome final (assets/<pasta>/<nome limpo>) antes de copiar. Um ficheiro que não pode entrar mostra a
// frase fixa e não deixa adicionar. Quem copia é o controlador (addAssetFile); aqui só se escolhe.
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../core/project_assets_copy.dart';
import '../l10n/ide_l10n.dart';

/// As pastas que o diálogo oferece (as fontes ficam para o diálogo próprio delas).
const _folders = [('audio', 'Áudio'), ('data', 'Dados'), ('docs', 'Documentos')];

Future<String?> _pickFile() async {
  final f = await openFile(acceptedTypeGroups: [
    XTypeGroup(
      label: tr('Ficheiros da app'),
      extensions: const ['mp3', 'wav', 'ogg', 'm4a', 'json', 'txt', 'csv', 'md'],
    ),
  ]);
  return f?.path;
}

/// Devolve a origem escolhida e a pasta, ou null se se cancelar. [pick] troca o seletor de ficheiros (testes).
Future<({String source, String folder})?> showAddAssetDialog(BuildContext context,
    {Future<String?> Function()? pick}) {
  return showDialog<({String source, String folder})>(
    context: context,
    builder: (context) => _AddAssetDialog(pick: pick ?? _pickFile),
  );
}

class _AddAssetDialog extends StatefulWidget {
  const _AddAssetDialog({required this.pick});
  final Future<String?> Function() pick;

  @override
  State<_AddAssetDialog> createState() => _AddAssetDialogState();
}

class _AddAssetDialogState extends State<_AddAssetDialog> {
  String? source;
  String folder = 'audio';

  String? get finalName => source == null ? null : cleanAssetName(source!, folder);

  @override
  Widget build(BuildContext context) {
    final name = finalName;
    final error = Theme.of(context).colorScheme.error;
    return AlertDialog(
      title: Text(tr('Adicionar ficheiro à app')),
      content: SizedBox(
        width: 460,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Pasta')),
          const SizedBox(height: 6),
          Wrap(spacing: 8, children: [
            for (final (key, label) in _folders)
              ChoiceChip(
                label: Text(tr(label)),
                selected: folder == key,
                onSelected: (_) => setState(() => folder = key),
              ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            OutlinedButton(
              onPressed: () async {
                final f = await widget.pick();
                if (f != null && mounted) setState(() => source = f);
              },
              child: Text(tr('Escolher o ficheiro…')),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(source == null ? tr('(nenhum)') : p.basename(source!), overflow: TextOverflow.ellipsis),
            ),
          ]),
          const SizedBox(height: 12),
          if (source != null)
            name != null
                ? Text('assets/$folder/$name', key: const ValueKey('nome-final'))
                : Text(tr(kAssetCopyRefusedMessage), style: TextStyle(color: error)),
          const SizedBox(height: 8),
          Text(tr('O ficheiro é copiado para a pasta do projeto, com este nome. Nada é apagado nem substituído.')),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        FilledButton(
          onPressed: name == null ? null : () => Navigator.pop(context, (source: source!, folder: folder)),
          child: Text(tr('Adicionar')),
        ),
      ],
    );
  }
}
