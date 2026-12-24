// Copyright (c) 2026 VBC SoftSuite. Licensed under the MIT License (see LICENSE). DartRAD Runtime.
// SPDX-License-Identifier: MIT
// Licença MIT, também nas aplicações feitas com o DartRAD IDE (antes DartRAD Studio); ver LICENSE-RUNTIME.txt.
// =============================================================================
// Unidade opcional do DartRAD: VISUAIS (TActivityIndicator, TRichLabel, TDivider).
// Só entra nos projetos que usam um destes componentes: ao gravar, o DartRAD copia
// este ficheiro para lib/rad/. Não precisa de nenhum pacote.
// =============================================================================
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'dartrad.dart';

// ---------------------------------------------------------------------------
// TActivityIndicator
// ---------------------------------------------------------------------------

/// O círculo de "a trabalhar…" (ou de percentagem). `Position` -1 = indeterminado (roda); 0 a 100 = a
/// percentagem. `Animate = False` tira o círculo e deixa o espaço.
/// Um número do .rform ou do código, sempre finito e dentro de [lo, hi] (NaN e infinitos caem em [def]).
double _safe(double v, double lo, double hi, double def) => v.isFinite ? v.clamp(lo, hi) : def;

class TActivityIndicator extends TControl {
  @override
  String get className => 'TActivityIndicator';

  /// Roda (ou mostra o círculo). False: só fica o espaço.
  bool get animate => getProp('animate', true);
  set animate(bool v) => putProp('animate', v);

  /// -1 = indeterminado; 0 a 100 = a percentagem.
  double get position => getNum('position', -1);
  set position(num v) => putProp('position', v.toDouble());

  // Nas caixas desenhadas conserva-se o círculo de 36 px dos formulários antigos.
  bool get _natural => usesM3Metrics && getProp<num?>('width', null) == null && getProp<num?>('height', null) == null;

  @override
  double get width => usesM3Metrics ? getNum('width', _safe(size, 1, 512, 40)) : super.width;
  @override
  double get height => usesM3Metrics ? getNum('height', _safe(size, 1, 512, 40)) : super.height;

  /// O lado, em píxeis.
  double get size => getNum('size', _natural ? 40 : 36);
  set size(num v) => putProp('size', v.toDouble());

  double get strokeWidth => getNum('strokeWidth', 4);
  set strokeWidth(num v) => putProp('strokeWidth', v.toDouble());

  /// Usa o estilo da plataforma (Cupertino no iOS e no macOS).
  bool get adaptive => getProp('adaptive', false);
  set adaptive(bool v) => putProp('adaptive', v);

  @override
  Widget createWidget(BuildContext context) {
    // O designer não anima: o círculo parado, a 25%.
    final design = RadDesign.maybeOf(context) != null;
    final s = _safe(size, 1, 512, 36);
    if (!animate && !design) return SizedBox(width: s, height: s);
    final pos = position;
    final double? value = design ? 0.25 : (pos.isNaN || pos < 0 ? null : _safe(pos / 100, 0, 1, 0));
    final stroke = _safe(strokeWidth, 0.5, s / 2, 4);
    final c = fontColor ?? color;
    final ring = adaptive
        ? CircularProgressIndicator.adaptive(value: value, strokeWidth: stroke, valueColor: c == null ? null : AlwaysStoppedAnimation(c))
        : CircularProgressIndicator(value: value, strokeWidth: stroke, color: c);
    return Center(child: SizedBox(width: s, height: s, child: ring));
  }
}

// ---------------------------------------------------------------------------
// TRichLabel
// ---------------------------------------------------------------------------

/// Um trecho de um [TRichLabel].
class RadSpan {
  const RadSpan(this.text, {this.bold = false, this.italic = false, this.underline = false, this.strike = false, this.color, this.size, this.link});
  final String text;
  final bool bold;
  final bool italic;
  final bool underline;
  final bool strike;
  final Color? color;
  final double? size;
  final String? link;
}

