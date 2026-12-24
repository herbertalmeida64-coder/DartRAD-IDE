// Copyright (c) 2026 VBC SoftSuite. Licensed under the MIT License (see LICENSE). DartRAD Runtime.
// SPDX-License-Identifier: MIT
// Licença MIT, também nas aplicações feitas com o DartRAD IDE (antes DartRAD Studio); ver LICENSE-RUNTIME.txt.
// =============================================================================
// Unidade opcional do DartRAD: ENTRADAS (TRadioButton, TNumberBox, TSearchBox, TRichEdit, TBlocksEditor, TSecretEdit).
// Só entra nos projetos que usam um destes componentes: ao gravar, o DartRAD copia
// este ficheiro para lib/rad/. Não precisa de nenhum pacote.
// =============================================================================
import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart' show CupertinoSearchTextField;
import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:flutter/material.dart';

import 'dartrad.dart';

// ---------------------------------------------------------------------------
// TRadioButton
// ---------------------------------------------------------------------------

/// Um botão de opção. Os botões do mesmo formulário com o mesmo [groupName] são exclusivos (marcar um
/// desmarca os outros); sem GroupName o grupo é o pai (como na VCL). O [onChange] corre em cada botão que
/// muda (o que ficou marcado e o que se desmarcou); o [onClick], a cada toque.
class TRadioButton extends TControl with TAutoHeight {
  @override
  String get className => 'TRadioButton';

  @override
  bool get usesOptionWidth => usesM3Metrics && getProp<num?>('width', null) == null && caption.isEmpty;

  @override
  double get width => usesOptionWidth ? kMinInteractiveDimension : super.width;

  // A opção inteira recebe o toque, mesmo quando o círculo mede só 24.
  @override
  double get height => usesM3Metrics ? getProp<num>('height', kMinInteractiveDimension).toDouble() : super.height;

  String get caption => translated(getProp('caption', ''));
  set caption(String v) => putProp('caption', v);

  bool get checked => getProp('checked', false);
  set checked(bool v) {
    if (v == checked) return;
    putProp('checked', v);
    if (v) {
      for (final o in _group()) {
        if (!identical(o, this) && o.checked) o._uncheck();
      }
    }
    onChange?.call(this);
  }

  /// O nome do grupo: os botões do formulário com o mesmo nome são exclusivos. Vazio = os irmãos (o pai).
  String get groupName => getProp('groupName', '');
  set groupName(String v) => putProp('groupName', v);

  TNotifyEvent? onChange;

  void _uncheck() {
    putProp('checked', false);
    onChange?.call(this);
  }

  /// Os botões do mesmo grupo (este incluído), pela ordem da árvore.
  List<TRadioButton> _group() {
    final name = groupName.trim().toLowerCase();
    if (name.isEmpty) {
      final p = parent;
      if (p is! TContainer) return [this];
      return [
        for (final c in p.components)
          if (c is TRadioButton && c.groupName.trim().isEmpty) c,
      ];
    }
    TComponent root = this;
    while (root.parent != null) {
      root = root.parent!;
    }
    if (root is! TContainer) return [this];
    return [
      for (final c in root.allComponents)
        if (c is TRadioButton && c.groupName.trim().toLowerCase() == name) c,
    ];
  }

  /// Dois marcados (um .rform escrito à mão, ou o designer): fica o último da árvore.
  @override
  void loaded() {
    super.loaded();
    if (!checked) return;
    for (final o in _group()) {
      if (!identical(o, this) && o.checked) o._uncheck();
    }
  }

  void _choose() {
    if (!enabled) return;
    if (!checked) checked = true;
    click();
  }

  /// Só o último marcado do grupo se mostra marcado (para dois marcados vindos do .rform).
  bool get _shownChecked {
    if (!checked) return false;
    final g = _group();
    final i = g.indexWhere((o) => identical(o, this));
    for (var k = i + 1; k < g.length; k++) {
      if (g[k].checked) return false;
    }
    return true;
  }

