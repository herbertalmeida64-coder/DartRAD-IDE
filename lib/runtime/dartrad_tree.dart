// Copyright (c) 2026 VBC SoftSuite. Licensed under the MIT License (see LICENSE). DartRAD Runtime.
// SPDX-License-Identifier: MIT
// Licença MIT, também nas aplicações feitas com o DartRAD IDE (antes DartRAD Studio); ver LICENSE-RUNTIME.txt.
// =============================================================================
// Unidade opcional do DartRAD: ÁRVORE (TTreeView). Só entra nos projetos que usam o
// componente: ao gravar, o DartRAD copia este ficheiro para lib/rad/. Não precisa de
// nenhum pacote.
//
// Os nós escrevem-se em texto (Items: uma linha por nó, dois espaços de recuo por nível) ou
// montam-se em código (nodes, addNode, addChild). Só os nós visíveis se desenham (uma lista
// preguiçosa), por isso uma árvore de milhares de nós não pesa.
// =============================================================================
import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dartrad.dart';

/// Os limites do texto do Items: um .rform de fora não pede milhões de nós.
const _maxNodes = 2000;
const _maxLevels = 20;

/// Os caracteres de controlo, de direção e invisíveis (que enganam quem lê um texto); o ZWJ e o ZWNJ ficam.
final _hidden = RegExp(
  r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F\x85\xAD\u034F\u061C\u115F\u1160\u180E\u200B\u200E\u200F\u2028\u2029\u202A-\u202E\u2060-\u2064\u2066-\u206F\u2800\u3164\uFEFF\uFFA0\uFFF9-\uFFFB]|[\u{E0000}-\u{E007F}]',
  unicode: true,
);

double _safe(double v, double lo, double hi, double def) => v.isFinite ? v.clamp(lo, hi) : def;

/// Um nó de um [TTreeView].
class TTreeNode {
  TTreeNode(this.text, {this.data});

  /// O texto que se mostra.
  String text;

  /// O que o código quiser guardar no nó (um id, um registo…).
  Object? data;

  /// Se os filhos se veem.
  bool expanded = false;

  /// Se a caixa está marcada (com ShowCheckBoxes). Para mudar com a cascata, usa [TTreeView.setChecked].
  bool checked = false;

  TTreeNode? _parent;
  final List<TTreeNode> _children = [];

  /// O pai (null num nó de topo ou solto). Só se muda com [add] e [remove].
  TTreeNode? get parent => _parent;

  /// Os filhos (só de leitura: acrescenta-se com [addChild] e [add], tira-se com [remove]).
  List<TTreeNode> get children => UnmodifiableListView(_children);

  /// A profundidade: 0 nos nós de topo.
  int get level {
    var n = 0;
    for (var p = _parent; p != null; p = p._parent) {
      n++;
    }
    return n;
  }

  /// Acrescenta um filho novo e devolve-o.
  TTreeNode addChild(String text, {Object? data}) {
    final c = TTreeNode(text, data: data).._parent = this;
    _children.add(c);
    return c;
  }

  /// Passa [child] a filho deste nó (sai do pai anterior). Recusa um nó que seja este ou um antepassado dele
  /// (faria um ciclo). Quem monta a árvore em código chama depois [TTreeView.nodesChanged].
  void add(TTreeNode child) {
    if (identical(child, this)) throw ArgumentError('Um nó não pode ser filho de si próprio.');
    for (var p = _parent; p != null; p = p._parent) {
      if (identical(p, child)) throw ArgumentError('Um antepassado não pode ser filho de um descendente.');
    }
    child._detach();
    child._parent = this;
    _children.add(child);
  }

  /// Tira [child] dos filhos (fica solto, sem pai).
  void remove(TTreeNode child) {
    if (_children.remove(child)) child._parent = null;
  }

  /// Sai do pai (ou da lista de topo, que o [TTreeView] trata quando se acrescenta o nó a outro).
  void _detach() {
    _parent?._children.remove(this);
    _parent = null;
  }
}

/// Uma árvore de nós (como o TTreeView da VCL): o [items] em texto, com o recuo a dizer de quem é filho, ou os
/// nós em código. Abre e fecha, seleciona um nó e, com [showCheckBoxes], marca nós (marcar um pai marca os filhos).
/// Setas percorrem, a direita abre, a esquerda fecha ou sobe ao pai, Enter corre o [onNodeClick].
class TTreeView extends TControl {
  @override
  String get className => 'TTreeView';

  /// Uma linha por nó; dois espaços (ou um tab) de recuo por nível. Até 2000 nós e 20 níveis.
  TStrings get items => getStrings('items');