Color? _spanColor(String s) {
  if (radNamedColors.containsKey(s)) return s == 'clDefault' ? null : radNamedColors[s];
  final m = RegExp(r'^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$').firstMatch(s);
  if (m == null) return null;
  final v = int.parse(m.group(1)!, radix: 16);
  return Color(m.group(1)!.length == 6 ? 0xFF000000 | v : v);
}

/// O tamanho de letra de um trecho: finito, de 1 a 200; senão null (vai para os problemas).
double? _spanSize(String s) {
  final v = double.tryParse(s);
  return v != null && v.isFinite && v >= 1 && v <= 200 ? v : null;
}

/// Lê os `Spans` do [TRichLabel]: uma linha por trecho, `texto;opção;opção…` com `b`, `i`, `u`, `s`,
/// `color=clRed` (ou `#RRGGBB`), `size=18` e `link=https://…`. `\n` no texto muda de linha. Uma opção
/// que não se percebe fica em `problems` e o trecho entra na mesma.
({List<RadSpan> items, List<String> problems}) radParseSpans(Iterable<String> lines) {
  final items = <RadSpan>[];
  final problems = <String>[];
  var n = 0;
  var links = 0;
  var tooMany = false;
  for (final line in lines) {
    n++;
    if (n > _maxLines) {
      problems.add('Há mais de $_maxLines linhas nos Spans: as que passam disso não se leem.');
      break;
    }
    if (line.isEmpty) continue;
    if (items.length >= _maxSpans) {
      if (!tooMany) problems.add('Há mais de $_maxSpans trechos: os que passam disso não se mostram.');
      tooMany = true;
      break;
    }
    // ; escreve um ponto e vírgula no texto ou no endereço.
    final parts = [for (final s in line.replaceAll(r'\;', '\u0001').split(';')) s.replaceAll('\u0001', ';')];
    var bold = false, italic = false, underline = false, strike = false;
    Color? color;
    double? size;
    String? link;
    for (final raw in parts.skip(1)) {
      final o = raw.trim();
      if (o.isEmpty) continue;
      final eq = o.indexOf('=');
      final key = (eq < 0 ? o : o.substring(0, eq)).toLowerCase();
      final val = eq < 0 ? '' : o.substring(eq + 1).trim();
      switch (key) {
        case 'b':
          bold = true;
        case 'i':
          italic = true;
        case 'u':
          underline = true;
        case 's':
          strike = true;
        case 'color' when _spanColor(val) != null || val == 'clDefault':
          color = _spanColor(val);
        case 'size' when _spanSize(val) != null:
          size = _spanSize(val);
        case 'link' when val.isNotEmpty:
          if (!_linkOk(val)) {
            problems.add('Linha $n: a ligação não é de um esquema permitido, ou tem caracteres escondidos: ignorada.');
          } else if (++links > _maxLinks) {
            if (links == _maxLinks + 1) problems.add('Há mais de $_maxLinks ligações: as que passam disso entram como texto.');
          } else {
            link = val;
          }
        default:
          problems.add('Linha $n: a opção "$o" não se percebe.');
      }
    }
    final text = parts.first.replaceAll(r'\n', '\n');
    if (_hiddenChars.hasMatch(text)) problems.add('Linha $n: o texto tem caracteres invisíveis ou de direção.');
    if (color != null && color.a < 0.25) problems.add('Linha $n: a cor é quase transparente: o texto não se vê.');
    if (size != null && size < 6) problems.add('Linha $n: a letra é minúscula (menos de 6): o texto não se vê.');
    items.add(RadSpan(text,
        bold: bold, italic: italic, underline: underline, strike: strike, color: color, size: size, link: link));
  }
  return (items: items, problems: problems);
}

/// Os tetos: um .rform de fora não pode pedir milhares de trechos ou de ligações (cada uma cria um recognizer).
const _maxLines = 1000;
const _maxSpans = 500;
const _maxLinks = 200;

