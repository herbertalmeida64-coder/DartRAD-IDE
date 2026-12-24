// Editor de código: números de linha, realce, tabulação, indentação e
// Code Insight (sugestões ao escrever "componente." ou com Ctrl+Espaço).
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/insight.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// Dado o texto antes do cursor, o que sugerir (null = nada).
typedef InsightFn = Completion? Function(String before, bool explicit);

/// O tipo de uma sugestão ([Member.kind], em português nos dados) na língua do IDE, para a lista.
String kindLabel(String kind) => switch (kind) {
  'método' => tr('método'),
  'propriedade' => tr('propriedade'),
  'variável' => tr('variável'),
  'classe' => tr('classe'),
  'enumerado' => tr('enumerado'),
  'palavra' => tr('palavra'),
  'constante' => tr('constante'),
  'biblioteca' => tr('biblioteca'),
  'símbolo' => tr('símbolo'),
  'componente' => tr('componente'),
  'evento' => tr('evento'),
  'parâmetro' => tr('parâmetro'),
  'rotina' => tr('rotina'),
  _ => kind,
};

class CodeEditor extends StatefulWidget {
  const CodeEditor({
    super.key,
    required this.controller,
    this.focusNode,
    this.readOnly = false,
    this.insight,
    this.onDefinition,
    this.onRename,
    this.onQuickFix,
    this.onHover,
    this.serverComplete,
    this.onAcceptServer,
    this.signatureAt,
    this.onReferences,
    this.breakpoints = const {},
    this.stoppedLine,
    this.onToggleBreakpoint,
  });

  /// As linhas (a contar de 1) com ponto de paragem: um ponto vermelho na margem.
  final Set<int> breakpoints;

  /// A linha (a contar de 1) onde a depuração está parada: uma seta na margem.
  final int? stoppedLine;

  /// Um clique na margem marca ou desmarca o ponto de paragem da linha (a contar de 1); null sem
  /// depurador.
  final void Function(int line)? onToggleBreakpoint;

  /// As sugestões do servidor no offset (já com o prazo: nunca espera mais); null sem Code Insight.
  /// Juntam-se depois das do DartRAD, sem repetir.
  final Future<List<Member>> Function(int offset)? serverComplete;

  /// Depois de inserida uma sugestão do servidor (para os `import` de que ela precisa).
  final Future<void> Function(Member m)? onAcceptServer;

  /// A assinatura da chamada no offset (ao escrever `(` ou `,`); null sem Code Insight.
  final Future<String?> Function(int offset)? signatureAt;

  /// Encontrar as referências do que está no offset (Shift+F12); null sem Code Insight.
  final Future<void> Function(int offset)? onReferences;

  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool readOnly;
  final InsightFn? insight;

  /// Ir para a definição do que está no offset (Ctrl+F12 ou Ctrl+clique); null sem Code Insight.
  final Future<void> Function(int offset)? onDefinition;

  /// F2: mudar o nome do que está no offset (m5-ide-1-2-5); null sem Code Insight ou só leitura.
  final Future<void> Function(int offset)? onRename;

  /// Ctrl+.: as correções rápidas no offset (m5-ide-1-2-5); null sem Code Insight ou só leitura.
  final Future<void> Function(int offset)? onQuickFix;

  /// O texto do hover do que está no offset (o rato parado 500 ms); null sem Code Insight.
  final Future<String?> Function(int offset)? onHover;

  /// Quanto tempo o rato fica parado antes de se pedir o hover.
  static const hoverDelay = Duration(milliseconds: 500);

  static const fontSize = 13.0;
  static const lineHeight = 1.4;
  static const padding = 8.0;

  @override
  State<CodeEditor> createState() => CodeEditorState();
}

class CodeEditorState extends State<CodeEditor> {
  final _v = ScrollController();
  final _h = ScrollController();
  final _popupScroll = ScrollController();
  late double _charW;
  late double _lineH;
  int _lines = 1;
  int _longest = 0;
  late String _lastText;

