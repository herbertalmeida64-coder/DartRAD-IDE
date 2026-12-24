// Design tokens: ler ficheiros JSON de tokens (W3C Design Tokens, Tokens Studio
// para Figma e Variables do Figma), resolver os aliases e propor como cada token
// passa para o tema do projeto (Ferramentas ▸ Importar tema (design tokens)…).
//
// Só Dart puro (sem Flutter), para se testar sem janela; o diálogo está em
// lib/ui/tokens_dialog.dart e a aplicação ao projeto em
// StudioController.applyDesignTokens (o mesmo caminho das Opções do projeto).
import 'dart:convert';

import 'model.dart';

// -----------------------------------------------------------------------------
// Ficheiro e tokens
// -----------------------------------------------------------------------------

/// Formatos de ficheiro reconhecidos.
enum TokenFormat {
  w3c('W3C Design Tokens'),
  tokensStudio('Tokens Studio'),
  figma('Figma Variables');

  const TokenFormat(this.label);
  final String label;
}

/// Porque é que um ficheiro não se lê.
enum TokenFileProblem { invalidJson, noTokens }

class DesignTokensException implements Exception {
  const DesignTokensException(this.problem, [this.detail = '']);
  final TokenFileProblem problem;
  final String detail;

  @override
  String toString() => 'DesignTokensException(${problem.name}${detail.isEmpty ? '' : ': $detail'})';
}

/// Um token tal como vem no ficheiro (o valor ainda pode ser um alias).
class DesignToken {
  DesignToken({required this.path, required this.type, required this.rawType, required this.raw, this.mode, this.set})
    : key = _keyOf(path);

  /// Caminho com os grupos, separados por pontos: 'color.brand.primary'.
  final String path;

  /// O caminho sem os segmentos de modo ('light.color.bg' → 'color.bg'): junta as
  /// versões de cada modo do mesmo token.
  final String key;

  /// Tipo normalizado: color, fontFamily, typography, dimension, number, string,
  /// boolean, shadow, other, ou '' (desconhecido: vem do alias ou do valor).
  final String type;

  /// Tipo como vinha no ficheiro ('fontFamilies', 'COLOR'…).
  final String rawType;

  /// O valor como vinha no ficheiro (pode ser um alias '{color.primary}').
  final Object? raw;

  /// 'light', 'dark', outro nome de modo do Figma, ou null (vale para todos os modos).
  final String? mode;

  /// Set do Tokens Studio ou coleção do Figma (só para mostrar).
  final String? set;

  @override
  String toString() => '$path${mode == null ? '' : ' [$mode]'} = $raw';
}

/// Um token com o valor resolvido para um modo.
class ResolvedToken {
  ResolvedToken(this.token, this.type, this.value, {this.aliasOf, this.unresolved = false});

  final DesignToken token;

  /// Tipo normalizado (o do token, o do alvo do alias, ou o deduzido do valor).
  final String type;

  /// Valor resolvido: as cores em '#RRGGBB' (ou '#AARRGGBB' com transparência), as
  /// fontes como texto ou lista, a tipografia como mapa.
  final Object? value;

  /// Para onde apontava, se era um alias ('color.purple.600').
  final String? aliasOf;

  /// O alias não se resolveu (não existe ou é circular).
  final bool unresolved;

  String get path => token.path;
  String get key => token.key;

  /// A cor em '#RRGGBB' / '#AARRGGBB' (null se não for uma cor que se leia).
  String? get color {
    final v = value;
    return type == 'color' && v is String && _hexOut.hasMatch(v) ? v : null;
  }

  static final _hexOut = RegExp(r'^#([0-9A-F]{6}|[0-9A-F]{8})$');

  /// A família da fonte (dos tokens fontFamily e typography; null se não houver).
  String? get fontFamily => switch (type) {
    'fontFamily' => _firstFamily(value),
    'typography' => value is Map ? _firstFamily((value as Map)['fontFamily']) : null,
    _ => null,
  };

  /// O valor numa linha curta, para mostrar.
  String get displayValue {
    final v = value;
    if (v == null) return unresolved ? '{${aliasOf ?? '?'}}' : '';
    if (v is String) return v;
    if (v is num) return _num(v);
    if (type == 'typography' && v is Map) {
      return [?fontFamily, if (v['fontSize'] case final s?) '$s', if (v['fontWeight'] case final w?) '$w'].join(' · ');
    }
    if (v is List) return v.map((e) => e is String ? e : jsonEncode(e)).join(', ');
    return jsonEncode(v);
  }

  @override
  String toString() => '$path = $displayValue';
}

/// Um ficheiro de tokens lido.
class TokenFile {
  TokenFile(this.format, this.tokens);

  final TokenFormat format;
  final List<DesignToken> tokens;

  /// Os modos do ficheiro: 'light' e 'dark' primeiro, depois os outros pela ordem.
  List<String> get modes {
    final seen = <String>{for (final t in tokens) ?t.mode};
    // Só com variantes escuras (por ex. $extensions.mode.dark do W3C): o valor base
    // é o do modo claro.
    if (seen.contains('dark') && !seen.contains('light') && tokens.any((t) => t.mode == null)) seen.add('light');
    return [
      if (seen.contains('light')) 'light',
      if (seen.contains('dark')) 'dark',
      for (final m in seen)
        if (m != 'light' && m != 'dark') m,
    ];
  }

