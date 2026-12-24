// Editor de menus (como o Menu Designer do Delphi).
import 'package:flutter/material.dart';

import '../core/model.dart';
import '../ide/controller.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

Future<void> showMenuDesigner(BuildContext context, StudioController ctl, CompModel menu) =>
    showIdeDialog<void>(context, (_) => _MenuDesigner(ctl: ctl, menu: menu));

class _MenuDesigner extends StatefulWidget {
  const _MenuDesigner({required this.ctl, required this.menu});
  final StudioController ctl;
  final CompModel menu;

  @override
  State<_MenuDesigner> createState() => _MenuDesignerState();
}

class _MenuDesignerState extends State<_MenuDesigner> {
  late final List<MenuRow> rows = widget.ctl.menuRows(widget.menu);
  int sel = -1;
  String? error;
  final caption = TextEditingController();
  final name = TextEditingController();
  final shortCut = TextEditingController();
  bool _nameTouched = false;

  MenuRow? get row => sel >= 0 && sel < rows.length ? rows[sel] : null;

  @override
  void initState() {
    super.initState();
    if (rows.isNotEmpty) _select(0);
  }

  @override
  void dispose() {
    caption.dispose();
    name.dispose();
    shortCut.dispose();
    super.dispose();
  }

  Set<String> get _taken => {for (final r in rows) r.name.toLowerCase()};

  void _select(int i) {
    setState(() {
      sel = i;
      final r = row;
      caption.text = r?.caption ?? '';
      name.text = r?.name ?? '';
      shortCut.text = r?.shortCut ?? '';
      _nameTouched = r?.original != null;
    });
  }

  void _add({bool sub = false, bool separator = false}) {
    final cur = row;
    final depth = cur == null ? 0 : cur.depth + (sub ? 1 : 0);
    // Novo item: a seguir ao atual e aos filhos dele (ou logo a seguir, se for subitem).
    var at = rows.length;
    if (cur != null) {
      at = sel + 1;
      if (!sub) {
        while (at < rows.length && rows[at].depth > cur.depth) {
          at++;
        }
      }
    }
    final cap = separator ? '-' : (sub ? tr('Subitem') : tr('Item'));
    final r = MenuRow(caption: cap, name: widget.ctl.menuItemName(cap, _taken), depth: depth);
    setState(() => rows.insert(at, r));
    _select(at);
  }

  /// O item e os seus filhos (índices).
  int _blockEnd(int i) {
    var e = i + 1;
    while (e < rows.length && rows[e].depth > rows[i].depth) {
      e++;
    }
    return e;
  }

  void _delete() {
    if (row == null) return;
    setState(() => rows.removeRange(sel, _blockEnd(sel)));
    _select(sel.clamp(-1, rows.length - 1));
  }

  void _move(int dir) {
    final r = row;
    if (r == null) return;
    final end = _blockEnd(sel);
    final block = rows.sublist(sel, end);
    if (dir < 0) {
      // Irmão anterior
      var p = sel - 1;
      while (p >= 0 && rows[p].depth > r.depth) {
        p--;
      }
      if (p < 0 || rows[p].depth != r.depth) return;
      setState(() {
        rows.removeRange(sel, end);
        rows.insertAll(p, block);
      });
      _select(p);
    } else {
      if (end >= rows.length || rows[end].depth != r.depth) return;
      final nextEnd = _blockEnd(end);
      final next = rows.sublist(end, nextEnd);
      setState(() {
        rows.removeRange(sel, nextEnd);
        rows.insertAll(sel, [...next, ...block]);
      });
      _select(sel + next.length);
    }
  }

  void _indent(int dir) {
    final r = row;
    if (r == null) return;
    final end = _blockEnd(sel);
    if (dir > 0) {
      if (sel == 0 || rows[sel - 1].depth < r.depth) return;
    } else if (r.depth == 0) {
      return;
    }
    setState(() {
      for (var i = sel; i < end; i++) {
        rows[i].depth += dir;
      }
    });
  }

  void _edit() {
    final r = row;
    if (r == null) return;
    setState(() {
      r.caption = caption.text;
      if (!_nameTouched) {
        r.name = widget.ctl.menuItemName(caption.text, _taken..remove(r.name.toLowerCase()));
        name.text = r.name;
      }
      r.shortCut = shortCut.text;
    });
  }

  void _ok() {
    final err = widget.ctl.setMenuItems(widget.menu, rows);
    if (err != null) {
      setState(() => error = err);
      return;
    }
    Navigator.pop(context);
  }

  Widget _tool(IconData i, String tip, VoidCallback? f) =>
      SmallIconButton(icon: i, tooltip: tip, onPressed: f);

