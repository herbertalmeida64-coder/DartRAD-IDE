// Escolha do estilo do IDE (Clássico ou Moderno): o ecrã do primeiro arranque e as cartas que
// também aparecem em Ferramentas › Opções › Estilo do IDE. As pré-visualizações são desenhadas aqui,
// com as cores de cada estilo, e acompanham o tema claro/escuro.
import 'package:flutter/material.dart';

import '../../core/loja.dart';
import '../../l10n/ide_l10n.dart';
import '../logo.dart';
import '../theme.dart';

/// O ecrã do primeiro arranque (só em instalações novas): "Como preferes o IDE?", com as duas
/// cartas e o Moderno pré-selecionado. [onContinue] recebe o estilo escolhido.
class StyleChoicePage extends StatefulWidget {
  const StyleChoicePage({
    super.key,
    required this.onContinue,
    this.initial = 'modern',
    this.onAutoUpdates,
    this.initialAutoUpdates = true,
  });
  final ValueChanged<String> onContinue;

  /// Recebe, ao continuar (antes de [onContinue]), a caixa «Procurar atualizações automaticamente».
  final ValueChanged<bool>? onAutoUpdates;

  /// A caixa das atualizações automáticas vem marcada (1.0.2: ligada por omissão).
  final bool initialAutoUpdates;

  /// O estilo pré-selecionado (o Moderno: decisão do produto a 05/12/2026).
  final String initial;

  @override
  State<StyleChoicePage> createState() => _StyleChoicePageState();
}

class _StyleChoicePageState extends State<StyleChoicePage> {
  late String _style = widget.initial;
  late bool _autoUpdates = widget.initialAutoUpdates;

  void _continue() {
    widget.onAutoUpdates?.call(_autoUpdates);
    widget.onContinue(_style);
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: ideTheme(dark: ideDarkMode.value, style: 'modern'),
    child: Builder(builder: _page),
  );

  Widget _page(BuildContext context) {
    final c = IdeColors.of(context);
    return Scaffold(
      backgroundColor: c.chrome,
      body: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const DartRadLogo(size: 44),
                          const SizedBox(width: 12),
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(text: 'Dart'),
                                TextSpan(
                                  text: 'RAD',
                                  style: TextStyle(color: c.accent, fontWeight: FontWeight.w700),
                                ),
                                const TextSpan(text: ' IDE'),
                              ],
                            ),
                            style: TextStyle(fontFamily: 'Segoe UI', fontSize: 22, color: c.text),
                          ),
                        ],
                      ),
                      const SizedBox(height: 36),
                      Text(
                        tr('Como preferes o IDE?'),
                        style: TextStyle(
                          fontFamily: 'Segoe UI',
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: c.text,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 500),
                        child: Text(
                          tr(
                            'Os dois estilos têm as mesmas funções e os mesmos atalhos. Muda só a arrumação e o aspeto.',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(fontFamily: 'Segoe UI', fontSize: 15, height: 1.45, color: c.textMuted),
                        ),
                      ),
                      const SizedBox(height: 28),
                      StyleCards(value: _style, onChanged: (s) => setState(() => _style = s)),
                      const SizedBox(height: 20),
                      // A build da Store não procura atualizações próprias (lib/core/loja.dart).
                      if (kAtualizacoesProprias) ...[
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: AutoUpdatesCheckbox(
                            value: _autoUpdates,
                            onChanged: (v) => setState(() => _autoUpdates = v),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 16,
                        runSpacing: 12,
                        children: [
                          Text(
                            tr('Podes mudar depois em Ferramentas › Opções › Estilo do IDE.'),
                            style: TextStyle(fontFamily: 'Segoe UI', fontSize: 13, color: c.textMuted),
                          ),
                          FilledButton.icon(
                            key: const ValueKey('style-continue'),
                            autofocus: true,
                            onPressed: _continue,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(128, 40),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            iconAlignment: IconAlignment.end,
                            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                            label: Text(tr('Continuar')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// As duas cartas, lado a lado (uma por baixo da outra se não houver largura): pré-visualização,
/// rádio, nome e descrição.
class StyleCards extends StatelessWidget {
  const StyleCards({super.key, required this.value, required this.onChanged, this.compact = false});
  final String value;
  final ValueChanged<String> onChanged;

  /// Nas Opções: cartas mais pequenas e descrições mais curtas.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cards = [
      for (final s in IdeStyle.styles)
        _StyleCard(style: s, selected: value == s, compact: compact, onTap: () => onChanged(s)),
    ];
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < (compact ? 420 : 700)
          ? Column(children: [cards[0], const SizedBox(height: 12), cards[1]])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: cards[0]),
                SizedBox(width: compact ? 12 : 22),
                Expanded(child: cards[1]),
              ],
            ),
    );
  }
}