  /// Os píxeis de recuo por nível (8 a 64).
  double get indent => _safe(getNum('indent', 20), 8, 64, 20);
  set indent(num v) => putProp('indent', v.toDouble());

  /// A altura de cada linha (24 a 96).
  double get rowHeight => _safe(getNum('rowHeight', 40), 24, 96, 40);
  set rowHeight(num v) => putProp('rowHeight', v.toDouble());

  /// As linhas verticais que ligam os nós ao pai.
  bool get showLines => getProp('showLines', true);
  set showLines(bool v) => putProp('showLines', v);

  /// Uma caixa antes de cada nó.
  bool get showCheckBoxes => getProp('showCheckBoxes', false);
  set showCheckBoxes(bool v) => putProp('showCheckBoxes', v);

  /// Os níveis abertos ao criar a árvore: -1 = todos, 0 = nenhum, n = até ao nível n.
  int get expandLevel => getInt('expandLevel', 0).clamp(-1, _maxLevels);
  set expandLevel(int v) => putProp('expandLevel', v.clamp(-1, _maxLevels));

  TNotifyEvent? onChange;
  TNotifyEvent? onExpanded;
  TNotifyEvent? onCollapsed;
  TNotifyEvent? onNodeClick;
  TNotifyEvent? onCheck;

  /// O nó do último evento (dentro do OnExpanded, OnCollapsed, OnNodeClick e OnCheck).
  TTreeNode? node;

  /// O nó selecionado (null = nenhum).
  TTreeNode? get selectedNode {
    nodes; // põe a árvore em dia com o Items: nunca devolve um nó de uma árvore descartada
    return _selected;
  }
  TTreeNode? _selected;

  /// Os problemas do último texto lido do [items] (nós a mais, níveis a mais).
  List<String> itemsProblems = const [];

  List<TTreeNode> _roots = [];
  String? _signature;
  int? _appliedLevel;
  FocusNode? _focusNode;

  /// O foco cria-se quando é preciso e deita-se fora com o formulário (que se pode reabrir com as mesmas instâncias).
  FocusNode get _focus => _focusNode ??= FocusNode();

  /// Os nós de topo (só de leitura: acrescenta-se com [addNode], tira-se com [removeNode]). Se o [items] mudou,
  /// refazem-se a partir do texto (perdem-se os que o código acrescentou, a seleção e o que estava aberto); senão
  /// ficam os que há. Mudar o [expandLevel] só reabre e fecha, não refaz os nós.
  List<TTreeNode> get nodes {
    _roots.removeWhere((n) => n._parent != null); // um nó de topo que passou a filho de outro sai da lista de topo
    final sig = items.text;
    if (sig != _signature) {
      final tinhaSelecao = _selected != null;
      _signature = sig;
      _selected = null;
      _roots = _parse();
      _appliedLevel = expandLevel;
      if (tinhaSelecao) scheduleMicrotask(() => onChange?.call(this)); // fora do build
    } else if (_appliedLevel != expandLevel) {
      _applyLevel(_roots);
      _appliedLevel = expandLevel;
    }
    return UnmodifiableListView(_roots);
  }

  void _applyLevel(List<TTreeNode> roots) {
    final lv = expandLevel;
    void open(List<TTreeNode> l, int d) {
      for (final n in l) {
        n.expanded = n._children.isNotEmpty && (lv < 0 || d < lv);
        open(n._children, d + 1);
      }
    }

    open(roots, 0);
  }

  List<TTreeNode> _parse() {
    final roots = <TTreeNode>[];
    final stack = <TTreeNode>[];
    final problems = <String>[];
    var count = 0;
    for (final raw in items.items) {
      final line = raw.replaceAll(_hidden, '');
      final text = line.trim();
      if (text.isEmpty) continue;
      if (count >= _maxNodes) {
        problems.add('Há mais de $_maxNodes nós: os que passam disso não entram.');
        break;
      }
      var width = 0;
      for (final r in line.runes) {
        if (r == 0x20) {
          width++;
        } else if (r == 0x09) {
          width += 2;
        } else {
          break;
        }
      }
      var level = width ~/ 2;
      if (level > stack.length) level = stack.length; // um salto de mais de um nível fica a um nível
      if (level > _maxLevels - 1) {
        level = _maxLevels - 1;
        if (level > stack.length) level = stack.length;
        problems.add('Mais de $_maxLevels níveis: o que passa disso fica no último.');
      }
      while (stack.length > level) {
        stack.removeLast();
      }
      final n = TTreeNode(text);
      if (stack.isEmpty) {
        roots.add(n);
      } else {
        n._parent = stack.last;
        stack.last._children.add(n);
      }
      stack.add(n);
      count++;
    }
    _applyLevel(roots);
    itemsProblems = problems.toSet().toList();
    return roots;
  }