  @override
  Widget createWidget(BuildContext context) {
    final on = _shownChecked;
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: on,
      enabled: enabled,
      label: caption,
      onTap: enabled ? _choose : null,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _choose,
          child: Container(
            color: color,
            child: LayoutBuilder(
              builder: (context, cons) {
                if (usesOptionWidth) {
                  return RadioGroup<String>(
                    groupValue: on ? 'on' : null,
                    onChanged: (_) => _choose(),
                    child: Radio<String>(value: 'on', enabled: enabled),
                  );
                }
                final wrap = !cons.hasBoundedHeight;
                return ConstrainedBox(
                  constraints: BoxConstraints(minHeight: wrap ? 48 : 0),
                  child: Row(
                    children: [
                      RadioGroup<String>(
                        groupValue: on ? 'on' : null,
                        onChanged: (_) => _choose(),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: Radio<String>(value: 'on', visualDensity: VisualDensity.compact),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          caption,
                          style: textStyle,
                          maxLines: wrap ? null : 1,
                          overflow: wrap ? null : TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// TNumberBox
// ---------------------------------------------------------------------------

/// Como o TNumberBox lê e mostra o número.
enum TNumberMode { nbmInteger, nbmFloat, nbmCurrency }

/// O número que [text] escreve (a vírgula e o ponto servem de separador decimal), ou null se não é um número
/// simples: vazio, só «-», com letras, com notação científica, NaN ou infinito, ou com dois separadores.
double? radParseNumberText(String text) {
  final t = text.trim();
  if (t.length > 40) return null; // um número escrito não é maior, e a expressão fica barata
  if (!RegExp(r'^-?(?:\d+(?:[.,]\d*)?|[.,]\d+)$').hasMatch(t)) return null;
  final v = double.tryParse(t.replaceAll(',', '.'));
  return v != null && v.isFinite ? v : null;
}

/// Uma caixa de número: um campo que só aceita números, com os botões «−» e «+». O [value] fica sempre entre
/// [minValue] e [maxValue]; escrever um valor fora fica preso ao limite e mostra o erro até se corrigir.
/// Escrever mexe no valor (e dispara o [onChange]); vazio mantém o último valor.
class TNumberBox extends TControl with TFieldInfo {
  TNumberBox() {
    _edit.onChange = (_) => _typed();
    _edit.onSubmit = (_) => _reformat(); // ao Enter, o texto passa à forma certa
  }

  /// O texto volta à forma do valor (ao Enter e ao perder o foco), e o erro de limites desaparece.
  void _reformat() {
    _lastFormatted = null;
    _outOfRange = false;
    changed();
  }

  /// O designer e o .rform escrevem a chave direta: depois de cada uma, o valor volta a caber nos limites e o
  /// texto do campo acompanha.
  @override
  void setProperty(String prop, Object? value) {
    super.setProperty(prop, value);
    if (const {'value', 'minValue', 'maxValue', 'mode', 'decimal'}.contains(prop)) {
      final n = _normalize(this.value);
      if (n != null && n != this.value) putProp('value', n);
      _lastFormatted = null;
      _outOfRange = false;
    }
  }

  @override
  String get className => 'TNumberBox';

  final TEdit _edit = TEdit();
  String? _lastFormatted;
  bool _outOfRange = false;

  double get value => getNum('value', 0);
  set value(num v) {
    final n = _normalize(v.toDouble());
    if (n == null) return;
    _outOfRange = false;
    _lastFormatted = null;
    putProp('value', n);
  }

  double get minValue => getNum('minValue', -1e9);
  set minValue(num v) {
    if (!v.isFinite) return;
    putProp('minValue', v.toDouble());
    _reclamp();
  }

  double get maxValue => getNum('maxValue', 1e9);
  set maxValue(num v) {
    if (!v.isFinite) return;
    putProp('maxValue', v.toDouble());
    _reclamp();
  }

  void _reclamp() {
    final n = _normalize(value);
    if (n != null && n != value) putProp('value', n);
    _lastFormatted = null;
    _outOfRange = false;
  }

  TNumberMode get mode => getProp('mode', TNumberMode.nbmFloat);
  set mode(TNumberMode v) {
    putProp('mode', v);
    _lastFormatted = null;
  }

  /// As casas decimais (0 a 10) do modo decimal e do modo moeda.
  int get decimal => getInt('decimal', 2).clamp(0, 10);
  set decimal(int v) {
    putProp('decimal', v.clamp(0, 10));
    _lastFormatted = null;
  }

  /// Quanto os botões «−» e «+» mudam o valor (um valor inválido vale 1).
  double get increment {
    final i = getNum('increment', 1);
    return i.isFinite && i > 0 ? i : 1;
  }

  set increment(num v) => putProp('increment', v.toDouble());

  bool get showButtons => getProp('showButtons', true);
  set showButtons(bool v) => putProp('showButtons', v);
  String get prefix => translated(getProp('prefix', ''));
  set prefix(String v) => putProp('prefix', v);
  String get suffix => translated(getProp('suffix', ''));
  set suffix(String v) => putProp('suffix', v);
  String get textHint => translated(getProp('textHint', ''));
  set textHint(String v) => putProp('textHint', v);

  TNotifyEvent? onChange;

  int get _decimals => mode == TNumberMode.nbmInteger ? 0 : decimal;

  /// [v] prendido aos limites e arredondado às casas; null se não é finito.
  double? _normalize(double v) {
    if (!v.isFinite) return null;
    final lo = minValue <= maxValue ? minValue : maxValue;
    final hi = minValue <= maxValue ? maxValue : minValue;
    final r = double.parse(v.clamp(lo, hi).toStringAsFixed(_decimals));
    return r == 0 ? 0.0 : r; // sem o -0
  }

  String get _separator {
    final l = Application.locale?.languageCode.toLowerCase();
    return const {'pt', 'es', 'fr', 'de', 'it', 'nl', 'ru', 'pl', 'tr'}.contains(l) ? ',' : '.';
  }

  /// O número como se mostra: as casas do modo (no decimal sem os zeros do fim).
  String _format(double v) {
    var s = v.toStringAsFixed(_decimals);
    if (mode == TNumberMode.nbmFloat && s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return s.replaceAll('.', _separator);
  }

  /// No modo inteiro, o passo nunca é menor que 1 (um 0,5 não ficava preso).
  double get _stepSize => mode == TNumberMode.nbmInteger && increment < 1 ? 1 : increment;

  void stepUp() => _step(_stepSize);
  void stepDown() => _step(-_stepSize);

  void _step(double by) {
    final n = _normalize(value + by);
    if (n == null) return;
    value = n;
    onChange?.call(this);
  }

  /// O texto que o utilizador escreveu: só entram dígitos, o sinal à frente e um separador (sem ele no modo
  /// inteiro, e com as casas do modo no máximo).
  String _clean(String t) {
    // Colar «1.234,56»: com os dois separadores, o primeiro é o dos milhares e sai.
    final dot = t.indexOf('.'), comma = t.indexOf(',');
    if (dot >= 0 && comma >= 0) t = t.replaceAll(dot < comma ? '.' : ',', '');
    final b = StringBuffer();
    var sep = false;
    var frac = 0;
    for (final r in t.runes) {
      final ch = String.fromCharCode(r);
      if (ch == '-') {
        if (b.isEmpty) b.write(ch);
      } else if (ch == '.' || ch == ',') {
        if (mode != TNumberMode.nbmInteger && !sep && _decimals > 0) {
          sep = true;
          b.write(ch);
        }
      } else if (r >= 0x30 && r <= 0x39) {
        if (sep && ++frac > _decimals) continue;
        if (b.length < 24) b.write(ch);
      }
    }
    return b.toString();
  }

  void _typed() {
    var t = _edit.text;
    final cleaned = _clean(t);
    if (cleaned != t) {
      _edit.controller.value = TextEditingValue(text: cleaned, selection: TextSelection.collapsed(offset: cleaned.length));
      t = cleaned;
    }
    _lastFormatted = t;
    final v = radParseNumberText(t);
    if (v == null) {
      _outOfRange = false;
      changed();
      return;
    }
    final lo = minValue <= maxValue ? minValue : maxValue;
    final hi = minValue <= maxValue ? maxValue : minValue;
    final c = v.clamp(lo, hi);
    _outOfRange = c != v;
    putProp('value', c);
    onChange?.call(this);
  }

  String get _rangeMessage {
    final en = Application.locale?.languageCode.toLowerCase() == 'en';
    return en ? 'Between ${_format(minValue)} and ${_format(maxValue)}' : 'Entre ${_format(minValue)} e ${_format(maxValue)}';
  }

  @override
  void destroying() {
    _edit.destroying();
    super.destroying();
  }

  @override
  Widget createWidget(BuildContext context) {
    if (_lastFormatted == null) {
      _lastFormatted = _format(value);
      _edit.text = _lastFormatted!;
    }
    _edit
      ..textHint = textHint
      ..helperText = helperText
      ..errorText = errorText.isNotEmpty ? errorText : (_outOfRange ? _rangeMessage : '')
      ..enabled = enabled
      ..keyboardType = mode == TNumberMode.nbmInteger ? TKeyboardType.ktNumber : TKeyboardType.ktDecimal
      ..fontSize = fontSize
      ..fontColor = fontColor
      ..fontBold = fontBold
      ..fontItalic = fontItalic
      ..fontName = fontName
      ..fontWeight = fontWeight
      ..color = null;
    final fixed = textStyle.copyWith(color: fontColor);
    Widget fixedText(String s) =>
        Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(s, style: fixed));
    Widget step(IconData icon, VoidCallback f) => IconButton(
      icon: Icon(icon, size: 18),
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
      onPressed: enabled && RadDesign.maybeOf(context) == null ? f : null,
    );
    return Container(
      color: color,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (prefix.isNotEmpty) fixedText(prefix),
          Expanded(
            child: Focus(
              canRequestFocus: false,
              skipTraversal: true,
              onFocusChange: (f) {
                if (!f) _reformat();
              },
              child: _edit.createWidget(context),
            ),
          ),
          if (suffix.isNotEmpty) fixedText(suffix),
          if (showButtons) ...[step(Icons.remove, stepDown), step(Icons.add, stepUp)],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// TSearchBox
// ---------------------------------------------------------------------------

enum TSearchStyle { ssMaterial, ssCupertino }

String _foldSearch(String s) {
  const from = 'àáâãäåèéêëìíîïòóôõöùúûüýÿçñ';
  const to = 'aaaaaaeeeeiiiiooooouuuuyycn';
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    b.write(i >= 0 ? to[i] : ch);
  }
  return b.toString();
}

/// Uma caixa de pesquisa: lupa, texto de ajuda e «×» para limpar. O [onChange] corre a cada tecla; o
/// [onSearch] (com o texto em [searchText]) só depois do [searchDelay] sem teclas, ou logo ao Enter, ao
/// escolher uma sugestão ou ao limpar. Com [filterDataSet] a pesquisa filtra os registos desse conjunto
/// (nos [filterFields], ou em todos os campos). Com [suggestions] mostra as que contêm o texto.
class TSearchBox extends TControl {
  TSearchBox() {
    _edit
      ..prefixIcon = Icons.search
      ..onChange = ((_) => _changedByUser())
      ..onSubmit = ((_) => _searchNow());
  }

  @override
  String get className => 'TSearchBox';

  final TEdit _edit = TEdit();
  Timer? _timer;

  String get text => _edit.text;
  set text(String v) {
    _edit.text = v;
    changed();
  }

  @override
  void setProperty(String prop, Object? value) {
    if (prop == 'text') {
      text = value as String? ?? '';
      return;
    }
    super.setProperty(prop, value);
  }

  /// O texto da última pesquisa (o que o [onSearch] recebeu).
  String searchText = '';

  String get textHint => translated(getProp('textHint', 'Pesquisar'));
  set textHint(String v) => putProp('textHint', v);

  /// Os milissegundos de espera depois da última tecla (0 a 60000; 0 = a cada tecla).
  int get searchDelay => getInt('searchDelay', 300).clamp(0, 60000);
  set searchDelay(int v) => putProp('searchDelay', v.clamp(0, 60000));

  bool get showClear => getProp('showClear', true);
  set showClear(bool v) => putProp('showClear', v);

  TStrings get suggestions => getStrings('suggestions');
  TSearchStyle get style => getProp('style', TSearchStyle.ssMaterial);
  set style(TSearchStyle v) => putProp('style', v);

  /// O conjunto de dados que a pesquisa filtra (null = nenhum) e os campos onde procura (vazio = todos).
  TDataSet? filterDataSet;
  TStrings get filterFields => getStrings('filterFields');

  TNotifyEvent? onChange;
  TNotifyEvent? onSearch;
  TNotifyEvent? onClear;

  void _changedByUser() {
    changed();
    onChange?.call(this);
    _timer?.cancel();
    final d = searchDelay;
    if (d == 0) {
      _searchNow();
    } else {
      _timer = Timer(Duration(milliseconds: d), _searchNow);
    }
  }

  void _searchNow() {
    _timer?.cancel();
    searchText = text;
    filterDataSet?.setFilter(searchText, fields: filterFields.items);
    onSearch?.call(this);
  }

  /// Limpa o texto e a pesquisa (o botão «×»).
  void clear() {
    _timer?.cancel();
    _edit.text = '';
    changed();
    onClear?.call(this);
    onChange?.call(this);
    _searchNow();
  }

  void _pick(String s) {
    _edit.text = s;
    changed();
    onChange?.call(this);
    _searchNow();
  }

  /// As sugestões já sem acentos nem maiúsculas, guardadas até a lista mudar (uma lista grande não se dobra a cada tecla).
  List<String>? _folded;
  String? _foldedFrom;

  List<String> _matches() {
    final t = _foldSearch(text.trim());
    if (t.isEmpty) return const [];
    final items = suggestions.items;
    final key = '${items.length}|${items.fold<int>(0, (h, s) => h * 31 + s.hashCode & 0x3fffffff)}';
    if (_foldedFrom != key) {
      _folded = [for (final s in items) _foldSearch(s)];
      _foldedFrom = key;
    }
    final out = <String>[];
    for (var i = 0; i < items.length && out.length < 6; i++) {
      final g = _folded![i];
      if (g.contains(t) && g != t) out.add(items[i]);
    }
    return out;
  }

  @override
  void destroying() {
    _timer?.cancel();
    _timer = null;
    // O filtro que esta caixa pôs sai com ela (o conjunto pode ser partilhado com outros formulários).
    final ds = filterDataSet;
    if (ds != null && searchText.isNotEmpty && ds.filterText == searchText) ds.setFilter('');
    _edit.destroying();
    super.destroying();
  }

  @override
  Widget createWidget(BuildContext context) {
    final design = RadDesign.maybeOf(context) != null;
    if (style == TSearchStyle.ssCupertino) {
      return CupertinoSearchTextField(
        controller: _edit.controller,
        placeholder: textHint,
        enabled: enabled && !design,
        onChanged: (_) => _changedByUser(),
        onSubmitted: (_) => _searchNow(),
        onSuffixTap: clear,
      );
    }
    _edit
      ..textHint = textHint
      ..enabled = enabled
      ..fontSize = fontSize
      ..fontColor = fontColor
      ..fontBold = fontBold
      ..fontItalic = fontItalic
      ..fontName = fontName
      ..fontWeight = fontWeight
      ..color = color
      ..suffixIcon = showClear && text.isNotEmpty ? Icons.close : null
      ..onSuffixClick = (_) => clear();
    final field = _edit.createWidget(context);
    // Sempre a mesma árvore (as sugestões podem chegar em execução sem refazer o campo nem perder o foco).
    if (design) return field;
    return _SearchSuggestions(box: this, field: field);
  }
}

/// O campo com a lista de sugestões por baixo (numa camada por cima, que não muda o tamanho do componente).
class _SearchSuggestions extends StatefulWidget {
  const _SearchSuggestions({required this.box, required this.field});
  final TSearchBox box;
  final Widget field;

  @override
  State<_SearchSuggestions> createState() => _SearchSuggestionsState();
}

class _SearchSuggestionsState extends State<_SearchSuggestions> {
  final OverlayPortalController _portal = OverlayPortalController();
  final LayerLink _link = LayerLink();
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final items = _focused ? widget.box._matches() : const <String>[];
    if (items.isNotEmpty && !_portal.isShowing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _portal.show();
      });
    } else if (items.isEmpty && _portal.isShowing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _portal.hide();
      });
    }
    return CompositedTransformTarget(
      link: _link,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (f) => setState(() => _focused = f),
        child: OverlayPortal(
          controller: _portal,
          overlayChildBuilder: (context) {
            final now = widget.box._matches();
            return CompositedTransformFollower(
              link: _link,
              targetAnchor: Alignment.bottomLeft,
              followerAnchor: Alignment.topLeft,
              child: Align(
                alignment: Alignment.topLeft,
                child: TextFieldTapRegion(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Material(
                      elevation: 4,
                      borderRadius: BorderRadius.circular(6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final s in now)
                            InkWell(
                              onTap: () => widget.box._pick(s),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                child: Text(s, maxLines: 1, overflow: TextOverflow.ellipsis),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          child: widget.field,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// TRichEdit
// ---------------------------------------------------------------------------

/// As marcas de Markdown que o [TRichEdit] sabe pôr e desenhar.
const radRichMarks = ['bold', 'italic', 'heading', 'list', 'link'];

/// Se [url] se pode abrir: só http, https (com servidor) e mailto. Tudo o resto (javascript:, file:, data:…)
/// fica como texto.
bool radMarkdownLinkOk(String url) {
  final u = Uri.tryParse(url.trim());
  if (u == null) return false;
  return u.scheme == 'mailto' ? u.path.isNotEmpty : (u.scheme == 'http' || u.scheme == 'https') && u.host.isNotEmpty;
}

/// Um trecho de texto de um bloco de Markdown.
class RadMdSpan {
  const RadMdSpan(this.text, {this.bold = false, this.italic = false, this.link});
  final String text;
  final bool bold;
  final bool italic;

  /// O endereço, se é uma ligação (já conferido por [radMarkdownLinkOk]).
  final String? link;
}

/// As repetições têm teto: sem ele, uma linha de milhares de `[` fazia o regex quadrático (texto hostil).
final RegExp _mdInline = RegExp(r'\*\*(.{1,1000}?)\*\*|\*(.{1,1000}?)\*|\[([^\]\n]{1,300})\]\(([^)\s]{1,1000})\)');

/// O comprimento máximo de uma linha que se lê (o resto não se desenha) e o texto todo que se lê.
const _mdMaxLine = 2000;
const _mdMaxTotal = 100000;

/// Os trechos de uma linha de Markdown: `**negrito**`, `*itálico*` e `[texto](endereço)`. Uma marca que não
/// está em [marks], ou uma ligação que não se pode abrir, fica como texto. Não aninha. Não há HTML: o que
/// parece HTML é só texto.
List<RadMdSpan> radMarkdownInline(String s, {Set<String> marks = const {'bold', 'italic', 'link'}}) {
  if (s.length > _mdMaxLine) s = s.substring(0, _mdMaxLine);
  final out = <RadMdSpan>[];
  var at = 0;
  for (final m in _mdInline.allMatches(s)) {
    if (m.start > at) out.add(RadMdSpan(s.substring(at, m.start)));
    if (m[1] != null && marks.contains('bold')) {
      out.add(RadMdSpan(m[1]!, bold: true));
    } else if (m[2] != null && marks.contains('italic')) {
      out.add(RadMdSpan(m[2]!, italic: true));
    } else if (m[3] != null && marks.contains('link') && radMarkdownLinkOk(m[4]!)) {
      out.add(RadMdSpan(m[3]!, link: m[4]!.trim()));
    } else {
      out.add(RadMdSpan(m[0]!));
    }
    at = m.end;
  }
  if (at < s.length) out.add(RadMdSpan(s.substring(at)));
  return out;
}

/// Um bloco de Markdown: um título (de nível 1 a 3), um item de lista (com o [marker], `•` ou `1.`) ou um
/// parágrafo (nível 0, sem marcador).
class RadMdBlock {
  const RadMdBlock(this.text, {this.heading = 0, this.marker});
  final String text;
  final int heading;
  final String? marker;
}

final RegExp _mdHeading = RegExp(r'^(#{1,3})\s+(.+)$');
final RegExp _mdItem = RegExp(r'^\s*(?:[-*]|(\d{1,3})\.)\s+(.+)$');

/// Os blocos de [md], uma linha por bloco: `# título`, `- item` ou `1. item`; as linhas em branco saltam-se.
/// Lê no máximo 5000 linhas, de 2000 caracteres cada, e 100000 no total: o resto não se desenha. Os títulos e
/// as listas só contam se estiverem em [marks].
List<RadMdBlock> radParseMarkdown(String md, {Set<String> marks = const {'heading', 'list'}}) {
  final out = <RadMdBlock>[];
  var total = 0;
  for (final raw in md.split('\n').take(5000)) {
    final line = (raw.length > _mdMaxLine ? raw.substring(0, _mdMaxLine) : raw).trimRight();
    total += line.length + 1;
    if (total > _mdMaxTotal) break;
    if (line.trim().isEmpty) continue;
    final h = marks.contains('heading') ? _mdHeading.firstMatch(line) : null;
    if (h != null) {
      out.add(RadMdBlock(h[2]!, heading: h[1]!.length));
      continue;
    }
    final i = marks.contains('list') ? _mdItem.firstMatch(line) : null;
    if (i != null) {
      out.add(RadMdBlock(i[2]!, marker: i[1] != null ? '${i[1]}.' : '•'));
      continue;
    }
    out.add(RadMdBlock(line));
  }
  return out;
}

/// Um editor de Markdown: a caixa de texto (como o TMemo) com uma barra de marcas (negrito, itálico, título,
/// lista e ligação) e uma pré-visualização. Escreve-se Markdown simples; a pré-visualização desenha títulos
/// (#, ##, ###), listas (`- ` e `1. `), `**negrito**`, `*itálico*` e ligações, e nunca interpreta HTML. Só as
/// ligações http, https e mailto se tocam ([onLinkClick] diz qual em [linkUrl]). Com [readOnly] só mostra a
/// pré-visualização. Atenção: o texto de `[texto](endereço)` pode não ser o endereço; quem abre o [linkUrl]
/// deve mostrar o endereço ao utilizador antes de o abrir.
class TRichEdit extends TControl {
  TRichEdit() {
    _memo.onChange = (_) => _edited();
  }

  @override
  String get className => 'TRichEdit';

  final TMemo _memo = TMemo();

  /// O Markdown, uma linha por entrada (como o `lines` do TMemo).
  TStrings get lines => _memo.lines;

  /// O Markdown todo.
  String get markdown => _memo.text;
  set markdown(String v) {
    _memo.text = v;
    changed();
  }

  @override
  void setProperty(String prop, Object? value) {
    if (prop == 'lines') {
      _memo.lines.assign((value as List?)?.cast<String>() ?? const []);
      changed();
      return;
    }
    super.setProperty(prop, value);
  }

  bool get readOnly => getProp('readOnly', false);
  set readOnly(bool v) => putProp('readOnly', v);

  String get textHint => translated(getProp('textHint', ''));
  set textHint(String v) => putProp('textHint', v);

  /// As marcas da barra e da pré-visualização, uma por linha: bold, italic, heading, list e link. Vazio = todas.
  TStrings get allowedMarks => getStrings('allowedMarks');

  /// Mostra a pré-visualização em vez da caixa (o botão da barra troca-o).
  bool get showPreview => getProp('showPreview', false);
  set showPreview(bool v) => putProp('showPreview', v);

  /// Acontece quando o texto muda (a escrever ou por um botão da barra).
  TNotifyEvent? onChange;

  /// Acontece ao tocar numa ligação da pré-visualização: [linkUrl] é o endereço.
  TNotifyEvent? onLinkClick;
  String linkUrl = '';

  Set<String> get _marks {
    final asked = {for (final m in allowedMarks.items) m.trim().toLowerCase()}..removeWhere((m) => !radRichMarks.contains(m));
    return asked.isEmpty ? radRichMarks.toSet() : asked;
  }

  void _edited() {
    changed();
    onChange?.call(this);
  }

  void _tapLink(String url) {
    if (!radMarkdownLinkOk(url)) return;
    linkUrl = url;
    onLinkClick?.call(this);
  }

  // ---- A barra de marcas ----

  /// Rodeia a seleção com [left] e [right]; sem seleção, põe [placeholder] e seleciona-o.
  void _wrap(String left, String right, String placeholder) {
    final c = _memo.controller;
    final text = c.text;
    final sel = c.selection;
    final start = (sel.isValid ? sel.start : text.length).clamp(0, text.length).toInt();
    final end = (sel.isValid ? sel.end : text.length).clamp(start, text.length).toInt();
    final inner = start == end ? placeholder : text.substring(start, end);
    c.value = TextEditingValue(
      text: text.replaceRange(start, end, '$left$inner$right'),
      selection: TextSelection(baseOffset: start + left.length, extentOffset: start + left.length + inner.length),
    );
    _edited();
  }

  /// Põe [prefix] no princípio de cada linha da seleção (ou da linha do cursor), ou tira-o se já lá está.
  void _prefix(String prefix) {
    final c = _memo.controller;
    final text = c.text;
    final sel = c.selection;
    final a = (sel.isValid ? sel.start : text.length).clamp(0, text.length).toInt();
    final b = (sel.isValid ? sel.end : text.length).clamp(a, text.length).toInt();
    final from = a == 0 ? 0 : text.lastIndexOf('\n', a - 1) + 1;
    var to = text.indexOf('\n', b);
    if (to < 0) to = text.length;
    final lines = text.substring(from, to).split('\n');
    final all = lines.every((l) => l.startsWith(prefix));
    final out = [for (final l in lines) all ? l.substring(prefix.length) : '$prefix$l'].join('\n');
    c.value = TextEditingValue(
      text: text.replaceRange(from, to, out),
      selection: TextSelection(baseOffset: from, extentOffset: from + out.length),
    );
    _edited();
  }

  Widget _toolbar(BuildContext context) {
    final marks = _marks;
    Widget button(IconData icon, String tip, VoidCallback onTap) => IconButton(
      icon: Icon(icon, size: 18),
      tooltip: tip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      onPressed: enabled ? onTap : null,
    );
    return Row(
      children: [
        if (!showPreview) ...[
          if (marks.contains('bold')) button(Icons.format_bold, 'Negrito', () => _wrap('**', '**', 'negrito')),
          if (marks.contains('italic')) button(Icons.format_italic, 'Itálico', () => _wrap('*', '*', 'itálico')),
          if (marks.contains('heading')) button(Icons.title, 'Título', () => _prefix('## ')),
          if (marks.contains('list')) button(Icons.format_list_bulleted, 'Lista', () => _prefix('- ')),
          if (marks.contains('link')) button(Icons.link, 'Ligação', () => _wrap('[', '](https://)', 'texto')),
        ],
        const Spacer(),
        button(showPreview ? Icons.edit_outlined : Icons.visibility_outlined, showPreview ? 'Editar' : 'Pré-visualizar', () {
          showPreview = !showPreview;
        }),
      ],
    );
  }

  @override
  Widget createWidget(BuildContext context) {
    _memo
      ..readOnly = readOnly
      ..textHint = textHint
      ..enabled = enabled
      ..fontSize = fontSize
      ..fontColor = fontColor
      ..fontBold = fontBold
      ..fontItalic = fontItalic
      ..fontName = fontName
      ..fontWeight = fontWeight
      ..color = color;
    final preview = readOnly || showPreview;
    final body = preview
        ? _MarkdownPreview(owner: this, text: markdown, marks: _marks, onLink: _tapLink)
        : _memo.createWidget(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!readOnly) _toolbar(context),
        Expanded(child: body),
      ],
    );
  }

  @override
  void destroying() {
    _memo.destroying();
    super.destroying();
  }
}

/// A pré-visualização: os blocos de Markdown desenhados, com as ligações tocáveis.
class _MarkdownPreview extends StatefulWidget {
  const _MarkdownPreview({required this.owner, required this.text, required this.marks, required this.onLink});

  final TRichEdit owner;
  final String text;
  final Set<String> marks;
  final void Function(String url) onLink;

  @override
  State<_MarkdownPreview> createState() => _MarkdownPreviewState();
}

class _MarkdownPreviewState extends State<_MarkdownPreview> {
  final List<TapGestureRecognizer> _recognizers = [];

  /// Os blocos já lidos e os trechos de cada um, guardados enquanto o texto e as marcas não mudam (ler em
  /// cada desenho gastava tempo à toa com um texto grande).
  String? _parsedKey;
  List<(RadMdBlock, List<RadMdSpan>)> _parsed = const [];

  List<(RadMdBlock, List<RadMdSpan>)> _blocks() {
    final key = '${widget.marks.toList()..sort()}|${widget.text}';
    if (_parsedKey != key) {
      _parsedKey = key;
      _parsed = [
        for (final b in radParseMarkdown(widget.text, marks: widget.marks)) (b, radMarkdownInline(b.text, marks: widget.marks)),
      ];
    }
    return _parsed;
  }

  void _release(List<TapGestureRecognizer> old) {
    // Só depois do desenho: um toque a meio de uma animação não pode usar um recognizer já descartado.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final r in old) {
        r.dispose();
      }
    });
  }

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _release(List.of(_recognizers));
    _recognizers.clear();
    final base = widget.owner.textStyle;
    final linkColor = Theme.of(context).colorScheme.primary;
    final size = base.fontSize ?? 14;
    TextSpan spans(List<RadMdSpan> parts) => TextSpan(
      children: [
        for (final p in parts)
          () {
            TapGestureRecognizer? rec;
            if (p.link != null) {
              final url = p.link!;
              rec = TapGestureRecognizer()..onTap = () => widget.onLink(url);
              _recognizers.add(rec);
            }
            return TextSpan(
              text: p.text,
              recognizer: rec,
              style: TextStyle(
                fontWeight: p.bold ? FontWeight.bold : null,
                fontStyle: p.italic ? FontStyle.italic : null,
                color: p.link != null ? linkColor : null,
                decoration: p.link != null ? TextDecoration.underline : null,
              ),
            );
          }(),
      ],
    );
    final blocks = _blocks();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (b, parts) in blocks)
            Padding(
              padding: EdgeInsets.only(bottom: b.heading > 0 ? 6 : 3, top: b.heading > 0 ? 6 : 0),
              child: b.marker != null
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 24, child: Text(b.marker!, style: base)),
                        Expanded(child: Text.rich(spans(parts), style: base)),
                      ],
                    )
                  : Text.rich(
                      spans(parts),
                      style: b.heading > 0
                          ? base.copyWith(fontSize: size * (b.heading == 1 ? 1.6 : (b.heading == 2 ? 1.3 : 1.12)), fontWeight: FontWeight.bold)
                          : base,
                    ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// TBlocksEditor
// ---------------------------------------------------------------------------

/// Os tipos de bloco que o [TBlocksEditor] e o TBlocksView conhecem.
const radBlockTypes = ['paragraph', 'heading', 'quote', 'list', 'image'];

const _blkMaxText = 20000;
const _blkMaxCaption = 500;
const _blkMaxItems = 200;
const _blkMaxItem = 1000;
const _blkMaxUrl = 2000;
const _blkHardMaxBlocks = 1000;

final RegExp _blkId = RegExp(r'^[A-Za-z0-9_-]{1,40}$');
final RegExp _blkAutoId = RegExp(r'^b(\d{1,9})$');

/// Se [url] serve para uma imagem: http ou https, com servidor (é o [radHttpUrlOk]).
bool radImageUrlOk(String url) => radHttpUrlOk(url);

/// O maior JSON que se lê (2 MB); o resto não se descodifica.
const _blkMaxJson = 2000000;

/// Um documento de blocos lido de JSON: os [blocks] (cada um com um `id` único), a [version], e, se a versão
/// é mais nova do que a conhecida, o texto original em [raw] (para gravar tal como veio).
class RadBlocksDoc {
  const RadBlocksDoc(this.blocks, {this.version = 1, this.raw, this.problem});

  final List<Map<String, Object?>> blocks;
  final int version;
  final String? raw;

  /// Porque é que o texto não se leu (null se se leu).
  final String? problem;

  /// Uma versão que este editor não conhece: não se edita.
  bool get newer => raw != null;
}

String _blkCut(Object? v, int max) {
  // Só texto, números e booleanos: um objeto grande não se transforma em texto (nem se corta depois).
  final s = v is String ? v : (v is num || v is bool ? '$v' : '');
  return s.length > max ? s.substring(0, max) : s;
}

/// Lê o JSON de um documento de blocos: `{"version": 1, "blocks": [...]}` ou uma lista simples de blocos. Com
/// tetos (blocos, texto, itens, endereços); só ficam os campos que o tipo conhece; os `id` em falta, repetidos ou
/// que não servem reatribuem-se (`b` e um número). Uma versão mais nova do que 1 devolve o texto em [RadBlocksDoc.raw].
RadBlocksDoc radParseBlocks(String json, {int maxBlocks = 200}) {
  if (json.trim().isEmpty) return const RadBlocksDoc([]);
  if (json.length > _blkMaxJson) return const RadBlocksDoc([], problem: 'o JSON é grande de mais');
  Object? v;
  try {
    v = jsonDecode(json);
  } on FormatException {
    return const RadBlocksDoc([], problem: 'o JSON não se lê');
  }
  Object? list = v;
  var version = 1;
  if (v is Map) {
    final ver = v['version'];
    version = ver is int ? ver : 1;
    if (version > 1) return RadBlocksDoc(const [], version: version, raw: json);
    list = v['blocks'];
  }
  if (list is! List) return const RadBlocksDoc([], problem: 'faltam os blocos');
  final cap = maxBlocks.clamp(1, _blkHardMaxBlocks).toInt();
  final out = <Map<String, Object?>>[];
  final seen = <String>{};
  var next = 1;
  for (final b in list.take(cap)) {
    if (b is! Map) continue;
    final id = b['id'];
    if (id is String) {
      final m = _blkAutoId.firstMatch(id);
      if (m != null) next = next > int.parse(m[1]!) ? next : int.parse(m[1]!) + 1;
    }
    out.add({'id': id is String && _blkId.hasMatch(id) && seen.add(id) ? id : null, 'type': _blkCut(b['type'], 40)});
    final type = out.last['type'];
    switch (type) {
      case 'paragraph' || 'heading' || 'quote':
        out.last['text'] = _blkCut(b['text'], _blkMaxText);
      case 'list':
        final items = b['items'];
        out.last['items'] = [
          if (items is List)
            for (final i in items.take(_blkMaxItems)) _blkCut(i, _blkMaxItem),
        ];
      case 'image':
        out.last['url'] = _blkCut(b['url'], _blkMaxUrl);
        out.last['caption'] = _blkCut(b['caption'], _blkMaxCaption);
    }
  }
  for (final b in out) {
    if (b['id'] != null) continue;
    while (seen.contains('b$next')) {
      next++;
    }
    b['id'] = 'b$next';
    seen.add('b$next');
    next++;
  }
  return RadBlocksDoc(out, version: version);
}

/// O JSON de [blocks] na versão 1.
String radBlocksToJson(List<Map<String, Object?>> blocks) => jsonEncode({'version': 1, 'blocks': blocks});

/// Os problemas dos [blocks] (vazio = estão bem): tipo desconhecido, texto vazio, lista sem itens, endereço de
/// imagem que não serve, ou um tipo fora de [allowed] (se der).
List<String> radValidateBlocks(List<Map<String, Object?>> blocks, {Set<String>? allowed}) {
  final out = <String>[];
  for (final b in blocks) {
    final where = 'bloco ${b['id']}';
    final type = '${b['type']}';
    if (!radBlockTypes.contains(type)) {
      out.add('$where: o tipo «$type» não se conhece');
      continue;
    }
    if (allowed != null && !allowed.contains(type)) out.add('$where: o tipo $type não está em AllowedTypes');
    switch (type) {
      case 'paragraph' || 'heading' || 'quote':
        if ('${b['text'] ?? ''}'.trim().isEmpty) out.add('$where: o texto está vazio');
      case 'list':
        final items = b['items'];
        if (items is! List || items.isEmpty || items.every((i) => '$i'.trim().isEmpty)) {
          out.add('$where: a lista não tem itens');
        } else if (items.any((i) => '$i'.trim().isEmpty)) {
          out.add('$where: a lista tem itens vazios');
        }
      case 'image':
        if (!radImageUrlOk('${b['url'] ?? ''}')) out.add('$where: o endereço da imagem tem de ser http ou https');
    }
  }
  return out;
}

/// Um editor de blocos de conteúdo (parágrafo, título, citação, lista e imagem): um cartão por bloco, com o
/// formulário do tipo e os botões de subir, descer e apagar, e um menu para acrescentar. O documento é o
/// [valueJson], com um `id` estável por bloco; uma pré-visualização (o TBlocksView) mostra o resultado. Nunca abre
/// ligações, e só descarrega as imagens da pré-visualização se [previewImages] estiver ligado.
class TBlocksEditor extends TControl {
  @override
  String get className => 'TBlocksEditor';

  /// O documento em JSON: `{"version": 1, "blocks": [{"id": "b1", "type": "heading", "text": "…"}]}`. Aceita
  /// também a lista simples do TBlocksView. Vazio = sem blocos.
  String get valueJson => getProp('valueJson', '');
  set valueJson(String v) => putProp('valueJson', v);

  /// Os tipos que se podem acrescentar, um por linha. Vazio = todos.
  TStrings get allowedTypes => getStrings('allowedTypes');

  bool get readOnly => getProp('readOnly', false);
  set readOnly(bool v) => putProp('readOnly', v);

  /// O máximo de blocos (200 por omissão, até 1000).
  int get maxBlocks => getInt('maxBlocks', 200).clamp(1, _blkHardMaxBlocks).toInt();
  set maxBlocks(int v) => putProp('maxBlocks', v);

  bool get showPreview => getProp('showPreview', true);
  set showPreview(bool v) => putProp('showPreview', v);

  /// Se a pré-visualização descarrega as imagens (só http e https). Desligado por omissão: um documento que vem de
  /// fora não faz pedidos a endereços que o programador não escolheu; em vez da imagem mostra-se o endereço.
  bool get previewImages => getProp('previewImages', false);
  set previewImages(bool v) => putProp('previewImages', v);

  /// Acontece depois de cada alteração feita pelo utilizador.
  TNotifyEvent? onChange;

  String? _docKey;
  int? _docMax;
  RadBlocksDoc _doc = const RadBlocksDoc([]);

  RadBlocksDoc get _current {
    final key = valueJson;
    if (_docKey != key || _docMax != maxBlocks) {
      _docKey = key;
      _docMax = maxBlocks;
      _doc = radParseBlocks(key, maxBlocks: maxBlocks);
    }
    return _doc;
  }

  /// Os blocos (só de leitura: muda-os pelo editor ou com [valueJson]).
  List<Map<String, Object?>> get blocks => List.unmodifiable(_current.blocks);

  Set<String> get _allowed {
    final asked = {for (final t in allowedTypes.items) t.trim().toLowerCase()}..removeWhere((t) => !radBlockTypes.contains(t));
    return asked.isEmpty ? radBlockTypes.toSet() : asked;
  }

  /// Os problemas do documento (vazio = está bem), cada um com o ID do bloco.
  List<String> validate() {
    final d = _current;
    if (d.problem != null) return [d.problem!];
    return radValidateBlocks(d.blocks, allowed: _allowed);
  }

  bool get isValid => validate().isEmpty;

  bool get _editable => !readOnly && !_current.newer;

  void _write(List<Map<String, Object?>> list) {
    valueJson = radBlocksToJson(list);
    onChange?.call(this);
  }

  List<Map<String, Object?>> _copy() => [
    for (final b in _current.blocks) Map<String, Object?>.of(b)..['items'] = b['items'] is List ? List<Object?>.of(b['items']! as List) : null,
  ]..forEach((b) => b.removeWhere((k, v) => v == null && k == 'items'));

  void _setField(String id, String field, Object? value) {
    if (!_editable) return;
    final list = _copy();
    final i = list.indexWhere((b) => b['id'] == id);
    if (i < 0) return;
    list[i][field] = value;
    _write(list);
  }

  void _move(String id, int by) {
    if (!_editable) return;
    final list = _copy();
    final i = list.indexWhere((b) => b['id'] == id);
    final j = i + by;
    if (i < 0 || j < 0 || j >= list.length) return;
    list.insert(j, list.removeAt(i));
    _write(list);
  }

  void _delete(String id) {
    if (!_editable) return;
    _write(_copy()..removeWhere((b) => b['id'] == id));
  }

  void _add(String type) {
    if (!_editable || !_allowed.contains(type)) return;
    final list = _copy();
    if (list.length >= maxBlocks) return;
    var next = 1;
    for (final b in list) {
      final m = _blkAutoId.firstMatch('${b['id']}');
      if (m != null) next = next > int.parse(m[1]!) ? next : int.parse(m[1]!) + 1;
    }
    list.add({
      'id': 'b$next',
      'type': type,
      ...switch (type) {
        'list' => {'items': <Object?>['']},
        'image' => {'url': '', 'caption': ''},
        _ => {'text': ''},
      },
    });
    _write(list);
  }

  /// Os blocos da pré-visualização: sem [previewImages], uma imagem passa a um parágrafo com o endereço.
  List<Map<String, Object?>> _forPreview(List<Map<String, Object?>> list) => previewImages
      ? list
      : [
          for (final b in list)
            if (b['type'] == 'image')
              {'type': 'paragraph', 'text': '[imagem] ${b['url'] ?? ''}${'${b['caption'] ?? ''}'.isEmpty ? '' : ' (${b['caption']})'}'}
            else
              b,
        ];

  static const _labels = {
    'paragraph': 'Parágrafo',
    'heading': 'Título',
    'quote': 'Citação',
    'list': 'Lista',
    'image': 'Imagem',
  };

  @override
  Widget createWidget(BuildContext context) {
    final d = _current;
    final editable = _editable;
    final problems = d.newer ? const <String>[] : validate();
    final cards = <Widget>[
      if (d.newer)
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text('Este documento é de uma versão mais nova: só se pode ler, não se edita.'),
        ),
      if (d.problem != null) Padding(padding: const EdgeInsets.all(8), child: Text(d.problem!)),
      for (var i = 0; i < d.blocks.length; i++)
        _BlockCard(
          key: ValueKey('bloco-${d.blocks[i]['id']}'),
          block: d.blocks[i],
          label: _labels['${d.blocks[i]['type']}'] ?? 'Tipo não suportado',
          editable: editable,
          first: i == 0,
          last: i == d.blocks.length - 1,
          onField: (field, value) => _setField('${d.blocks[i]['id']}', field, value),
          onMove: (by) => _move('${d.blocks[i]['id']}', by),
          onDelete: () => _delete('${d.blocks[i]['id']}'),
        ),
      if (problems.isNotEmpty)
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(problems.take(3).join('\n'), style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12)),
        ),
    ];
    final list = ListView(padding: const EdgeInsets.all(4), children: cards);
    final add = editable
        ? PopupMenuButton<String>(
            tooltip: 'Acrescentar um bloco',
            enabled: enabled && d.blocks.length < maxBlocks,
            onSelected: _add,
            itemBuilder: (_) => [
              for (final t in radBlockTypes)
                if (_allowed.contains(t)) PopupMenuItem(value: t, child: Text(_labels[t]!)),
            ],
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.add), SizedBox(width: 4), Text('Acrescentar bloco')]),
            ),
          )
        : null;
    final preview = showPreview && !d.newer && d.blocks.isNotEmpty
        ? Padding(
            padding: const EdgeInsets.all(8),
            child: SingleChildScrollView(child: (TBlocksView()..blocks = _forPreview(d.blocks)).createWidget(context)),
          )
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 3, child: list),
        // O runtime compila com o Dart 3.6: sem o elemento `?add` (Dart 3.8).
        // ignore: use_null_aware_elements
        if (add != null) add,
        if (preview != null) Expanded(flex: 2, child: preview),
      ],
    );
  }
}