  /// O modo que se usa por omissão: o claro (o DartRAD gera o escuro a partir das
  /// cores do claro), senão o primeiro.
  String? get defaultMode {
    final m = modes;
    return m.isEmpty ? null : m.first;
  }

  /// Os tokens tal como ficam em [mode]: um por [DesignToken.key] (a versão desse
  /// modo, ou a que vale para todos), com os aliases resolvidos nesse modo.
  List<ResolvedToken> view([String? mode]) {
    final byKey = <String, List<DesignToken>>{};
    for (final t in tokens) {
      byKey.putIfAbsent(t.key, () => []).add(t);
    }
    final r = _Resolver(this, mode);
    return [
      for (final group in byKey.values)
        if (_pick(group, mode, strict: true) case final t?) r.resolve(t),
    ];
  }

  // Índices para os aliases.
  late final Map<String, List<DesignToken>> _byPath = _index((t) => t.path);
  late final Map<String, List<DesignToken>> _byKey = _index((t) => t.key);

  Map<String, List<DesignToken>> _index(String Function(DesignToken) k) {
    final m = <String, List<DesignToken>>{};
    for (final t in tokens) {
      m.putIfAbsent(k(t), () => []).add(t);
    }
    return m;
  }

  /// Os tokens a que [ref] ('color.primary') pode referir-se: pelo caminho, pelo
  /// caminho sem modo, ou pelo fim do caminho (aliases escritos sem o grupo de cima).
  List<DesignToken> _find(String ref) {
    final r = ref.trim();
    final direct = _byPath[r] ?? _byKey[r];
    if (direct != null) return direct;
    final tail = '.$r';
    return [
      for (final t in tokens)
        if (t.path.endsWith(tail) || t.key.endsWith(tail)) t,
    ];
  }
}

/// Escolhe, de [group], a versão para [mode]: a desse modo, senão a que vale para
/// todos; sem [strict], também a do modo claro ou a primeira.
DesignToken? _pick(List<DesignToken> group, String? mode, {bool strict = false}) {
  if (group.isEmpty) return null;
  for (final t in group) {
    if (t.mode == mode) return t;
  }
  for (final t in group) {
    if (t.mode == null) return t;
  }
  if (mode == null || !strict) {
    for (final t in group) {
      if (t.mode == 'light') return t;
    }
    return group.first;
  }
  return null;
}

class _Resolver {
  _Resolver(this.file, this.mode);
  final TokenFile file;
  final String? mode;
  final Map<DesignToken, ResolvedToken> _done = Map.identity();
  final Set<DesignToken> _busy = Set.identity();

  static final _full = RegExp(r'^\s*\{([^{}]+)\}\s*$');
  static final _inner = RegExp(r'\{([^{}]+)\}');

  ResolvedToken resolve(DesignToken t) {
    final done = _done[t];
    if (done != null) return done;
    if (!_busy.add(t)) return ResolvedToken(t, t.type, null, unresolved: true); // circular
    String? aliasOf;
    var unresolved = false;
    var type = t.type;
    Object? value;
    final raw = t.raw;
    final m = raw is String ? _full.firstMatch(raw) : null;
    if (m != null) {
      aliasOf = m.group(1)!.trim();
      final target = _target(aliasOf);
      if (target == null || target.unresolved) {
        unresolved = true;
      } else {
        value = target.value;
        if (type.isEmpty) type = target.type;
      }
    } else {
      final (v, bad) = _deep(raw);
      value = v;
      unresolved = bad;
      // O valor do alvo de um alias já vem normalizado ('#AARRGGBB' não se volta a ler
      // como o '#RRGGBBAA' do CSS); só se lê a cor escrita no próprio token.
      if (type == 'color' && value != null) {
        value = parseTokenColor(value) ?? value;
      } else if (type.isEmpty) {
        type = _inferType(t.path, value);
        if (type == 'color') value = parseTokenColor(value);
      }
    }
    if (type.isEmpty && !unresolved) type = _inferType(t.path, value);
    _busy.remove(t);
    return _done[t] = ResolvedToken(t, type, value, aliasOf: aliasOf, unresolved: unresolved);
  }

  ResolvedToken? _target(String ref) {
    final t = _pick(file._find(ref), mode);
    return t == null ? null : resolve(t);
  }

  /// Resolve aliases dentro de mapas, listas e textos ('rgba({color.black}, .5)').
  (Object?, bool) _deep(Object? raw) {
    var bad = false;
    Object? go(Object? v) {
      if (v is String) {
        final m = _full.firstMatch(v);
        if (m != null) {
          final t = _target(m.group(1)!);
          if (t == null || t.unresolved) {
            bad = true;
            return v;
          }
          return t.value;
        }
        if (!v.contains('{')) return v;
        return v.replaceAllMapped(_inner, (mm) {
          final t = _target(mm.group(1)!);
          if (t == null || t.unresolved || t.value == null) {
            bad = true;
            return mm.group(0)!;
          }
          final tv = t.value;
          return tv is String ? tv : (tv is num ? _num(tv) : jsonEncode(tv));
        });
      }
      if (v is Map) return {for (final e in v.entries) '${e.key}': go(e.value)};
      if (v is List) return [for (final e in v) go(e)];
      return v;
    }

    final r = go(raw);
    return (r, bad);
  }
}

