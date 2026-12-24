// Ferramentas ▸ Preparar o ambiente… (m5-ide-1-3-12, fatia 1): o que a deteção encontrou no computador (Flutter, Git,
// Visual Studio C++, Android SDK, JDK, navegador). O diálogo só APRESENTA: lê quando abre e quando se pede «Verificar
// de novo»; não instala, não descarrega e não corre nada. O que vem do sistema (caminhos, versões) mostra-se como
// texto e nunca se interpreta.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/ambiente.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// O teto, em caracteres, de cada texto vindo do sistema (caminho, versão) no diálogo.
const maxEnvironmentDisplay = 300;

final _controlChars = RegExp(r'[\x00-\x1f\x7f]');

/// Um texto vindo do sistema, para mostrar: os caracteres de controlo (quebras de linha, escapes de consola) viram
/// espaços e o resto corta-se em [maxEnvironmentDisplay] com «…». É texto, nunca se interpreta.
String environmentDisplay(String text) {
  final clean = text.replaceAll(_controlChars, ' ').trim();
  return clean.length <= maxEnvironmentDisplay ? clean : '${clean.substring(0, maxEnvironmentDisplay - 1)}…';
}

/// Abre o diálogo. [read] devolve a deteção atual (a do IDE passa `AmbienteDetecao.verificar` com o sistema real; os
/// testes passam uma lista).
Future<void> showEnvironmentDialog(BuildContext context, {required List<ItemAmbiente> Function() read}) =>
    showIdeDialog<void>(context, (c) => _EnvironmentDialog(read: read));

class _EnvironmentDialog extends StatefulWidget {
  const _EnvironmentDialog({required this.read});
  final List<ItemAmbiente> Function() read;

  @override
  State<_EnvironmentDialog> createState() => _EnvironmentDialogState();
}

class _EnvironmentDialogState extends State<_EnvironmentDialog> {
  late List<ItemAmbiente> items = widget.read();

  bool get _english => ideLanguage.value == 'en';

  String get _plain => [
        for (final i in items) ...[
          environmentDisplay(i.describe(english: _english)),
          if (i.location != null) '  ${environmentDisplay(i.location!)}',
        ],
      ].join('\n');

  @override
  Widget build(BuildContext context) {
    final col = IdeColors.of(context);
    return AlertDialog(
      title: Text(tr('Preparar o ambiente')),
      content: SizedBox(
        width: 640,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            tr('Isto só consulta o seu computador: não instala nem altera nada.'),
            style: TextStyle(fontSize: IdeDims.font, color: col.textMuted),
          ),
          const SizedBox(height: IdeDims.gap8),
          for (final item in items) _row(item, col),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => setState(() => items = widget.read()), child: Text(tr('Verificar de novo'))),
        TextButton(onPressed: () => Clipboard.setData(ClipboardData(text: _plain)), child: Text(tr('Copiar'))),
        FilledButton(onPressed: () => Navigator.pop(context), child: Text(tr('OK'))),
      ],
    );
  }

  Widget _row(ItemAmbiente item, IdeColors col) {
    final (icon, color) = switch (item.estado) {
      EstadoAmbiente.ok => (Icons.check_circle_outline, Colors.green.shade700),
      EstadoAmbiente.falta => (Icons.cancel_outlined, Colors.red.shade700),
      _ => (Icons.warning_amber_outlined, Colors.orange.shade800),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: IdeDims.gap8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SelectableText(environmentDisplay(item.describe(english: _english))),
            if (item.location != null)
              SelectableText(
                environmentDisplay(item.location!),
                style: TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.font, color: col.textMuted),
              ),
          ]),
        ),
      ]),
    );
  }
}