/// Um cartão de um bloco: o cabeçalho (tipo e botões) e o formulário do tipo. Os campos de texto guardam o
/// cursor entre desenhos (a chave é o `id` do bloco).
class _BlockCard extends StatefulWidget {
  const _BlockCard({
    super.key,
    required this.block,
    required this.label,
    required this.editable,
    required this.first,
    required this.last,
    required this.onField,
    required this.onMove,
    required this.onDelete,
  });

  final Map<String, Object?> block;
  final String label;
  final bool editable;
  final bool first;
  final bool last;
  final void Function(String field, Object? value) onField;
  final void Function(int by) onMove;
  final VoidCallback onDelete;

  @override
  State<_BlockCard> createState() => _BlockCardState();
}

class _BlockCardState extends State<_BlockCard> {
  final _text = TextEditingController();
  final _url = TextEditingController();
  final _caption = TextEditingController();

  String get _type => '${widget.block['type']}';

  String _listText() => [for (final i in (widget.block['items'] as List? ?? const [])) '$i'].join('\n');

  void _sync() {
    final t = _type == 'list' ? _listText() : '${widget.block['text'] ?? ''}';
    if (_text.text != t) _text.text = t;
    final u = '${widget.block['url'] ?? ''}';
    if (_url.text != u) _url.text = u;
    final c = '${widget.block['caption'] ?? ''}';
    if (_caption.text != c) _caption.text = c;
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_BlockCard old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _text.dispose();
    _url.dispose();
    _caption.dispose();
    super.dispose();
  }