  /// Os nós que se veem, pela ordem do ecrã (os filhos de um nó fechado não entram).
  List<TTreeNode> get visibleNodes {
    final out = <TTreeNode>[];
    void walk(List<TTreeNode> l) {
      for (final n in l) {
        out.add(n);
        if (n.expanded) walk(n.children);
      }
    }

    walk(nodes);
    return out;
  }

  /// Acrescenta um nó de topo e devolve-o.
  TTreeNode addNode(String text, {Object? data}) {
    final n = TTreeNode(text, data: data);
    nodes; // põe a árvore em dia com o Items antes
    _roots.add(n);
    changed();
    return n;
  }

  /// Tira um nó de topo (e a seleção, se estava nele).
  void removeNode(TTreeNode n) {
    nodes;
    if (_roots.remove(n) && _selected != null && _isInside(n, _selected!)) _selected = null;
    changed();
  }

  bool _isInside(TTreeNode root, TTreeNode n) {
    for (TTreeNode? p = n; p != null; p = p._parent) {
      if (identical(p, root)) return true;
    }
    return false;
  }

  /// Diz à árvore que os nós mudaram em código (depois de mexer em [nodes] ou nos filhos de um nó).
  void nodesChanged() => changed();

  TTreeNode? findNode(String text) {
    final t = text.toLowerCase();
    TTreeNode? walk(List<TTreeNode> l) {
      for (final n in l) {
        if (n.text.toLowerCase() == t) return n;
        final r = walk(n.children);
        if (r != null) return r;
      }
      return null;
    }

    return walk(nodes);
  }

  /// A cadeia de textos até ao nó selecionado («Frutas/Maçãs»); '' sem seleção.
  String get selectedPath {
    final texts = <String>[];
    for (TTreeNode? n = _selected; n != null; n = n.parent) {
      texts.insert(0, n.text);
    }
    return texts.join('/');
  }

  /// Os nós com a caixa marcada.
  List<TTreeNode> get checkedNodes {
    final out = <TTreeNode>[];
    void walk(List<TTreeNode> l) {
      for (final n in l) {
        if (n.checked) out.add(n);
        walk(n.children);
      }
    }

    walk(nodes);
    return out;
  }

  void expandAll() {
    void walk(List<TTreeNode> l) {
      for (final n in l) {
        if (n.children.isNotEmpty) n.expanded = true;
        walk(n.children);
      }
    }

    walk(nodes);
    changed();
  }

  void collapseAll() {
    void walk(List<TTreeNode> l) {
      for (final n in l) {
        n.expanded = false;
        walk(n.children);
      }
    }

    walk(nodes);
    changed();
  }

  /// Abre o nó se está fechado e fecha-o se está aberto (um nó sem filhos não muda).
  void toggle(TTreeNode n) {
    if (n.children.isEmpty) return;
    n.expanded = !n.expanded;
    node = n;
    (n.expanded ? onExpanded : onCollapsed)?.call(this);
    changed();
  }

  /// Seleciona o nó (abre os pais para ele se ver); null limpa a seleção.
  void select(TTreeNode? n) {
    if (identical(n, _selected)) return;
    for (var p = n?.parent; p != null; p = p.parent) {
      p.expanded = true;
    }
    _selected = n;
    onChange?.call(this);
    changed();
  }

  /// Marca ou desmarca o nó e os filhos todos; os pais ficam marcados só se os filhos estão todos.
  void setChecked(TTreeNode n, bool value) {
    void down(TTreeNode x) {
      x.checked = value;
      for (final c in x.children) {
        down(c);
      }
    }

    down(n);
    for (var p = n.parent; p != null; p = p.parent) {
      p.checked = p.children.every((c) => c.checked);
    }
    node = n;
    onCheck?.call(this);
    changed();
  }

  void _click(TTreeNode n) {
    _focus.requestFocus();
    select(n);
    node = n;
    onNodeClick?.call(this);
  }