String _inferType(String path, Object? value) {
  if (parseTokenColor(value) != null) return 'color';
  if (value is num) return 'number';
  if (value is bool) return 'boolean';
  if (value is String) {
    final w = tokenWords(path);
    if (w.contains('font') && (w.contains('family') || w.contains('face'))) return 'fontFamily';
    if (w.contains('fontfamily')) return 'fontFamily';
    return 'string';
  }
  if (value is Map && value.containsKey('fontFamily')) return 'typography';
  return 'other';
}

String _num(num v) => v == v.roundToDouble() ? v.round().toString() : v.toString();

/// A primeira família de uma lista de fontes ('"Inter", sans-serif' → 'Inter'),
/// passando por cima das genéricas do CSS.
String? _firstFamily(Object? v) {
  final List<Object?> items = v is List ? v : (v is String ? v.split(',') : const []);
  const generic = {
    'serif',
    'sans-serif',
    'monospace',
    'cursive',
    'fantasy',
    'system-ui',
    'ui-sans-serif',
    'ui-serif',
    'ui-monospace',
    '-apple-system',
    'blinkmacsystemfont',
    'inherit',
    'initial',
  };
  for (final i in items) {
    if (i is! String) continue;
    final s = i.trim().replaceAll(RegExp(r'''^['"]|['"]$'''), '').trim();
    if (s.isEmpty || generic.contains(s.toLowerCase())) continue;
    return s;
  }
  return null;
}

// -----------------------------------------------------------------------------
// Cores
// -----------------------------------------------------------------------------

String _h2(int v) => v.clamp(0, 255).toRadixString(16).padLeft(2, '0').toUpperCase();

String _hex255(int r, int g, int b, [int a = 255]) =>
    a >= 255 ? '#${_h2(r)}${_h2(g)}${_h2(b)}' : '#${_h2(a)}${_h2(r)}${_h2(g)}${_h2(b)}';

int _ch(num x) => (x.clamp(0, 1) * 255).round();

/// Cor com canais de 0 a 1 (como as do Figma) em '#RRGGBB', ou '#AARRGGBB' se
/// tiver transparência (o formato do DartRAD).
String rgbaToHex(num r, num g, num b, [num a = 1]) => _hex255(_ch(r), _ch(g), _ch(b), _ch(a));

/// Lê uma cor de um token: '#RGB', '#RGBA', '#RRGGBB', '#RRGGBBAA' (CSS: a
/// transparência no fim), rgb()/rgba(), hsl()/hsla(), 'transparent', o objeto
/// {r, g, b, a} do Figma (0–1 ou 0–255) e o objeto de cor do W3C
/// ({colorSpace, components, alpha, hex}). Devolve '#RRGGBB' / '#AARRGGBB', ou null.
String? parseTokenColor(Object? v) {
  if (v is Map) {
    num? n(Object? x) => x is num ? x : null;
    final alpha = n(v['alpha']) ?? n(v['a']);
    final comps = v['components'];
    final space = '${v['colorSpace'] ?? 'srgb'}'.toLowerCase();
    if (comps is List && comps.length >= 3 && comps.take(3).every((c) => c is num) && space == 'srgb') {
      return rgbaToHex(comps[0] as num, comps[1] as num, comps[2] as num, alpha ?? 1);
    }
    if (v['hex'] is String) {
      final h = parseTokenColor(v['hex']);
      if (h == null || alpha == null || alpha >= 1) return h;
      final rgb = h.length == 9 ? h.substring(3) : h.substring(1);
      return '#${_h2(_ch(alpha))}$rgb';
    }
    final r = n(v['r']), g = n(v['g']), b = n(v['b']);
    if (r == null || g == null || b == null) return null;
    final scale = (r > 1 || g > 1 || b > 1) ? 255 : 1;
    var a = alpha ?? 1;
    if (a > 1) a = a / 255;
    return rgbaToHex(r / scale, g / scale, b / scale, a);
  }
  if (v is! String) return null;
  final s = v.trim().toLowerCase();
  if (s == 'transparent') return '#00000000';
  final hex = RegExp(r'^#([0-9a-f]{3,4}|[0-9a-f]{6}|[0-9a-f]{8})$').firstMatch(s);
  if (hex != null) {
    var h = hex.group(1)!;
    if (h.length <= 4) h = h.split('').map((c) => '$c$c').join();
    int at(int i) => int.parse(h.substring(i, i + 2), radix: 16);
    return _hex255(at(0), at(2), at(4), h.length == 8 ? at(6) : 255);
  }
  final fn = RegExp(r'^(rgba?|hsla?)\((.*)\)$').firstMatch(s);
  if (fn == null) return null;
  final parts = fn.group(2)!.split(RegExp(r'[\s,/]+')).where((p) => p.isNotEmpty).toList();
  if (parts.length < 3) return null;
  double? val(String p, double full) {
    if (p.endsWith('%')) {
      final x = double.tryParse(p.substring(0, p.length - 1));
      return x == null ? null : x / 100 * full;
    }
    return double.tryParse(p.replaceAll(RegExp(r'deg$'), ''));
  }

  final a = parts.length > 3 ? val(parts[3], 1) : 1.0;
  if (a == null) return null;
  if (fn.group(1)!.startsWith('rgb')) {
    final r = val(parts[0], 255), g = val(parts[1], 255), b = val(parts[2], 255);
    if (r == null || g == null || b == null) return null;
    return rgbaToHex(r / 255, g / 255, b / 255, a);
  }
  final hh = val(parts[0], 360), ss = val(parts[1], 1), ll = val(parts[2], 1);
  if (hh == null || ss == null || ll == null) return null;
  final (r, g, b) = _hslToRgb(hh % 360, ss.clamp(0, 1).toDouble(), ll.clamp(0, 1).toDouble());
  return rgbaToHex(r, g, b, a);
}