  Widget _field(TextEditingController c, String label, void Function(String) onChanged, {int lines = 1}) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: TextField(
      controller: c,
      readOnly: !widget.editable,
      minLines: lines,
      maxLines: lines == 1 ? 1 : 8,
      decoration: InputDecoration(labelText: label, isDense: true, border: const OutlineInputBorder()),
      onChanged: onChanged,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final body = switch (_type) {
      'paragraph' || 'quote' => _field(_text, 'Texto', (v) => widget.onField('text', v), lines: 3),
      'heading' => _field(_text, 'Texto do título', (v) => widget.onField('text', v)),
      'list' => _field(
        _text,
        'Itens (um por linha)',
        (v) => widget.onField('items', [for (final i in v.split('\n').take(_blkMaxItems)) _blkCut(i, _blkMaxItem)]),
        lines: 3,
      ),
      'image' => Column(
        children: [
          _field(_url, 'Endereço da imagem (http ou https)', (v) => widget.onField('url', _blkCut(v, _blkMaxUrl))),
          _field(_caption, 'Legenda', (v) => widget.onField('caption', _blkCut(v, _blkMaxCaption))),
        ],
      ),
      _ => Padding(padding: const EdgeInsets.only(top: 6), child: Text('Tipo «$_type» não suportado: fica como está.')),
    };
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(widget.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                if (widget.editable) ...[
                  IconButton(
                    icon: const Icon(Icons.arrow_upward, size: 18),
                    tooltip: 'Subir',
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.first ? null : () => widget.onMove(-1),
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_downward, size: 18),
                    tooltip: 'Descer',
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.last ? null : () => widget.onMove(1),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18),
                    tooltip: 'Apagar',
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onDelete,
                  ),
                ],
              ],
            ),
            body,
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// TSecretEdit
// ---------------------------------------------------------------------------