  /// Linha do cursor (0 = primeira), só para o destaque visual; -1 = nenhuma.
  int _caretLine = -1;

  // Code Insight
  List<Member> _items = const [];
  int _sel = 0;
  String _prefix = '';
  bool _explicit = false;
  static const _rowH = 22.0;

  /// Sugestões visíveis (para os testes).
  List<Member> get suggestions => _items;

  /// Abre a lista no cursor, como o Ctrl+Espaço (para a captura do Code Insight, `--dialog code-insight`).
  void openSuggestions() {
    _explicit = true;
    _refresh();
  }

  static TextStyle get _style => TextStyle(
    fontFamily: IdeDims.monoFont,
    fontSize: CodeEditor.fontSize,
    height: CodeEditor.lineHeight,
  );
  static StrutStyle get _strut => StrutStyle(
    fontFamily: IdeDims.monoFont,
    fontSize: CodeEditor.fontSize,
    height: CodeEditor.lineHeight,
    forceStrutHeight: true,
  );

  @override
  void initState() {
    super.initState();
    final tp = TextPainter(
      text: TextSpan(text: 'MMMMMMMMMM', style: _style),
      textDirection: TextDirection.ltr,
    )..layout();
    _charW = tp.width / 10;
    // Altura real de cada linha (com o strut), igual à do TextField.
    final lp = TextPainter(
      text: TextSpan(text: List.filled(200, '0').join('\n'), style: _style),
      strutStyle: _strut,
      textDirection: TextDirection.ltr,
    )..layout();
    _lineH = lp.height / 200;
    _lastText = widget.controller.text;
    widget.controller.addListener(_changed);
    _measure();
  }

  @override
  void didUpdateWidget(CodeEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
      _lastText = widget.controller.text;
      _items = const [];
      _measure();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _hoverTimer?.cancel();
    _v.dispose();
    _h.dispose();
    _popupScroll.dispose();
    super.dispose();
  }

  void _changed() {
    _measure();
    if ((widget.insight == null && widget.serverComplete == null) || widget.readOnly) return;
    final c = widget.controller;
    final t = c.text;
    final off = c.selection.baseOffset;
    final typedOne = t.length == _lastText.length + 1 && c.selection.isCollapsed && off > 0;
    final typedDot = typedOne && t[off - 1] == '.';
    // Com o servidor: um nome com 2 letras ou mais também pede sugestões (as de qualquer pacote).
    final typedName =
        typedOne &&
        widget.serverComplete != null &&
        _items.isEmpty &&
        identifierPrefix(t.substring(0, off)).length >= 2;
    final textChanged = t != _lastText;
    _lastText = t;
    if (typedOne) _signature(t[off - 1], off);
    if (typedDot || typedName) {
      _explicit = false;
      _refresh();
    } else if (_items.isNotEmpty) {
      // Mexer só no cursor fecha a lista; escrever filtra-a.
      textChanged ? _refresh() : _close();
    }
  }

  void _measure() {
    final c = widget.controller;
    final lines = c.text.split('\n');
    final longest = lines.fold<int>(0, (m, l) => math.max(m, l.length));
    final sel = c.selection;
    final caretLine = sel.isValid && sel.isCollapsed
        ? '\n'.allMatches(c.text.substring(0, sel.baseOffset.clamp(0, c.text.length))).length
        : -1;
    if (lines.length != _lines || longest != _longest || caretLine != _caretLine) {
      _lines = lines.length;
      _longest = longest;
      _caretLine = caretLine;
      if (mounted) setState(() {});
    }
  }

  /// O número do último pedido ao servidor: as respostas atrasadas (já se escreveu outra coisa)
  /// deitam-se fora.
  int _ask = 0;