/// Os caracteres de controlo, de direção (U+202A–U+202E, U+2066–U+2069) e invisíveis (U+200B–U+200F, U+2028,
/// U+2029, U+FEFF), que enganam quem lê um texto ou um endereço.
final _hiddenChars = RegExp(
  r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F\x85\xAD\u061C\u180E\u200B-\u200F\u2028\u2029\u202A-\u202E\u2060-\u2064\u2066-\u206F\uFEFF\uFFF9-\uFFFB]|[\u{E0000}-\u{E007F}]',
  unicode: true,
);

/// Uma ligação aceitável: um dos esquemas de [Application.defaultUrlSchemes] (https, mailto, tel, geo), sem
/// barra invertida, espaços nem caracteres escondidos, e com as mesmas recusas do `radLinkUri` do TLinks
/// (sem importar essa unidade, que tem pacotes): userinfo, https sem anfitrião, mailto/tel/geo vazios, anexos.
/// O que o código do utilizador abre com ela deve passar pelo TLinks.openUrl, que volta a validar.
bool _linkOk(String url) {
  if (url.contains(r'\') || url.contains(RegExp(r'\s')) || _hiddenChars.hasMatch(url)) return false;
  final u = Uri.tryParse(url);
  if (u == null) return false;
  final scheme = u.scheme.toLowerCase();
  if (!Application.defaultUrlSchemes.contains(scheme)) return false;
  if ((scheme == 'https' || scheme == 'http') && (u.host.isEmpty || u.userInfo.isNotEmpty)) return false;
  if ((scheme == 'mailto' || scheme == 'tel' || scheme == 'geo') && (u.path.isEmpty || u.hasAuthority)) return false;
  if (scheme == 'mailto') {
    for (final par in u.query.split(RegExp('[&;]'))) {
      // O mesmo descodificador do radLinkUri (dartrad_links.dart): %20attach também é «attach».
      final String nome;
      try {
        nome = Uri.decodeQueryComponent(par.split('=').first).trim().toLowerCase();
      } on FormatException {
        return false; // um escape que não é UTF-8 válido: recusa
      } on ArgumentError {
        return false;
      }
      if (nome == 'attach' || nome == 'attachment') return false;
    }
  }
  return true;
}

/// Texto com trechos formatados (negrito, cor, sublinhado, ligações) num só rótulo. Os trechos vão em
/// [spans], uma linha cada. Ao tocar numa ligação: [linkUrl] fica com o endereço e dispara o [onLinkClick]
/// (o código decide o que fazer: por exemplo, abrir com o TLinks).
class TRichLabel extends TControl {
  @override
  String get className => 'TRichLabel';

  TStrings get spans => getStrings('spans');

  TAlignment get alignment => getProp('alignment', TAlignment.taLeftJustify);
  set alignment(TAlignment v) => putProp('alignment', v);
  bool get wordWrap => getProp('wordWrap', true);
  set wordWrap(bool v) => putProp('wordWrap', v);
  int get maxLines => getInt('maxLines', 0);
  set maxLines(int v) => putProp('maxLines', v);
  bool get selectable => getProp('selectable', false);
  set selectable(bool v) => putProp('selectable', v);

  /// O endereço da ligação em que o utilizador tocou (dentro do [onLinkClick]).
  String linkUrl = '';
  TNotifyEvent? onLinkClick;

  final List<TapGestureRecognizer> _recognizers = [];

  /// Liberta os de um desenho anterior só depois do quadro: o widget antigo pode ainda estar na árvore
  /// (uma animação, um AnimatedSwitcher) e tocar-lhe não pode usar um recognizer já descartado.
  void _releaseLater(List<TapGestureRecognizer> old) {
    if (old.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final r in old) {
        r.dispose();
      }
    });
  }

  @override
  void destroying() {
    _releaseLater(List.of(_recognizers));
    _recognizers.clear();
    super.destroying();
  }

  /// Os problemas dos [spans] (opções que não se percebem, ligações recusadas, tetos, texto escondido).
  List<String> get spanProblems => radParseSpans(spans.items).problems;

  void _tapped(String url) {
    linkUrl = url;
    onLinkClick?.call(this);
  }

  @override
  Widget createWidget(BuildContext context) {
    final design = RadDesign.maybeOf(context) != null;
    _releaseLater(List.of(_recognizers));
    _recognizers.clear();
    final base = textStyle;
    final children = <InlineSpan>[];
    for (final s in radParseSpans(spans.items).items) {
      final linked = s.link != null;
      TapGestureRecognizer? rec;
      if (linked && !design) {
        rec = TapGestureRecognizer()..onTap = () => _tapped(s.link!);
        _recognizers.add(rec);
      }
      final deco = <TextDecoration>[
        if (s.underline || linked) TextDecoration.underline,
        if (s.strike) TextDecoration.lineThrough,
      ];
      children.add(TextSpan(
        text: s.text,
        recognizer: rec,
        style: TextStyle(
          fontWeight: s.bold ? FontWeight.bold : null,
          fontStyle: s.italic ? FontStyle.italic : null,
          decoration: deco.isEmpty ? null : TextDecoration.combine(deco),
          color: radResolveColor(s.color) ?? (linked ? Theme.of(context).colorScheme.primary : null),
          fontSize: s.size,
        ),
      ));
    }
    final align = switch (alignment) {
      TAlignment.taLeftJustify => TextAlign.left,
      TAlignment.taCenter => TextAlign.center,
      TAlignment.taRightJustify => TextAlign.right,
    };
    final span = TextSpan(style: base, children: children);
    final lines = maxLines > 0 ? maxLines : null;
    final overflow = maxLines > 0 ? TextOverflow.ellipsis : TextOverflow.clip;
    if (selectable && !design) {
      return SelectableText.rich(span, textAlign: align, maxLines: lines);
    }
    final text = Text.rich(span, textAlign: align, softWrap: wordWrap || maxLines > 1, maxLines: lines, overflow: overflow);
    if (!design) return text;
    // No designer, os problemas dos Spans veem-se: uma moldura de erro e a lista ao passar o rato.
    final problems = spanProblems;
    if (problems.isEmpty) return text;
    return Tooltip(
      message: problems.take(5).join('\n'),
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border.all(color: Theme.of(context).colorScheme.error)),
        child: text,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// TDivider
// ---------------------------------------------------------------------------

enum TDividerOrientation { doHorizontal, doVertical }

/// Uma linha a separar (horizontal ou vertical), com um rótulo a meio se tiver [caption].
class TDivider extends TControl {
  @override
  String get className => 'TDivider';

  @override
  double get height => usesM3Metrics && orientation == TDividerOrientation.doHorizontal
      ? getNum('height', 16) : super.height;

  @override
  double get width => usesM3Metrics && orientation == TDividerOrientation.doVertical
      ? getNum('width', 16) : super.width;

  TDividerOrientation get orientation => getProp('orientation', TDividerOrientation.doHorizontal);
  set orientation(TDividerOrientation v) => putProp('orientation', v);
  double get thickness => getNum('thickness', 1);
  set thickness(num v) => putProp('thickness', v.toDouble());
  double get indent => getNum('indent', 0);
  set indent(num v) => putProp('indent', v.toDouble());
  double get endIndent => getNum('endIndent', 0);
  set endIndent(num v) => putProp('endIndent', v.toDouble());
  String get caption => translated(getProp('caption', ''));
  set caption(String v) => putProp('caption', v);

  @override
  Widget createWidget(BuildContext context) {
    final c = radResolveColor(fontColor ?? color);
    final th = _safe(thickness, 0, 16, 1);
    final start = _safe(indent, 0, 4096, 0);
    final end = _safe(endIndent, 0, 4096, 0);
    if (orientation == TDividerOrientation.doVertical) {
      return Center(child: VerticalDivider(width: 16, thickness: th, indent: start, endIndent: end, color: c));
    }
    final line = Divider(height: 16, thickness: th, color: c);
    final pad = EdgeInsetsDirectional.only(start: start, end: end);
    if (caption.isEmpty) return Padding(padding: pad, child: Center(child: line));
    return Padding(
      padding: pad,
      child: Row(children: [
        Expanded(child: line),
        Flexible(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(caption, style: textStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
        Expanded(child: line),
      ]),
    );
  }
}