/// O comprimento máximo de um segredo escrito no [TSecretEdit].
const _maxSecret = 1024;

/// Um campo só de escrita para um segredo (uma chave de API, uma palavra-passe de integração): mostra se há um
/// segredo configurado e quando mudou ([isConfigured], [lastChangedAt], postos pelo código), nunca o valor. Tem
/// uma caixa oculta para escrever um valor novo e o botão «Substituir» (ou Enter): o [onReplace] corre e lê o
/// valor uma única vez em [secret]; depois a caixa apaga-o ([clearAfterSubmit]). O valor só vive na caixa:
/// não é uma propriedade, por isso nunca vai para o .rform, para o código gerado nem para os registos. A caixa
/// não deixa copiar nem cortar, nem sugere nem corrige. Quem guarda o segredo é o servidor.
///
/// ```dart
/// secretEdit1.onReplace = (_) {
///   final novo = secretEdit1.secret; // só aqui dentro (e à mão, de seguida, num pedido)
///   enviarAoServidor(novo);
/// };
/// ```
class TSecretEdit extends TControl {
  @override
  String get className => 'TSecretEdit';

  final TextEditingController _box = TextEditingController();
  bool _reading = false;

  /// Se já há um segredo guardado (diz-o o servidor; o campo só o mostra).
  bool get isConfigured => getProp('isConfigured', false);
  set isConfigured(bool v) => putProp('isConfigured', v);