  @override
  Widget build(BuildContext context) {
    final r = row;
    final c = IdeColors.of(context);
    return AlertDialog(
      title: Text(trf('Editor de menus — {0}', [widget.menu.name])),
      content: SizedBox(
        width: 720,
        height: 420,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: c.surface,
                border: Border.all(color: c.border),
                borderRadius: BorderRadius.circular(IdeDims.radius),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                Container(
                  decoration: BoxDecoration(
                    color: c.header,
                    border: Border(bottom: BorderSide(color: c.border)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap2, vertical: 1),
                  child: Row(children: [
                    _tool(Icons.playlist_add, tr('Novo item (a seguir)'), _add),
                    _tool(Icons.subdirectory_arrow_right, tr('Novo subitem'), row == null ? null : () => _add(sub: true)),
                    _tool(Icons.horizontal_rule, tr('Separador'), () => _add(separator: true)),
                    const IdeToolSeparator(),
                    _tool(Icons.arrow_upward, tr('Subir'), r == null ? null : () => _move(-1)),
                    _tool(Icons.arrow_downward, tr('Descer'), r == null ? null : () => _move(1)),
                    _tool(Icons.format_indent_decrease, tr('Subir um nível'), r == null ? null : () => _indent(-1)),
                    _tool(Icons.format_indent_increase, tr('Descer um nível (fica submenu do de cima)'), r == null ? null : () => _indent(1)),
                    const IdeToolSeparator(),
                    _tool(Icons.delete_outline, tr('Eliminar (com os subitens)'), r == null ? null : _delete),
                  ]),
                ),
                Expanded(
                  child: rows.isEmpty
                      ? Center(child: IdeHint(tr('Sem itens. Carrega em "Novo item".')))
                      : ListView.builder(
                          itemCount: rows.length,
                          itemExtent: 26,
                          itemBuilder: (context, i) {
                            final x = rows[i];
                            final hasKids = i + 1 < rows.length && rows[i + 1].depth > x.depth;
                            final sep = x.caption.trim() == '-';
                            return IdeHover(
                              builder: (context, hovered) => InkWell(
                                onTap: () => _select(i),
                                hoverColor: Colors.transparent,
                                child: Container(
                                  color: i == sel ? c.selection : (hovered ? c.hover : null),
                                  padding: EdgeInsets.only(left: 8.0 + x.depth * 22, right: 8),
                                  child: Row(children: [
                                    SizedBox(
                                      width: 18,
                                      child: Icon(hasKids ? Icons.arrow_right : Icons.circle,
                                          size: hasKids ? 18 : 5, color: c.textMuted),
                                    ),
                                    const SizedBox(width: IdeDims.gap4),
                                    Expanded(
                                      child: sep
                                          ? Divider(height: 1, color: c.borderStrong)
                                          : Text(x.caption.replaceAll('&', ''),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                  fontSize: IdeDims.fontLarge,
                                                  color: x.enabled ? c.text : c.textFaint)),
                                    ),
                                    if (x.checked) Icon(Icons.check, size: IdeDims.iconSmall, color: c.icon),
                                    Text('  ${x.shortCut}',
                                        style: TextStyle(fontSize: IdeDims.font, color: c.textMuted)),
                                    Text('  ${x.name}',
                                        style: TextStyle(fontSize: IdeDims.fontSmall, color: c.textMuted)),
                                  ]),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ]),
            ),
          ),
          const SizedBox(width: IdeDims.gap16),
          SizedBox(
            width: 250,
            child: r == null
                ? IdeHint(tr('Escolhe um item à esquerda.'), padding: EdgeInsets.zero)
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const SizedBox(height: 6),
                    TextField(
                      controller: caption,
                      decoration: InputDecoration(labelText: 'Caption', helperText: tr('& antes da letra de Alt; - é separador')),
                      onChanged: (_) => _edit(),
                    ),
                    const SizedBox(height: IdeDims.gap12),
                    TextField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Name'),
                      onChanged: (v) {
                        _nameTouched = true;
                        setState(() => r.name = v);
                      },
                    ),
                    const SizedBox(height: IdeDims.gap12),
                    TextField(
                      controller: shortCut,
                      // sem-tr: teclas de atalho, iguais em todas as línguas.
                      decoration: const InputDecoration(
                          labelText: 'ShortCut', hintText: 'Ctrl+S, Ctrl+Shift+N, F5…'), // sem-tr
                      onChanged: (_) => _edit(),
                    ),
                    const SizedBox(height: IdeDims.gap4),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text('Checked'),
                      value: r.checked,
                      onChanged: (v) => setState(() => r.checked = v ?? false),
                    ),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text('Enabled'),
                      value: r.enabled,
                      onChanged: (v) => setState(() => r.enabled = v ?? true),
                    ),
                    const Spacer(),
                    IdeHint(
                      tr('O código de cada item (OnClick) escreve-se como nos botões: '
                          'no designer, clica no item do menu do formulário.'),
                      padding: EdgeInsets.zero,
                    ),
                  ]),
          ),
        ]),
      ),
      actions: [
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Text(error!,
                style: TextStyle(fontSize: IdeDims.font, fontWeight: FontWeight.w600, color: c.error)),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        FilledButton(onPressed: _ok, child: const Text('OK')),
      ],
    );
  }
}
