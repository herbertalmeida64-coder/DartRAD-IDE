// Designer de formulários: desenha o formulário com os componentes reais do
// runtime e trata da seleção, arrastar, redimensionar e colocar componentes.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:clock/clock.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../core/codegen.dart' show hostSlotProblems;
import '../core/meta.dart';
import '../core/model.dart';
import '../core/project_widgets.dart' show projectClassKey;
import '../ide/controller.dart';
import '../ide/component_icons.dart';
import '../ide/registry_ui.dart';
import '../l10n/ide_l10n.dart';
import '../runtime/dartrad.dart';
import 'menu_designer.dart';
import 'theme.dart';

/// Uma imagem da internet no designer, que nunca se pede: um PNG de 1×1 cinzento, que estica para o
/// tamanho dela (só para quem chama o resolveImage sem mostrar o webImagePlaceholder).
final _webImageBlank = MemoryImage(Uint8List.fromList(const [
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, 0, 0, 0, 1, 8, 2, 0, 0, 0, 144, //
  119, 83, 222, 0, 0, 0, 12, 73, 68, 65, 84, 120, 156, 99, 152, 181, 96, 25, 0, 3, 184, 1, 225, 214, 253, //
  9, 95, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
]));

/// O lugar de uma imagem da internet no designer: o endereço e a nota de que ela aparece ao executar.
/// Num espaço pequeno (um avatar, uma miniatura), só um ícone, com os dois na dica.
class _WebImagePlaceholder extends StatelessWidget {
  const _WebImagePlaceholder({required this.url});
  final String url;

  static const _grey = Color(0xFF9AA0A6);

  @override
  Widget build(BuildContext context) {
    final note = tr('Imagem da internet: aparece ao executar (o designer não a vai buscar).');
    return Tooltip(
      message: '$url\n$note',
      child: LayoutBuilder(builder: (context, box) {
        final small = box.maxWidth < 140 || box.maxHeight < 64;
        const icon = Icon(Icons.public, color: _grey);
        if (small) return const Center(child: icon);
        const style = TextStyle(color: _grey, fontSize: 11);
        return Container(
          decoration: BoxDecoration(border: Border.all(color: _grey)),
          padding: const EdgeInsets.all(6),
          alignment: Alignment.center,
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              icon,
              Text(note, textAlign: TextAlign.center, style: style),
              Text(url, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: style),
            ]),
          ),
        );
      }),
    );
  }
}

/// reorder = arrastar dentro de um contentor que flui (muda a ordem, não a posição).
enum _OpKind { move, resize, form, lasso, reorder }

// Cores do que se desenha POR CIMA do formulário (seleção, pegas, ícones dos
// componentes não visuais). O formulário tem as cores da aplicação, não as do
// IDE, por isso estas não mudam com o tema claro/escuro.
const _kDesignAccent = Color(0xFF0B5CAD);
const _kDesignMark = Color(0xFF6E7A8A);
const _kDesignIcon = Color(0xFF3A4756);

class _Op {
  _Op(this.kind, this.model, this.rect, this.start,
      {this.edge = Alignment.center, this.others = const {}, this.local = Offset.zero, this.toggle = false});
  final _OpKind kind;
  final CompModel model;
  final Rect rect;
  final Offset start;
  final Alignment edge;

  /// Outros selecionados que se movem com o principal (posição inicial).
  final Map<CompModel, Rect> others;

  /// Ponto inicial em coordenadas do formulário (seleção por retângulo).
  final Offset local;

  /// Retângulo começado com Ctrl num contentor: se não se chegar a arrastar, é o
  /// Ctrl+clique de sempre (junta ou tira da seleção).
  final bool toggle;
  Offset current = Offset.zero;
  bool moved = false;
}

const _handleAligns = [
  Alignment.topLeft,
  Alignment.topCenter,
  Alignment.topRight,
  Alignment.centerLeft,
  Alignment.centerRight,
  Alignment.bottomLeft,
  Alignment.bottomCenter,
  Alignment.bottomRight,
];

MouseCursor _cursorFor(Alignment a) {
  if (a == Alignment.topLeft || a == Alignment.bottomRight) {
    return SystemMouseCursors.resizeUpLeftDownRight;
  }
  if (a == Alignment.topRight || a == Alignment.bottomLeft) {
    return SystemMouseCursors.resizeUpRightDownLeft;
  }
  if (a.x == 0) return SystemMouseCursors.resizeUpDown;
  return SystemMouseCursors.resizeLeftRight;
}

class DesignSurface extends StatefulWidget {
  const DesignSurface({super.key, required this.ctl, required this.doc});
  final StudioController ctl;
  final FormDoc doc;

  @override
  State<DesignSurface> createState() => DesignSurfaceState();
}