/// A caixa «Procurar atualizações automaticamente ao abrir o IDE»: no primeiro uso e em Ferramentas ▸ Opções.
/// Procurar só diz se há versão nova; nada se descarrega nem corre sem aceitar o aviso.
class AutoUpdatesCheckbox extends StatelessWidget {
  const AutoUpdatesCheckbox({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => CheckboxListTile(
    key: const ValueKey('auto-updates'),
    contentPadding: EdgeInsets.zero,
    controlAffinity: ListTileControlAffinity.leading,
    value: value,
    onChanged: (v) => onChanged(v ?? value),
    title: Text(tr('Procurar atualizações automaticamente ao abrir o IDE')),
    subtitle: Text(tr('Nada se descarrega nem se instala sem aceitares o aviso.')),
  );
}

/// O nome de um estilo, na língua do IDE.
String styleName(String style) => style == 'modern' ? tr('Moderno') : tr('Clássico');

/// A descrição de um estilo, na língua do IDE.
String styleDescription(String style) => style == 'modern'
    ? tr(
        'Painéis arredondados numa só janela: componentes e estrutura à esquerda, inspetor à direita, a tela ao '
        'centro.',
      )
    : tr(
        'A arrumação do Delphi: menus e barra de ferramentas em cima, paleta em separadores, estrutura e inspetor à '
        'esquerda.',
      );

class _StyleCard extends StatelessWidget {
  const _StyleCard({required this.style, required this.selected, required this.onTap, required this.compact});
  final String style;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final name = styleName(style);
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: IdeHover(
        cursor: SystemMouseCursors.click,
        builder: (context, hovered) => GestureDetector(
          key: ValueKey('style-card-$style'),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            padding: EdgeInsets.all(compact ? 10 : 16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(compact ? 10 : 14),
              border: Border.all(
                color: selected ? c.accent : (hovered ? c.borderStrong : c.border),
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 7.6,
                  child: StylePreview(style: style, dark: c.dark),
                ),
                SizedBox(height: compact ? 10 : 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: _Radio(selected: selected),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: compact ? 14 : 16,
                              fontWeight: FontWeight.w600,
                              color: c.text,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            styleDescription(style),
                            style: TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: compact ? 12 : 13,
                              height: 1.4,
                              color: c.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: selected ? c.accent : c.borderStrong, width: selected ? 6 : 1.5),
        color: c.surface,
      ),
    );
  }
}

/// Uma miniatura esquemática do IDE num estilo, com as cores desse estilo.
class StylePreview extends StatelessWidget {
  const StylePreview({super.key, required this.style, required this.dark});
  final String style;
  final bool dark;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: CustomPaint(
      painter: _PreviewPainter(IdeColors.forStyle(style, dark: dark), modern: style == 'modern'),
      child: const SizedBox.expand(),
    ),
  );
}

class _PreviewPainter extends CustomPainter {
  _PreviewPainter(this.c, {required this.modern});
  final IdeColors c;
  final bool modern;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final fill = Paint();
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = c.border;
    void box(Rect r, Color color, {double radius = 0, bool border = true}) {
      final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
      canvas.drawRRect(rr, fill..color = color);
      if (border) canvas.drawRRect(rr, stroke);
    }

