// A paleta de componentes do estilo Moderno: pesquisa (Ctrl+Alt+P) e as páginas (Standard,
// Additional…) como grupos que abrem e fecham, com os componentes em grelha de 2 colunas.
// Faz o mesmo que a ComponentPalette do Clássico: clique escolhe (e depois clica-se no
// formulário), duplo clique põe já, Enter na pesquisa põe o primeiro resultado.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ide/controller.dart';
import '../../ide/ide_drive.dart';
import '../../ide/component_icons.dart';
import '../../core/help_reference.dart';
import '../../core/meta.dart';
import '../../core/meta_hints_en.dart';
import '../../core/project_widgets.dart' show projectPaletteName;
import '../../l10n/ide_l10n.dart';
import '../theme.dart';

class ModernPalette extends StatefulWidget {
  const ModernPalette({super.key, required this.ctl, this.searchFocus, this.compact = false});
  final StudioController ctl;
  final FocusNode? searchFocus;

  /// Janela pequena (1366 × 768): letra 12 e sem o atalho na pesquisa.
  final bool compact;

  @override
  State<ModernPalette> createState() => _ModernPaletteState();
}

class _ModernPaletteState extends State<ModernPalette> {
  final _search = TextEditingController();
  FocusNode? _ownFocus;
  final Set<String> _open = {radPages.first};
  String? _lastTap;
  DateTime _lastTapAt = DateTime(0);

  FocusNode get _focus => widget.searchFocus ?? (_ownFocus ??= FocusNode(debugLabel: 'palette-search'));

  @override
  void initState() {
    super.initState();
    // O guião do IDE (--dartrad-drive) abre a secção da paleta, para as capturas ("paleta:Data").
    for (final pg in radPages) {
      ideDriveMenu['paleta:$pg'] = () async {
        if (mounted) setState(() => _open.add(pg));
      };
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _clearSearch() {
    if (_search.text.isEmpty) return;
    setState(_search.clear);
  }

  void _placeFirst() {
    final ctl = widget.ctl;
    final found = paletteSearch(_search.text, lang: ideLanguage.value);
    if (found.isEmpty || ctl.active == null) return;
    ctl.setTool(null);
    ctl.addAtDefault(found.first.type);
    _clearSearch();
  }

  void _tap(String type) {
    final ctl = widget.ctl;
    final now = clock.now();
    if (_lastTap == type && now.difference(_lastTapAt) < const Duration(milliseconds: 420)) {
      _lastTap = null;
      ctl.setTool(null);
      ctl.addAtDefault(type);
      return;
    }
    _lastTap = type;
    _lastTapAt = now;
    ctl.setTool(ctl.paletteTool == type ? null : type);
  }

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final m = IdeModernColors.of(context);
    final ctl = widget.ctl;
    final enabled = ctl.active != null;
    final query = _search.text.trim();
    final searching = query.isNotEmpty;
    final fs = widget.compact ? 12.0 : IdeDims.font;

    Widget comp(CompMeta comp) {
      final selected = ctl.paletteTool == comp.type;
      return Tooltip(
        key: ValueKey('palette-${comp.type}'),
        message: [
          searching ? '${comp.type} (${comp.page})' : comp.type,
          paletteHint(comp, lang: ideLanguage.value),
          tr('(clique e depois clique no formulário; duplo clique para pôr já)'),
        ].join('\n'),
        waitDuration: const Duration(milliseconds: 700),
        child: IdeHover(
          enabled: enabled,
          builder: (context, hovered) => InkWell(
            onTap: enabled ? () => _tap(comp.type) : null,
            hoverColor: Colors.transparent,
            borderRadius: BorderRadius.circular(7),
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: selected ? m.accentSoft : (hovered ? c.hover : null),
                border: Border.all(color: selected ? c.accent : Colors.transparent),
                borderRadius: BorderRadius.circular(7),
              ),
              child: Row(
                children: [
                  RadComponentIcon(
                    comp.type,
                    size: 18,
                    color: enabled ? (selected ? c.accent : c.icon) : c.textFaint,
                    accent: c.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      comp.type,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: fs, color: enabled ? c.text : c.textFaint),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget grid(List<CompMeta> comps) => LayoutBuilder(
      builder: (context, box) {
        final w = (box.maxWidth - 6) / 2;
        return Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [for (final x in comps) SizedBox(width: w, child: comp(x))],
        );
      },
    );

    Widget group(String page) {
      final open = _open.contains(page);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: ValueKey('palette-page-$page'),
            onTap: () => setState(() => open ? _open.remove(page) : _open.add(page)),
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(open ? Icons.expand_more_rounded : Icons.chevron_right_rounded, size: 16, color: c.textFaint),
                  const SizedBox(width: 4),
                  Text(page.toUpperCase(), style: modernGroupLabel(c)),
                ],
              ),
            ),
          ),
          if (open) ...[grid(radComponents.where((x) => x.page == page).toList()), const SizedBox(height: 6)],
        ],
      );
    }