class DesignSurfaceState extends State<DesignSurface>
    implements RadDesignDelegate {
  final focus = FocusNode(debugLabel: 'designer');
  final _vs = ScrollController();
  final _hs = ScrollController();
  _Op? _op;
  (int, Duration)? _handled;
  CompModel? _lastDown;
  DateTime _lastDownAt = DateTime(0);

  /// Onde está cada componente no ecrã (para largar dentro de contentores).
  final Map<CompModel, BuildContext> _boxes = Map.identity();
  final _clientKey = GlobalKey();

  StudioController get ctl => widget.ctl;
  FormDoc get doc => widget.doc;

  @override
  void dispose() {
    focus.dispose();
    _vs.dispose();
    _hs.dispose();
    super.dispose();
  }

  // ---- RadDesignDelegate ----------------------------------------------------

  @override
  Widget wrap(TComponent component, Widget child) {
    final m = doc.modelOf[component];
    if (m == null) return child;
    final cls = m.props[projectClassKey];
    if (m.type == 'TWidgetHost' && cls is String && cls.isNotEmpty) child = _ProjectMarker(cls: cls, code: m, child: child);
    return _Chrome(state: this, model: m, child: child);
  }

  @override
  Widget webImagePlaceholder(String url) => _WebImagePlaceholder(url: url);

  @override
  ImageProvider? resolveImage(String path) {
    // Uma imagem da internet nunca se pede no designer (o pedido diria a quem preparou o projeto que
    // ele foi aberto, o IP e a hora): quem chama mostra o webImagePlaceholder; se não, fica o cinzento.
    if (path.startsWith('http')) return _webImageBlank;
    final proj = ctl.project;
    if (proj == null) return null;
    // Só imagens dentro do projeto: um caminho absoluto ou UNC (\\servidor\x.png) vindo do .rform
    // leria qualquer ficheiro ou abriria uma ligação SMB ao desenhar o formulário.
    final f = p.join(proj.dir, path);
    if (!p.isWithin(proj.dir, f)) return null;
    return FileImage(File(f));
  }

  @override
  void select(TComponent component) {
    final m = doc.modelOf[component];
    if (m == null) return;
    // Como no Delphi: clicar num item de menu abre o seu OnClick.
    if (m.type == 'TMenuItem' && m.children.isEmpty && (m.prop('Caption') as String?)?.trim() != '-') {
      ctl.editDefaultEvent(m);
    } else {
      ctl.select(m);
    }
  }

  @override
  List<String> problemsOf(TComponent component) {
    final m = doc.modelOf[component];
    // Os ramos do host e, num widget do projeto, o que já não bate com a classe na app.
    return m == null || m.type != 'TWidgetHost'
        ? const []
        : [for (final p in [...hostSlotProblems(m), ...ctl.projectProblems(m)]) trLinha(p)];
  }

  @override
  TComponent? createComponent(String className) =>
      radMeta.containsKey(className) ? createRuntime(className) : null;

  void openMenuEditor(CompModel menu) => showMenuDesigner(context, ctl, menu);

  @override
  void userChanged(TComponent component, String prop) {
    final m = doc.modelOf[component];
    if (m == null) return;
    if (component is TPageControl && prop == 'activePageIndex') {
      _op = null;
      ctl.pageClicked(m, component.activePageIndex);
    }
  }

  // ---- Rato -----------------------------------------------------------------

  /// O mesmo clique chega a vários Listeners (do mais interior para fora);
  /// só o primeiro o trata.
  bool _claim(PointerDownEvent e) {
    final key = (e.pointer, e.timeStamp);
    if (_handled == key) return false;
    _handled = key;
    return true;
  }

  void _down(CompModel m, PointerDownEvent e, {bool fromTitle = false}) {
    if (!_claim(e)) return;
    focus.requestFocus();
    if (e.buttons == kSecondaryMouseButton) {
      if (!doc.isSelected(m)) ctl.select(m);
      _contextMenu(m, e.position);
      return;
    }
    final tool = ctl.paletteTool;
    if (tool != null && !fromTitle) {
      var target = m;
      var pos = e.localPosition;
      if (!m.isRoot && !m.meta.container) {
        target = m.parent ?? doc.root;
        pos += Offset(m.numProp('Left'), m.numProp('Top'));
      }
      final added = ctl.addComponent(tool, target, pos, fromPalette: true);
      if (added != null && target.meta.flow) {
        ctl.moveInto([added], target, _flowIndex(target, e.position, skip: [added]));
      }
      if (HardwareKeyboard.instance.isShiftPressed) ctl.setTool(tool);
      return;
    }
    final now = clock.now();
    if (identical(_lastDown, m) &&
        now.difference(_lastDownAt) < const Duration(milliseconds: 420)) {
      _lastDown = null;
      _op = null;
      if (isMenuType(m.type)) {
        openMenuEditor(m);
      } else {
        ctl.editDefaultEvent(m);
      }
      return;
    }
    _lastDown = m;
    _lastDownAt = now;
    final kb = HardwareKeyboard.instance;
    if ((kb.isShiftPressed || kb.isControlPressed) && !m.isRoot) {
      if (kb.isControlPressed && _lassoHost(m)) {
        // Como no Delphi: Ctrl+arrastar num contentor faz o retângulo de seleção lá dentro.
        _op = _Op(_OpKind.lasso, m, Rect.zero, e.position, local: _toClient(e.position), toggle: true);
        return;
      }
      ctl.toggleSelect(m);
      return;
    }
    if (m.isRoot) {
      // Arrastar no fundo do formulário: seleção por retângulo.
      ctl.select(m);
      if (!fromTitle) {
        _op = _Op(_OpKind.lasso, m, Rect.zero, e.position, local: e.localPosition);
      }
      return;
    }
    // Clicar num componente já selecionado mantém a seleção múltipla.
    if (!doc.isSelected(m) || !doc.multi) ctl.select(m);
    if (m.parent?.meta.flow ?? false) {
      if (!m.meta.fixed) _op = _Op(_OpKind.reorder, m, Rect.zero, e.position);
      return;
    }
    if (!_movable(m)) {
      // Um contentor que não se move (alClient, alTop…, uma página): arrastar no fundo dele
      // seleciona por retângulo, como no fundo do formulário.
      if (_lassoHost(m)) _op = _Op(_OpKind.lasso, m, Rect.zero, e.position, local: _toClient(e.position));
      return;
    }
    _op = _Op(_OpKind.move, m, _boundsOf(m), e.position, others: {
      for (final o in doc.selection)
        if (!identical(o, m) && _movable(o)) o: _boundsOf(o),
    });
  }

  bool _movable(CompModel m) =>
      !m.isRoot && !m.meta.fixed && (m.meta.nonVisual || m.prop('Align') == 'alNone' || _inLayers(m));

  /// Uma camada de um TLayerPanel: a posição são as Layer*, não o Left/Top/Width/Height.
  bool _inLayers(CompModel m) => m.parent?.type == 'TLayerPanel';

  /// O retângulo de onde parte um arrasto: numa camada, onde ela está desenhada (relativo às camadas);
  /// nos outros, o Left/Top/Width/Height.
  Rect _boundsOf(CompModel m) {
    final panel = _inLayers(m) ? doc.mirror[m.parent] : null;
    final c = doc.mirror[m];
    if (panel is TLayerPanel && c is TControl) return panel.layerRectOf(c) ?? ctl.boundsOf(m);
    return ctl.boundsOf(m);
  }

  /// Leva [m] para [r]: numa camada pelas regras das Layer* (nada salta), nos outros pelo Left/Top.
  void _setBounds(CompModel m, Rect r, {Alignment edge = Alignment.center, bool notify = true}) {
    final panel = _inLayers(m) ? doc.mirror[m.parent] : null;
    if (panel is! TLayerPanel) {
      ctl.setBounds(m, r, notify: notify);
      return;
    }
    // Uma camada de um painel ainda por desenhar não tem onde medir: fica como está (o Left/Top não conta).
    final size = panel.layersSize;
    if (size == null) return;
    ctl.setLayerBounds(
      m,
      (left: r.left, top: r.top, width: r.width, height: r.height),
      (width: size.width, height: size.height),
      edgeX: edge.x.sign.toInt(),
      edgeY: edge.y.sign.toInt(),
      notify: notify,
    );
  }

  void _handleDown(CompModel m, Alignment a, PointerDownEvent e) {
    if (!_claim(e)) return;
    focus.requestFocus();
    _op = _Op(_OpKind.resize, m, _boundsOf(m), e.position, edge: a);
  }

  /// Contentores onde se pode selecionar por retângulo: os que têm componentes soltos
  /// dentro (não o TPageControl nem a barra de navegação, que só têm páginas e destinos).
  bool _lassoHost(CompModel m) =>
      !m.isRoot && m.meta.container && m.type != 'TPageControl' && !isNavigationContainer(m.type);

  /// Um ponto do ecrã em coordenadas do formulário (onde se desenha o retângulo).
  Offset _toClient(Offset global) {
    final box = _clientKey.currentContext?.findRenderObject();
    return box is RenderBox && box.attached ? box.globalToLocal(global) : global;
  }

  /// Filhos diretos do contentor [host] que tocam o retângulo [global] (em coordenadas do
  /// ecrã): vale para qualquer contentor, flua ou não, porque usa onde cada um está desenhado.
  List<CompModel> _inContainer(CompModel host, Rect global) {
    final out = <CompModel>[];
    for (final c in host.children) {
      final ctx = _boxes[c];
      final box = ctx != null && ctx.mounted ? ctx.findRenderObject() : null;
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      if ((box.localToGlobal(Offset.zero) & box.size).overlaps(global)) out.add(c);
    }
    return out;
  }

  /// Componentes do formulário (não dentro de painéis) que tocam [r].
  List<CompModel> _inRect(Rect r) {
    final root = doc.root;
    final size = Size(root.numProp('Width'), root.numProp('Height'));
    final rects = radComputeLayout(doc.mirrorForm.controls, size, size);
    final out = <CompModel>[];
    for (final c in root.children) {
      Rect? b;
      if (c.meta.nonVisual) {
        b = Rect.fromLTWH(c.numProp('Left'), c.numProp('Top'), 32, 32);
      } else {
        final rt = doc.mirror[c];
        if (rt is TControl) b = rects[rt];
      }
      if (b != null && b.overlaps(r)) out.add(c);
    }
    return out;
  }

  void _formGripDown(PointerDownEvent e) {
    if (!_claim(e)) return;
    focus.requestFocus();
    ctl.select(doc.root);
    final r = Rect.fromLTWH(
        0, 0, doc.root.numProp('Width'), doc.root.numProp('Height'));
    _op = _Op(_OpKind.form, doc.root, r, e.position);
  }

  void _workspaceDown(PointerDownEvent e) {
    if (!_claim(e)) return;
    focus.requestFocus();
    if (ctl.paletteTool != null) {
      ctl.setTool(null);
    } else {
      ctl.select(doc.root);
    }
  }

  void _move(PointerMoveEvent e) {
    final op = _op;
    if (op == null) return;
    final d = e.position - op.start;
    if (op.kind == _OpKind.lasso) {
      if (!op.moved && d.distance < 3) return;
      op.moved = true;
      setState(() => op.current = d);
      return;
    }
    if (!op.moved) {
      if (d.distance < 3) return;
      op.moved = true;
      ctl.beginGeometryChange();
    }
    if (op.kind == _OpKind.reorder) return; // a ordem muda só ao largar
    final free = HardwareKeyboard.instance.isAltPressed;
    double s(double v) => free ? v.roundToDouble() : (v / 8).roundToDouble() * 8;
    final r = op.rect;
    late Rect nr;
    switch (op.kind) {
      case _OpKind.move:
        nr = Rect.fromLTWH(s(r.left + d.dx), s(r.top + d.dy), r.width, r.height);
      case _OpKind.resize:
        var l = r.left, t = r.top, rr = r.right, b = r.bottom;
        if (op.edge.x < 0) l = math.min(s(l + d.dx), rr - 4);
        if (op.edge.x > 0) rr = math.max(s(rr + d.dx), l + 4);
        if (op.edge.y < 0) t = math.min(s(t + d.dy), b - 4);
        if (op.edge.y > 0) b = math.max(s(b + d.dy), t + 4);
        nr = Rect.fromLTRB(l, t, rr, b);
      case _OpKind.form:
        nr = Rect.fromLTWH(0, 0, math.max(160, s(r.width + d.dx)),
            math.max(120, s(r.height + d.dy)));
      case _OpKind.lasso:
      case _OpKind.reorder:
        return;
    }
    if (op.others.isNotEmpty) {
      final delta = nr.topLeft - r.topLeft;
      for (final o in op.others.entries) {
        _setBounds(o.key, o.value.shift(delta), notify: false);
      }
    }
    _setBounds(op.model, nr, edge: op.kind == _OpKind.resize ? op.edge : Alignment.center);
  }

  Rect? get _lassoRect {
    final op = _op;
    if (op == null || op.kind != _OpKind.lasso || !op.moved) return null;
    return Rect.fromPoints(op.local, op.local + op.current);
  }

  /// Largar um componente arrastado dentro de outro contentor muda-lhe o pai.
  void _tryReparent(_Op op, Offset global) {
    if (op.model.meta.nonVisual) return;
    final moving = [op.model, ...op.others.keys.where((o) => !o.meta.nonVisual)];
    bool insideMoving(CompModel c) {
      for (CompModel? p = c; p != null; p = p.parent) {
        if (moving.any((m) => identical(m, p))) return true;
      }
      return false;
    }

    Rect? rectOf(BuildContext? ctx) {
      if (ctx == null || !ctx.mounted) return null;
      final box = ctx.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) return null;
      return box.localToGlobal(Offset.zero) & box.size;
    }

    CompModel? best;
    Rect? bestRect;
    void consider(CompModel c, Rect? r) {
      if (r == null || !r.contains(global)) return;
      // Com áreas iguais (um painel alClient enche o formulário) ganha o mais
      // interior: os contentores são vistos de fora para dentro.
      if (bestRect == null || r.width * r.height <= bestRect!.width * bestRect!.height) {
        best = c;
        bestRect = r;
      }
    }

    consider(doc.root, rectOf(_clientKey.currentContext));
    for (final c in doc.root.descendants) {
      if (!c.meta.container || c.type == 'TPageControl' || isNavigationContainer(c.type) || insideMoving(c)) continue;
      consider(c, rectOf(_boxes[c]));
    }
    final found = best;
    if (found == null) return;
    CompModel target = found;
    // A reordenar: largar em cima de um irmão (ou de algo dentro dele) conta
    // como largar no próprio contentor, não dentro do irmão.
    final from = op.model.parent;
    if (op.kind == _OpKind.reorder && from != null && !target.meta.flow) {
      for (CompModel? p = target; p != null; p = p.parent) {
        if (identical(p.parent, from)) {
          target = from;
          break;
        }
      }
    }
    if (target.meta.flow) {
      ctl.moveInto(moving, target, _flowIndex(target, global, skip: moving));
      return;
    }
    if (identical(target, op.model.parent)) return;
    final pos = <CompModel, Offset>{};
    final sizes = <CompModel, Size>{};
    for (final m in moving) {
      final r = rectOf(_boxes[m]);
      if (r == null) return;
      pos[m] = r.topLeft - bestRect!.topLeft;
      sizes[m] = r.size; // ao sair de um painel de camadas, o tamanho com que se via
    }
    ctl.reparent(pos, target, sizes: sizes);
  }

  /// Onde entra um componente largado em [global] dentro do contentor que flui
  /// [target]: quantos filhos (sem os [skip]) ficam antes dele, na ordem de
  /// leitura (numa coluna, de cima para baixo).
  int _flowIndex(CompModel target, Offset global, {List<CompModel> skip = const []}) {
    final column = target.type == 'TScrollBox' ||
        (target.type == 'TFlowPanel' && target.prop('Direction') != 'fdRow' && target.prop('Wrap') != true);
    var n = 0;
    for (final c in target.children) {
      if (skip.any((s) => identical(s, c))) continue;
      final ctx = _boxes[c];
      final box = ctx != null && ctx.mounted ? ctx.findRenderObject() : null;
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      final r = box.localToGlobal(Offset.zero) & box.size;
      final before = column
          ? global.dy > r.center.dy
          : global.dy > r.bottom || (global.dy >= r.top && global.dx > r.center.dx);
      if (before) n++;
    }
    return n;
  }

  void _up(PointerEvent e) {
    final r = _lassoRect;
    final op = _op;
    if (op != null && (op.kind == _OpKind.move || op.kind == _OpKind.reorder) && op.moved && e is PointerUpEvent) {
      _tryReparent(op, e.position);
    }
    _op = null;
    // Um arrasto não é o primeiro clique de um duplo clique.
    if (op != null && op.moved) _lastDown = null;
    if (r != null) {
      setState(() {});
      if (op!.model.isRoot) {
        ctl.selectMany(_inRect(r));
      } else {
        // Dentro de um contentor: os filhos dele; sem nenhum, fica o contentor selecionado.
        final hit = _inContainer(op.model, Rect.fromPoints(op.start, op.start + op.current));
        hit.isEmpty ? ctl.select(op.model) : ctl.selectMany(hit);
      }
    } else if (op != null && op.kind == _OpKind.lasso && op.toggle && e is PointerUpEvent) {
      ctl.toggleSelect(op.model);
    }
  }

  /// Item do menu de contexto: ícone, texto e o atalho alinhado à direita.
  PopupMenuItem<String> _menuItem(String value, String label, {IconData? icon, String? hint}) {
    final c = IdeColors.of(context);
    return PopupMenuItem(
      value: value,
      height: 30,
      child: Row(children: [
        SizedBox(width: IdeDims.icon, child: icon == null ? null : Icon(icon, size: IdeDims.icon, color: c.icon)),
        const SizedBox(width: 10),
        Expanded(child: Text(label)),
        if (hint != null) ...[
          const SizedBox(width: IdeDims.gap24),
          Text(hint, style: TextStyle(fontSize: IdeDims.font, color: c.textMuted)),
        ],
      ]),
    );
  }

  Future<void> _contextMenu(CompModel m, Offset pos) async {
    final r = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(pos.dx, pos.dy, pos.dx, pos.dy),
      items: [
        if (m.type == 'TPageControl' || m.type == 'TTabSheet') _menuItem('page', tr('Nova página'), icon: Icons.tab),
        if (isNavigationContainer(m.type) || m.type == 'TNavItem') _menuItem('navitem', tr('Novo destino'), icon: Icons.add_circle_outline),
        if (isMenuType(m.type))
          _menuItem('menu', tr('Editor de menus…'), icon: Icons.menu, hint: tr('Duplo clique')),
        if (m.meta.defaultEvent != null)
          _menuItem('event', trf('Evento {0}', [m.meta.defaultEvent]), icon: Icons.bolt, hint: tr('Duplo clique')),
        if (!m.isRoot) ...[
          _menuItem('front', tr('Trazer para a frente'), icon: Icons.flip_to_front),
          _menuItem('back', tr('Enviar para trás'), icon: Icons.flip_to_back),
          const PopupMenuDivider(height: 9),
          _menuItem('cut', tr('Cortar'), icon: Icons.content_cut, hint: 'Ctrl+X'),
          _menuItem('copy', tr('Copiar'), icon: Icons.content_copy, hint: 'Ctrl+C'),
        ],
        _menuItem('paste', tr('Colar'), icon: Icons.content_paste, hint: 'Ctrl+V'),
        if (!m.isRoot) ...[
          const PopupMenuDivider(height: 9),
          _menuItem('delete', tr('Eliminar'), icon: Icons.delete_outline, hint: 'Del'),
        ],
      ],
    );
    switch (r) {
      case 'menu':
        openMenuEditor(m);
      case 'page':
        ctl.addPage(m.type == 'TPageControl' ? m : m.parent!);
      case 'navitem':
        ctl.addNavItem(isNavigationContainer(m.type) ? m : m.parent!);
      case 'event':
        ctl.editDefaultEvent(m);
      case 'front':
        ctl.bringToFront();
      case 'back':
        ctl.sendToBack();
      case 'cut':
        ctl.cutSelected();
      case 'copy':
        ctl.copySelected();
      case 'paste':
        ctl.paste();
      case 'delete':
        ctl.deleteSelected();
    }
  }

  // ---- Teclado ----------------------------------------------------------------

  KeyEventResult _key(FocusNode n, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    final kb = HardwareKeyboard.instance;
    final ctrl = kb.isControlPressed, shift = kb.isShiftPressed;
    if (k == LogicalKeyboardKey.delete) {
      ctl.deleteSelected();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.escape) {
      if (ctl.paletteTool != null) {
        ctl.setTool(null);
      } else {
        final s = doc.selected;
        if (s != null && !s.isRoot) ctl.select(s.parent);
      }
      return KeyEventResult.handled;
    }
    if (ctrl && k == LogicalKeyboardKey.keyA) {
      ctl.selectAll();
      return KeyEventResult.handled;
    }
    if (ctrl && k == LogicalKeyboardKey.keyC) {
      ctl.copySelected();
      return KeyEventResult.handled;
    }
    if (ctrl && k == LogicalKeyboardKey.keyX) {
      ctl.cutSelected();
      return KeyEventResult.handled;
    }
    if (ctrl && k == LogicalKeyboardKey.keyV) {
      ctl.paste();
      return KeyEventResult.handled;
    }
    // Camadas de um TLayerPanel: Ctrl+PageUp sobe, Ctrl+PageDown desce (o Ctrl+Shift+↑/↓ é o redimensionar).
    if (ctrl && (k == LogicalKeyboardKey.pageUp || k == LogicalKeyboardKey.pageDown)) {
      final sel = ctl.selected;
      if (sel != null && ctl.moveLayer(sel, up: k == LogicalKeyboardKey.pageUp)) return KeyEventResult.handled;
      return KeyEventResult.ignored;
    }
    final step = ctrl ? 1.0 : 8.0;
    final dir = switch (k) {
      LogicalKeyboardKey.arrowLeft => Offset(-step, 0),
      LogicalKeyboardKey.arrowRight => Offset(step, 0),
      LogicalKeyboardKey.arrowUp => Offset(0, -step),
      LogicalKeyboardKey.arrowDown => Offset(0, step),
      _ => null,
    };
    if (dir != null) {
      ctl.nudge(dir.dx, dir.dy, resize: shift);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ---- Desenho ----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final root = doc.root;
    final fw = root.numProp('Width');
    final fh = root.numProp('Height');
    return Focus(
      focusNode: focus,
      onKeyEvent: _key,
      child: Listener(
        onPointerMove: _move,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _workspaceDown,
          child: ColoredBox(
            color: IdeColors.of(context).workspace,
            child: Scrollbar(
              controller: _vs,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _vs,
                child: Scrollbar(
                  controller: _hs,
                  thumbVisibility: true,
                  notificationPredicate: (n) => n.depth == 0,
                  child: SingleChildScrollView(
                    controller: _hs,
                    scrollDirection: Axis.horizontal,
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: _frame(fw, fh),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _frame(double fw, double fh) {
    final root = doc.root;
    final selRoot = identical(doc.selected, root);
    final caption = root.prop('Caption') as String? ?? '';
    final noTitleBar = root.prop('TitleBar') == false;
    // O mesmo fundo que a aplicação pinta com a cor por omissão (o do tema).
    final formColor = colorPreview(root.prop('Color')) ?? radFormBackground(radTheme());
    final c = IdeColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        // A moldura tem sempre 1 px: o formulário selecionado ganha um contorno
        // por fora (sombra sem desfoque), sem deslocar o conteúdo.
        border: Border.all(color: selRoot ? c.accent : c.borderStrong),
        borderRadius: _frameRadius,
        boxShadow: [
          if (selRoot) BoxShadow(color: c.accent, spreadRadius: 1),
          BoxShadow(blurRadius: 18, color: c.shadow, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _down(root, e, fromTitle: true),
            // Com TitleBar = False a aplicação não mostra a barra com o Caption: aqui fica
            // esbatida e a dizê-lo (continua a servir para selecionar o formulário).
            child: noTitleBar
                ? Opacity(
                    key: const ValueKey('designer-no-titlebar'),
                    opacity: 0.45,
                    child: _titleBar(fw, '$caption ${tr('(sem barra de título)')}'),
                  )
                : _titleBar(fw, caption, leading: _barActions(leading: true), actions: _barActions()),
          ),
          if (doc.mirrorForm.mainMenu != null)
            SizedBox(
              width: fw,
              child: Theme(
                data: radTheme(),
                child: Material(
                  color: formColor,
                  child: RadDesign(delegate: this, child: RadMenuBar(menu: doc.mirrorForm.mainMenu!)),
                ),
              ),
            ),
          SizedBox(
            width: fw,
            height: fh,
            child: Stack(children: [
              Positioned.fill(child: _client(formColor)),
              Positioned(
                right: 0,
                bottom: 0,
                child: Listener(
                  onPointerDown: _formGripDown,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.resizeUpLeftDownRight,
                    child: CustomPaint(size: const Size(12, 12), painter: _GripPainter()),
                  ),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  /// Cantos de cima arredondados no estilo Material (janela do Windows 11);
  /// retos no Windows clássico.
  BorderRadius get _frameRadius =>
      radClassic ? BorderRadius.zero : const BorderRadius.vertical(top: Radius.circular(7));

  /// Barra de título: imita a janela onde a aplicação vai correr.
  /// Os TIconButton e os TButton com InTitleBar, pela ordem da árvore: na aplicação vão para a barra de título,
  /// por isso o designer desenha-os lá, à direita do Caption, e seleciona-os com um clique.
  /// Com [leading], só o botão da esquerda (o primeiro, TIconButton ou TButton, com TitleBarSide =
  /// tsLeading); sem ele, os outros.
  List<Widget> _barActions({bool leading = false}) {
    final c = IdeColors.of(context);
    final inBar = [
      for (final m in doc.root.descendants)
        if ((m.type == 'TIconButton' || m.type == 'TButton') && m.prop('InTitleBar') == true) m,
    ];
    final lead = inBar.where((m) => m.prop('TitleBarSide') == 'tsLeading').firstOrNull;
    return [
      for (final m in inBar)
        if (identical(m, lead) == leading)
          Listener(
            key: ValueKey('designer-title-action-${m.name}'),
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) {
              if (!_claim(e)) return;
              focus.requestFocus();
              ctl.select(m);
            },
            child: Opacity(
              opacity: m.prop('Visible') == false ? 0.45 : 1,
              child: Container(
                width: m.type == 'TButton' ? null : 28,
                height: 24,
                margin: const EdgeInsets.only(left: 2),
                padding: m.type == 'TButton' ? const EdgeInsets.symmetric(horizontal: 6) : null,
                decoration: BoxDecoration(
                  border: Border.all(color: doc.isSelected(m) ? c.accent : Colors.transparent),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: switch (doc.mirror[m]) {
                  final TButton b => Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      if (b.icon != null) Icon(b.icon, size: 16, color: const Color(0xFF3A4756)),
                      Text(b.caption, style: const TextStyle(fontSize: 12, color: Color(0xFF3A4756))),
                    ],
                  ),
                  final TIconButton b => Icon(b.icon, size: 16, color: const Color(0xFF3A4756)),
                  _ => const SizedBox.shrink(),
                },
              ),
            ),
          ),
    ];
  }

  Widget _titleBar(double fw, String caption, {List<Widget> leading = const [], List<Widget> actions = const []}) {
    const icons = [Icons.remove, Icons.crop_square, Icons.close];
    if (radClassic) {
      // Windows clássico: gradiente azul e botões em relevo.
      return Container(
        width: fw,
        height: 30,
        padding: const EdgeInsets.only(left: 8, right: 4),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [clClassicHighlight, Color(0xFFA6CAF0)]),
        ),
        child: Row(children: [
          const Icon(Icons.flutter_dash, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          ...leading,
          if (leading.isNotEmpty) const SizedBox(width: 6),
          Expanded(
            child: Text(caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700)),
          ),
          ...actions,
          if (actions.isNotEmpty) const SizedBox(width: 6),
          for (final i in icons)
            Container(
              width: 18,
              height: 16,
              margin: EdgeInsets.only(left: i == Icons.close ? 3 : 1),
              decoration: const BoxDecoration(
                color: Color(0xFFD4D0C8),
                border: Border(
                  top: BorderSide(color: Colors.white),
                  left: BorderSide(color: Colors.white),
                  right: BorderSide(color: Color(0xFF404040)),
                  bottom: BorderSide(color: Color(0xFF404040)),
                ),
              ),
              child: Icon(i, size: 11, color: Colors.black),
            ),
        ]),
      );
    }
    // Material: barra clara, como uma janela do Windows 11.
    return Container(
      width: fw,
      height: 30,
      padding: const EdgeInsets.only(left: 10),
      decoration: const BoxDecoration(
        color: Color(0xFFF1F3F6),
        border: Border(bottom: BorderSide(color: Color(0xFFDDE1E6))),
        borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
      ),
      child: Row(children: [
        const Icon(Icons.flutter_dash, size: 16, color: _kDesignAccent),
        const SizedBox(width: 8),
        ...leading,
        if (leading.isNotEmpty) const SizedBox(width: 6),
        Expanded(
          child: Text(caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF1B2530), fontSize: 12)),
        ),
        ...actions,
        if (actions.isNotEmpty) const SizedBox(width: 6),
        for (final i in icons)
          SizedBox(width: 38, child: Icon(i, size: i == Icons.crop_square ? 12 : 14, color: const Color(0xFF3A4756))),
      ]),
    );
  }

  Widget _client(Color formColor) => Theme(
        data: radTheme(),
        child: Material(
          color: formColor,
          child: RadDesign(
            delegate: this,
            child: Listener(
              key: _clientKey,
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) => _down(doc.root, e),
              child: MouseRegion(
                cursor: ctl.paletteTool != null
                    ? SystemMouseCursors.precise
                    : SystemMouseCursors.basic,
                child: Stack(children: [
                  const Positioned.fill(child: CustomPaint(painter: _GridPainter())),
                  Positioned.fill(child: RadLayout(container: doc.mirrorForm)),
                  if (_lassoRect != null)
                    Positioned.fromRect(
                      key: const ValueKey('designer-lasso'),
                      rect: _lassoRect!,
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            color: _kDesignAccent.withValues(alpha: 0.10),
                            border: Border.all(color: _kDesignAccent),
                          ),
                        ),
                      ),
                    ),
                  for (final m in doc.root.children.where((c) => c.meta.nonVisual))
                    Positioned(
                      left: m.numProp('Left'),
                      top: m.numProp('Top'),
                      child: _NonVisual(state: this, model: m),
                    ),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// Moldura de desenho à volta de cada componente (seleção e pegas).
/// O marcador de um widget do projeto no designer (como a "promoção" do Qt): o desenho continua o do
/// host (a faixa com o código, sem correr nada da app) e, no canto, o nome da classe; os argumentos vêm
/// na dica. A imagem real só se vê ao executar.
class _ProjectMarker extends StatelessWidget {
  const _ProjectMarker({required this.cls, required this.code, required this.child});
  final String cls;
  final CompModel code;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final args = code.prop('WidgetCode') as String? ?? '';
    return Stack(children: [
      Positioned.fill(child: child),
      Positioned(
        left: 2,
        top: 2,
        child: Tooltip(
          message: args,
          child: Container(
            key: ValueKey('marcador-${code.name}'),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: const Color(0xE60B5CAD), borderRadius: BorderRadius.circular(4)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.widgets_outlined, size: 12, color: Colors.white),
              const SizedBox(width: 4),
              Text(cls, style: const TextStyle(fontSize: 11, color: Colors.white)),
            ]),
          ),
        ),
      ),
    ]);
  }
}

class _Chrome extends StatelessWidget {
  const _Chrome({required this.state, required this.model, required this.child});
  final DesignSurfaceState state;
  final CompModel model;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: state.ctl,
        child: child,
        builder: (context, child) {
          final doc = state.doc;
          state._boxes[model] = context;
          final inSel = doc.isSelected(model);
          final multi = doc.multi && inSel;
          final sel = inSel && !multi;
          final fixed = model.meta.fixed;
          final tool = state.ctl.paletteTool != null;
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => state._down(model, e),
            child: MouseRegion(
              cursor: tool
                  ? SystemMouseCursors.precise
                  : inSel && !fixed
                      ? SystemMouseCursors.move
                      : SystemMouseCursors.basic,
              child: Stack(clipBehavior: Clip.none, fit: StackFit.passthrough, children: [
                child!,
                if (model.meta.container && !inSel && !fixed)
                  const Positioned.fill(
                    child: IgnorePointer(child: CustomPaint(painter: _DashedBorder())),
                  ),
                // Vários selecionados: marcas cinzentas nos cantos (como no Delphi).
                if (multi)
                  for (final a in const [Alignment.topLeft, Alignment.topRight, Alignment.bottomLeft, Alignment.bottomRight])
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Align(
                          alignment: a,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: _kDesignMark,
                              border: Border.all(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                if (sel && fixed)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(color: _kDesignAccent.withValues(alpha: 0.85), width: 2),
                        ),
                      ),
                    ),
                  ),
                if (sel && !fixed) ...[
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(color: _kDesignAccent.withValues(alpha: 0.85)),
                        ),
                      ),
                    ),
                  ),
                  for (final a in _handleAligns)
                    Positioned.fill(
                      child: Align(
                        alignment: a,
                        child: Listener(
                          onPointerDown: (e) => state._handleDown(model, a, e),
                          child: MouseRegion(
                            cursor: _cursorFor(a),
                            child: Container(
                              width: 7,
                              height: 7,
                              // Pega branca com contorno: vê-se em qualquer fundo.
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: _kDesignAccent, width: 1.5),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ]),
            ),
          );
        },
      );
}

class _NonVisual extends StatelessWidget {
  const _NonVisual({required this.state, required this.model});
  final DesignSurfaceState state;
  final CompModel model;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: state.ctl,
        builder: (context, _) {
          final sel = state.doc.isSelected(model);
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => state._down(model, e),
            child: Tooltip(
              message: '${model.name}: ${model.type}',
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(IdeDims.radius),
                  border: Border.all(
                      color: sel ? _kDesignAccent : _kDesignMark, width: sel ? 2 : 1),
                  boxShadow: const [
                    BoxShadow(color: Color(0x26000000), blurRadius: 3, offset: Offset(0, 1)),
                  ],
                ),
                child: RadComponentIcon(model.type, size: IdeDims.iconLarge, color: _kDesignIcon),
              ),
            ),
          );
        },
      );
}

class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final pts = <Offset>[
      for (var x = 8.0; x < size.width; x += 8)
        for (var y = 8.0; y < size.height; y += 8) Offset(x, y),
    ];
    canvas.drawPoints(
      PointMode.points,
      pts,
      Paint()
        ..color = const Color(0x55000000)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => false;
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x66000000)
      ..strokeWidth = 1;
    void dash(Offset a, Offset b) {
      final len = (b - a).distance;
      final dir = (b - a) / len;
      for (var t = 0.0; t < len; t += 6) {
        canvas.drawLine(a + dir * t, a + dir * math.min(t + 3, len), paint);
      }
    }

    final r = Offset.zero & size;
    dash(r.topLeft, r.topRight);
    dash(r.topRight, r.bottomRight);
    dash(r.bottomRight, r.bottomLeft);
    dash(r.bottomLeft, r.topLeft);
  }

  @override
  bool shouldRepaint(_DashedBorder oldDelegate) => false;
}

class _GripPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _kDesignMark
      ..strokeWidth = 1;
    for (var i = 3.0; i <= size.width; i += 4) {
      canvas.drawLine(Offset(size.width, size.height - i),
          Offset(size.width - i, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_GripPainter oldDelegate) => false;
}
