// Ferramentas › Opções › Estilo do IDE: o estilo do IDE (as mesmas cartas do primeiro arranque) e o
// tema (Claro, Escuro, Seguir o Windows).
import 'package:flutter/material.dart';

import '../../l10n/ide_l10n.dart';
import '../theme.dart';
import 'style_choice.dart';

class AppearanceSection extends StatelessWidget {
  const AppearanceSection({
    super.key,
    required this.style,
    required this.theme,
    required this.onStyle,
    required this.onTheme,
  });

  /// 'classic' ou 'modern'.
  final String style;

  /// 'light', 'dark' ou 'system'.
  final String theme;
  final ValueChanged<String> onStyle;
  final ValueChanged<String> onTheme;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          tr('Estilo do IDE'),
          style: TextStyle(fontSize: IdeDims.fontLarge, fontWeight: FontWeight.w600, color: c.text),
        ),
        const SizedBox(height: IdeDims.gap4),
        Text(
          tr('A arrumação dos painéis e o aspeto. As funções e os atalhos são os mesmos nos dois.'),
          style: TextStyle(fontSize: IdeDims.font, color: c.textMuted),
        ),
        const SizedBox(height: IdeDims.gap12),
        StyleCards(value: style, onChanged: onStyle, compact: true),
        const SizedBox(height: IdeDims.gap16),
        Text(
          tr('Tema'),
          style: TextStyle(fontSize: IdeDims.fontLarge, fontWeight: FontWeight.w600, color: c.text),
        ),
        const SizedBox(height: IdeDims.gap8),
        SegmentedButton<String>(
          key: const ValueKey('appearance-theme'),
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: 'light', label: Text(tr('Claro')), icon: const Icon(Icons.light_mode_outlined)),
            ButtonSegment(value: 'dark', label: Text(tr('Escuro')), icon: const Icon(Icons.dark_mode_outlined)),
            ButtonSegment(value: 'system', label: Text(tr('Seguir o Windows')), icon: const Icon(Icons.contrast)),
          ],
          selected: {theme},
          onSelectionChanged: (s) => onTheme(s.first),
        ),
      ],
    );
  }
}