    // A secção "Projeto": os widgets da app que se podem pôr (duplo clique põe; o código fica na app).
    Widget projectGroup() {
      final open = _open.contains(projectPaletteName);
      final ws = widget.ctl.projectPaletteWidgets;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: const ValueKey('palette-page-$projectPaletteName'),
            onTap: () => setState(() => open ? _open.remove(projectPaletteName) : _open.add(projectPaletteName)),
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(open ? Icons.expand_more_rounded : Icons.chevron_right_rounded, size: 16, color: c.textFaint),
                  const SizedBox(width: 4),
                  Text(tr(projectPaletteName).toUpperCase(), style: modernGroupLabel(c)),
                ],
              ),
            ),
          ),
          if (open)
            for (final w in ws)
              Tooltip(
                message: '${w.importUri}\n${tr('(clique para pôr no formulário; o código fica na app)')}',
                child: InkWell(
                  key: ValueKey('palette-project-${w.id}'),
                  // Um clique (ou Enter, ou a ação do leitor de ecrã) põe-no: a secção não tem ferramenta.
                  onTap: widget.ctl.active == null ? null : () => widget.ctl.addProjectWidget(w),
                  borderRadius: BorderRadius.circular(7),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Row(
                      children: [
                        RadComponentIcon('TWidgetHost', size: 18, color: c.icon, accent: c.accent),
                        const SizedBox(width: 8),
                        Expanded(child: Text(w.className, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      );
    }

    final found = searching ? paletteSearch(query, lang: ideLanguage.value) : const <CompMeta>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: SizedBox(
            height: 34,
            child: CallbackShortcuts(
              bindings: {const SingleActivator(LogicalKeyboardKey.escape): _clearSearch},
              child: TextField(
                key: const ValueKey('palette-search'),
                controller: _search,
                focusNode: _focus,
                style: TextStyle(fontSize: fs, color: c.text),
                textAlignVertical: TextAlignVertical.center,
                decoration: modernFieldDecoration(
                  context,
                  hint: widget.compact ? tr('Procurar componente') : tr('Procurar componente (Ctrl+Alt+P)'),
                  icon: Icons.search_rounded,
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _placeFirst(),
              ),
            ),
          ),
        ),
        Expanded(
          child: IdeAlwaysScrollbar(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              children: [
                if (searching && found.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      trf('Nenhum componente com "{0}"', [query]),
                      style: TextStyle(fontSize: fs, color: c.textMuted),
                    ),
                  ),
                if (searching) grid(found) else ...[
                  for (final pg in radPages) group(pg),
                  if (widget.ctl.projectPaletteWidgets.isNotEmpty) projectGroup(),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Os rótulos de grupo do Moderno (STANDARD, COMUM…): 11, w600, maiúsculas, espaçados.
TextStyle modernGroupLabel(IdeColors c) =>
    TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.44, color: c.textFaint);

/// A caixa de texto do Moderno (pesquisa da paleta e do inspetor): fundo surfaceAlt, raio 8.
InputDecoration modernFieldDecoration(BuildContext context, {required String hint, IconData? icon}) {
  final c = IdeColors.of(context);
  OutlineInputBorder border(Color color, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide(color: color, width: w),
  );
  return InputDecoration(
    isDense: true,
    filled: true,
    fillColor: c.surfaceAlt,
    contentPadding: const EdgeInsets.symmetric(horizontal: 10),
    prefixIcon: icon == null ? null : Icon(icon, size: 18, color: c.textMuted),
    prefixIconConstraints: const BoxConstraints(minWidth: 34, minHeight: 0),
    hintText: hint,
    hintStyle: TextStyle(fontSize: IdeDims.font, color: c.textFaint),
    border: border(c.border),
    enabledBorder: border(c.border),
    focusedBorder: border(c.accent),
  );
}