  void _refresh() {
    final c = widget.controller;
    final off = c.selection.baseOffset;
    if (off < 0 || (widget.insight == null && widget.serverComplete == null)) return _close();
    final before = c.text.substring(0, off);
    final r = widget.insight?.call(before, _explicit);
    final local = r?.items ?? const <Member>[];
    final prefix = r?.prefix ?? identifierPrefix(before);
    if (r == null) {
      _close();
    } else {
      setState(() {
        _items = r.items;
        _prefix = r.prefix;
        _sel = 0;
      });
      _scrollToSel();
    }
    _askServer(off, local, prefix);
  }

  /// Pede as sugestões do servidor e junta-as às do DartRAD quando chegarem (se ainda servirem).
  /// A escrita nunca espera: o pedido tem prazo e, passado ele, ficam só as do DartRAD.
  void _askServer(int off, List<Member> local, String prefix) {
    final fn = widget.serverComplete;
    if (fn == null) return;
    final c = widget.controller;
    final ask = ++_ask;
    final text = c.text;
    unawaited(
      fn(off).then((server) {
        if (!mounted || ask != _ask || c.text != text || c.selection.baseOffset != off) return;
        final merged = mergeSuggestions(local, server, prefix);
        if (merged.length == _items.length) return;
        setState(() {
          _items = merged;
          _prefix = prefix;
          if (_sel >= merged.length) _sel = 0;
        });
      }),
    );
  }

  void _close() {
    if (_items.isEmpty) return;
    setState(() => _items = const []);
  }

