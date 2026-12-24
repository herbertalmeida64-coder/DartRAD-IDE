// Controlador de texto com realce de sintaxe Dart (cores ao estilo Delphi).
import 'package:flutter/material.dart';

import '../core/lsp_cliente.dart';
import 'code_insight.dart';

class DartCodeController extends TextEditingController implements DiagnosticsHolder {
  DartCodeController({super.text});

  /// Os diagnósticos do servidor de linguagem (Code Insight): sublinhados ondulados.
  List<LspDiagnostic> _diagnostics = const [];
  List<LspDiagnostic> get diagnostics => _diagnostics;

  @override
  set diagnostics(List<LspDiagnostic> value) {
    if (identical(value, _diagnostics) || (value.isEmpty && _diagnostics.isEmpty)) return;
    _diagnostics = value;
    notifyListeners(); // redesenha (o texto não muda)
  }

  /// Cor do sublinhado: vermelho para erros, âmbar para avisos, cinzento para o resto.
  static Color diagnosticColor(int severity) => switch (severity) {
    1 => const Color(0xFFE51400),
    2 => const Color(0xFFBF8803),
    _ => const Color(0xFF808080),
  };

  static final _re = RegExp(
    r"""(//[^\n]*)|(/\*[\s\S]*?(?:\*/|$))|('''[\s\S]*?(?:'''|$))|('(?:\\.|[^'\\\n])*'?)|("(?:\\.|[^"\\\n])*"?)|(@[A-Za-z_]\w*)|(\b\d+(?:\.\d+)?\b)|([A-Za-z_]\w*)""",
  );

  static const _keywords = {
    'abstract', 'as', 'assert', 'async', 'await', 'break', 'case', 'catch',
    'class', 'const', 'continue', 'default', 'do', 'else', 'enum', 'export',
    'extends', 'extension', 'false', 'final', 'finally', 'for', 'get', 'if',
    'implements', 'import', 'in', 'is', 'late', 'library', 'mixin', 'new',
    'null', 'on', 'part', 'required', 'rethrow', 'return', 'set', 'static',
    'super', 'switch', 'this', 'throw', 'true', 'try', 'var', 'void', 'while',
    'with', 'yield', 'sync', 'show', 'hide', 'typedef', 'operator', 'factory',
  };

  static final _types = RegExp(
      r'^(T[A-Z]\w*|String|int|double|bool|num|List|Map|Set|Future|Stream|Color|Colors|DateTime|Duration|Object|dynamic|Widget|Iterable)$');

  // Tema claro: as cores clássicas do editor do Delphi (palavras reservadas
  // a azul-marinho e negrito, comentários a verde e itálico).
  static const comment =
      TextStyle(color: Color(0xFF2E7D32), fontStyle: FontStyle.italic);
  static const string = TextStyle(color: Color(0xFF1A3FB8));
  static const keyword =
      TextStyle(color: Color(0xFF000080), fontWeight: FontWeight.bold);
  static const type = TextStyle(color: Color(0xFF00707A));
  static const number = TextStyle(color: Color(0xFF8B0057));
  static const annotation = TextStyle(color: Color(0xFF7A5A00));

  // Tema escuro: os mesmos papéis, com cores que se leem em fundo escuro.
  static const commentDark =
      TextStyle(color: Color(0xFF7FB77E), fontStyle: FontStyle.italic);
  static const stringDark = TextStyle(color: Color(0xFFE0A070));
  static const keywordDark =
      TextStyle(color: Color(0xFF6CB2F5), fontWeight: FontWeight.bold);
  static const typeDark = TextStyle(color: Color(0xFF4EC9B0));
  static const numberDark = TextStyle(color: Color(0xFFD7A6F0));
  static const annotationDark = TextStyle(color: Color(0xFFD9C27A));

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final t = text;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final comment = dark ? commentDark : DartCodeController.comment;
    final string = dark ? stringDark : DartCodeController.string;
    final keyword = dark ? keywordDark : DartCodeController.keyword;
    final type = dark ? typeDark : DartCodeController.type;
    final number = dark ? numberDark : DartCodeController.number;
    final annotation = dark ? annotationDark : DartCodeController.annotation;
    final spans = <TextSpan>[];
    var last = 0;
    for (final m in _re.allMatches(t)) {
      if (m.start > last) spans.add(TextSpan(text: t.substring(last, m.start)));
      final s = m[0]!;
      TextStyle? st;
      if (m[1] != null || m[2] != null) {
        st = comment;
      } else if (m[3] != null || m[4] != null || m[5] != null) {
        st = string;
      } else if (m[6] != null) {
        st = annotation;
      } else if (m[7] != null) {
        st = number;
      } else if (_keywords.contains(s)) {
        st = keyword;
      } else if (_types.hasMatch(s)) {
        st = type;
      }
      spans.add(TextSpan(text: s, style: st));
      last = m.end;
    }
    if (last < t.length) spans.add(TextSpan(text: t.substring(last)));
    return TextSpan(style: style, children: underlineDiagnostics(t, spans, _diagnostics));
  }
}

/// Os intervalos [início, fim) do texto [t] de cada diagnóstico (linhas e colunas em UTF-16).
List<(int, int, int)> diagnosticRanges(String t, List<LspDiagnostic> diagnostics) {
  if (diagnostics.isEmpty) return const [];
  final starts = <int>[0];
  for (var i = 0; i < t.length; i++) {
    if (t.codeUnitAt(i) == 10) starts.add(i + 1);
  }
  int at(int line, int col) {
    if (line >= starts.length) return t.length;
    final end = line + 1 < starts.length ? starts[line + 1] - 1 : t.length;
    return (starts[line] + col).clamp(starts[line], end);
  }

  final out = <(int, int, int)>[];
  for (final d in diagnostics) {
    var a = at(d.line, d.column), b = at(d.endLine, d.endColumn);
    if (b <= a) {
      // Um diagnóstico sem largura (por ex. "falta ;") sublinha o carácter ao lado.
      b = (a + 1).clamp(0, t.length);
      if (b <= a) a = (b - 1).clamp(0, t.length);
    }
    if (b > a) out.add((a, b, d.severity));
  }
  return out;
}

/// Parte [spans] (que cobrem [t] por ordem) nos limites dos diagnósticos e sublinha a ondulado.
List<InlineSpan> underlineDiagnostics(String t, List<TextSpan> spans, List<LspDiagnostic> diagnostics) {
  final ranges = diagnosticRanges(t, diagnostics);
  if (ranges.isEmpty) return spans;
  int? severityAt(int i) {
    int? best;
    for (final (a, b, s) in ranges) {
      if (i >= a && i < b && (best == null || s < best)) best = s;
    }
    return best;
  }

  final cuts = <int>{for (final (a, b, _) in ranges) ...[a, b]};
  final out = <InlineSpan>[];
  var pos = 0;
  for (final s in spans) {
    final text = s.text ?? '';
    var from = 0;
    while (from < text.length) {
      var to = text.length;
      for (final c in cuts) {
        if (c > pos + from && c < pos + to) to = c - pos;
      }
      final sev = severityAt(pos + from);
      final piece = text.substring(from, to);
      out.add(
        sev == null
            ? TextSpan(text: piece, style: s.style)
            : TextSpan(
                text: piece,
                style: (s.style ?? const TextStyle()).copyWith(
                  decoration: TextDecoration.underline,
                  decorationStyle: TextDecorationStyle.wavy,
                  decorationColor: DartCodeController.diagnosticColor(sev),
                ),
              ),
      );
      from = to;
    }
    pos += text.length;
  }
  return out;
}