(double, double, double) _hslToRgb(double h, double s, double l) {
  final c = (1 - (2 * l - 1).abs()) * s;
  final hp = h / 60;
  final x = c * (1 - ((hp % 2) - 1).abs());
  final (r1, g1, b1) = switch (hp) {
    < 1 => (c, x, 0.0),
    < 2 => (x, c, 0.0),
    < 3 => (0.0, c, x),
    < 4 => (0.0, x, c),
    < 5 => (x, 0.0, c),
    _ => (c, 0.0, x),
  };
  final m = l - c / 2;
  return (r1 + m, g1 + m, b1 + m);
}

// -----------------------------------------------------------------------------
// Leitura
// -----------------------------------------------------------------------------

/// Lê um ficheiro de design tokens (texto JSON).
TokenFile parseDesignTokens(String text) {
  Object? json;
  try {
    json = jsonDecode(text.startsWith('﻿') ? text.substring(1) : text);
  } on FormatException catch (e) {
    throw DesignTokensException(TokenFileProblem.invalidJson, e.message);
  }
  return parseDesignTokensJson(json);
}

/// Como [parseDesignTokens], a partir do JSON já descodificado.
TokenFile parseDesignTokensJson(Object? json) {
  if (json is! Map) throw const DesignTokensException(TokenFileProblem.noTokens);
  final format = detectTokenFormat(json);
  if (format == null) throw const DesignTokensException(TokenFileProblem.noTokens);
  final tokens = switch (format) {
    TokenFormat.figma => _parseFigma(json),
    TokenFormat.tokensStudio => _parseTokensStudio(json),
    TokenFormat.w3c => _parseW3c(json),
  };
  if (tokens.isEmpty) throw const DesignTokensException(TokenFileProblem.noTokens);
  return TokenFile(format, tokens);
}

/// O formato de [json], ou null se não parecer um ficheiro de tokens.
TokenFormat? detectTokenFormat(Map json) {
  final meta = json['meta'] is Map ? json['meta'] as Map : json;
  if (meta['variables'] != null && (meta['variableCollections'] != null || meta['collections'] != null)) {
    return TokenFormat.figma;
  }
  final colls = json['collections'];
  if (colls is List && colls.any((c) => c is Map && c['modes'] != null)) return TokenFormat.figma;
  var w3c = 0, ts = 0;
  void scan(Object? v, int depth) {
    if (v is! Map || depth > 12) return;
    if (v.containsKey(r'$value')) {
      w3c++;
      return;
    }
    if (v.containsKey('value') && (v.containsKey('type') || v['value'] is! Map)) {
      ts++;
      return;
    }
    for (final e in v.entries) {
      scan(e.value, depth + 1);
    }
  }

  scan(json, 0);
  if (w3c == 0 && ts == 0) return null;
  return w3c >= ts ? TokenFormat.w3c : TokenFormat.tokensStudio;
}