  void _scrollToSel() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_popupScroll.hasClients) return;
      final top = _sel * _rowH;
      final view = _popupScroll.position.viewportDimension;
      if (top < _popupScroll.offset) {
        _popupScroll.jumpTo(top);
      } else if (top + _rowH > _popupScroll.offset + view) {
        _popupScroll.jumpTo(top + _rowH - view);
      }
    });
  }

  void _accept([int? index]) {
    if (_items.isEmpty) return;
    final m = _items[index ?? _sel];
    final c = widget.controller;
    final off = c.selection.baseOffset;
    final start = math.max(0, off - _prefix.length);
    final ins = m.insert;
    final t = c.text.replaceRange(start, off, ins);
    _items = const [];
    _ask++; // uma resposta do servidor que ainda venha já não abre a lista
    c.value = TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: start + ins.length),
    );
    setState(() {});
    widget.focusNode?.requestFocus();
    if (m.fromServer && widget.onAcceptServer != null) unawaited(widget.onAcceptServer!(m));
  }

  void _insert(String s) {
    final c = widget.controller;
    final sel = c.selection;
    if (!sel.isValid) return;
    final t = c.text.replaceRange(sel.start, sel.end, s);
    c.value = TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: sel.start + s.length),
    );
  }

  // ---- Definição e hover (Code Insight pelo servidor de linguagem)

  Timer? _hoverTimer;
  String? _hoverText;
  Offset _hoverAt = Offset.zero;

  /// O offset do texto no ponto [local] da área do texto (letra de largura fixa: linha e coluna
  /// pela grelha). Null fora do texto.
  int? offsetAt(Offset local) {
    final t = widget.controller.text;
    final line = ((local.dy - CodeEditor.padding + (_v.hasClients ? _v.offset : 0)) / _lineH).floor();
    if (line < 0) return null;
    final lines = t.split('\n');
    if (line >= lines.length) return null;
    final col = ((local.dx - CodeEditor.padding) / _charW).floor();
    if (col < 0 || col >= lines[line].length) return null;
    var off = 0;
    for (var i = 0; i < line; i++) {
      off += lines[i].length + 1;
    }
    return off + col;
  }

  /// A ajuda de assinatura: ao escrever `(` ou `,` pede-se a assinatura e mostra-se por baixo do
  /// cursor (na caixa do hover); `)` fecha-a.
  void _signature(String typed, int off) {
    final fn = widget.signatureAt;
    if (fn == null) return;
    if (typed == ')') return _hideHover();
    if (typed != '(' && typed != ',') return;
    final text = widget.controller.text;
    unawaited(
      fn(off).then((sig) {
        if (!mounted || sig == null || widget.controller.text != text) return;
        final caret = _caretPos();
        setState(() {
          _hoverText = sig;
          _hoverAt = Offset(caret.dx + (_h.hasClients ? _h.offset : 0), caret.dy - _lineH);
        });
      }),
    );
  }

  void _hideHover() {
    _hoverTimer?.cancel();
    if (_hoverText != null) setState(() => _hoverText = null);
  }

  void _onMouseMove(PointerHoverEvent e) {
    final fn = widget.onHover;
    if (fn == null) return;
    _hideHover();
    final pos = e.localPosition;
    _hoverTimer = Timer(CodeEditor.hoverDelay, () async {
      final off = offsetAt(pos);
      if (off == null) return;
      final text = await fn(off);
      if (!mounted || text == null) return;
      setState(() {
        _hoverText = text;
        _hoverAt = pos;
      });
    });
  }

  void _onPointerDown(PointerDownEvent e) {
    final fn = widget.onDefinition;
    _hideHover();
    if (fn == null || !HardwareKeyboard.instance.isControlPressed) return;
    final off = offsetAt(e.localPosition);
    if (off != null) unawaited(fn(off));
  }

  /// O texto com o Ctrl+clique e o hover (só com Code Insight; sem ele, o TextField como sempre).
  Widget _withPointer(Widget field) {
    if (widget.onDefinition == null && widget.onHover == null) return field;
    return Listener(
      onPointerDown: _onPointerDown,
      child: MouseRegion(onHover: _onMouseMove, onExit: (_) => _hideHover(), child: field),
    );
  }

  Widget _hoverBox(double maxW) {
    final c = IdeColors.of(context);
    return IgnorePointer(
      child: Material(
        key: const ValueKey('code-hover'),
        elevation: 6,
        shadowColor: c.shadow,
        color: c.raised,
        borderRadius: BorderRadius.circular(IdeDims.radius),
        child: Container(
          constraints: BoxConstraints(maxWidth: math.min(560, maxW)),
          padding: const EdgeInsets.all(IdeDims.gap8),
          decoration: BoxDecoration(
            border: Border.all(color: c.borderStrong),
            borderRadius: BorderRadius.circular(IdeDims.radius),
          ),
          child: Text(
            _hoverText ?? '',
            style: TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.font, color: c.text),
          ),
        ),
      ),
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is KeyDownEvent &&
        e.logicalKey == LogicalKeyboardKey.f12 &&
        HardwareKeyboard.instance.isShiftPressed &&
        widget.onReferences != null) {
      final off = widget.controller.selection.baseOffset;
      if (off >= 0) unawaited(widget.onReferences!(off));
      return KeyEventResult.handled;
    }
    // Ctrl+.: as correções rápidas no cursor.
    if (e is KeyDownEvent &&
        e.logicalKey == LogicalKeyboardKey.period &&
        HardwareKeyboard.instance.isControlPressed &&
        !widget.readOnly &&
        widget.onQuickFix != null) {
      final off = widget.controller.selection.baseOffset;
      if (off >= 0) unawaited(widget.onQuickFix!(off));
      return KeyEventResult.handled;
    }
    // F2 (sem teclas de modo): mudar o nome do símbolo no cursor.
    if (e is KeyDownEvent &&
        e.logicalKey == LogicalKeyboardKey.f2 &&
        !HardwareKeyboard.instance.isControlPressed &&
        !HardwareKeyboard.instance.isShiftPressed &&
        !HardwareKeyboard.instance.isAltPressed &&
        !widget.readOnly &&
        widget.onRename != null) {
      final off = widget.controller.selection.baseOffset;
      if (off >= 0) unawaited(widget.onRename!(off));
      return KeyEventResult.handled;
    }
    // Ctrl+F12: ir para a definição (o F12 sozinho alterna o desenho e o código, como no Delphi).
    if (e is KeyDownEvent &&
        e.logicalKey == LogicalKeyboardKey.f12 &&
        HardwareKeyboard.instance.isControlPressed &&
        widget.onDefinition != null) {
      final off = widget.controller.selection.baseOffset;
      if (off >= 0) unawaited(widget.onDefinition!(off));
      return KeyEventResult.handled;
    }
    if (widget.readOnly) return KeyEventResult.ignored;
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    // Esc fecha a caixa do hover ou da assinatura (escrever não a fecha: a assinatura fica à vista
    // enquanto se escrevem os argumentos, até ao `)`).
    if (e.logicalKey == LogicalKeyboardKey.escape && _hoverText != null) _hideHover();
    final k = e.logicalKey;
    final kb = HardwareKeyboard.instance;

    if (kb.isControlPressed && k == LogicalKeyboardKey.space && widget.insight != null) {
      _explicit = true;
      _refresh();
      return KeyEventResult.handled;
    }
    if (_items.isNotEmpty) {
      if (k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.arrowUp) {
        setState(() {
          final n = _items.length;
          _sel = (_sel + (k == LogicalKeyboardKey.arrowDown ? 1 : n - 1)) % n;
        });
        _scrollToSel();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter || k == LogicalKeyboardKey.tab) {
        _accept();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.escape) {
        _close();
        return KeyEventResult.handled;
      }
    }

    if (k == LogicalKeyboardKey.tab && !kb.isShiftPressed && !kb.isControlPressed) {
      _insert('  ');
      return KeyEventResult.handled;
    }
    if ((k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) &&
        !kb.isControlPressed) {
      final c = widget.controller;
      final sel = c.selection;
      if (!sel.isValid) return KeyEventResult.ignored;
      final text = c.text;
      final start = sel.start;
      final lineStart = start == 0 ? 0 : text.lastIndexOf('\n', start - 1) + 1;
      final line = text.substring(lineStart, start);
      var indent = RegExp(r'^[ \t]*').stringMatch(line) ?? '';
      final trimmed = line.trimRight();
      if (trimmed.endsWith('{') || trimmed.endsWith('(') || trimmed.endsWith('[')) {
        indent += '  ';
      }
      _insert('\n$indent');
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  static Color _kindColor(IdeColors c, String kind) => switch (kind) {
        'propriedade' => c.dark ? const Color(0xFF4EC9B0) : const Color(0xFF00707A),
        'método' || 'rotina' => c.dark ? const Color(0xFFD7A6F0) : const Color(0xFF8B0057),
        'evento' => c.warning,
        'componente' => c.accent,
        _ => c.textMuted,
      };

  Widget _popup(double maxW) {
    final c = IdeColors.of(context);
    return Material(
      elevation: 8,
      shadowColor: c.shadow,
      color: c.raised,
      borderRadius: BorderRadius.circular(IdeDims.radius),
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: math.min(380, maxW),
        constraints: BoxConstraints(maxHeight: math.min(_items.length, 9) * _rowH + 2),
        decoration: BoxDecoration(
          border: Border.all(color: c.borderStrong),
          borderRadius: BorderRadius.circular(IdeDims.radius),
        ),
        child: ListView.builder(
          controller: _popupScroll,
          itemCount: _items.length,
          itemExtent: _rowH,
          itemBuilder: (context, i) {
            final m = _items[i];
            final sel = i == _sel;
            return GestureDetector(
              onTap: () => _accept(i),
              child: Container(
                color: sel ? c.selection : null,
                padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8),
                child: Row(children: [
                  SizedBox(
                    width: 74,
                    child: Text(kindLabel(m.kind),
                        style: TextStyle(fontSize: IdeDims.fontSmall, color: _kindColor(c, m.kind))),
                  ),
                  Expanded(
                    child: Text(m.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontFamily: IdeDims.monoFont,
                            fontSize: IdeDims.fontLarge,
                            fontWeight: FontWeight.w600,
                            color: c.text)),
                  ),
                  const SizedBox(width: IdeDims.gap8),
                  Text(m.type,
                      style: TextStyle(
                          fontFamily: IdeDims.monoFont, fontSize: IdeDims.font, color: c.textMuted)),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }

  Offset _caretPos() {
    final c = widget.controller;
    final off = c.selection.baseOffset.clamp(0, c.text.length);
    final before = c.text.substring(0, off);
    final line = '\n'.allMatches(before).length;
    final col = off - (before.lastIndexOf('\n') + 1);
    final x = CodeEditor.padding + col * _charW - (_h.hasClients ? _h.offset : 0);
    final y = CodeEditor.padding + (line + 1) * _lineH - (_v.hasClients ? _v.offset : 0);
    return Offset(x, y);
  }

  @override
  Widget build(BuildContext context) {
    final lineH = _lineH;
    final c = IdeColors.of(context);
    final style = _style.copyWith(color: c.text);
    final gutterW = 18 + _charW * math.max(3, '$_lines'.length);
    return LayoutBuilder(builder: (context, cons) {
      final textW = math.max(cons.maxWidth - gutterW,
          _longest * _charW + CodeEditor.padding * 2 + 40);
      final areaW = cons.maxWidth - gutterW - 1;
      final caret = _items.isEmpty ? Offset.zero : _caretPos();
      final showLine = !widget.readOnly && _caretLine >= 0;
      return Container(
        color: widget.readOnly ? c.readOnlyBg : c.surface,
        child: Row(children: [
          Container(
            width: gutterW,
            color: c.surfaceAlt,
            child: GestureDetector(
              key: const ValueKey('code-gutter'),
              behavior: HitTestBehavior.opaque,
              onTapDown: widget.onToggleBreakpoint == null
                  ? null
                  : (d) {
                      final line =
                          ((d.localPosition.dy - CodeEditor.padding + (_v.hasClients ? _v.offset : 0)) / lineH).floor() + 1;
                      if (line >= 1 && line <= _lines) widget.onToggleBreakpoint!(line);
                    },
              child: ClipRect(
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _Gutter(_v, _lines, lineH, style, _strut,
                      color: c.textMuted.withValues(alpha: 0.75),
                      currentColor: c.text,
                      current: showLine ? _caretLine : -1,
                      breakpoints: widget.breakpoints,
                      stopped: widget.stoppedLine,
                      pointColor: c.error,
                      stopColor: c.warning),
                ),
              ),
            ),
          ),
          Container(width: 1, color: c.line),
          Expanded(
            child: Stack(children: [
              // Faixa suave na linha do cursor (por baixo do texto).
              if (showLine)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ClipRect(
                      child: CustomPaint(painter: _LineBand(_v, _caretLine, lineH, c.surfaceAlt)),
                    ),
                  ),
                ),
              Scrollbar(
                controller: _v,
                thumbVisibility: true,
                notificationPredicate: (n) => n.metrics.axis == Axis.vertical,
                child: Scrollbar(
                  controller: _h,
                  thumbVisibility: true,
                  notificationPredicate: (n) =>
                      n.metrics.axis == Axis.horizontal && n.depth == 0,
                  child: SingleChildScrollView(
                    controller: _h,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: textW,
                      height: cons.maxHeight,
                      child: Focus(
                        onKeyEvent: _onKey,
                        skipTraversal: true,
                        child: _withPointer(TextField(
                          controller: widget.controller,
                          focusNode: widget.focusNode,
                          scrollController: _v,
                          readOnly: widget.readOnly,
                          maxLines: null,
                          expands: true,
                          keyboardType: TextInputType.multiline,
                          textAlignVertical: TextAlignVertical.top,
                          style: style,
                          strutStyle: _strut,
                          cursorColor: c.text,
                          cursorWidth: 1.5,
                          autocorrect: false,
                          enableSuggestions: false,
                          smartQuotesType: SmartQuotesType.disabled,
                          smartDashesType: SmartDashesType.disabled,
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isCollapsed: true,
                            contentPadding: EdgeInsets.all(CodeEditor.padding),
                          ),
                        )),
                      ),
                    ),
                  ),
                ),
              ),
              if (_hoverText != null)
                      Positioned(
                        left: (_hoverAt.dx - (_h.hasClients ? _h.offset : 0)).clamp(0, math.max(0, areaW - 200)),
                        top: _hoverAt.dy + _lineH,
                        child: _hoverBox(areaW),
                      ),
                    if (_items.isNotEmpty)
                Positioned(
                  left: caret.dx.clamp(0, math.max(0, areaW - 384)),
                  top: caret.dy + 2 > cons.maxHeight - 120
                      ? math.max(0, caret.dy - _lineH - math.min(_items.length, 9) * _rowH - 6)
                      : caret.dy + 2,
                  child: _popup(areaW),
                ),
            ]),
          ),
        ]),
      );
    });
  }
}