    void lines(Rect r, int n, {double step = 0, Color? color}) {
      final s = step == 0 ? h * 0.045 : step;
      for (var i = 0; i < n; i++) {
        final y = r.top + s * (i + 0.6);
        if (y > r.bottom - 2) break;
        final lw = r.width * (0.45 + (i * 37 % 40) / 100);
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(r.left, y, lw, s * 0.32), Radius.circular(s * 0.16)),
          fill..color = color ?? c.textFaint.withValues(alpha: 0.7),
        );
      }
    }

    // A janela do formulário a meio da tela.
    void form(Rect r) {
      box(r, c.surface, radius: modern ? 3 : 1);
      final bar = Rect.fromLTWH(r.left, r.top, r.width, r.height * 0.13);
      box(bar, c.surfaceAlt, radius: modern ? 3 : 1);
      final btn = Rect.fromLTWH(r.left + r.width * 0.62, r.top + r.height * 0.24, r.width * 0.26, r.height * 0.1);
      box(btn, c.accent, radius: modern ? 2 : 1, border: false);
      lines(
        Rect.fromLTWH(r.left + r.width * 0.07, r.top + r.height * 0.22, r.width * 0.5, r.height * 0.7),
        6,
        step: r.height * 0.11,
      );
    }

    canvas.drawRect(Offset.zero & size, fill..color = c.chrome);
    if (!modern) {
      // Menus e duas filas de ferramentas em cima, com a paleta em separadores.
      final top = h * 0.06, tools = h * 0.1;
      box(Rect.fromLTWH(0, 0, w, top), c.chrome);
      lines(Rect.fromLTWH(w * 0.02, 0, w * 0.4, top), 1, step: top);
      box(Rect.fromLTWH(0, top, w, tools), c.chrome);
      for (var i = 0; i < 9; i++) {
        box(
          Rect.fromLTWH(w * 0.02 + i * w * 0.028, top + tools * 0.18, w * 0.02, tools * 0.28),
          c.textFaint,
          border: false,
        );
        box(Rect.fromLTWH(w * 0.36 + i * w * 0.04, top + tools * 0.55, w * 0.024, tools * 0.3), c.icon, border: false);
      }
      final y0 = top + tools;
      // Estrutura e inspetor à esquerda.
      final lw = w * 0.22;
      box(Rect.fromLTWH(0, y0, lw, (h - y0) * 0.38), c.surface);
      box(Rect.fromLTWH(0, y0, lw, h * 0.04), c.header);
      lines(Rect.fromLTWH(w * 0.015, y0 + h * 0.05, lw * 0.9, (h - y0) * 0.3), 6);
      final iy = y0 + (h - y0) * 0.38;
      box(Rect.fromLTWH(0, iy, lw, h - iy), c.surface);
      box(Rect.fromLTWH(0, iy, lw, h * 0.04), c.header);
      lines(Rect.fromLTWH(w * 0.015, iy + h * 0.05, lw * 0.9, h - iy - h * 0.06), 12);
      // Designer e mensagens.
      final dx = lw + 2;
      final mh = (h - y0) * 0.16;
      box(Rect.fromLTWH(dx, y0, w - dx, h - y0 - mh), c.workspace);
      form(Rect.fromLTWH(dx + (w - dx) * 0.2, y0 + (h - y0) * 0.08, (w - dx) * 0.52, (h - y0) * 0.6));
      box(Rect.fromLTWH(dx, h - mh, w - dx, mh), c.surface);
      lines(Rect.fromLTWH(dx + w * 0.01, h - mh + 2, (w - dx) * 0.5, mh), 3, color: c.command.withValues(alpha: 0.6));
      return;
    }
    // Moderno: barra de topo, barra lateral, coluna esquerda, tela, inspetor, gaveta.
    final top = h * 0.085, g = w * 0.008, r = w * 0.012;
    lines(Rect.fromLTWH(w * 0.05, 0, w * 0.25, top), 1, step: top);
    box(Rect.fromLTWH(w * 0.33, top * 0.2, w * 0.14, top * 0.6), c.surface, radius: r);
    box(Rect.fromLTWH(w * 0.86, top * 0.2, w * 0.11, top * 0.6), c.accent, radius: r, border: false);
    final y0 = top;
    final rail = w * 0.035;
    for (var i = 0; i < 4; i++) {
      box(
        Rect.fromLTWH(rail * 0.28, y0 + h * 0.03 + i * h * 0.075, rail * 0.44, rail * 0.44),
        i == 0 ? c.accent : c.textFaint,
        radius: 2,
        border: false,
      );
    }
    final lx = rail, lw = w * 0.18;
    final ph = (h - y0 - g) * 0.48;
    box(Rect.fromLTWH(lx, y0, lw, ph), c.surface, radius: r);
    for (var i = 0; i < 10; i++) {
      final col = i % 2, row = i ~/ 2;
      box(
        Rect.fromLTWH(lx + lw * 0.07 + col * lw * 0.45, y0 + ph * 0.22 + row * ph * 0.14, lw * 0.38, ph * 0.09),
        i == 0 ? IdeModernColors.light.accentSoft.withValues(alpha: c.dark ? 0.25 : 1) : c.surfaceAlt,
        radius: 2,
        border: false,
      );
    }
    box(Rect.fromLTWH(lx, y0 + ph + g, lw, h - y0 - ph - g * 2), c.surface, radius: r);
    lines(Rect.fromLTWH(lx + lw * 0.08, y0 + ph + g * 3, lw * 0.8, h - y0 - ph - g * 4), 9);
    final ix = w * 0.79, iw = w - ix - g;
    box(Rect.fromLTWH(ix, y0, iw, h - y0 - g), c.surface, radius: r);
    box(Rect.fromLTWH(ix + iw * 0.06, y0 + h * 0.1, iw * 0.88, h * 0.05), c.surfaceAlt, radius: 2);
    for (var i = 0; i < 12; i++) {
      final y = y0 + h * 0.2 + i * h * 0.055;
      if (y > h - h * 0.05) break;
      box(
        Rect.fromLTWH(ix + iw * 0.06, y, iw * 0.3, h * 0.02),
        c.textFaint.withValues(alpha: 0.7),
        radius: 1,
        border: false,
      );
      box(Rect.fromLTWH(ix + iw * 0.45, y - h * 0.008, iw * 0.48, h * 0.036), c.surfaceAlt, radius: 2);
    }
    final cx = lx + lw + g, cw = ix - g - cx;
    final mh = (h - y0) * 0.2;
    box(Rect.fromLTWH(cx, y0, cw, h - y0 - mh - g * 2), c.workspace, radius: r);
    form(Rect.fromLTWH(cx + cw * 0.2, y0 + (h - y0) * 0.1, cw * 0.6, (h - y0) * 0.5));
    box(Rect.fromLTWH(cx + cw * 0.3, h - mh - g * 2 - h * 0.08, cw * 0.4, h * 0.05), c.raised, radius: r);
    box(Rect.fromLTWH(cx, h - mh - g, cw, mh), c.surface, radius: r);
    lines(Rect.fromLTWH(cx + cw * 0.03, h - mh + g, cw * 0.6, mh - g * 2), 3, color: c.command.withValues(alpha: 0.6));
  }

  @override
  bool shouldRepaint(_PreviewPainter old) => old.c != c || old.modern != modern;
}