  /// Quando o segredo mudou por último (texto livre, por ex. `2026-12-09 14:30`); só se mostra.
  String get lastChangedAt => getProp('lastChangedAt', '');
  set lastChangedAt(String v) => putProp('lastChangedAt', v);

  String get textHint => translated(getProp('textHint', ''));
  set textHint(String v) => putProp('textHint', v);

  /// O texto do botão.
  String get buttonCaption => translated(getProp('buttonCaption', 'Substituir'));
  set buttonCaption(String v) => putProp('buttonCaption', v);

  /// Apaga a caixa depois de o [onReplace] correr (ligado por omissão).
  bool get clearAfterSubmit => getProp('clearAfterSubmit', true);
  set clearAfterSubmit(bool v) => putProp('clearAfterSubmit', v);

  bool get readOnly => getProp('readOnly', false);
  set readOnly(bool v) => putProp('readOnly', v);

  /// Acontece ao substituir, com um valor escrito: lê-o em [secret].
  TNotifyEvent? onReplace;

  /// O valor escrito: só tem texto dentro do [onReplace]; fora dele é sempre vazio.
  String get secret => _reading ? _box.text : '';

  /// Se há um valor escrito à espera (sem dizer qual).
  bool get hasPending => _box.text.isNotEmpty;

  /// Apaga o que está escrito.
  void clear() {
    _box.clear();
    changed();
  }