class _Gutter extends CustomPainter {
  _Gutter(this.scroll, this.lines, this.lineH, this.style, this.strut,
      {required this.color,
      required this.currentColor,
      required this.current,
      this.breakpoints = const {},
      this.stopped,
      this.pointColor = const Color(0xFFE51400),
      this.stopColor = const Color(0xFFBF8803)})
      : super(repaint: scroll);

  /// Linhas (a contar de 1) com ponto de paragem e a linha onde a depuração parou.
  final Set<int> breakpoints;
  final int? stopped;
  final Color pointColor;
  final Color stopColor;
  final ScrollController scroll;
  final int lines;
  final double lineH;
  final TextStyle style;
  final StrutStyle strut;
  final Color color;
  final Color currentColor;

  /// Linha do cursor (número em destaque); -1 = nenhuma.
  final int current;

  @override
  void paint(Canvas canvas, Size size) {
    final off = scroll.hasClients ? scroll.offset : 0.0;
    final first = math.max(0, ((off - CodeEditor.padding) / lineH).floor());
    final last = math.min(lines, first + (size.height / lineH).ceil() + 2);
    final st = style.copyWith(color: color);
    final cur = style.copyWith(color: currentColor);
    for (var i = first; i < last; i++) {
      final tp = TextPainter(
        text: TextSpan(text: '${i + 1}', style: i == current ? cur : st),
        strutStyle: strut,
        textDirection: TextDirection.ltr,
      )..layout();
      final y = CodeEditor.padding + i * lineH - off;
      tp.paint(canvas, Offset(size.width - tp.width - 8, y));
      final mid = y + lineH / 2;
      if (breakpoints.contains(i + 1)) {
        canvas.drawCircle(Offset(7, mid), 4.5, Paint()..color = pointColor);
      }
      if (stopped == i + 1) {
        final path = Path()
          ..moveTo(2, mid - 5)
          ..lineTo(11, mid)
          ..lineTo(2, mid + 5)
          ..close();
        canvas.drawPath(path, Paint()..color = stopColor);
      }
    }
  }

  @override
  bool shouldRepaint(_Gutter old) =>
      old.lines != lines ||
      old.current != current ||
      old.color != color ||
      old.currentColor != currentColor ||
      !setEquals(old.breakpoints, breakpoints) ||
      old.stopped != stopped;
}

/// Faixa de fundo na linha do cursor.
class _LineBand extends CustomPainter {
  _LineBand(this.scroll, this.line, this.lineH, this.color) : super(repaint: scroll);
  final ScrollController scroll;
  final int line;
  final double lineH;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final off = scroll.hasClients ? scroll.offset : 0.0;
    final y = CodeEditor.padding + line * lineH - off;
    canvas.drawRect(Rect.fromLTWH(0, y, size.width, lineH), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LineBand old) => old.line != line || old.color != color || old.lineH != lineH;
}
