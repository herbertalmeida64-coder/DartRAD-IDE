// Projeto ▸ Ícone da app… (m6-plataformas-1-3-3): o ícone das apps geradas. O do Flutter (o de origem),
// uma de 6 formas neutras com uma cor, a inicial do nome sobre uma forma, ou uma imagem minha (PNG
// quadrado, de 512 a 4096 píxeis, até 4 MB). Só devolve a escolha: quem a escreve é o controlador.
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../core/app_icon.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// As cores que se podem escolher.
const _colors = [
  0xFF0B5CAD, 0xFF1565C0, 0xFF00897B, 0xFF2E7D32, 0xFFF9A825, 0xFFEF6C00,
  0xFFC62828, 0xFFAD1457, 0xFF6A1B9A, 0xFF37474F, 0xFF5D4037, 0xFF212121,
];

/// Abre a escolha do ícone, a começar por [current]; [projectName] dá a inicial. Null se cancelado.
Future<AppIconChoice?> showAppIconDialog(BuildContext context,
    {required AppIconChoice current, required String projectName}) {
  var kind = current.kind;
  var shape = current.shape;
  var color = current.color;
  var file = current.file;
  final initial = appIconInitial(projectName);
  AppIconChoice choice() => AppIconChoice(
        kind: kind,
        shape: shape,
        color: color,
        text: kind == AppIconKind.initial ? initial : '',
        file: kind == AppIconKind.file ? file : null,
      );
  return showIdeDialog<AppIconChoice>(
    context,
    (c) => StatefulBuilder(builder: (c, setState) {
      final col = IdeColors.of(c);
      final ok = switch (kind) {
        AppIconKind.initial => initial.isNotEmpty,
        AppIconKind.file => file != null,
        _ => true,
      };
      Widget kindTile(AppIconKind k, String label) =>
          RadioListTile<AppIconKind>(dense: true, value: k, title: Text(label));
      return AlertDialog(
        title: Text(tr('Ícone da app')),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: RadioGroup<AppIconKind>(
                    groupValue: kind,
                    onChanged: (v) => setState(() => kind = v ?? kind),
                    child: Column(children: [
                      kindTile(AppIconKind.flutter, tr('O do Flutter (repõe os ícones de origem)')),
                      kindTile(AppIconKind.neutral, tr('Uma forma neutra')),
                      kindTile(AppIconKind.initial, trf('A inicial do nome ({0})', [initial.isEmpty ? '—' : initial])),
                      kindTile(AppIconKind.file, tr('Uma imagem minha (PNG)')),
                    ]),
                  ),
                ),
                const SizedBox(width: IdeDims.gap8),
                SizedBox(
                  key: const ValueKey('icone-previa'),
                  width: 96,
                  height: 96,
                  child: kind == AppIconKind.flutter || kind == AppIconKind.file
                      ? Icon(kind == AppIconKind.file ? Icons.image_outlined : Icons.flutter_dash, size: 64, color: col.icon)
                      : CustomPaint(painter: _AppIconPainter(choice())),
                ),
              ]),
              if (kind == AppIconKind.neutral || kind == AppIconKind.initial) ...[
                const SizedBox(height: IdeDims.gap8),
                Text(tr('Forma'), style: TextStyle(fontSize: IdeDims.font, color: col.textMuted)),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (var i = 0; i < appIconShapes; i++)
                    InkWell(
                      key: ValueKey('forma-$i'),
                      onTap: () => setState(() => shape = i),
                      child: Container(
                        width: 44,
                        height: 44,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          border: Border.all(color: shape == i ? col.accent : col.border, width: shape == i ? 2 : 1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: CustomPaint(painter: _AppIconPainter(AppIconChoice(kind: AppIconKind.neutral, shape: i, color: color))),
                      ),
                    ),
                ]),
                const SizedBox(height: IdeDims.gap8),
                Text(tr('Cor'), style: TextStyle(fontSize: IdeDims.font, color: col.textMuted)),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final k in _colors)
                    InkWell(
                      key: ValueKey('cor-$k'),
                      onTap: () => setState(() => color = k),
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: Color(k),
                          shape: BoxShape.circle,
                          border: Border.all(color: color == k ? col.accent : col.border, width: color == k ? 3 : 1),
                        ),
                      ),
                    ),
                ]),
              ],
              if (kind == AppIconKind.file) ...[
                const SizedBox(height: IdeDims.gap8),
                Row(children: [
                  OutlinedButton(
                    onPressed: () async {
                      final f = await openFile(acceptedTypeGroups: [
                        XTypeGroup(label: tr('Imagens PNG'), extensions: const ['png']),
                      ]);
                      if (f != null) setState(() => file = f.path);
                    },
                    child: Text(tr('Escolher o PNG…')),
                  ),
                  const SizedBox(width: IdeDims.gap8),
                  Expanded(child: Text(file ?? tr('(nenhum)'), overflow: TextOverflow.ellipsis)),
                ]),
                const SizedBox(height: 4),
                IdeNote(trf('Quadrado, de {0} a {1} píxeis de lado, até {2} MB.',
                    [appIconMinSide, appIconMaxSide, appIconMaxFileBytes ~/ (1024 * 1024)])),
              ],
              const SizedBox(height: IdeDims.gap8),
              IdeNote(tr('Escreve os ícones do Windows, do Android e da Web deste projeto. A primeira vez guarda os de '
                  'origem em dartrad/icones_de_origem; "O do Flutter" repõe-nos.')),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Cancelar'))),
          FilledButton(onPressed: ok ? () => Navigator.pop(c, choice()) : null, child: Text(tr('Aplicar'))),
        ],
      );
    }),
  );
}

class _AppIconPainter extends CustomPainter {
  _AppIconPainter(this.choice);
  final AppIconChoice choice;

  @override
  void paint(Canvas canvas, Size size) => paintAppIcon(canvas, size.shortestSide, choice);

  @override
  bool shouldRepaint(_AppIconPainter old) => old.choice != choice;
}
