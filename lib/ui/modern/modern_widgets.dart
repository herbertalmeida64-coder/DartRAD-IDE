// Peças do estilo Moderno partilhadas pela concha (shell.dart) e pelos painéis: o controlo
// segmentado (pista com a opção ativa em relevo).
import 'package:flutter/material.dart';

import '../theme.dart';

/// Controlo segmentado do Moderno: pista surfaceAlt com contorno, opção ativa em relevo.
class ModernSegmented extends StatelessWidget {
  const ModernSegmented({super.key, required this.children, this.expand = false});
  final List<Widget> children;

  /// As opções dividem a largura toda (Propriedades | Eventos no inspetor).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return Container(
      height: 34,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: expand ? [for (final w in children) Expanded(child: w)] : children,
      ),
    );
  }
}

class ModernSegment extends StatelessWidget {
  const ModernSegment({this.icon, this.label, this.tooltip, this.onTap, this.selected = false, super.key});
  final IconData? icon;
  final String? label;
  final String? tooltip;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final m = IdeModernColors.of(context);
    final enabled = onTap != null;
    final fg = !enabled ? c.textFaint : (selected ? c.text : c.textMuted);
    Widget w = IdeHover(
      enabled: enabled,
      builder: (context, hovered) => InkWell(
        onTap: onTap,
        hoverColor: Colors.transparent,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          height: 28,
          padding: EdgeInsets.symmetric(horizontal: label == null ? 8 : 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? (c.dark ? c.raised : c.surface) : (hovered ? c.hover : null),
            borderRadius: BorderRadius.circular(7),
            boxShadow: selected ? m.floatShadow.take(1).toList() : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) Icon(icon, size: 18, color: fg),
              if (icon != null && label != null) const SizedBox(width: 8),
              if (label != null)
                Flexible(
                  child: Text(
                    label!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: IdeDims.font,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: fg,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (tooltip != null) w = Tooltip(message: tooltip, child: w);
    return w;
  }
}