/// Tipo normalizado a partir do do ficheiro.
String normalizeTokenType(String? t) {
  final s = (t ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
  return switch (s) {
    '' => '',
    'color' || 'colour' => 'color',
    'fontfamily' || 'fontfamilies' => 'fontFamily',
    'typography' => 'typography',
    'dimension' ||
    'sizing' ||
    'size' ||
    'spacing' ||
    'borderradius' ||
    'radius' ||
    'borderwidth' ||
    'fontsize' ||
    'fontsizes' ||
    'lineheight' ||
    'lineheights' ||
    'letterspacing' ||
    'paragraphspacing' => 'dimension',
    'number' || 'float' || 'opacity' || 'fontweight' || 'fontweights' || 'duration' => 'number',
    'string' || 'text' => 'string',
    'boolean' || 'bool' => 'boolean',
    'shadow' || 'boxshadow' => 'shadow',
    _ => 'other',
  };
}

/// O modo pelo nome ('Dark mode' → 'dark', 'Light' → 'light'; os outros ficam com o nome).
String normalizeTokenMode(String name) {
  final l = name.toLowerCase();
  if (l.contains('dark') || l == 'night' || l == 'escuro') return 'dark';
  if (l.contains('light') || l == 'day' || l == 'claro') return 'light';
  return name.trim();
}

const _modeSegments = {
  'light',
  'dark',
  'light-mode',
  'dark-mode',
  'lightmode',
  'darkmode',
  'light_mode',
  'dark_mode',
  'claro',
  'escuro',
};

/// O modo indicado por um segmento do caminho ('dark.color.bg' → 'dark').
String? _modeInPath(String path) {
  for (final s in path.split('.')) {
    if (_modeSegments.contains(s.toLowerCase())) return normalizeTokenMode(s);
  }
  return null;
}

String _keyOf(String path) {
  final segs = path.split('.');
  final kept = [
    for (final s in segs)
      if (!_modeSegments.contains(s.toLowerCase())) s,
  ];
  return kept.isEmpty ? path : kept.join('.');
}

String _join(List<String> path) => path.map((s) => s.trim()).where((s) => s.isNotEmpty).join('.');

// ---- W3C (Design Tokens Community Group) -------------------------------------

List<DesignToken> _parseW3c(Map json) {
  final out = <DesignToken>[];
  void walk(Map node, List<String> path, String? inherited) {
    final groupType = node[r'$type'] is String ? node[r'$type'] as String : inherited;
    if (node.containsKey(r'$value')) {
      final p = _join(path);
      final type = normalizeTokenType(groupType);
      final pathMode = _modeInPath(p);
      out.add(DesignToken(path: p, type: type, rawType: groupType ?? '', raw: node[r'$value'], mode: pathMode));
      // Modos em $extensions: {"mode": {"light": …, "dark": …}} (como no Cobalt/Terrazzo).
      final ext = node[r'$extensions'];
      if (ext is Map) {
        Map? modes = ext['mode'] is Map ? ext['mode'] as Map : (ext['modes'] is Map ? ext['modes'] as Map : null);
        if (modes == null) {
          for (final v in ext.values) {
            if (v is Map && (v['mode'] is Map || v['modes'] is Map)) {
              modes = (v['mode'] ?? v['modes']) as Map;
              break;
            }
          }
        }
        for (final e in (modes ?? const {}).entries) {
          final m = normalizeTokenMode('${e.key}');
          if (m == pathMode) continue;
          out.add(DesignToken(path: p, type: type, rawType: groupType ?? '', raw: e.value, mode: m));
        }
      }
      return;
    }
    for (final e in node.entries) {
      final k = '${e.key}';
      if (k.startsWith(r'$') || e.value is! Map) continue;
      walk(e.value as Map, [...path, k], groupType);
    }
  }

  walk(json, const [], null);
  return out;
}

// ---- Tokens Studio para Figma -----------------------------------------------

List<DesignToken> _parseTokensStudio(Map json) {
  final out = <DesignToken>[];
  final hasSets = json.containsKey(r'$themes') || json.containsKey(r'$metadata');

  // Modo de cada set: pelo nome ('theme/dark') ou pelos temas ($themes) que o ligam.
  final themeModes = <String, Set<String>>{};
  final themes = json[r'$themes'];
  if (themes is List) {
    for (final th in themes.whereType<Map>()) {
      final m = normalizeTokenMode('${th['name'] ?? ''}');
      if (m != 'light' && m != 'dark') continue;
      final sets = th['selectedTokenSets'];
      if (sets is! Map) continue;
      for (final e in sets.entries) {
        if (e.value == 'enabled') themeModes.putIfAbsent('${e.key}', () => {}).add(m);
      }
    }
  }
  String? setMode(String set) {
    final byName = normalizeTokenMode(set.split('/').last);
    if (byName == 'light' || byName == 'dark') return byName;
    final fromName = normalizeTokenMode(set);
    if (fromName == 'light' || fromName == 'dark') return fromName;
    final t = themeModes[set];
    return (t != null && t.length == 1) ? t.first : null;
  }

  void walk(Map node, List<String> path, String? set, String? mode) {
    if (node.containsKey('value') && (node.containsKey('type') || node['value'] is! Map)) {
      final p = _join(path);
      final t = node['type'] is String ? node['type'] as String : '';
      out.add(
        DesignToken(
          path: p,
          type: normalizeTokenType(t),
          rawType: t,
          raw: node['value'],
          mode: mode ?? _modeInPath(p),
          set: set,
        ),
      );
      return;
    }
    for (final e in node.entries) {
      final k = '${e.key}';
      if (k.startsWith(r'$') || e.value is! Map) continue;
      walk(e.value as Map, [...path, k], set, mode);
    }
  }

  if (hasSets) {
    final order = (json[r'$metadata'] is Map ? (json[r'$metadata'] as Map)['tokenSetOrder'] : null);
    final names = [
      if (order is List) ...order.whereType<String>(),
      for (final k in json.keys.map((k) => '$k'))
        if (!k.startsWith(r'$') && !(order is List && order.contains(k))) k,
    ];
    for (final s in names) {
      final node = json[s];
      if (node is Map) walk(node, const [], s, setMode(s));
    }
  } else {
    walk(json, const [], null, null);
  }
  return out;
}

// ---- Figma Variables ---------------------------------------------------------

String _figmaType(String rawType, String path) {
  final t = rawType.toUpperCase();
  if (t == 'COLOR') return 'color';
  if (t == 'FLOAT' || t == 'NUMBER') return 'number';
  if (t == 'BOOLEAN') return 'boolean';
  if (t == 'STRING') {
    final w = tokenWords(path);
    return (w.contains('font') && (w.contains('family') || w.contains('face'))) || w.contains('fontfamily')
        ? 'fontFamily'
        : 'string';
  }
  return normalizeTokenType(rawType);
}

String _figmaPath(Object? name) => '${name ?? ''}'.split('/').map((s) => s.trim()).where((s) => s.isNotEmpty).join('.');

List<DesignToken> _parseFigma(Map json) {
  final root = json['meta'] is Map ? json['meta'] as Map : json;
  return root['variables'] != null ? _parseFigmaApi(root) : _parseFigmaPlugin(json);
}

/// O modo de uma coleção do Figma: com um só modo ('Mode 1'), o valor vale para
/// todos, a não ser que o nome diga claro ou escuro.
String? _figmaMode(String name, bool single) {
  final m = normalizeTokenMode(name);
  return single && m != 'light' && m != 'dark' ? null : m;
}

/// Os itens de um mapa {id: {...}} ou de uma lista [{id, ...}].
List<Map> _items(Object? x) => switch (x) {
  Map m => [
    for (final e in m.entries)
      if (e.value is Map) {...e.value as Map, 'id': (e.value as Map)['id'] ?? e.key},
  ],
  List l => l.whereType<Map>().toList(),
  _ => const [],
};

/// Formato da API REST do Figma (GET /v1/files/:key/variables/local) e das
/// exportações que o copiam: coleções com modos e variáveis com valuesByMode.
List<DesignToken> _parseFigmaApi(Map root) {
  final colls = <String, Map>{
    for (final c in _items(root['variableCollections'] ?? root['collections'])) '${c['id']}': c,
  };
  final vars = _items(root['variables']);
  final pathOf = <String, String>{for (final v in vars) '${v['id']}': _figmaPath(v['name'])};
  final out = <DesignToken>[];
  for (final v in vars) {
    final coll = colls['${v['variableCollectionId'] ?? v['collectionId']}'];
    final modeNames = <String, String>{
      for (final m in _items(coll?['modes'])) '${m['modeId'] ?? m['id']}': '${m['name'] ?? m['modeId']}',
    };
    final values = v['valuesByMode'];
    if (values is! Map) continue;
    final path = _figmaPath(v['name']);
    final rawType = '${v['resolvedType'] ?? v['type'] ?? ''}';
    final single = values.length == 1;
    for (final e in values.entries) {
      Object? raw = e.value;
      if (raw is Map && raw['type'] == 'VARIABLE_ALIAS') {
        final target = pathOf['${raw['id']}'];
        raw = target == null ? '{${raw['id']}}' : '{$target}';
      }
      out.add(
        DesignToken(
          path: path,
          type: _figmaType(rawType, path),
          rawType: rawType,
          raw: raw,
          mode: _figmaMode(modeNames['${e.key}'] ?? '${e.key}', single),
          set: coll?['name'] as String?,
        ),
      );
    }
  }
  return out;
}

/// Exportação dos plugins de variáveis: {"collections": [{"name", "modes": [{"name",
/// "variables": [{"name", "type", "value"}]}]}]} (os modos também podem vir num mapa
/// nome → variáveis).
List<DesignToken> _parseFigmaPlugin(Map json) {
  final out = <DesignToken>[];
  for (final coll in _items(json['collections'])) {
    final modesRaw = coll['modes'];
    final modes = <(String, Object?)>[
      if (modesRaw is List)
        for (final m in modesRaw.whereType<Map>()) ('${m['name'] ?? ''}', m['variables']),
      if (modesRaw is Map)
        for (final e in modesRaw.entries) ('${e.key}', e.value),
    ];
    final single = modes.length == 1;
    for (final (modeName, variables) in modes) {
      for (final v in _items(variables)) {
        final path = _figmaPath(v['name']);
        final rawType = '${v['type'] ?? v['resolvedType'] ?? ''}';
        Object? raw = v['value'];
        if (raw is Map && (raw['type'] == 'VARIABLE_ALIAS' || v['isAlias'] == true || raw.containsKey('collection'))) {
          raw = raw['name'] != null ? '{${_figmaPath(raw['name'])}}' : '{${raw['id']}}';
        }
        out.add(
          DesignToken(
            path: path,
            type: _figmaType(rawType, path),
            rawType: rawType,
            raw: raw,
            mode: _figmaMode(modeName, single),
            set: coll['name'] as String?,
          ),
        );
      }
    }
  }
  return out;
}

// -----------------------------------------------------------------------------
// Proposta: token → tema do projeto
// -----------------------------------------------------------------------------

/// Os lugares do tema do projeto que um token pode ocupar.
enum ThemeSlot { seed, secondary, tertiary, error, font }

/// Lugares para as cores.
const colorSlots = [ThemeSlot.seed, ThemeSlot.secondary, ThemeSlot.tertiary, ThemeSlot.error];

/// Porque é que um token fica de fora (não usado).
enum UnusedReason {
  /// Tipo sem lugar no tema (medidas, sombras, números…).
  type,

  /// Cor com um papel que o tema não tem (fundo, texto, contorno, sucesso…): ver [TokenRow.role].
  role,

  /// Candidato a um lugar que outro token ocupou.
  notChosen,

  /// Cor sem papel reconhecido pelo nome (por ex. as da paleta).
  noRole,

  /// Alias que não se resolveu.
  unresolved,
}

/// Uma linha da proposta: um token e o lugar no tema (null = ignorar).
class TokenRow {
  TokenRow(this.token, {this.slot, this.reason, this.role});
  final ResolvedToken token;
  ThemeSlot? slot;

  /// Porque ficou de fora na proposta (null se ocupa um lugar).
  final UnusedReason? reason;

  /// O papel reconhecido no nome ('surface', 'text', 'on'…) quando o tema não o tem.
  final String? role;

  /// Os lugares que este token pode ocupar.
  List<ThemeSlot> get options => [if (token.color != null) ...colorSlots, if (token.fontFamily != null) ThemeSlot.font];

  /// O valor que leva para o tema (cor ou fonte), ou null.
  String? get value => slot == ThemeSlot.font ? token.fontFamily : token.color;
}

/// Os valores do tema de um projeto (os campos do .radproj).
typedef ProjectThemeValues = ({
  String seedColor,
  String secondaryColor,
  String tertiaryColor,
  String errorColor,
  String fontFamily,
  String themeMode,
});

/// O tema atual de [p].
ProjectThemeValues projectThemeOf(RadProject p) => (
  seedColor: p.seedColor,
  secondaryColor: p.secondaryColor,
  tertiaryColor: p.tertiaryColor,
  errorColor: p.errorColor,
  fontFamily: p.fontFamily,
  themeMode: p.themeMode,
);

/// A proposta para um ficheiro, num modo.
class TokenImportPlan {
  TokenImportPlan(this.file, this.mode, this.rows, {this.themeMode});

  final TokenFile file;

  /// O modo de onde vêm os valores (null se o ficheiro não tiver modos).
  final String? mode;
  final List<TokenRow> rows;

  /// O modo do tema a gravar ('system', 'light', 'dark'), ou null = manter o do projeto.
  String? themeMode;

  /// Põe [row] em [slot] (null = ignorar); quem lá estava fica ignorado.
  void assign(TokenRow row, ThemeSlot? slot) {
    if (slot != null) {
      for (final r in rows) {
        if (r.slot == slot && !identical(r, row)) r.slot = null;
      }
    }
    row.slot = slot;
  }

  /// O valor proposto para [slot] (null se nenhum token o ocupa).
  String? valueOf(ThemeSlot slot) {
    for (final r in rows) {
      if (r.slot == slot) return r.value;
    }
    return null;
  }

  /// O tema que fica: o de [current] com os lugares ocupados substituídos.
  ProjectThemeValues apply(ProjectThemeValues current) => (
    seedColor: valueOf(ThemeSlot.seed) ?? current.seedColor,
    secondaryColor: valueOf(ThemeSlot.secondary) ?? current.secondaryColor,
    tertiaryColor: valueOf(ThemeSlot.tertiary) ?? current.tertiaryColor,
    errorColor: valueOf(ThemeSlot.error) ?? current.errorColor,
    fontFamily: valueOf(ThemeSlot.font) ?? current.fontFamily,
    themeMode: themeMode ?? current.themeMode,
  );

  /// Tokens que ocupam um lugar.
  Iterable<TokenRow> get used => rows.where((r) => r.slot != null);
}

/// As palavras de um caminho ('color.brandPrimary-500' → color, brand, primary, 500).
List<String> tokenWords(String path) => path
    .replaceAllMapped(RegExp(r'([a-z0-9])([A-Z])'), (m) => '${m[1]} ${m[2]}')
    .replaceAllMapped(RegExp(r'([a-zA-Z])([0-9])'), (m) => '${m[1]} ${m[2]}')
    .toLowerCase()
    .split(RegExp(r'[^a-z0-9]+'))
    .where((w) => w.isNotEmpty)
    .toList();

const _slotWords = {
  ThemeSlot.seed: {'primary', 'brand'},
  ThemeSlot.secondary: {'secondary'},
  ThemeSlot.tertiary: {'tertiary', 'accent'},
  ThemeSlot.error: {'error', 'danger', 'destructive', 'negative', 'critical'},
};

/// Papéis de cor que o tema do DartRAD não tem (gera-os a partir da cor principal).
const _otherRoles = {
  'surface': 'surface',
  'background': 'background',
  'bg': 'background',
  'canvas': 'background',
  'backdrop': 'background',
  'text': 'text',
  'foreground': 'text',
  'fg': 'text',
  'icon': 'icon',
  'border': 'border',
  'outline': 'border',
  'divider': 'border',
  'stroke': 'border',
  'success': 'success',
  'positive': 'success',
  'warning': 'warning',
  'caution': 'warning',
  'info': 'info',
  'shadow': 'shadow',
  'overlay': 'overlay',
  'scrim': 'overlay',
  'link': 'link',
};

/// Variações (realce, desativado, mais claro…): contam menos do que a cor base.
const _modifiers = {
  'container',
  'variant',
  'hover',
  'hovered',
  'pressed',
  'active',
  'focus',
  'focused',
  'disabled',
  'subtle',
  'muted',
  'inverse',
  'inverted',
  'light',
  'lighter',
  'lightest',
  'dark',
  'darker',
  'darkest',
  'dim',
  'bright',
  'alt',
  'weak',
  'strong',
  'tint',
  'shade',
  'fixed',
  'soft',
  'faded',
  'selected',
  'visited',
};

/// Quanto um token de cor serve para [slot] (0 = não serve), e o papel sem lugar
/// que o nome indica (se houver).
(double, String?) colorSlotScore(ResolvedToken t, ThemeSlot slot) {
  final words = _lastWords(t.key);
  if (words.contains('on')) return (0, 'on'); // onPrimary: o texto por cima da cor
  String? role;
  for (final w in words) {
    if (_otherRoles[w] case final r?) {
      role = r;
      break;
    }
  }
  final mine = _slotWords[slot]!;
  if (!words.any(mine.contains)) return (0, role);
  // Fundos/superfícies "primary/secondary" são hierarquia (o fundo principal), não a cor
  // da marca; já 'bg-brand' ou 'surface-error' são a cor. Textos e contornos nunca.
  if (role != null) {
    final hierarchy =
        words.any({'primary', 'secondary', 'tertiary'}.contains) &&
        !words.any({'brand', 'accent', 'error', 'danger', 'destructive', 'negative', 'critical'}.contains);
    if ((role != 'background' && role != 'surface') || hierarchy) return (0, role);
  }
  var score = 10.0;
  // A palavra mais específica ganha: 'brand.secondary' é a secundária.
  if (slot == ThemeSlot.seed && _slotWords.entries.any((e) => e.key != ThemeSlot.seed && words.any(e.value.contains))) {
    score = 3;
  }
  if (role != null) score -= 4;
  for (final w in words) {
    if (_modifiers.contains(w)) score -= 5;
    final n = int.tryParse(w);
    if (n != null && n >= 50 && n <= 1000) score -= (n - 500).abs() / 100;
  }
  if (words.any({'default', 'base', 'main'}.contains)) score += 1;
  if (t.aliasOf != null) score += 2; // tokens semânticos (que apontam para a paleta) primeiro
  score -= words.length * 0.2;
  return (score > 0 ? score : 0.01, null);
}

/// Quanto um token com fonte serve para a fonte da aplicação.
double fontScore(ResolvedToken t) {
  if (t.fontFamily == null) return 0;
  final words = _lastWords(t.key);
  var score = t.type == 'fontFamily' ? 10.0 : 8.0;
  if (words.any({'body', 'base', 'text', 'default', 'sans', 'primary', 'regular', 'paragraph', 'ui'}.contains)) {
    score += 3;
  }
  if (words.any({'mono', 'code', 'monospace'}.contains)) score -= 4;
  if (words.any({'heading', 'display', 'title', 'headline', 'serif'}.contains)) score -= 2;
  return score;
}

/// As palavras dos últimos 3 segmentos (os de cima costumam ser 'color', 'tokens'…).
List<String> _lastWords(String key) {
  final segs = key.split('.');
  return tokenWords(segs.sublist(segs.length > 3 ? segs.length - 3 : 0).join('.'));
}

/// Propõe o lugar de cada token de [file] no modo [mode] (por omissão
/// [TokenFile.defaultMode]): a cor principal ('primary', 'brand'), a secundária,
/// a terciária ('tertiary', 'accent'), a de erro ('error', 'danger') e a fonte.
TokenImportPlan proposeTokenMapping(TokenFile file, {String? mode}) {
  final m = mode ?? file.defaultMode;
  final tokens = file.view(m);
  final rows = <TokenRow>[];
  final candidates = <(int row, ThemeSlot slot, double score)>[];
  final roles = <int, String>{};
  for (var i = 0; i < tokens.length; i++) {
    final t = tokens[i];
    if (t.color != null) {
      for (final s in colorSlots) {
        final (score, role) = colorSlotScore(t, s);
        if (role != null) roles[i] ??= role;
        if (score > 0) candidates.add((i, s, score));
      }
    } else if (fontScore(t) > 0) {
      candidates.add((i, ThemeSlot.font, fontScore(t)));
    }
  }
  candidates.sort((a, b) {
    final c = b.$3.compareTo(a.$3);
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  final chosen = <int, ThemeSlot>{};
  final taken = <ThemeSlot>{};
  for (final (i, s, _) in candidates) {
    if (chosen.containsKey(i) || taken.contains(s)) continue;
    chosen[i] = s;
    taken.add(s);
  }
  final isCandidate = {for (final c in candidates) c.$1};
  for (var i = 0; i < tokens.length; i++) {
    final t = tokens[i];
    final slot = chosen[i];
    UnusedReason? reason;
    if (slot == null) {
      if (t.unresolved) {
        reason = UnusedReason.unresolved;
      } else if (t.color == null && t.fontFamily == null) {
        reason = UnusedReason.type;
      } else if (isCandidate.contains(i)) {
        reason = UnusedReason.notChosen;
      } else if (roles[i] != null) {
        reason = UnusedReason.role;
      } else {
        reason = UnusedReason.noRole;
      }
    }
    rows.add(TokenRow(t, slot: slot, reason: reason, role: slot == null ? roles[i] : null));
  }
  // Primeiro os que ocupam um lugar (pela ordem dos lugares), depois os outros pela
  // ordem do ficheiro.
  final ordered = [
    for (final s in ThemeSlot.values) ...rows.where((r) => r.slot == s),
    ...rows.where((r) => r.slot == null),
  ];
  // Claro e escuro no ficheiro: a app segue o sistema (o DartRAD gera o escuro a partir
  // das cores); só escuro: a app fica escura; de resto mantém-se o modo do projeto.
  final modes = file.modes;
  final themeMode = modes.contains('light') && modes.contains('dark') ? 'system' : (m == 'dark' ? 'dark' : null);
  return TokenImportPlan(file, m, ordered, themeMode: themeMode);
}