  KeyEventResult _key(KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final rows = visibleNodes;
    final i = _selected == null ? -1 : rows.indexWhere((n) => identical(n, _selected));
    final key = e.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      if (rows.isNotEmpty) select(rows[(i + 1).clamp(0, rows.length - 1)]);
    } else if (key == LogicalKeyboardKey.arrowUp) {
      if (rows.isNotEmpty) select(rows[(i < 0 ? 0 : i - 1).clamp(0, rows.length - 1)]);
    } else if (key == LogicalKeyboardKey.arrowRight && _selected != null) {
      final n = _selected!;
      if (n.children.isNotEmpty && !n.expanded) {
        toggle(n);
      } else if (n.children.isNotEmpty) {
        select(n.children.first);
      }
    } else if (key == LogicalKeyboardKey.arrowLeft && _selected != null) {
      final n = _selected!;
      if (n.children.isNotEmpty && n.expanded) {
        toggle(n);
      } else if (n.parent != null) {
        select(n.parent);
      }
    } else if ((key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) && _selected != null) {
      node = _selected;
      onNodeClick?.call(this);
    } else if (key == LogicalKeyboardKey.space && showCheckBoxes && _selected != null) {
      setChecked(_selected!, !_selected!.checked);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  void destroying() {
    _focusNode?.dispose();
    _focusNode = null;
    super.destroying();
  }

  @override
  Widget createWidget(BuildContext context) {
    final design = RadDesign.maybeOf(context) != null;
    final live = enabled && !design;
    final rows = visibleNodes;
    final scheme = Theme.of(context).colorScheme;
    final rh = rowHeight;
    final ind = indent;
    final style = textStyle;
    final lineColor = scheme.outlineVariant;
    return Focus(
      focusNode: _focus,
      canRequestFocus: live,
      onKeyEvent: live ? (_, e) => _key(e) : null,
      child: Container(
        color: color,
        child: LayoutBuilder(
          builder: (context, cons) {
            // O recuo não passa do que a largura deixa (a seta, a caixa e um mínimo para o texto): uma árvore funda
            // numa caixa estreita não transborda.
            final maxIndent = cons.hasBoundedWidth
                ? (cons.maxWidth - 28 - (showCheckBoxes ? 40 : 0) - 48).clamp(0.0, double.infinity)
                : double.infinity;
            final en = Application.locale?.languageCode.toLowerCase() == 'en';
            return ListView.builder(
              shrinkWrap: !cons.hasBoundedHeight,
              physics: design ? const NeverScrollableScrollPhysics() : null,
              itemExtent: rh,
              itemCount: rows.length,
              itemBuilder: (context, i) {
                final n = rows[i];
                final level = n.level;
                final sel = identical(n, _selected);
                final hasKids = n.children.isNotEmpty;
                final allKids = hasKids && n.children.every((c) => c.checked);
                final someKids = n.children.any((c) => c.checked);
                final recuo = (ind * level).clamp(0.0, maxIndent);
                final passo = level == 0 ? 0.0 : recuo / level;
                return Semantics(
                  label: n.text,
                  value: en ? 'level ${level + 1}' : 'nível ${level + 1}',
                  selected: sel,
                  expanded: hasKids ? n.expanded : null,
                  container: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: live ? () => _click(n) : null,
                    child: Container(
                      color: sel ? scheme.secondaryContainer : null,
                      child: CustomPaint(
                        painter: showLines ? _LinesPainter(level, passo, lineColor) : null,
                        child: Row(
                          children: [
                            SizedBox(width: recuo),
                            SizedBox(
                              width: 28,
                              child: hasKids
                                  ? Semantics(
                                      button: true,
                                      label: n.expanded ? (en ? 'Collapse' : 'Fechar') : (en ? 'Expand' : 'Abrir'),
                                      child: InkResponse(
                                        onTap: live ? () => toggle(n) : null,
                                        radius: 16,
                                        child: Icon(n.expanded ? Icons.expand_more : Icons.chevron_right, size: 20),
                                      ),
                                    )
                                  : null,
                            ),
                            if (showCheckBoxes)
                              Semantics(
                                label: n.text,
                                child: Checkbox(
                                  value: hasKids && !n.checked && someKids && !allKids ? null : n.checked,
                                  tristate: hasKids,
                                  visualDensity: VisualDensity.compact,
                                  onChanged: live ? (v) => setChecked(n, v ?? false) : null,
                                ),
                              ),
                            Expanded(
                              child: Text(n.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

}

/// As linhas verticais que ligam os nós ao pai (uma por nível, à esquerda de cada linha).
class _LinesPainter extends CustomPainter {
  _LinesPainter(this.level, this.indent, this.color);
  final int level;
  final double indent;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var l = 1; l <= level; l++) {
      final x = indent * l - indent / 2 + 14;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) => old.level != level || old.indent != indent || old.color != color;
}