  /// Substitui: corre o [onReplace] (se há um valor e o campo se pode usar) e apaga a caixa.
  void replace() {
    if (readOnly || !enabled || _box.text.isEmpty) return;
    _reading = true;
    try {
      onReplace?.call(this);
    } finally {
      _reading = false;
      if (clearAfterSubmit) _box.clear();
      changed();
    }
  }

  /// Só deixa colar (e escolher tudo): nunca copiar nem cortar.
  static Widget _pasteOnly(BuildContext context, EditableTextState state) => AdaptiveTextSelectionToolbar.buttonItems(
    anchors: state.contextMenuAnchors,
    buttonItems: [
      for (final b in state.contextMenuButtonItems)
        if (b.type == ContextMenuButtonType.paste || b.type == ContextMenuButtonType.selectAll) b,
    ],
  );

  @override
  Widget createWidget(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final usable = enabled && !readOnly;
    final status = isConfigured
        ? (lastChangedAt.isEmpty ? 'Configurado' : 'Configurado · mudou em $lastChangedAt')
        : 'Não configurado';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(isConfigured ? Icons.lock : Icons.lock_open, size: 16, color: isConfigured ? cs.primary : cs.outline),
            const SizedBox(width: 6),
            Expanded(child: Text(status, overflow: TextOverflow.ellipsis)),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: ListenableBuilder(
                listenable: _box,
                builder: (context, _) => TextField(
                  controller: _box,
                  enabled: enabled,
                  readOnly: readOnly,
                  obscureText: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  enableIMEPersonalizedLearning: false,
                  maxLength: _maxSecret,
                  buildCounter: (context, {required currentLength, required isFocused, required maxLength}) => null,
                  contextMenuBuilder: _pasteOnly,
                  decoration: InputDecoration(
                    isDense: true,
                    border: const OutlineInputBorder(),
                    hintText: textHint.isEmpty ? null : textHint,
                  ),
                  onChanged: (_) => changed(),
                  onSubmitted: (_) => replace(),
                ),
              ),
            ),
            const SizedBox(width: 6),
            ListenableBuilder(
              listenable: _box,
              builder: (context, _) =>
                  FilledButton(onPressed: usable && _box.text.isNotEmpty ? replace : null, child: Text(buttonCaption)),
            ),
          ],
        ),
      ],
    );
  }

  @override
  void destroying() {
    _box.clear();
    _box.dispose();
    super.destroying();
  }
}
