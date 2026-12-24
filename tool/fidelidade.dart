// Fidelidade dos ecrãs convertidos pelo importador: compara cada formulário com o ecrã original.
//
//   dart run tool/fidelidade.dart [--projeto a,b] [--saida <pasta>] [--tolerancia N]
//                                 [--reutilizar] [--paralelo N] [--letra-de-teste] [--execucao-oficial]
//
// O QUE FAZ: para cada projeto pedido, corre o portão (tool/portao.dart) nesse projeto, com
// --guardar-build, numa pasta à parte. O portão importa o projeto e deixa em test/portao/ um
// teste por formulário, que já sabe montar o formulário (o tema e as localizações do projeto, os
// Providers ou o arnês, os valores de exemplo dos parâmetros). A partir de cada um desses testes
// esta ferramenta escreve dois, em test/fidelidade/: um abre o formulário CONVERTIDO e o outro o
// ecrã ORIGINAL, com a mesma app à volta, a 400×1000 e a 1280×900. Cada teste percorre a árvore
// de render e guarda o que está de facto à vista (cortado pela janela e pelos antepassados que
// cortam: listas que rolam, ClipRect): os textos e os ícones com o retângulo das letras e a cor,
// as caixas pintadas (cartões, botões, campos: cor, borda) e a cor de fundo da página.
//
// A MEDIDA segue duas fontes:
// - os tipos de defeito são os do GVT (ICSE 2018): em falta, a mais, deslocado, tamanho
//   diferente, texto diferente, cor diferente, com 5 px de limiar por omissão;
// - as quatro notas por ecrã são as do Design2Code (metrics/visual_score.py), sem a quinta
//   (CLIP, que precisa de imagens): blocos emparelhados (por área), texto, posição e cor.
// Os textos emparelham-se pelo conteúdo: os iguais primeiro (pela ordem de leitura, ou pelo mais
// próximo quando o número difere) e os restantes pela semelhança, largando os pares abaixo de 0,5.
//
// NÃO FECHA NADA: é só medida. Sai sempre com 0, salvo argumentos errados (2).
//
// OPÇÕES:
//   --projeto a,b      os projetos (o nome que têm na tabela do portão: padroes, form_app…).
//                      Sem ela, os de tool/banco/rapido.txt e os de test/importador_corpus/.
//   --saida pasta      onde ficam o relatório e as cópias (por omissão, uma pasta nova por corrida
//                      na pasta temporária; com --reutilizar ou --so-comparar é obrigatória).
//   --tolerancia N     diferença, em píxeis lógicos, a partir da qual a posição ou o tamanho
//                      contam como diferentes (5 por omissão).
//   --reutilizar       não volta a correr o portão nos projetos que já estão na pasta de saída.
//   --paralelo N       passa ao portão (por omissão 1: a máquina costuma estar ocupada).
//   --letra-de-teste   mede com a letra de teste do Flutter (cada letra é um quadrado) em vez de
//                      uma letra verdadeira. As quebras de linha deixam de ser as da app.
//   --banco            os projetos de tool/banco/projetos.txt (o banco todo) e os do corpus, em vez
//                      dos de rapido.txt (quando não se dá --projeto).
//   --so-comparar      não volta a correr os testes: compara outra vez as medidas que já estão
//                      na pasta de saída (depois de mudar a comparação ou o relatório).
//
// A LETRA: nos testes do Flutter a letra de omissão é a `FlutterTest`, em que cada letra é um
// quadrado, e o texto muda de linha noutros sítios. A ferramenta carrega as fontes do pubspec do
// projeto e, para a letra de omissão do tema (Roboto), a Segoe UI do Windows, que é a que uma
// app Flutter usa no Windows. Sem essa letra na máquina, mede com a de teste e di-lo no relatório.
//
// O QUE FICA NA PASTA DE SAÍDA: fidelidade.md e fidelidade.json; em portao/ o que o portão deixa
// (com as cópias dos projetos em portao/projetos/<projeto>); em cada cópia, test/fidelidade/ (os
// testes gerados), _fidelidade/ (as medidas, um JSON por ecrã, variante e tamanho) e
// _fidelidade.jsonl (a saída do `flutter test`).
//
// O QUE NÃO VÊ: o que não passa por estas duas fontes.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:path/path.dart' as p;

import 'banco_importacao.dart' as banco;

// ---------------------------------------------------------------- a comparação (Dart puro)

/// Um texto visível (ou um ícone), o retângulo global das letras dele (píxeis lógicos, cortado
/// ao que se vê) e a cor ('#AARRGGBB'), quando se sabe.
class TextBox {
  const TextBox(this.text, this.x, this.y, this.w, this.h, {this.color, this.owner, this.ownerW, this.ownerH});

  /// [side]: de que lado é a medida: 'o' = original (o dono é o widget do projeto), 'k' =
  /// convertido (o dono é o componente DartRAD).
  factory TextBox.fromJson(Map<String, Object?> j, {String side = 'o'}) => TextBox(
    '${j['t']}',
    (j['x']! as num).toDouble(),
    (j['y']! as num).toDouble(),
    (j['w']! as num).toDouble(),
    (j['h']! as num).toDouble(),
    color: j['c'] as String?,
    owner: j[side] as String?,
    ownerW: (j['${side}w'] as num?)?.toDouble(),
    ownerH: (j['${side}h'] as num?)?.toDouble(),
  );

  final String text;
  final double x, y, w, h;
  final String? color;

  /// De quem é o texto: no original, o widget do projeto que o pôs lá (`CheckboxListTile`); no
  /// convertido, o componente que o desenha (`TCheckBox`). E o tamanho desse dono.
  final String? owner;
  final double? ownerW, ownerH;

  double get area => w * h;

  List<double> get rect => [x, y, w, h];

  /// [side]: 'de' se o texto é do original, 'para' se é do convertido.
  Map<String, Object?> toJson([String side = 'de']) => {
    't': label(text),
    'x': x,
    'y': y,
    'w': w,
    'h': h,
    side: ?owner,
    if (ownerH != null) '${side}Altura': ownerH,
  };

  @override
  String toString() => '"${label(text)}" ${_box(rect)}';
}

/// Dois textos que são o mesmo, um no original e outro no convertido.
class TextPair {
  TextPair(this.original, this.converted, this.similarity);
  final TextBox original, converted;

  /// Quão parecidos são os dois textos, de 0 a 1 (1 = iguais).
  final double similarity;

  double get dx => converted.x - original.x;
  double get dy => converted.y - original.y;
  double get dw => converted.w - original.w;
  double get dh => converted.h - original.h;

  bool moved(double tolerance) => dx.abs() > tolerance || dy.abs() > tolerance;
  bool resized(double tolerance) => dw.abs() > tolerance || dh.abs() > tolerance;
  bool get textDiffers => similarity < 1;

  /// A diferença de cor (ΔE no espaço CIELAB; 0 = igual, 100 = preto e branco), ou null se não
  /// se sabe a cor de um dos lados.
  double? get colorDelta =>
      original.color == null || converted.color == null ? null : colorDistance(original.color!, converted.color!);

  /// O que mudou na posição, por extenso: "x +14, y −52".
  String get movedBy => [_diff('x', dx), _diff('y', dy)].where((s) => s.isNotEmpty).join(', ');

  /// O que mudou no tamanho, por extenso: "altura −74".
  String get resizedBy => [_diff('largura', dw), _diff('altura', dh)].where((s) => s.isNotEmpty).join(', ');

  /// [typical]: o desvio em números redondos, para o relatório achar o mais comum de cada causa.
  Map<String, Object?> toJson(String what, {String? typical}) => {
    't': label(original.text),
    'original': original.rect,
    'convertido': converted.rect,
    'oQue': what,
    'tipico': ?typical,
    ..._owners(original.owner, original.ownerH, converted.owner, converted.ownerH),
  };
}

/// Os donos de um par, para o relatório agrupar por causa: o widget do original ('de'), o
/// componente do convertido ('para') e a altura de cada um.
Map<String, Object?> _owners(String? from, double? fromH, String? to, double? toH) => {
  'de': ?from,
  'deAltura': ?fromH,
  'para': ?to,
  'paraAltura': ?toH,
};

/// As quatro notas de um ecrã, de 0 a 1 (as do Design2Code sem a do CLIP). null = não se aplica
/// (o original não tem textos, ou nenhum emparelhou).
typedef Scores = ({double? blocks, double? text, double? position, double? color});

/// O resultado de comparar os textos de um ecrã original com os do convertido.
class TextComparison {
  TextComparison(
    this.total,
    this.pairs,
    this.missing,
    this.extra,
    this.tolerance,
    this.scores, {
    this.outOfView = const [],
    this.beyondOriginal = 0,
  });

  /// Quantos textos tem o original.
  final int total;

  /// Os textos que estão nos dois.
  final List<TextPair> pairs;

  /// Textos do original que o convertido não tem.
  final List<TextBox> missing;

  /// Textos que só o convertido tem.
  final List<TextBox> extra;

  /// Textos do original que no convertido existem mas não se veem: ficaram fora da janela ou
  /// cortados por um antepassado (o par é o texto do original e o escondido do convertido).
  final List<TextPair> outOfView;

  /// Quantos textos à vista no convertido estão, no original, abaixo do que a janela mostra (um
  /// conteúdo mais baixo deixa ver mais linhas): não contam como "a mais".
  final int beyondOriginal;

  final double tolerance;
  final Scores scores;

  /// O VIZINHO DE CIMA de um par: o par que, no original, está logo acima dele (de preferência
  /// na mesma coluna, isto é, a tapar-lhe alguma largura); null se não há nenhum acima.
  TextPair? above(TextPair t) {
    TextPair? best;
    var bestSame = false;
    for (final q in pairs) {
      if (identical(q, t) || q.original.y >= t.original.y - tolerance) continue;
      final same = q.original.x < t.original.x + t.original.w && t.original.x < q.original.x + q.original.w;
      if (best == null || (same && !bestSame) || (same == bestSame && q.original.y > best.original.y)) {
        best = q;
        bestSame = same;
      }
    }
    return best;
  }

  /// O PASSO de um par: quanto mudou a distância dele ao vizinho de cima (x, y). É o desvio
  /// dele menos o do vizinho; sem vizinho, é o desvio todo. Numa lista em que cada linha ficou
  /// 16 px mais baixa, o desvio cresce de linha para linha (−16, −32, −48…) mas o passo é sempre
  /// −16: é a altura da linha que está errada, uma vez só.
  (double, double) stepOf(TextPair t) {
    final q = above(t);
    return q == null ? (t.dx, t.dy) : (t.dx - q.dx, t.dy - q.dy);
  }

  late final Map<TextPair, String> _kinds = _classify();

  /// Cada deslocado é 'arrastado', 'repetido' ou 'primeiro' (ver [dragged], [repeated]).
  Map<TextPair, String> _classify() {
    final all = moved, kinds = <TextPair, String>{};
    final firsts = <(double, double)>[];
    bool close((double, double) a, (double, double) b) =>
        (a.$1 - b.$1).abs() <= tolerance && (a.$2 - b.$2).abs() <= tolerance;
    for (final t in all) {
      final step = stepOf(t);
      final sameAsOneAbove = all.any(
        (q) =>
            !identical(q, t) &&
            (q.original.y < t.original.y || (q.original.y == t.original.y && q.original.x < t.original.x)) &&
            close((q.dx, q.dy), (t.dx, t.dy)),
      );
      if (sameAsOneAbove || close(step, (0, 0))) {
        kinds[t] = 'arrastado';
      } else if (firsts.any((s) => close(s, step))) {
        kinds[t] = 'repetido';
      } else {
        kinds[t] = 'primeiro';
        firsts.add(step);
      }
    }
    return kinds;
  }

  /// Dos deslocados, os que foram ARRASTADOS: guardaram a distância ao vizinho de cima (o passo
  /// é zero), ou têm o mesmo desvio (dentro da tolerância) de um par deslocado que está acima
  /// deles. Uma altura errada no topo desloca tudo o que está por baixo; estes são os empurrados.
  List<TextPair> get dragged => moved.where((t) => _kinds[t] == 'arrastado').toList();

  /// Dos deslocados, os que REPETEM um passo que já apareceu mais acima no mesmo ecrã: as linhas
  /// seguintes de uma lista em que todas têm a mesma altura errada. É a mesma causa outra vez.
  List<TextPair> get repeated => moved.where((t) => _kinds[t] == 'repetido').toList();

  /// Dos deslocados, os primeiros de cada passo: os que é preciso ir ver.
  List<TextPair> get movedFirst => moved.where((t) => _kinds[t] == 'primeiro').toList();

  /// Os pares que mudaram de sítio, os que mudaram de tamanho, os de texto diferente e os de
  /// cor diferente. Um par pode estar em mais do que uma lista.
  List<TextPair> get moved => pairs.where((t) => t.moved(tolerance)).toList();
  List<TextPair> get resized => pairs.where((t) => t.resized(tolerance)).toList();
  List<TextPair> get textChanged => pairs.where((t) => t.textDiffers).toList();
  List<TextPair> get recolored => pairs.where((t) => (t.colorDelta ?? 0) > colorTolerance).toList();

  /// Os pares sem nenhum defeito.
  int get same => pairs
      .where(
        (t) => !t.moved(tolerance) && !t.resized(tolerance) && !t.textDiffers && (t.colorDelta ?? 0) <= colorTolerance,
      )
      .length;
}

/// A diferença de cor (ΔE) a partir da qual duas cores contam como diferentes.
const colorTolerance = 5.0;

/// A semelhança abaixo da qual dois textos não são o mesmo (a do Design2Code).
const minSimilarity = 0.5;

/// Compara os textos do ecrã [original] com os do [converted], numa janela de [width]×[height].
///
/// EMPARELHAR. Primeiro os textos iguais (sem contar espaços): se o mesmo texto aparece o mesmo
/// número de vezes nos dois, casam pela ordem de leitura (de cima para baixo, da esquerda para a
/// direita); se o número difere, casam pelo mais próximo, e os que sobram ficam por emparelhar.
/// Depois, os que sobraram dos dois lados casam pela semelhança do texto, do par mais parecido
/// para o menos, até [minSimilarity]. O que não casou conta como em falta (original) ou a mais.
///
/// DEFEITOS de um par: deslocado (x ou y diferem mais do que [tolerance]), tamanho diferente
/// (largura ou altura), texto diferente, cor diferente.
///
/// NOTAS (as do Design2Code): blocos = área dos pares / (área dos pares + área do que ficou por
/// emparelhar, dos dois lados); texto = média da semelhança dos pares; posição = média de
/// `1 − max(|Δx|/largura, |Δy|/altura)` nos centros; cor = média de `1 − ΔE/100`.
TextComparison compareTexts(
  List<TextBox> original,
  List<TextBox> converted, {
  double tolerance = 5,
  double width = 400,
  double height = 1000,
  List<TextBox> hiddenOriginal = const [],
  List<TextBox> hiddenConverted = const [],
}) {
  int byReadingOrder(TextBox a, TextBox b) => a.y != b.y ? a.y.compareTo(b.y) : a.x.compareTo(b.x);
  final pairs = <TextPair>[];
  final groupsO = <String, List<TextBox>>{}, groupsC = <String, List<TextBox>>{};
  for (final o in original) {
    (groupsO[_key(o.text)] ??= []).add(o);
  }
  for (final c in converted) {
    (groupsC[_key(c.text)] ??= []).add(c);
  }
  final leftO = <TextBox>[], leftC = <TextBox>[];
  for (final e in groupsO.entries) {
    final os = e.value, cs = groupsC.remove(e.key) ?? <TextBox>[];
    if (os.length == cs.length) {
      os.sort(byReadingOrder);
      cs.sort(byReadingOrder);
      for (var i = 0; i < os.length; i++) {
        pairs.add(TextPair(os[i], cs[i], 1));
      }
      continue;
    }
    // Número diferente: do par mais próximo para o mais afastado.
    final candidates = [
      for (final o in os)
        for (final c in cs) (o, c, _distance(o, c)),
    ]..sort((a, b) => a.$3.compareTo(b.$3));
    final usedO = <TextBox>{}, usedC = <TextBox>{};
    for (final (o, c, _) in candidates) {
      if (usedO.contains(o) || usedC.contains(c)) continue;
      usedO.add(o);
      usedC.add(c);
      pairs.add(TextPair(o, c, 1));
    }
    leftO.addAll(os.where((o) => !usedO.contains(o)));
    leftC.addAll(cs.where((c) => !usedC.contains(c)));
  }
  for (final cs in groupsC.values) {
    leftC.addAll(cs);
  }
  // Os que sobraram: pela semelhança do texto (e, em caso de empate, pelo mais próximo).
  final similar = [
    for (final o in leftO)
      for (final c in leftC)
        if (textSimilarity(o.text, c.text) case final s when s >= minSimilarity) (o, c, s, _distance(o, c)),
  ]..sort((a, b) => a.$3 != b.$3 ? b.$3.compareTo(a.$3) : a.$4.compareTo(b.$4));
  final usedO = <TextBox>{}, usedC = <TextBox>{};
  for (final (o, c, s, _) in similar) {
    if (usedO.contains(o) || usedC.contains(c)) continue;
    usedO.add(o);
    usedC.add(c);
    pairs.add(TextPair(o, c, s));
  }
  final missing = leftO.where((o) => !usedO.contains(o)).toList()..sort(byReadingOrder);
  final extra = leftC.where((c) => !usedC.contains(c)).toList()..sort(byReadingOrder);
  // O que não se vê de um lado mas está lá (fora da janela, cortado): um texto "em falta" que o
  // convertido tem escondido é conteúdo que ficou fora da vista; um texto "a mais" que o
  // original tem escondido é só o convertido a mostrar mais linhas.
  final outOfView = <TextPair>[];
  final hiddenC = [...hiddenConverted];
  missing.removeWhere((o) {
    final c = hiddenC.where((c) => _key(c.text) == _key(o.text)).firstOrNull;
    if (c == null) return false;
    hiddenC.remove(c);
    outOfView.add(TextPair(o, c, 1));
    return true;
  });
  final hiddenO = [...hiddenOriginal];
  var beyond = 0;
  extra.removeWhere((c) {
    final o = hiddenO.where((o) => _key(o.text) == _key(c.text)).firstOrNull;
    if (o == null) return false;
    hiddenO.remove(o);
    beyond++;
    return true;
  });
  pairs.sort((a, b) => byReadingOrder(a.original, b.original));

  double mean(Iterable<double> values) => values.isEmpty ? 0 : values.reduce((a, b) => a + b) / values.length;
  final matchedArea = pairs.fold(0.0, (a, t) => a + t.original.area + t.converted.area);
  final allArea =
      matchedArea +
      missing.fold(0.0, (a, t) => a + t.area) +
      outOfView.fold(0.0, (a, t) => a + t.original.area) +
      extra.fold(0.0, (a, t) => a + t.area);
  final colors = [for (final t in pairs) ?t.colorDelta];
  final Scores scores = original.isEmpty && converted.isEmpty
      ? (blocks: null, text: null, position: null, color: null)
      : (
          blocks: allArea == 0 ? 0 : matchedArea / allArea,
          text: pairs.isEmpty ? null : mean(pairs.map((t) => t.similarity)),
          position: pairs.isEmpty
              ? null
              : mean(
                  pairs.map((t) {
                    final cx = (t.dx + t.dw / 2).abs() / width, cy = (t.dy + t.dh / 2).abs() / height;
                    return (1 - math.max(cx, cy)).clamp(0.0, 1.0).toDouble();
                  }),
                ),
          color: colors.isEmpty ? null : mean(colors.map((d) => (1 - d / 100).clamp(0.0, 1.0).toDouble())),
        );
  return TextComparison(
    original.length,
    pairs,
    missing,
    extra,
    tolerance,
    scores,
    outOfView: outOfView,
    beyondOriginal: beyond,
  );
}

/// A distância entre dois retângulos, à maneira do GVT: |Δx| + |Δy| + |Δlargura| + |Δaltura|.
double _distance(TextBox a, TextBox b) => (a.x - b.x).abs() + (a.y - b.y).abs() + (a.w - b.w).abs() + (a.h - b.h).abs();

/// Quão parecidos são dois textos, de 0 a 1: a razão de Ratcliff/Obershelp (a do
/// `SequenceMatcher.ratio()` do Python, que o Design2Code usa): 2 × letras em comum / total.
double textSimilarity(String a, String b) {
  // (textos compridos cortam-se: chega para saber se são o mesmo, e a conta é quadrática)
  String cut(String s) => s.length > 300 ? s.substring(0, 300) : s;
  final x = cut(_key(a)), y = cut(_key(b));
  if (x == y) return 1;
  if (x.isEmpty || y.isEmpty) return 0;
  int common(int x0, int x1, int y0, int y1) {
    // O maior troço igual entre x[x0..x1) e y[y0..y1); depois, o mesmo à esquerda e à direita.
    var best = 0, bx = x0, by = y0;
    var previous = List.filled(y1 - y0 + 1, 0);
    for (var i = x0; i < x1; i++) {
      final row = List.filled(y1 - y0 + 1, 0);
      for (var j = y0; j < y1; j++) {
        if (x.codeUnitAt(i) != y.codeUnitAt(j)) continue;
        final n = previous[j - y0] + 1;
        row[j - y0 + 1] = n;
        if (n > best) {
          best = n;
          bx = i - n + 1;
          by = j - n + 1;
        }
      }
      previous = row;
    }
    if (best == 0) return 0;
    return best + common(x0, bx, y0, by) + common(bx + best, x1, by + best, y1);
  }

  return 2 * common(0, x.length, 0, y.length) / (x.length + y.length);
}

/// A diferença entre duas cores '#AARRGGBB' (ou '#RRGGBB'): a distância ΔE no espaço CIELAB
/// (CIE76). 0 = iguais; cerca de 2 já se nota lado a lado; 100 = preto e branco. (O Design2Code
/// usa a CIEDE2000, mais fina nos tons próximos; para dizer "é outra cor" esta chega.)
double colorDistance(String a, String b) {
  List<double> lab(String hex) {
    final v = int.parse(hex.substring(hex.length - 6), radix: 16);
    double linear(int c) {
      final s = c / 255;
      return s <= 0.04045 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
    }

    final r = linear((v >> 16) & 0xFF), g = linear((v >> 8) & 0xFF), bl = linear(v & 0xFF);
    double f(double t) => t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;
    final x = f((0.4124 * r + 0.3576 * g + 0.1805 * bl) / 0.95047);
    final y = f(0.2126 * r + 0.7152 * g + 0.0722 * bl);
    final z = f((0.0193 * r + 0.1192 * g + 0.9505 * bl) / 1.08883);
    return [116 * y - 16, 500 * (x - y), 200 * (y - z)];
  }

  final p1 = lab(a), p2 = lab(b);
  return math.sqrt(math.pow(p1[0] - p2[0], 2) + math.pow(p1[1] - p2[1], 2) + math.pow(p1[2] - p2[2], 2));
}

/// Uma caixa pintada (um cartão, um botão, um campo): o retângulo à vista, a cor de enchimento
/// ('#AARRGGBB' ou null) e se tem borda.
class PaintedBox {
  const PaintedBox(this.x, this.y, this.w, this.h, {this.color, this.border = false, this.owner});

  /// [side]: 'o' = original (o dono é o widget do projeto), 'k' = convertido (o componente).
  factory PaintedBox.fromJson(Map<String, Object?> j, {String side = 'o'}) => PaintedBox(
    (j['x']! as num).toDouble(),
    (j['y']! as num).toDouble(),
    (j['w']! as num).toDouble(),
    (j['h']! as num).toDouble(),
    color: j['c'] as String?,
    border: j['b'] == true,
    owner: j[side] as String?,
  );

  final double x, y, w, h;
  final String? color;
  final bool border;

  /// De quem é a caixa: o widget do projeto (original) ou o componente (convertido).
  final String? owner;

  List<double> get rect => [x, y, w, h];

  /// [side]: 'de' se a caixa é do original, 'para' se é do convertido.
  Map<String, Object?> toJson([String side = 'de']) => {
    'x': x,
    'y': y,
    'w': w,
    'h': h,
    'c': ?color,
    if (border) 'b': true,
    side: ?owner,
  };
}

/// O resultado de comparar as caixas pintadas dos dois ecrãs.
class BoxComparison {
  BoxComparison(this.total, this.pairs, this.missing, this.extra, this.tolerance);
  final int total;
  final List<(PaintedBox, PaintedBox)> pairs;
  final List<PaintedBox> missing, extra;
  final double tolerance;

  List<(PaintedBox, PaintedBox)> get moved =>
      pairs.where((t) => (t.$1.x - t.$2.x).abs() > tolerance || (t.$1.y - t.$2.y).abs() > tolerance).toList();
  List<(PaintedBox, PaintedBox)> get resized =>
      pairs.where((t) => (t.$1.w - t.$2.w).abs() > tolerance || (t.$1.h - t.$2.h).abs() > tolerance).toList();
  List<(PaintedBox, PaintedBox)> get recolored => pairs
      .where(
        (t) => t.$1.color != null && t.$2.color != null && colorDistance(t.$1.color!, t.$2.color!) > colorTolerance,
      )
      .toList();
}

/// Compara as caixas pintadas, à maneira do GVT: cada caixa do original casa com a mais próxima
/// do convertido (|Δx| + |Δy| + |Δlargura| + |Δaltura|), do par mais próximo para o mais
/// afastado, até um limite de 1/8 da largura da janela (com um mínimo de 100 px: um cartão que
/// perdeu 74 px de altura tem de continuar a ser o mesmo cartão). As que não casam contam como
/// em falta ou a mais. As duas árvores pintam de maneiras diferentes (o que num lado é um cartão
/// no outro pode ser só uma borda): estes números são mais ruidosos do que os dos textos.
BoxComparison compareBoxes(
  List<PaintedBox> original,
  List<PaintedBox> converted, {
  double tolerance = 5,
  double width = 400,
}) {
  final limit = math.max(100.0, width / 8);
  double distance(PaintedBox a, PaintedBox b) =>
      (a.x - b.x).abs() + (a.y - b.y).abs() + (a.w - b.w).abs() + (a.h - b.h).abs();
  final candidates = [
    for (final o in original)
      for (final c in converted)
        if (distance(o, c) case final d when d <= limit) (o, c, d),
  ]..sort((a, b) => a.$3.compareTo(b.$3));
  final usedO = <PaintedBox>{}, usedC = <PaintedBox>{};
  final pairs = <(PaintedBox, PaintedBox)>[];
  for (final (o, c, _) in candidates) {
    if (usedO.contains(o) || usedC.contains(c)) continue;
    usedO.add(o);
    usedC.add(c);
    pairs.add((o, c));
  }
  var missing = original.where((o) => !usedO.contains(o)).toList();
  var extra = converted.where((c) => !usedC.contains(c)).toList();
  // As que sobraram, se forem tantas de um lado como do outro, casam pela ordem de leitura: numa
  // lista em que todos os cartões encolheram, os de baixo ficam longe de mais para o limite.
  if (missing.isNotEmpty && missing.length == extra.length) {
    int byReadingOrder(PaintedBox a, PaintedBox b) => a.y != b.y ? a.y.compareTo(b.y) : a.x.compareTo(b.x);
    missing.sort(byReadingOrder);
    extra.sort(byReadingOrder);
    for (var i = 0; i < missing.length; i++) {
      pairs.add((missing[i], extra[i]));
    }
    missing = [];
    extra = [];
  }
  return BoxComparison(original.length, pairs, missing, extra, tolerance);
}

/// Os pares cujo RECUO dentro da caixa que os contém mudou: a distância do texto ao canto de
/// cima e da esquerda da caixa pintada mais pequena à volta dele, no original e no convertido.
/// Só entram os pares que têm caixa dos dois lados. Devolve o par e o que mudou ("x +8, y −4").
List<(TextPair, String)> insetChanges(
  List<TextPair> pairs,
  List<PaintedBox> original,
  List<PaintedBox> converted, {
  double tolerance = 5,
}) {
  PaintedBox? around(TextBox t, List<PaintedBox> boxes) {
    PaintedBox? best;
    for (final b in boxes) {
      final inside = b.x <= t.x + 1 && b.y <= t.y + 1 && b.x + b.w >= t.x + t.w - 1 && b.y + b.h >= t.y + t.h - 1;
      if (inside && (best == null || b.w * b.h < best.w * best.h)) best = b;
    }
    return best;
  }

  final out = <(TextPair, String)>[];
  for (final t in pairs) {
    final bo = around(t.original, original), bc = around(t.converted, converted);
    if (bo == null || bc == null) continue;
    final dx = (t.converted.x - bc.x) - (t.original.x - bo.x), dy = (t.converted.y - bc.y) - (t.original.y - bo.y);
    if (dx.abs() <= tolerance && dy.abs() <= tolerance) continue;
    out.add((t, [_diff('x', dx), _diff('y', dy)].where((s) => s.isNotEmpty).join(', ')));
  }
  return out;
}

String _key(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

/// O texto como se mostra no relatório: um ícone (um carácter da zona de uso privado, que é
/// como o Flutter desenha os ícones) aparece como "ícone U+E5CD".
String label(String text) {
  final t = _key(text);
  final runes = t.runes.toList();
  if (runes.length == 1 && _isPrivateUse(runes.first)) {
    return 'ícone U+${runes.first.toRadixString(16).toUpperCase()}';
  }
  return t.length > 80 ? '${t.substring(0, 77)}…' : t;
}

bool _isPrivateUse(int r) => (r >= 0xE000 && r <= 0xF8FF) || (r >= 0xF0000 && r <= 0x10FFFF);

String _n(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

String _diff(String name, double d, [double below = 0.05]) =>
    d.abs() < below ? '' : '$name ${d > 0 ? '+' : '−'}${_n(d.abs())}';

String _box(List rect) =>
    '(${_n((rect[0] as num).toDouble())}, ${_n((rect[1] as num).toDouble())}) '
    '${_n((rect[2] as num).toDouble())}×${_n((rect[3] as num).toDouble())}';

// ---------------------------------------------------------------- a ferramenta

/// Os tamanhos de janela em que cada ecrã é medido (largura × altura, píxeis lógicos).
const sizes = [(400, 1000), (1280, 900)];

const _usage =
    'Uso: dart run tool/fidelidade.dart [--projeto a,b] [--saida <pasta>] [--tolerancia N] '
    '[--reutilizar] [--paralelo N] [--letra-de-teste] [--so-comparar] [--banco] [--execucao-oficial]';

Future<void> main(List<String> args) async {
  final dartrad = p.dirname(p.dirname(Platform.script.toFilePath()));
  String? opt(String name) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  const flags = {'--reutilizar', '--letra-de-teste', '--so-comparar', '--banco', '--execucao-oficial'};
  const withValue = {'--projeto', '--saida', '--tolerancia', '--paralelo'};
  for (var i = 0; i < args.length; i++) {
    if (withValue.contains(args[i]) && i + 1 < args.length) {
      i++;
    } else if (!flags.contains(args[i])) {
      stderr.writeln('Argumento desconhecido: ${args[i]}\n$_usage');
      exit(2);
    }
  }
  // (um exemplo oficial do flutter/packages: o portão deixa-o correr dentro das proteções do parecer da Segurança;
  // só para um projeto de cada vez. O exemplos_oficiais_correr.dart --fidelidade é quem o chama)
  final official = args.contains('--execucao-oficial');
  if (official && (opt('--projeto') == null || opt('--projeto')!.contains(','))) {
    stderr.writeln('--execucao-oficial pede --projeto com um só exemplo.\n$_usage');
    exit(2);
  }
  final tolerance = double.tryParse(opt('--tolerancia') ?? '5');
  if (tolerance == null || tolerance < 0) {
    stderr.writeln('--tolerancia pede um número de 0 para cima.\n$_usage');
    exit(2);
  }
  final compareOnly = args.contains('--so-comparar');
  final reuse = compareOnly || args.contains('--reutilizar');
  final testFont = args.contains('--letra-de-teste');
  final parallel = int.tryParse(opt('--paralelo') ?? '1') ?? 1;
  // Sem --saida, uma pasta por corrida (ver banco.runDir): duas medidas ao mesmo tempo numa pasta
  // fixa corriam o portão nas mesmas cópias. As de há mais de dois dias saem. O --reutilizar e o
  // --so-comparar releem uma corrida anterior: pedem a pasta dela.
  final saida = opt('--saida');
  if (saida == null && reuse) {
    stderr.writeln('${compareOnly ? '--so-comparar' : '--reutilizar'} pede --saida com a pasta da corrida anterior.');
    exit(2);
  }
  if (saida == null) {
    for (final gone in banco.pruneRuns(p.join(Directory.systemTemp.path, 'dartrad_fidelidade'))) {
      stdout.writeln('Apagada uma medida antiga: $gone');
    }
  }
  final out = Directory(saida ?? banco.runDir('dartrad_fidelidade', 'medida'))..createSync(recursive: true);
  final gate = p.join(out.absolute.path, 'portao');

  // O importador que o portão usa é o `package:dartrad_studio` desta pasta: numa cópia solta sem
  // `pub get`, o Dart sobe as pastas e usaria o de outra árvore (mediu-se assim 2c842da com o
  // lib/core de 1384d62). Recusa-se em vez de medir o código errado. (Com --so-comparar não se
  // importa nada: só se releem as medidas guardadas.)
  final ownLib = compareOnly ? null : await _ownPackageProblem(dartrad);
  if (ownLib != null) {
    stderr.writeln(ownLib);
    exit(2);
  }
  banco.prepareBanco(dartrad); // (localiza o Flutter)
  final bancoDir = p.join(dartrad, 'tool', 'banco');
  final wanted =
      opt('--projeto')?.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList() ??
      [
        for (final e in banco.readProjects(
          p.join(bancoDir, args.contains('--banco') ? 'projetos.txt' : 'rapido.txt'),
          base: bancoDir,
        ))
          e.slug,
        ..._corpusSlugs(p.join(dartrad, 'test', 'importador_corpus')),
      ];
  if (wanted.isEmpty) {
    stderr.writeln('Nenhum projeto.\n$_usage');
    exit(2);
  }
  stdout.writeln('Fidelidade: ${wanted.join(', ')}; tolerância ${_n(tolerance)} px; saída em ${out.path}');

  // 1. O portão importa os projetos e deixa os testes de abertura (um por formulário).
  final toRun = [
    for (final s in wanted)
      if (!reuse || !File(p.join(gate, 'projetos', s, _screensFile)).existsSync()) s,
  ];
  if (toRun.isNotEmpty) {
    stdout.writeln('A correr o portão em ${toRun.join(', ')} (importa e abre os formulários)…');
    // (com --reutilizar a pasta do portão já tem projetos de outras corridas: os que faltam
    // correm numa pasta ao lado e passam depois para junto dos outros)
    final partial = toRun.length != wanted.length;
    final run = await Process.run(
      banco.dartExe,
      [
        'run',
        'tool/portao.dart',
        '--completo',
        '--so',
        toRun.join(','),
        '--paralelo',
        '$parallel',
        '--guardar-build',
        if (official) '--execucao-oficial',
        '--saida',
        partial ? p.join(gate, '_parcial') : gate,
      ],
      workingDirectory: dartrad,
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    File(p.join(out.path, 'portao.log')).writeAsStringSync('${run.stdout}\n${run.stderr}');
    _keepScreens(gate, partial ? p.join(gate, '_parcial') : gate, toRun, move: partial);
  }

  // 2. Por projeto: gerar os testes de fidelidade, corrê-los e comparar.
  final projects = <Map<String, Object?>>[];
  for (final slug in wanted) {
    final dest = p.join(gate, 'projetos', slug);
    stdout.writeln('\n=== $slug');
    final screens = _screensOf(gate, slug);
    if (screens == null || !Directory(dest).existsSync()) {
      stdout.writeln('  o portão não o importou (nome errado, corpus indisponível ou falha geral): ver portao.log');
      projects.add({'projeto': slug, 'falhou': 'o portão não importou o projeto', 'ecras': const <Object>[]});
      continue;
    }
    // (o portão mediu-o sem execução: os corpora de terceiros, fora da lista de confiança. Os testes de
    // fidelidade são flutter test, código do projeto: também não correm; decisão do Líder de 08/12)
    if (gateWithoutExecution(gate, slug) case final why?) {
      stdout.writeln('  medido sem execução ($why): sem testes de fidelidade');
      projects.add({'projeto': slug, 'falhou': 'medido sem execução', 'semExecucao': why, 'ecras': const <Object>[]});
      continue;
    }
    projects.add(
      await _measureProject(
        slug,
        dest,
        screens,
        tolerance,
        testFont: testFont,
        compareOnly: compareOnly,
        gateWhy: gateReasons(gate, slug),
      ),
    );
  }

  final report = buildReport(projects, tolerance)
    ..['codigo'] = measuredCode(dartrad)
    ..['nativo'] = nativeOf(gate);
  final generated = (report['nativo'] as Map)['gerado'];
  if (generated != null) report['conversorDepois'] = commitsAfter(dartrad, '$generated');
  File(p.join(out.path, 'fidelidade.json')).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(report));
  final md = renderReport(report);
  File(p.join(out.path, 'fidelidade.md')).writeAsStringSync(md);
  stdout.writeln('\n${summaryTable(report)}');
  final total = report['total']! as Map<String, Object?>;
  stdout.writeln(
    'Fasquia da 1.0: ${total['passam']} de ${total['medidos']} ecrãs medidos passam '
    '(${total['naoMedidos']} não medidos)',
  );
  stdout.writeln('Relatório: ${p.join(out.path, 'fidelidade.md')}');
  exit(0);
}

/// Os nomes (como o portão os dá) dos projetos de uma pasta de corpus.
List<String> _corpusSlugs(String dir) {
  final d = Directory(dir);
  if (!d.existsSync()) return const [];
  String slug(String path) => p.basename(path).replaceAll(RegExp(r'[^A-Za-z0-9_]+'), '_').toLowerCase();
  if (Directory(p.join(dir, 'lib')).existsSync()) return [slug(dir)];
  return [
    for (final e in d.listSync().whereType<Directory>())
      if (Directory(p.join(e.path, 'lib')).existsSync()) slug(e.path),
  ]..sort();
}

/// O ficheiro, na cópia de cada projeto, com os ecrãs que o banco importou dele.
const _screensFile = '_ecras.json';

/// Depois de uma corrida do portão em [ran] (a pasta de saída dele): guarda, na cópia de cada
/// projeto de [slugs], os ecrãs que o banco importou (vêm no resumo do portão, que a corrida
/// seguinte reescreve). Com [move], a corrida foi só dos projetos em falta, numa pasta ao lado:
/// as cópias passam para [gate], para junto das que já lá estavam.
void _keepScreens(String gate, String ran, List<String> slugs, {required bool move}) {
  final summary = File(p.join(ran, 'resumo.json'));
  final projects = summary.existsSync()
      ? ((jsonDecode(summary.readAsStringSync()) as Map)['projetos'] as List? ?? const []).cast<Map>()
      : const <Map>[];
  for (final slug in slugs) {
    final from = Directory(p.join(ran, 'projetos', slug));
    if (!from.existsSync()) continue;
    final pr = projects.where((e) => e['nome'] == slug).firstOrNull;
    if (pr?['ecras'] is List) {
      File(p.join(from.path, _screensFile)).writeAsStringSync(jsonEncode(pr!['ecras']));
    }
    if (!move) continue;
    final to = Directory(p.join(gate, 'projetos', slug));
    if (to.existsSync()) to.deleteSync(recursive: true);
    to.parent.createSync(recursive: true);
    from.renameSync(to.path);
  }
}

/// Os ecrãs que o banco importou de [slug] (ficheiro, classe, formulário, unidade, parâmetros);
/// null se o portão não importou o projeto.
List<Map<String, Object?>>? _screensOf(String gate, String slug) {
  final f = File(p.join(gate, 'projetos', slug, _screensFile));
  if (!f.existsSync()) return null;
  return [for (final e in (jsonDecode(f.readAsStringSync()) as List).cast<Map>()) e.cast<String, Object?>()];
}

/// Se o portão (na pasta [gate]) mediu [slug] sem execução: o motivo, ou null.
String? gateWithoutExecution(String gate, String slug) {
  final f = File(p.join(gate, 'portao.json'));
  if (!f.existsSync()) return null;
  try {
    final detail = ((jsonDecode(f.readAsStringSync()) as Map)['detalhe'] as Map?)?[slug] as Map?;
    return detail?['semExecucao'] as String?;
  } on FormatException {
    return null;
  }
}

/// Porque o portão não escreveu teste a cada formulário de [slug] (o `naoTestaveis` do
/// portao.json da pasta [gate]: "não compila", "parâmetro `x` do tipo `T` sem valor de exemplo"…).
Map<String, String> gateReasons(String gate, String slug) {
  final f = File(p.join(gate, 'portao.json'));
  if (!f.existsSync()) return const {};
  try {
    final detail = ((jsonDecode(f.readAsStringSync()) as Map)['detalhe'] as Map?)?[slug] as Map?;
    return {for (final e in ((detail?['naoTestaveis'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}'};
  } on FormatException {
    return const {};
  }
}

/// Gera os testes de fidelidade de um projeto, corre-os e compara original e convertido.
Future<Map<String, Object?>> _measureProject(
  String slug,
  String dest,
  List<Map<String, Object?>> screens,
  double tolerance, {
  bool testFont = false,
  bool compareOnly = false,
  Map<String, String> gateWhy = const {},
}) async {
  final letters = fontsFor(dest, testFont: testFont, flutterRoot: p.dirname(p.dirname(banco.flutterExe)));
  final package = RegExp(
    r'^name:\s*(\S+)',
    multiLine: true,
  ).firstMatch(File(p.join(dest, 'pubspec.yaml')).readAsStringSync())?[1];
  final testDir = Directory(p.join(dest, 'test', 'fidelidade'));
  if (testDir.existsSync()) testDir.deleteSync(recursive: true);
  testDir.createSync(recursive: true);
  final dataDir = Directory(p.join(dest, '_fidelidade'));
  if (dataDir.existsSync() && !compareOnly) dataDir.deleteSync(recursive: true);
  dataDir.createSync(recursive: true);

  final forms = screens.where((s) => s['tipo'] == 'TForm').toList();
  final skipped = <String, String>{}; // formulário → porque não se mede
  final noOriginal = <String, String>{}; // formulário → porque o original não se pode abrir
  final adapted = <String, String>{}; // formulário → a adaptação com que o original se abriu
  var generated = 0;
  for (final s in forms) {
    final form = '${s['form']}', unit = '${s['unidade']}';
    final gateTest = File(p.join(dest, 'test', 'portao', '${unit}_test.dart'));
    if (!gateTest.existsSync()) {
      skipped[form] = switch (gateWhy[form]) {
        final why? => 'o portão não lhe escreveu teste: $why',
        _ => 'o portão não lhe escreveu teste (não compila ou falta um valor de exemplo)',
      };
      continue;
    }
    final parts = GateTest.parse(gateTest.readAsStringSync());
    final mainFile = File(p.join(dest, 'lib', 'main.dart'));
    final cupertino = mainFile.existsSync() && usesCupertinoApp(mainFile.readAsStringSync());
    if (parts == null || package == null) {
      skipped[form] = 'o teste do portão não tem o formato esperado';
      continue;
    }
    final original = originalCall(dest, package, s, parts.values);
    if (original.call == null) {
      noOriginal[form] = original.why!;
      continue;
    }
    if (original.expose case final expose?) exposeOriginal(dest, s, expose);
    File(p.join(testDir.path, '${unit}_convertido_test.dart'))
        .writeAsStringSync(parts.fidelityTest(unit, 'convertido', null, fonts: letters.fonts));
    File(p.join(testDir.path, '${unit}_original_test.dart')).writeAsStringSync(
      parts.fidelityTest(unit, 'original', original, fonts: letters.fonts, cupertinoApp: cupertino),
    );
    // O mesmo original sem o arnês nem os Providers: se também falha, o defeito é do original.
    File(p.join(testDir.path, '${unit}_semarnes_test.dart')).writeAsStringSync(parts.bareOriginalTest(original));
    if (original.expose != null) adapted[form] = adaptationPrivate;
    // Um valor de exemplo inventado (o portão deixou o teste do original ao lado): também adaptado.
    if (File(p.join(dest, 'test', 'portao', '${unit}_original_test.dart')).existsSync()) {
      adapted[form] = adapted.containsKey(form) ? '${adapted[form]}; $adaptationInvented' : adaptationInvented;
    }
    generated++;
  }
  stdout.writeln(
    '  ${forms.length} formulários: $generated com teste de fidelidade, '
    '${noOriginal.length} sem original que se possa abrir, ${skipped.length} sem teste do portão',
  );

  if (generated > 0 && !compareOnly) {
    final run = await banco.runTool(
      banco.flutterExe,
      ['test', '--no-pub', '--reporter', 'json', '--timeout', '90s', 'test/fidelidade'],
      dest,
      Duration(minutes: 5, seconds: 40 * generated),
      doneMarker: banco.testsDone,
      onStuck: (s) => banco.logStuck(p.basename(dest), 'testes de fidelidade', s),
    );
    File(p.join(dest, '_fidelidade.jsonl')).writeAsStringSync('${run.stdout}\n${run.stderr}');
  }

  final failures = _testFailures(File(p.join(dest, '_fidelidade.jsonl')));
  final out = <Map<String, Object?>>[];
  for (final s in forms) {
    final form = '${s['form']}', unit = '${s['unidade']}';
    final base = <String, Object?>{'form': form, 'classe': s['classe'], 'ficheiro': s['ficheiro']};
    if (skipped.containsKey(form) || noOriginal.containsKey(form)) {
      out.add({
        ...base,
        'estado': skipped.containsKey(form) ? 'sem teste' : 'sem original',
        'motivo': skipped[form] ?? noOriginal[form],
      });
      continue;
    }
    final bySize = <String, Object?>{};
    String? broken;
    for (final (w, h) in sizes) {
      final size = '${w}x$h';
      final orig = _readMeasure(dataDir.path, unit, 'original', size);
      final conv = _readMeasure(dataDir.path, unit, 'convertido', size);
      if (orig == null || orig['erro'] != null) {
        broken ??=
            'o original não abre a $size: ${orig?['erro'] ?? failures['${unit}_original'] ?? 'o teste não chegou ao fim'}';
        continue;
      }
      if (conv == null || conv['erro'] != null) {
        broken ??=
            'o convertido não abre a $size: ${conv?['erro'] ?? failures['${unit}_convertido'] ?? 'o teste não chegou ao fim'}';
        continue;
      }
      bySize[size] = compareMeasures(orig, conv, tolerance);
    }
    if (bySize.isEmpty) {
      if (!broken!.startsWith('o original')) {
        out.add({...base, 'estado': 'convertido não abre', 'motivo': broken});
        continue;
      }
      final verdict = originalFailure(broken, failures['${unit}_semarnes'], ranBare: failures.isNotEmpty);
      out.add({...base, 'estado': verdict.estado, 'motivo': verdict.motivo});
      continue;
    }
    final sums = {for (final k in _countKeys) k: 0};
    final notes = <String, List<double>>{};
    for (final m in bySize.values.cast<Map<String, Object?>>()) {
      for (final k in _countKeys) {
        final v = m[k];
        sums[k] = sums[k]! + (v is int ? v : (v as List? ?? const []).length);
      }
      (m['notas']! as Map).forEach((k, v) {
        if (v != null) (notes['$k'] ??= []).add((v as num).toDouble());
      });
    }
    final means = {
      for (final k in _scoreKeys)
        k: notes[k] == null ? null : _round3(notes[k]!.reduce((a, b) => a + b) / notes[k]!.length),
    };
    final present = means.values.nonNulls.toList();
    final screen = {...sums, 'motivo': ?broken};
    out.add({
      ...base,
      'estado': 'medido',
      'motivo': ?broken,
      'adaptacao': ?adapted[form],
      'fasquia': barOf(screen),
      ...sums,
      'defeitos': _defectKeys.fold<int>(0, (a, k) => a + sums[k]!),
      'notas': means,
      // A nota do ecrã: a média das quatro, de 0 a 100 (null se o original não tem textos).
      'nota': present.isEmpty ? null : (present.reduce((a, b) => a + b) / present.length * 100).round(),
      'tamanhos': bySize,
    });
  }
  final measured = out.where((e) => e['estado'] == 'medido').toList();
  stdout.writeln(
    '  ${measured.length} medidos: ${_sum(measured, 'emFalta')} textos em falta, '
    '${_sum(measured, 'deslocados')} deslocados, ${_sum(measured, 'tamanho')} com outro tamanho, '
    '${_sum(measured, 'textoDiferente')} com outro texto, ${_sum(measured, 'fundosDiferentes')} fundos diferentes',
  );
  return {'projeto': slug, 'letra': letters.note, 'ecras': out};
}

/// As contagens de cada tamanho que se somam por ecrã, por projeto e no total.
const _countKeys = [
  'textos',
  'emFalta',
  'foraDaVista',
  'aMais',
  'deslocados',
  'deslocadosPrimeiros',
  'deslocadosRepetidos',
  'alturaDeLinha',
  'recuo',
  'tamanho',
  'textoDiferente',
  'corDiferente',
  'caixas',
  'caixasEmFalta',
  'caixasAMais',
  'caixasDeslocadas',
  'caixasTamanho',
  'caixasCor',
  'fundosDiferentes',
];

/// As que são defeitos (as outras são totais).
const _defectKeys = [
  'emFalta',
  'foraDaVista',
  'aMais',
  'deslocados',
  'tamanho',
  'textoDiferente',
  'corDiferente',
  'caixasEmFalta',
  'caixasAMais',
  'caixasDeslocadas',
  'caixasTamanho',
  'caixasCor',
  'fundosDiferentes',
];

/// As quatro notas.
const _scoreKeys = ['blocos', 'texto', 'posicao', 'cor'];

double _round3(double v) => (v * 1000).round() / 1000;

int _sum(Iterable<Map<String, Object?>> list, String key) => list.fold(0, (a, e) => a + ((e[key] as int?) ?? 0));

Map<String, Object?>? _readMeasure(String dir, String unit, String which, String size) {
  final f = File(p.join(dir, '$unit.$which.$size.json'));
  if (!f.existsSync()) return null;
  try {
    return (jsonDecode(f.readAsStringSync()) as Map).cast<String, Object?>();
  } catch (_) {
    return null;
  }
}

/// O motivo por que cada ficheiro de teste falhou a carregar ou rebentou ("unidade_variante" →
/// primeira linha), lido da saída JSON do `flutter test`.
Map<String, String> _testFailures(File jsonl) {
  final out = <String, String>{};
  if (!jsonl.existsSync()) return out;
  final suite = <int, String>{}, test = <int, int>{};
  for (final line in const LineSplitter().convert(jsonl.readAsStringSync())) {
    if (!line.startsWith('{')) continue;
    Map<String, Object?> ev;
    try {
      ev = (jsonDecode(line) as Map).cast<String, Object?>();
    } catch (_) {
      continue;
    }
    switch (ev['type']) {
      case 'suite':
        final s = ev['suite']! as Map;
        final file = p.basename('${s['path']}'.replaceAll(r'\', '/'));
        if (file.endsWith('_test.dart')) suite[s['id'] as int] = file.substring(0, file.length - '_test.dart'.length);
      case 'testStart':
        final t = ev['test']! as Map;
        test[t['id'] as int] = t['suiteID'] as int;
      case 'error':
        final name = suite[test[ev['testID']]];
        if (name != null) {
          out.putIfAbsent(name, () {
            final lines = '${ev['error']}'.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty);
            final first = lines.isEmpty ? 'erro' : lines.first;
            return first.length > 200 ? '${first.substring(0, 200)}…' : first;
          });
        }
    }
  }
  return out;
}

/// Null se `package:dartrad_studio` resolve para o `lib/` de [dartrad]; senão, a explicação.
Future<String?> _ownPackageProblem(String dartrad) async {
  final uri = await Isolate.resolvePackageUri(Uri.parse('package:dartrad_studio/'));
  final want = p.canonicalize(p.join(dartrad, 'lib'));
  final got = uri == null ? null : p.canonicalize(uri.toFilePath());
  if (got == want) return null;
  return 'package:dartrad_studio resolve para ${got ?? 'nada'} e não para $want: o portão importaria com o '
      'código de outra árvore. Corre `flutter pub get` em $dartrad e volta a medir (com `dart run`: '
      'compilada à parte, a ferramenta não sabe resolver o pacote).';
}

/// O CÓDIGO MEDIDO: o commit da pasta de onde a ferramenta corre (o HEAD efetivo) e os ficheiros
/// alterados à mão em relação a ele (por exemplo a ferramenta de um ramo copiada para uma cópia
/// solta). Os `windows/flutter/generated_plugin_*` do `pub get` não contam. Sem git, ou se a
/// pasta não é ela própria a raiz de uma árvore do git (uma cópia sem `.git` dentro de outra
/// worktree daria o commit da de fora), o commit fica vazio: "desconhecido" no relatório.
Map<String, Object?> measuredCode(String dartrad) {
  String? git(List<String> args) {
    try {
      final r = Process.runSync('git', ['-C', dartrad, ...args], stdoutEncoding: utf8);
      // (só à direita: no `status --porcelain` o espaço do início da linha faz parte do formato)
      return r.exitCode == 0 ? '${r.stdout}'.trimRight() : null;
    } on ProcessException {
      return null;
    }
  }

  const unknown = {'commit': '', 'alterados': <String>[]};
  final top = git(['rev-parse', '--show-toplevel']);
  if (top == null || p.canonicalize(top) != p.canonicalize(dartrad)) return unknown;
  final status = git(['status', '--porcelain', '--untracked-files=no']);
  final commit = git(['rev-parse', '--short', 'HEAD']);
  if (status == null || commit == null) return unknown;
  return {
    'commit': commit,
    'alterados': [
      for (final line in const LineSplitter().convert(status))
        if (line.length > 3 && !line.contains('generated_plugin')) line.substring(3),
    ],
  };
}

/// A ALTURA DE LINHA NA PÁGINA INTEIRA: os textos que o original tem abaixo da janela e que o
/// convertido também desenha, cada um comparado com o vizinho de cima pela regra de sempre (o
/// passo vertical acima da tolerância). Devolve (par, vizinho de cima, passo y) dos que falham.
///
/// - Só os de baixo da janela (y ≥ altura) e dentro da largura: um texto cortado de lado (outra
///   página de um PageView, um carrossel) ou escondido a meio da janela (um ExpansionTile
///   fechado) não tem uma posição que se compare.
/// - Os pares à vista ficam como [c] os emparelhou; os de baixo emparelham-se só com o que sobrou
///   do convertido (o que [c] não usou em pares nem em "fora da vista"): os à vista e, dos
///   escondidos, só os que também estão abaixo da janela e dentro da largura.
/// - O vizinho de cima procura-se entre todos: à vista e de baixo da janela.
List<(TextPair, TextPair, double)> _belowWindow(
  TextComparison c,
  List<TextBox> hiddenOriginal,
  List<TextBox> visibleConverted,
  List<TextBox> hiddenConverted, {
  required double width,
  required double height,
}) {
  bool below(TextBox t) => t.y >= height && t.x < width && t.x + t.w > 0;
  final down = [
    for (final t in hiddenOriginal)
      if (below(t)) t,
  ];
  if (down.isEmpty) return const [];
  final used = Set<TextBox>.identity()
    ..addAll(c.pairs.map((t) => t.converted))
    ..addAll(c.outOfView.map((t) => t.converted));
  final rest = [
    for (final t in visibleConverted)
      if (!used.contains(t)) t,
    for (final t in hiddenConverted)
      if (!used.contains(t) && below(t)) t,
  ];
  final more = compareTexts(down, rest, tolerance: c.tolerance, width: width, height: height).pairs;
  if (more.isEmpty) return const [];
  const noScores = (blocks: null, text: null, position: null, color: null);
  final all = TextComparison(0, [...c.pairs, ...more], const [], const [], c.tolerance, noScores);
  return [
    for (final t in more)
      if (all.above(t) case final q?)
        if (all.stepOf(t).$2 case final dy when dy.abs() > c.tolerance) (t, q, dy),
  ];
}

/// Compara as medidas de um ecrã num tamanho: os textos, as caixas pintadas e a cor de fundo.
///
/// [pageTop]: o topo da janela conta como o vizinho de cima do primeiro texto (uma barra que falta
/// sobe tudo), quando o conteúdo do original está encostado ao topo (o primeiro texto no primeiro
/// quarto da janela). Um cartão ou uma linha que o arnês centra não conta: a posição é a do arnês.
Map<String, Object?> compareMeasures(
  Map<String, Object?> original,
  Map<String, Object?> converted,
  double tolerance, {
  bool pageTop = true,
}) {
  List<Map<String, Object?>> list(Map<String, Object?> m, String key) => [
    for (final t in (m[key] as List? ?? const []).cast<Map>()) t.cast<String, Object?>(),
  ];
  final width = (original['largura'] as num?)?.toDouble() ?? 400,
      height = (original['altura'] as num?)?.toDouble() ?? 1000;
  // ('f' = está lá mas não se vê: fora da janela ou cortado)
  List<TextBox> texts(Map<String, Object?> m, String side, {required bool hidden}) => [
    for (final t in list(m, 'textos'))
      if ((t['f'] == true) == hidden) TextBox.fromJson(t, side: side),
  ];
  final boxesO = [for (final t in list(original, 'caixas')) PaintedBox.fromJson(t)];
  final boxesC = [for (final t in list(converted, 'caixas')) PaintedBox.fromJson(t, side: 'k')];
  final visibleO = texts(original, 'o', hidden: false), hiddenO = texts(original, 'o', hidden: true);
  final visibleC = texts(converted, 'k', hidden: false), hiddenC = texts(converted, 'k', hidden: true);
  final c = compareTexts(
    visibleO,
    visibleC,
    tolerance: tolerance,
    width: width,
    height: height,
    hiddenOriginal: hiddenO,
    hiddenConverted: hiddenC,
  );
  final b = compareBoxes(boxesO, boxesC, tolerance: tolerance, width: width);
  final dragged = c.dragged, repeated = c.repeated;
  final belowWindow = _belowWindow(c, hiddenO, visibleC, hiddenC, width: width, height: height);
  // O conteúdo do original encostado ao topo da janela (o primeiro texto no primeiro quarto).
  final topAnchored = pageTop && c.pairs.isNotEmpty && c.pairs.map((t) => t.original.y).reduce(math.min) <= height / 4;
  // O passo (a distância ao vizinho de cima que mudou), quando não é o desvio todo.
  Map<String, Object?> movedJson(TextPair t) {
    final (sx, sy) = c.stepOf(t);
    final step = [
      _diff('x', sx, tolerance + 0.01),
      _diff('y', sy, tolerance + 0.01),
    ].where((s) => s.isNotEmpty).join(', ');
    return t.toJson(t.movedBy, typical: step.isEmpty ? _whole(t.movedBy) : _whole(step))
      ..['passo'] = step.isEmpty || step == t.movedBy ? null : step;
  }

  final bo = original['fundo'] as String?, bc = converted['fundo'] as String?;
  // (só conta quando se sabe a cor nos dois)
  final background = bo != null && bc != null && colorDistance(bo, bc) > colorTolerance;
  Map<String, Object?> boxPair((PaintedBox, PaintedBox) t, String what) => {
    'original': t.$1.rect,
    'convertido': t.$2.rect,
    'oQue': what,
    'tipico': _whole(what),
    ..._owners(t.$1.owner, t.$1.h, t.$2.owner, t.$2.h),
  };
  String boxMoved((PaintedBox, PaintedBox) t) =>
      [_diff('x', t.$2.x - t.$1.x), _diff('y', t.$2.y - t.$1.y)].where((s) => s.isNotEmpty).join(', ');
  String boxResized((PaintedBox, PaintedBox) t) =>
      [_diff('largura', t.$2.w - t.$1.w), _diff('altura', t.$2.h - t.$1.h)].where((s) => s.isNotEmpty).join(', ');
  double? round(double? v) => v == null ? null : _round3(v);
  return {
    'textos': c.total,
    'semDefeito': c.same,
    'emFalta': [for (final t in c.missing) t.toJson()],
    'aMais': [for (final t in c.extra) t.toJson('para')],
    // Os que não se veem no convertido (fora da janela ou cortados por um antepassado).
    'foraDaVista': [for (final t in c.outOfView) t.toJson('no convertido não se vê')],
    'alemDoOriginal': c.beyondOriginal,
    // Primeiro os que começam um passo; depois os que o repetem e os arrastados por eles.
    'deslocados': [
      for (final t in c.movedFirst..sort((a, b) => _far(b).compareTo(_far(a)))) movedJson(t),
      for (final t in repeated) movedJson(t)..['repetido'] = true,
      for (final t in dragged) t.toJson(t.movedBy)..['arrastado'] = true,
    ],
    // A fasquia da 1.0: os pares cuja distância vertical ao vizinho de cima mudou mais do que a
    // tolerância (a altura de uma linha ou o espaço entre duas). Os arrastados não entram: o passo
    // deles é zero.
    // O primeiro texto (sem vizinho de cima) compara-se com o topo do ecrã: uma barra que falta
    // sobe tudo e só se vê aí.
    'alturaDeLinha': [
      for (final t in c.pairs)
        if ((topAnchored || c.above(t) != null) && c.stepOf(t).$2.abs() > tolerance)
          t.toJson(switch (c.above(t)) {
            final q? => 'distância ao de cima ${_diff('y', c.stepOf(t).$2)} (o de cima é "${label(q.original.text)}")',
            null => 'distância ao topo do ecrã ${_diff('y', c.stepOf(t).$2)}',
          }, typical: _whole(_diff('y', c.stepOf(t).$2))),
      for (final (t, q, dy) in belowWindow)
        t.toJson(
          'distância ao de cima ${_diff('y', dy)} (o de cima é "${label(q.original.text)}"), abaixo da janela',
          typical: _whole(_diff('y', dy)),
        )..['abaixoDaJanela'] = true,
    ],
    'deslocadosPrimeiros': c.movedFirst.length,
    'deslocadosRepetidos': repeated.length,
    'recuo': [
      for (final (t, what) in insetChanges(c.pairs, boxesO, boxesC, tolerance: tolerance))
        t.toJson(what, typical: _whole(what)),
    ],
    'tamanho': [
      for (final t in c.resized..sort((a, b) => _big(b).compareTo(_big(a))))
        t.toJson(t.resizedBy, typical: _whole(t.resizedBy)),
    ],
    'textoDiferente': [
      for (final t in c.textChanged)
        t.toJson('passou a "${label(t.converted.text)}" (semelhança ${(t.similarity * 100).round()} %)'),
    ],
    'corDiferente': [
      for (final t in c.recolored)
        t.toJson(
          '${t.original.color} passou a ${t.converted.color}',
          typical: '${t.original.color} → ${t.converted.color}',
        ),
    ],
    'notas': {
      'blocos': round(c.scores.blocks),
      'texto': round(c.scores.text),
      'posicao': round(c.scores.position),
      'cor': round(c.scores.color),
    },
    'caixas': b.total,
    'caixasEmFalta': [for (final t in b.missing) t.toJson()],
    'caixasAMais': [for (final t in b.extra) t.toJson('para')],
    'caixasDeslocadas': [for (final t in b.moved) boxPair(t, boxMoved(t))],
    'caixasTamanho': [for (final t in b.resized) boxPair(t, boxResized(t))],
    'caixasCor': [for (final t in b.recolored) boxPair(t, '${t.$1.color} passou a ${t.$2.color}')],
    'fundoOriginal': bo,
    'fundoConvertido': bc,
    'fundosDiferentes': background ? 1 : 0,
    if (original['transbordo'] == true) 'transbordoOriginal': true,
    if (converted['transbordo'] == true) 'transbordoConvertido': true,
  };
}

/// "x +14.5, y −52" em números redondos ("x +15, y −52"): para contar os desvios iguais.
String _whole(String what) => what.replaceAllMapped(RegExp(r'(\d+)\.(\d)'), (m) {
  final v = int.parse(m[1]!) + (int.parse(m[2]!) >= 5 ? 1 : 0);
  return '$v';
});

double _far(TextPair t) => math.max(t.dx.abs(), t.dy.abs());
double _big(TextPair t) => math.max(t.dw.abs(), t.dh.abs());

// ---------------------------------------------------------------- os testes gerados

/// As partes de um teste de abertura escrito pelo portão (em test/portao/, um por unidade) de
/// que os testes de fidelidade precisam: o cabeçalho (imports e os assets falsos), como se cria
/// o formulário, e a app que o portão põe à volta dele.
class GateTest {
  GateTest._(this.header, this.prelude, this.mount, this.app, this.settle, this.values);

  /// O que vem antes do `void main()`: os imports e a classe `_Assets`.
  final String header;

  /// As linhas que criam o formulário e lhe dão os valores de exemplo.
  final String prelude;

  /// Com o arnês do projeto: a app que o arnês embrulha (o argumento de `arnes.montar`); senão null.
  final String? mount;

  /// O que o teste dá ao `DefaultAssetBundle` (a app com o formulário, ou `withServices`).
  final String app;

  /// Com o arnês: há que chamar `arnes.assentar(tester)`.
  final bool settle;

  /// Os valores de exemplo dos parâmetros: nome → expressão.
  final Map<String, String> values;

  static const _formCall = 'form.widget()';

  /// Lê um teste do portão; null se não tiver o formato que o portão escreve hoje.
  static GateTest? parse(String source) {
    final text = source.replaceAll('\r\n', '\n');
    final mainAt = text.indexOf('\nvoid main() {\n');
    final bodyAt = text.indexOf('(tester) async {\n', mainAt < 0 ? 0 : mainAt);
    final preludeEnd = text.indexOf('    // A primeira exceção', bodyAt < 0 ? 0 : bodyAt);
    final child = RegExp(r'bundle: _Assets\(\),\n\s*child: (.*),\n').firstMatch(text);
    if (mainAt < 0 || bodyAt < 0 || preludeEnd < 0 || child == null) return null;
    final mount = RegExp(
      r'^    final withServices = await arnes\.montar\(tester, (.*)\);$',
      multiLine: true,
    ).firstMatch(text);
    final app = child[1]!;
    if (!(mount?[1] ?? app).contains(_formCall)) return null;
    var prelude = text.substring(bodyAt + '(tester) async {\n'.length, preludeEnd);
    // A janela alta que o portão dá aos pedaços de ecrã: aqui os tamanhos são os da medida.
    prelude = prelude
        .split('\n')
        .where((l) => !l.contains('tester.view.') && !l.contains('addTearDown(tester.view.reset)'))
        .join('\n');
    final values = {
      for (final m in RegExp(r'^    form\.(\w+) = (.*);$', multiLine: true).allMatches(prelude)) m[1]!: m[2]!,
    };
    return GateTest._(
      text.substring(0, mainAt + 1),
      prelude.trimRight(),
      mount?[1],
      app,
      text.contains('await arnes.assentar(tester);'),
      values,
    );
  }

  /// O teste que abre o formulário convertido ([which] = 'convertido') ou o ecrã original
  /// ('original', com a chamada de [original]) nos tamanhos de [sizes] e guarda as medidas.
  /// O ecrã original sozinho, sem o arnês nem os Providers, numa MaterialApp simples: se falha
  /// aqui também (e não por falta de dados, rede ou Provider), o defeito é do original.
  String bareOriginalTest(({String? call, String? import, String? why, String? expose}) original) =>
      '''
${original.import}
$header
void main() {
  testWidgets('original sem o arnês', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Material(child: ${original.call})));
    await tester.pump(const Duration(milliseconds: 100));
    // A exceção, citada: é o que se compara com o erro do original no arnês.
    final e = tester.takeException();
    if (e != null) fail('\$e'.split('\\n').first.trim());
  });
}
''';

  String fidelityTest(
    String unit,
    String which,
    ({String? call, String? import, String? why, String? expose})? original, {
    Map<String, List<String>> fonts = const {},
    bool cupertinoApp = false,
  }) {
    String swap(String s) => original == null ? s : s.replaceFirst(_formCall, original.call!);
    // A app do projeto é um CupertinoApp: o original corre dentro dele (o tema e o estilo de texto por
    // omissão são os do Cupertino), e não na MaterialApp do portão. O convertido fica como está.
    final cupertinoOriginal = cupertinoApp && original != null && mount == null;
    final appFor = cupertinoOriginal ? 'fid_cu.CupertinoApp(home: ${original.call})' : swap(app);
    final tests = StringBuffer();
    for (final (w, h) in sizes) {
      tests.write(
        _testTemplate
            .replaceAll('@@TITLE@@', '$which de $unit a $w×$h')
            .replaceAll('@@PRELUDE@@', original == null ? prelude : '')
            .replaceAll('@@W@@', '$w')
            .replaceAll('@@H@@', '$h')
            .replaceAll(
              '@@MOUNT@@',
              mount == null ? '' : '    final withServices = await arnes.montar(tester, ${swap(mount!)});\n',
            )
            .replaceAll('@@APP@@', mount == null ? appFor : app)
            .replaceAll('@@SETTLE@@', settle ? '    await arnes.assentar(tester);\n' : '')
            .replaceAll('@@FILE@@', '_fidelidade/$unit.$which.${w}x$h.json'),
      );
    }
    // (os imports de quem mede vão com prefixo: não chocam com os do projeto)
    final head = header.replaceFirst(
      '\nimport ',
      "\nimport 'dart:convert' as fid_c;\nimport 'dart:io' as fid_io;\nimport 'dart:typed_data' as fid_d;\n"
          "import 'dart:ui' as fid_u;\n\n"
          "import 'package:flutter/material.dart' as fid_m;\nimport 'package:flutter/rendering.dart' as fid_r;\n"
          "import 'package:flutter/services.dart' as fid_s;\n"
          "${cupertinoOriginal ? "import 'package:flutter/cupertino.dart' as fid_cu;\n" : ''}"
          '${original == null ? '' : '${original.import}\n'}import ',
    );
    return '// Gerado por tool/fidelidade.dart a partir do teste do portão: mede o $which.\n'
        '// ignore_for_file: unused_import, unnecessary_import, duplicate_import\n'
        '$head${_collector.replaceFirst('@@FONTS@@', jsonEncode(fonts).replaceAll(r'$', r'\$'))}\n'
        'void main() {\n  setUpAll(fidLoadFonts);\n$tests}\n';
  }
}

const _testTemplate = r'''
  testWidgets('@@TITLE@@', (tester) async {
@@PRELUDE@@
    tester.view.physicalSize = const fid_m.Size(@@W@@, @@H@@);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final fidErrors = <String>[];
    final report = FlutterError.onError;
    FlutterError.onError = (details) {
      // No teste não há rede: uma imagem da Internet que não carrega não é o ecrã a falhar.
      if ('${details.exception}'.startsWith('HTTP request failed')) return;
      fidErrors.add('${details.exception}'.split('\n').first);
    };
@@MOUNT@@    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _Assets(),
        child: @@APP@@,
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
@@SETTLE@@    FlutterError.onError = report;
    final thrown = tester.takeException();
    if (thrown != null) fidErrors.add('$thrown'.split('\n').first);
    fidWrite('@@FILE@@', tester, fidErrors);
    await tester.pumpWidget(const fid_m.SizedBox());
@@SETTLE@@    await tester.pump(const Duration(minutes: 1));
  });
''';

/// O código que, dentro do teste, carrega as letras e recolhe o que o ecrã mostra.
/// (`@@FONTS@@` é o mapa família → ficheiros, que a ferramenta preenche.)
const _collector = r'''
/// Carrega as letras verdadeiras (sem elas o teste usa a `FlutterTest`, em que cada letra é um
/// quadrado e o texto muda de linha noutros sítios).
Future<void> fidLoadFonts() async {
  const fonts = <String, List<String>>@@FONTS@@;
  for (final e in fonts.entries) {
    final loader = fid_s.FontLoader(e.key);
    var any = false;
    for (final path in e.value) {
      final f = fid_io.File(path);
      if (!f.existsSync()) continue;
      loader.addFont(Future.value(fid_d.ByteData.sublistView(f.readAsBytesSync())));
      any = true;
    }
    if (any) await loader.load();
  }
}

/// Guarda em [path] o que o ecrã montado mostra: os textos (e ícones) com o retângulo das
/// letras e a cor, as caixas pintadas, a cor de fundo da página e os erros. Só conta o que está
/// à vista: o que a janela ou um antepassado corta (uma lista que rola, um ClipRect) fica de
/// fora ou entra cortado. Um conteúdo que não cabe (transbordo) não é não abrir.
void fidWrite(String path, WidgetTester tester, List<String> errors) {
  final overflow = errors.where((e) => e.contains('overflowed')).toList();
  final fatal = errors.where((e) => !e.contains('overflowed')).toList();
  final view = tester.view.physicalSize / tester.view.devicePixelRatio;
  final screen = fid_m.Offset.zero & view;
  final texts = <Map<String, Object?>>[], boxes = <Map<String, Object?>>[];
  fid_m.Color? background;
  double r(double v) => (v * 10).roundToDouble() / 10;
  String hex(fid_m.Color c) => '#${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';
  int alpha(fid_m.Color c) => c.toARGB32() >> 24;
  fid_m.Rect global(fid_r.RenderObject node, fid_m.Rect local) =>
      fid_m.MatrixUtils.transformRect(node.getTransformTo(null), local);
  bool empty(fid_m.Rect q) => q.width < 0.5 || q.height < 0.5;

  /// O retângulo das letras (não o da caixa do texto, que pode ser a linha toda).
  fid_m.Rect glyphs(fid_r.RenderBox node, List<fid_u.TextBox> lines) {
    if (lines.isEmpty) return fid_m.Offset.zero & node.size;
    var q = lines.first.toRect();
    for (final l in lines.skip(1)) {
      q = q.expandToInclude(l.toRect());
    }
    return q;
  }

  fid_m.Color? spanColor(fid_m.InlineSpan? span) {
    if (span is! fid_m.TextSpan) return null;
    if (span.style?.color != null) return span.style!.color;
    for (final c in span.children ?? const <fid_m.InlineSpan>[]) {
      final found = spanColor(c);
      if (found != null) return found;
    }
    return null;
  }

  // DE QUEM É. Para o relatório agrupar os defeitos por causa, cada texto e cada caixa leva o
  // widget do projeto que o pôs lá ('o', no original) e o componente DartRAD que o desenha ('k',
  // no convertido), com o tamanho de cada um.
  // O widget: o primeiro antepassado criado em lib/ do projeto. Num texto, se esse for só o
  // texto (Text, Icon), sobe-se pelos invólucros de um filho só (Padding, Center…) até ao
  // primeiro widget com nome (CheckboxListTile, ElevatedButton, AppBar); pára-se num que arruma
  // vários filhos (Column, ListView) ou que ocupa meio ecrã, e fica o texto.
  // O componente: o antepassado mais próximo que é o `ListenableBuilder` de um TControl.
  try {
    // ignore: invalid_use_of_protected_member
    fid_m.WidgetInspectorService.instance.addPubRootDirectories([
      fid_io.Directory('${fid_io.Directory.current.path}/lib').uri.toString(),
    ]);
  } catch (_) {}
  const plain = {'Text', 'RichText', 'Icon', 'SelectableText', 'ImageIcon'};
  const wrappers = {
    'Padding', 'Center', 'Align', 'SizedBox', 'Expanded', 'Flexible', 'Container', 'ConstrainedBox',
    'DefaultTextStyle', 'Semantics', 'Opacity', 'FittedBox', 'Positioned', 'SafeArea', 'Builder',
    'IconTheme', 'Theme', 'Tooltip', 'Hero', 'DecoratedBox', 'ColoredBox', 'ClipRRect', 'Transform',
    'AnimatedContainer', 'AnimatedOpacity', 'AnimatedPadding', 'FractionallySizedBox', 'Spacer',
    'IntrinsicHeight', 'IntrinsicWidth', 'LimitedBox', 'AspectRatio', 'Visibility', 'MediaQuery',
  };
  const stops = {
    'Scaffold', 'MaterialApp', 'CupertinoApp', 'CupertinoPageScaffold', 'Form', 'SingleChildScrollView',
    'ListView', 'GridView', 'CustomScrollView', 'PageView', 'TabBarView', 'Navigator', 'SliverList',
    'SliverToBoxAdapter', 'Drawer', 'Table',
  };
  final componentName = RegExp(
    r'(Button|AppBar|Bar|Tile|Field|Chip|Tab|Card|Dialog|Menu|Slider|Switch|Radio|Checkbox|Stepper|Badge|'
    r'Header|Section|Banner|SnackBar|Drawer|Dropdown|Picker|Avatar)$',
  );
  String typeName(Object o) => '${o.runtimeType}'.split('<').first;
  fid_m.Size? sizeOf(fid_m.Element e) {
    final ro = e.findRenderObject();
    return ro is fid_r.RenderBox && ro.hasSize ? ro.size : null;
  }

  Map<String, Object?> owner(fid_r.RenderObject node, {required bool box}) {
    final out = <String, Object?>{};
    final creator = node.debugCreator;
    if (creator is! fid_m.DebugCreator) return out;
    var open = true; // ainda à procura do widget do original
    void put(String key, String name, fid_m.Size? size) {
      out[key] = name;
      if (size != null) {
        out['${key}w'] = r(size.width);
        out['${key}h'] = r(size.height);
      }
    }

    // Antes do primeiro widget do projeto: o mais próximo com nome de componente (AppBar,
    // ListTile, TextButton…). Serve quando o do projeto é uma moldura que ocupa meio ecrã (um
    // AdminScaffold de outro pacote, que desenha o título por dentro): fica "AdminScaffold › AppBar".
    String? named, leaf;
    fid_m.Size? namedSize;
    bool look(fid_m.Element e) {
      final w = e.widget;
      if (open && !out.containsKey('o')) {
        final name = typeName(w);
        if (plain.contains(name)) leaf = name;
        if (named == null && !name.startsWith('_') && componentName.hasMatch(name) && !wrappers.contains(name)) {
          named = name;
          namedSize = sizeOf(e);
        }
      }
      if (!out.containsKey('k') && w is fid_m.ListenableBuilder) {
        var control = false;
        try {
          control = (w.listenable as dynamic).isContainer is bool;
        } catch (_) {}
        if (control) put('k', typeName(w.listenable), sizeOf(e));
      }
      if (open && fid_m.debugIsWidgetLocalCreation(w)) {
        final name = typeName(w), size = sizeOf(e);
        final half = size != null && size.width * size.height >= screen.width * screen.height / 2;
        if (!out.containsKey('o')) {
          // O primeiro: fica, a não ser que se ache melhor mais acima.
          if (half && !box && !plain.contains(name) && (named ?? leaf) != null) {
            put('o', '$name › ${named ?? leaf}', named == null ? null : namedSize);
          } else {
            put('o', name, size);
          }
          if (box || !plain.contains(name)) open = false;
        } else if (!wrappers.contains(name)) {
          if (!stops.contains(name) && w is! fid_m.MultiChildRenderObjectWidget && !half) put('o', name, size);
          open = false;
        }
      }
      return open || !out.containsKey('k');
    }

    if (look(creator.element)) creator.element.visitAncestorElements(look);
    return out;
  }

  // [hidden]: o texto está lá mas não se vê (fora da janela, cortado por um antepassado).
  void addText(
    fid_r.RenderBox node,
    String text,
    fid_m.Rect local,
    fid_m.Color? color,
    fid_m.Rect clip,
    bool hidden,
  ) {
    // (U+FFFC é o lugar de um widget dentro do texto)
    final t = text.replaceAll('\uFFFC', '').trim();
    if (t.isEmpty) return;
    final whole = global(node, local);
    var seen = hidden ? whole : whole.intersect(clip);
    final out = hidden || empty(seen);
    if (out) seen = whole;
    texts.add({
      if (out) 'f': true,
      't': t,
      'x': r(seen.left),
      'y': r(seen.top),
      'w': r(seen.width),
      'h': r(seen.height),
      'c': color == null ? null : hex(color),
      ...owner(node, box: false),
    });
  }

  // [clip]: o que os antepassados deixam ver; [behind]: a cor opaca que está por baixo.
  void visit(fid_r.RenderObject node, fid_m.Rect clip, fid_m.Color? behind, bool hidden) {
    if (node is fid_r.RenderOffstage && node.offstage) return;
    if (node is fid_r.RenderOpacity && node.opacity == 0) return;
    if (node is fid_r.RenderAnimatedOpacity && node.opacity.value == 0) return;
    var under = behind;
    if (node is fid_r.RenderBox && node.attached && node.hasSize) {
      final seen = global(node, fid_m.Offset.zero & node.size).intersect(clip);
      final visible = !hidden && !empty(seen);
      if (node is fid_r.RenderParagraph) {
        final text = node.text.toPlainText(includeSemanticsLabels: false);
        final lines = node.getBoxesForSelection(fid_m.TextSelection(baseOffset: 0, extentOffset: text.length));
        addText(node, text, glyphs(node, lines), spanColor(node.text), clip, !visible);
      } else if (node is fid_r.RenderEditable) {
        final text = node.text?.toPlainText() ?? '';
        final lines = node.getBoxesForSelection(fid_m.TextSelection(baseOffset: 0, extentOffset: text.length));
        addText(node, text, glyphs(node, lines), spanColor(node.text), clip, !visible);
      }
      if (visible) {
        // Uma caixa pintada: um Material (cartão, botão), um Container com cor ou borda.
        fid_m.Color? fill;
        var border = false, raised = false;
        if (node is fid_r.RenderPhysicalModel) {
          fill = node.color;
          raised = node.elevation > 0;
        } else if (node is fid_r.RenderPhysicalShape) {
          fill = node.color;
          raised = node.elevation > 0;
        } else if (node is fid_r.RenderDecoratedBox && node.decoration is fid_m.BoxDecoration) {
          final d = node.decoration as fid_m.BoxDecoration;
          fill = d.gradient == null && d.image == null ? d.color : null;
          border = d.border != null;
        } else if (node is fid_r.RenderDecoratedBox && node.decoration is fid_m.ShapeDecoration) {
          final d = node.decoration as fid_m.ShapeDecoration;
          fill = d.gradient == null && d.image == null ? d.color : null;
          border = d.shape.dimensions != fid_m.EdgeInsets.zero;
        } else if ('${node.runtimeType}' == '_RenderColoredBox') {
          // (a classe é privada: a cor lê-se pelo nome)
          final c = (node as dynamic).color;
          if (c is fid_m.Color) fill = c;
        }
        if (fill != null && alpha(fill) == 0) fill = null;
        if (fill != null || border || raised) {
          final opaque = fill != null && alpha(fill) == 0xFF;
          final page = seen.width >= screen.width * 0.98 && seen.height >= screen.height * 0.6;
          if (page) {
            // A cor de fundo é a da última superfície opaca que cobre a página.
            if (opaque) background = fill;
          } else if (border || raised || (fill != null && fill != behind)) {
            // (uma caixa da cor do que está por baixo, sem borda nem sombra, não se vê)
            boxes.add({
              'x': r(seen.left),
              'y': r(seen.top),
              'w': r(seen.width),
              'h': r(seen.height),
              'c': fill == null ? null : hex(fill),
              'b': border,
              ...owner(node, box: true),
            });
          }
          if (opaque) under = fill;
        }
      }
    }
    void child(fid_r.RenderObject c) {
      var inner = clip;
      final local = node.describeApproximatePaintClip(c);
      if (local != null) inner = inner.intersect(global(node, local));
      // (o que fica fora do que se vê continua a ser percorrido, para se saber que está lá)
      visit(c, inner, under, hidden || empty(inner));
    }

    // Só os filhos que se pintam (um Offstage, os outros filhos de um IndexedStack e as rotas
    // tapadas ficam de fora). Um ExcludeSemantics esconde os filhos só da acessibilidade.
    if (node is fid_r.RenderExcludeSemantics) {
      node.visitChildren(child);
    } else {
      node.visitChildrenForSemantics(child);
    }
  }

  for (final root in tester.binding.renderViews) {
    visit(root, screen, null, false);
  }
  fid_io.File(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(
      fid_c.jsonEncode({
        'largura': view.width,
        'altura': view.height,
        'erro': fatal.isEmpty ? null : fatal.first,
        'transbordo': overflow.isNotEmpty,
        'fundo': background == null ? null : hex(background!),
        'textos': texts,
        'caixas': boxes,
      }),
    );
}
''';

/// As letras que os testes carregam: família → ficheiros. As do pubspec do projeto ([dest]) e,
/// para as letras de omissão do tema (Roboto no teste, Segoe UI numa app Windows), a Segoe UI
/// desta máquina. Devolve também o que dizer no relatório.
///
/// A Roboto (a letra de omissão do tema Material, a do Android) vem da cache do SDK do Flutter
/// (`<flutterRoot>/bin/cache/artifacts/material_fonts`), quando lá está: é com ela que a app corre num
/// telemóvel, e com ela as quebras de linha e as alturas batem com as do Android. Sem ela, a Segoe UI.
({Map<String, List<String>> fonts, String note}) fontsFor(String dest, {bool testFont = false, String? flutterRoot}) {
  if (testFont) {
    return (
      fonts: const {},
      note:
          'letra de teste do Flutter (cada letra é um quadrado): as quebras de linha e as larguras dos textos '
          'não são as da app',
    );
  }
  final fonts = <String, List<String>>{};
  final pubspec = File(p.join(dest, 'pubspec.yaml'));
  if (pubspec.existsSync()) {
    String? family;
    for (final line in pubspec.readAsLinesSync()) {
      final f = RegExp(r'''^\s*-\s*family:\s*['"]?([^'"#]+?)['"]?\s*(#.*)?$''').firstMatch(line);
      if (f != null) {
        family = f[1];
        continue;
      }
      final a = RegExp(r'''^\s*-?\s*asset:\s*['"]?([^'"#]+?)['"]?\s*(#.*)?$''').firstMatch(line);
      if (a != null && family != null) {
        final file = File(p.join(dest, a[1]));
        if (file.existsSync()) (fonts[family] ??= []).add(file.absolute.path.replaceAll(r'\', '/'));
      }
    }
  }
  final project = fonts.keys.toList();
  final dir = p.join(Platform.environment['WINDIR'] ?? r'C:\Windows', 'Fonts');
  final segoe = [
    for (final name in const [
      'segoeui.ttf',
      'segoeuib.ttf',
      'segoeuii.ttf',
      'segoeuiz.ttf',
      'seguisb.ttf',
      'segoeuil.ttf',
    ])
      if (File(p.join(dir, name)).existsSync()) p.join(dir, name).replaceAll(r'\', '/'),
  ];
  final cache = flutterRoot == null ? null : p.join(flutterRoot, 'bin', 'cache', 'artifacts', 'material_fonts');
  final roboto = [
    if (cache != null)
      for (final name in const [
        'roboto-regular.ttf',
        'roboto-medium.ttf',
        'roboto-bold.ttf',
        'roboto-italic.ttf',
        'roboto-light.ttf',
        'roboto-black.ttf',
        'roboto-thin.ttf',
      ])
        if (File(p.join(cache, name)).existsSync()) p.join(cache, name).replaceAll(r'\', '/'),
  ];
  if (roboto.isNotEmpty) fonts.putIfAbsent('Roboto', () => roboto);
  if (segoe.isNotEmpty) {
    fonts.putIfAbsent('Roboto', () => segoe);
    fonts.putIfAbsent('Segoe UI', () => segoe);
  }
  return (
    fonts: fonts,
    note: [
      if (roboto.isNotEmpty)
        'letra de omissão: Roboto (da cache do SDK do Flutter, a do Android)'
      else if (segoe.isEmpty)
        'sem a Roboto nem a Segoe UI, a letra de omissão é a de teste do Flutter (cada letra é um quadrado): '
            'as quebras de linha não são fiáveis'
      else
        'letra de omissão: Segoe UI do Windows (no lugar da Roboto do tema)',
      if (project.isNotEmpty) 'fontes do projeto carregadas: ${project.join(', ')}',
    ].join('; '),
  );
}

/// Como construir o ecrã original de [s] (uma entrada dos ecrãs do banco) com os valores de
/// exemplo [values] (nome do parâmetro → expressão): a chamada e o import; ou porque não se pode
/// (classe privada, um parâmetro obrigatório sem valor).
///
/// (Faz o mesmo que o `_originalCall` do portão, que é privado; lá só se usa quando um valor de
/// exemplo foi inventado, aqui em todos os ecrãs.)
///
/// Um original numa classe privada abre-se por uma função pública que [expose] traz e que
/// [exposeOriginal] junta ao ficheiro da CÓPIA do projeto (o original do utilizador não muda).
({String? call, String? import, String? why, String? expose}) originalCall(
  String dest,
  String package,
  Map<String, Object?> s,
  Map<String, String> values,
) {
  ({String? call, String? import, String? why, String? expose}) no(String why) =>
      (call: null, import: null, why: why, expose: null);
  final cls = '${s['classe']}', rel = '${s['ficheiro']}';
  if (!rel.startsWith('lib/')) return no('o ficheiro original não está em lib/');
  final file = File(p.join(dest, rel));
  if (!file.existsSync()) return no('o ficheiro original não está na cópia');
  final unit = parseString(content: file.readAsStringSync(), throwIfDiagnostics: false).unit;
  if (unit.directives.whereType<PartOfDirective>().isNotEmpty) {
    return no('o ficheiro original é uma parte (`part of`) de outro');
  }
  final decl = unit.declarations
      .whereType<ClassDeclaration>()
      .where((c) => c.namePart.typeName.lexeme == cls)
      .firstOrNull;
  if (decl == null) return no('a classe original `$cls` não está no ficheiro');
  final ctors = decl.body.members.whereType<ConstructorDeclaration>().toList();
  final ctor = ctors.where((x) => x.name == null).firstOrNull;
  if (ctor == null && ctors.isNotEmpty) return no('a classe original `$cls` não tem construtor sem nome');
  final args = <String>[];
  final inner = <String>[]; // os mesmos argumentos, dentro da função exposta (a0, b: a1…)
  final raw = <String>[]; // os valores, pela mesma ordem (a chamada à função exposta)
  for (final fp in ctor?.parameters.parameters ?? const <FormalParameter>[]) {
    final n = fp.name?.lexeme;
    final value = n == null ? null : values[n];
    if (value == null) {
      if (fp.isRequiredPositional || fp.isRequiredNamed) {
        return no('o construtor de `$cls` pede `$n`, que não é um dos parâmetros que o formulário recebeu');
      }
      if (fp.isOptionalPositional) break;
      continue;
    }
    final a = 'a${inner.length}';
    args.add(fp.isNamed ? '$n: $value' : value);
    raw.add(value);
    inner.add(fp.isNamed ? '$n: $a' : a);
  }
  final import = "import 'package:$package/${rel.substring(4)}' as fid_orig;";
  if (!cls.startsWith('_')) return (call: 'fid_orig.$cls(${args.join(', ')})', import: import, why: null, expose: null);
  // Privada: só se chega de dentro do ficheiro. Os argumentos vão como `dynamic` (cada um tem o
  // tipo do parâmetro do original, e o Dart aceita dynamic em qualquer tipo).
  final fn = exposedName(cls);
  final params = [for (var i = 0; i < inner.length; i++) 'dynamic a$i'].join(', ');
  return (
    call: 'fid_orig.$fn(${raw.join(', ')})',
    import: import,
    why: null,
    expose:
        '\n// Só na cópia da ferramenta de fidelidade (tool/fidelidade.dart): abre o ecrã privado `$cls`\n'
        '// de fora do ficheiro. O original do projeto não tem isto.\n'
        'Widget $fn($params) => $cls(${inner.join(', ')});\n',
  );
}

/// O nome da função que abre o ecrã privado [cls] de fora do ficheiro (`_Ecra` → `fidOriginalEcra`).
String exposedName(String cls) => 'fidOriginal${cls.replaceFirst(RegExp(r'^_+'), '')}';

/// Junta [expose] ao ficheiro original do ecrã [s] na cópia [dest], se ainda lá não estiver.
void exposeOriginal(String dest, Map<String, Object?> s, String expose) {
  final file = File(p.join(dest, '${s['ficheiro']}'));
  final src = file.readAsStringSync();
  if (src.contains('Widget ${exposedName('${s['classe']}')}(')) return;
  file.writeAsStringSync('$src$expose');
}

/// A adaptação de um original numa classe privada (ver [originalCall]).
const adaptationPrivate = 'função pública na cópia (a classe original é privada)';

/// A adaptação de um ecrã aberto com um valor de exemplo inventado pelo portão.
const adaptationInvented = 'valor de exemplo inventado pelo portão';

/// Erros que vêm do que o arnês não dá (dados, rede, um Provider) ou do nosso teste (não compila),
/// e não do código do original.
/// Também o contexto que só a app monta à volta do ecrã (um Material, um Scope, o GoRouter, um
/// TabController) e as asserções do próprio flutter_test.
final _harnessErrors = RegExp(
  r'Provider|ProviderNotFound|SocketException|HttpException|HTTP request failed|ClientException|'
  r'Failed to load|Compilation failed|Error: |loading |'
  r'No Material widget found|No \w+ found in context|No TabController|No MediaQuery|No Overlay|'
  r'No Directionality|No Scaffold|scope != null|em falta|_pendingExceptionDetails|overrode FlutterError\.onError|'
  r'flutter_test/src/binding\.dart',
);

/// O erro sem o "o original não abre a 400x1000: " da frente, para comparar com o do teste sem arnês.
String _bareError(String harness) => harness.replaceFirst(RegExp(r'^o original não abre a \d+x\d+: '), '').trim();

/// Os dois erros são o mesmo: um começa pelo outro (ou os primeiros 40 caracteres coincidem).
bool _sameError(String a, String b) {
  final x = a.trim(), y = b.trim();
  if (x.isEmpty || y.isEmpty) return false;
  if (x.startsWith(y) || y.startsWith(x)) return true;
  final n = math.min(40, math.min(x.length, y.length));
  return x.substring(0, n) == y.substring(0, n);
}

/// O estado de um ecrã cujo original não abriu no arnês ([harness], o erro). Só é "original com
/// defeito" (fora da conta) se o mesmo original também falhar SEM o arnês ([bare], a exceção que o
/// teste `_semarnes` citou; null se passou) com o MESMO erro, e esse erro não for de falta de dados,
/// rede, Provider ou contexto da app, nem do flutter_test. Senão, fica "original não abre no arnês":
/// não medido, e conta como tal.
({String estado, String motivo}) originalFailure(String harness, String? bare, {required bool ranBare}) {
  if (bare != null &&
      !_harnessErrors.hasMatch(bare) &&
      !_harnessErrors.hasMatch(harness) &&
      _sameError(_bareError(harness), bare)) {
    return (estado: 'original com defeito', motivo: '$harness; sem o arnês falha com o mesmo erro: $bare');
  }
  final without = bare != null
      ? 'sem o arnês: $bare'
      : ranBare
      ? 'sem o arnês abre'
      : 'sem o arnês não correu';
  return (
    estado: 'original não abre no arnês',
    motivo:
        '$harness ($without): falta-lhe o que o arnês não dá (dados, rede, um Provider ou o contexto que a app monta)',
  );
}

/// Os projetos nossos no banco (o portão e as apps do utilizador): a medida que vai para fora é só a
/// dos de terceiros (regra do Líder).
const ownProjects = {'padroes', 'tenda', 'tenda_bible', 'pvcraft_autos_app', 'studio_vieira', 'acessos_vieira'};

/// Os projetos do próprio portão: os "16 de fora" são todos os outros do banco.
const gateOwnProjects = {'padroes', 'tenda'};

/// Os dois conjuntos lado a lado (decisão do Líder): os "16 de fora" do portão e os "12 de terceiros",
/// cada um com a lista dos projetos e o seu nativo do mesmo portão.
String setsTable(List<String> slugs, Object? native) {
  String row(String name, Iterable<String> set) {
    final l = set.toList()..sort();
    final v = nativeShare(native, l);
    return '| $name | ${l.length} | ${v == null ? '—' : _n((v * 1000).round() / 10)} | ${l.join(', ')} |';
  }

  return [
    '| Conjunto | Projetos | Nativo % | Quais |',
    '|---|---|---|---|',
    row('De fora do portão', slugs.where((s) => !gateOwnProjects.contains(s))),
    row('De terceiros', slugs.where((s) => !ownProjects.contains(s))),
    '',
    'São conjuntos diferentes: os de fora do portão incluem apps nossas (${(ownProjects.difference(gateOwnProjects).toList()..sort()).join(', ')}). '
        'Nenhum texto público diz "terceiros" junto do número dos de fora do portão. Uso interno: antes de qualquer '
        'uso público mede-se outra vez sobre o master da versão que sair.',
  ].join('\n');
}

/// A frase do total: sempre com todos os ecrãs, sem percentagem sobre um denominador menor.
/// "Passam a comparação visual", nunca "iguais": há tolerâncias (decisão do Líder).
String totalSentence(Map<String, Object?> t) {
  final defect = t['foraDaConta'] as int? ?? 0;
  final notMeasured = (t['naoMedidos'] as int? ?? 0) - defect;
  return '${t['medidos']} de ${t['formularios']} medidos, passam a comparação visual com o original '
      '${t['passam']}; $defect com original com defeito; $notMeasured não medidos.';
}

/// A PERCENTAGEM NATIVA do portão que gerou as cópias medidas (o mesmo commit da medida): por
/// projeto, os componentes convertidos e os nós que ficaram em TWidgetHost (resumo.json do portão).
Map<String, Object?> nativeOf(String gate) {
  final f = File(p.join(gate, 'resumo.json'));
  if (!f.existsSync()) return const {};
  final j = jsonDecode(f.readAsStringSync()) as Map<String, Object?>;
  return {
    'gerado': j['gerado'],
    'projetos': {
      for (final r in (j['tabela'] as List? ?? const []).cast<Map<String, Object?>>())
        '${r['nome']}': {'convertidos': r['convertidos'] ?? 0, 'nosEmHosts': r['nosEmHosts'] ?? 0},
    },
  };
}

/// Os commits (sem as junções) que mudaram o conversor (lib/core) depois de o portão ter gerado as
/// cópias às [since]: o conversor medido é anterior a eles. Vazio sem git.
List<String> commitsAfter(String dartrad, String since) {
  try {
    final r = Process.runSync('git', [
      '-C',
      dartrad,
      'log',
      '--no-merges',
      '--since=$since',
      '--format=%h',
      'HEAD',
      '--',
      'lib/core',
    ], stdoutEncoding: utf8);
    return r.exitCode == 0
        ? const LineSplitter().convert('${r.stdout}'.trim()).where((l) => l.isNotEmpty).toList()
        : const [];
  } on ProcessException {
    return const [];
  }
}

/// A linha do cabeçalho sobre o conversor medido (o do portão, não o do HEAD).
String converterLine(Object? generated, Object? after) {
  if (generated == null) return '';
  final l = (after as List?)?.cast<String>() ?? const [];
  final g = '$generated'.replaceFirst('T', ' ').replaceFirst(RegExp(r':\d\d(\.\d+)?$'), '');
  return '**Conversor medido:** o do portão gerado a $g'
      '${l.isEmpty ? ', o mesmo do HEAD.' : ', anterior a ${l.reversed.join(', ')} (mudanças no conversor depois dele; não entram nesta medida).'}';
}

/// A marca da frase (interna): "(conversor de dd/MM; interna)".
String converterMark(Object? generated) {
  final m = RegExp(r'^\d{4}-(\d\d)-(\d\d)').firstMatch('${generated ?? ''}');
  return m == null ? '(interna)' : '(conversor de ${m[2]}/${m[1]}; interna)';
}

/// A fração nativa dos [slugs] (null = sem dados): convertidos / (convertidos + nós em TWidgetHost).
double? nativeShare(Object? native, Iterable<String> slugs) {
  final by = (native as Map?)?['projetos'] as Map?;
  if (by == null) return null;
  var conv = 0, hosts = 0, found = false;
  for (final s in slugs) {
    final r = by[s] as Map?;
    if (r == null) continue;
    found = true;
    conv += (r['convertidos'] as num).toInt();
    hosts += (r['nosEmHosts'] as num).toInt();
  }
  return !found || conv + hosts == 0 ? null : conv / (conv + hosts);
}

/// A frase aprovada pelo Líder para os projetos de terceiros, com a percentagem nativa ao lado.
String publicSentence(Map<String, Object?> t, int projects, double? native) {
  int n(String k) => t[k] as int? ?? 0;
  int pct(int a, int b) => b == 0 ? 0 : (100 * a / b).round();
  final notMeasured = n('naoMedidos') - n('foraDaConta');
  return 'Em $projects projetos de terceiros (${n('formularios')} ecrãs), ${n('medidos')} foram medidos e '
      '${n('passam')} passam a comparação visual com o original (${pct(n('passam'), n('medidos'))} % dos '
      'medidos, ${pct(n('passam'), n('formularios'))} % do total); $notMeasured não abrem fora da app. '
      'Nesses projetos, ${native == null ? '—' : (native * 100).round()} % dos componentes ficam nativos; '
      'o resto mantém o código original num TWidgetHost.';
}

// ---------------------------------------------------------------- o relatório

/// Os motivos por que um ecrã medido não passa a fasquia da 1.0, pela ordem do relatório.
const barReasons = ['texto em falta', 'texto cortado', 'fundo', 'altura de linha', 'só abre num tamanho'];

/// A FASQUIA DA 1.0 de um ecrã medido (decidida pelo utilizador a 2026-12-05): nenhum texto do
/// original em falta nem cortado ("fora da vista"), o fundo da página igual e as alturas de linha
/// iguais dentro da tolerância (a distância de cada texto ao vizinho de cima). Posições ao píxel,
/// sombras e imagens ficam fora. Um ecrã que só abriu num dos tamanhos não passa. [e] tem as
/// contagens do ecrã somadas nos tamanhos e, se só abriu num, o 'motivo'.
Map<String, Object?> barOf(Map<String, Object?> e) {
  int n(String k) => switch (e[k]) {
    final int v => v,
    final List v => v.length,
    _ => 0,
  };
  final reasons = <String, String>{
    if (n('emFalta') > 0) 'texto em falta': 'texto em falta (${n('emFalta')})',
    if (n('foraDaVista') > 0) 'texto cortado': 'texto cortado (${n('foraDaVista')})',
    if (n('fundosDiferentes') > 0) 'fundo': 'fundo',
    if (n('alturaDeLinha') > 0) 'altura de linha': 'altura de linha (${n('alturaDeLinha')})',
    if (e['motivo'] != null) 'só abre num tamanho': 'só abre num tamanho',
  };
  return {'passa': reasons.isEmpty, 'motivos': reasons.keys.toList(), 'porque': reasons.values.join(', ')};
}

/// Os defeitos que entram na tabela por causa: a chave nas medidas e o nome.
const _causeKinds = [
  ('emFalta', 'texto em falta'),
  ('foraDaVista', 'texto fora da vista'),
  ('aMais', 'texto a mais'),
  ('deslocados', 'deslocado'),
  ('alturaDeLinha', 'altura de linha'),
  ('tamanho', 'tamanho diferente'),
  ('recuo', 'recuo diferente dentro da caixa'),
  ('textoDiferente', 'texto diferente'),
  ('corDiferente', 'cor diferente'),
  ('caixasEmFalta', 'caixa em falta'),
  ('caixasAMais', 'caixa a mais'),
  ('caixasDeslocadas', 'caixa deslocada'),
  ('caixasTamanho', 'caixa com outro tamanho'),
  ('caixasCor', 'caixa com outra cor'),
];

/// Os defeitos de [screens] (os ecrãs medidos, cada um com o seu 'projeto') AGRUPADOS POR CAUSA:
/// o widget do original, o componente do convertido e o defeito. Para cada grupo: em quantos
/// ecrãs aparece, quantas vezes (somando os tamanhos), o desvio mais comum e a altura mais comum
/// do widget e do componente. Do mais repetido para o menos: é a lista de trabalho do importador.
///
/// Dos deslocados não entram os arrastados (não são causa de nada); o desvio dos outros é o
/// passo, isto é, quanto mudou a distância ao vizinho de cima.
List<Map<String, Object?>> causesOf(Iterable<Map<String, Object?>> screens) {
  final groups = <String, Map<String, Object?>>{};
  final blockers = <Set<String>>[]; // por ecrã medido, o que o impede de passar a fasquia
  String? commonest(Map<String, int> counts) {
    if (counts.isEmpty) return null;
    final best = counts.entries.reduce((a, b) => b.value > a.value ? b : a);
    return best.key;
  }

  for (final e in screens) {
    if (e['estado'] != 'medido') continue;
    final screen = '${e['projeto']}/${e['form']}';
    final blocking = blockersOf(e);
    blockers.add(blocking);
    for (final m in (e['tamanhos']! as Map).values.cast<Map>()) {
      for (final (key, title) in _causeKinds) {
        for (final t in (m[key] as List? ?? const []).cast<Map>()) {
          if (t['arrastado'] == true) continue;
          final from = '${t['de'] ?? '—'}', to = '${t['para'] ?? '—'}';
          final g = groups[causeKey(t, key)] ??= {
            'chave': causeKey(t, key),
            'de': from,
            'para': to,
            'defeito': title,
            'ecras': <String>{},
            'vezes': 0,
            'desvios': <String, int>{},
            'alturas': <String, int>{},
          };
          (g['ecras']! as Set<String>).add(screen);
          g['vezes'] = (g['vezes']! as int) + 1;
          if (t['tipico'] case final String d when d.isNotEmpty) {
            (g['desvios']! as Map<String, int>).update(d, (n) => n + 1, ifAbsent: () => 1);
          }
          if ((t['deAltura'], t['paraAltura']) case (final num a, final num b)) {
            (g['alturas']! as Map<String, int>).update(
              '${_n(a.toDouble())} → ${_n(b.toDouble())}',
              (n) => n + 1,
              ifAbsent: () => 1,
            );
          }
        }
      }
    }
  }
  final out = [
    for (final g in groups.values)
      {
        'de': g['de'],
        'para': g['para'],
        'defeito': g['defeito'],
        'ecras': (g['ecras']! as Set<String>).length,
        'vezes': g['vezes'],
        // O desvio mais comum e quantas vezes aparece; a altura mais comum do widget e do componente.
        'desvioTipico': commonest(g['desvios']! as Map<String, int>),
        'desvioTipicoVezes': (g['desvios']! as Map<String, int>)[commonest(g['desvios']! as Map<String, int>)],
        'alturaTipica': commonest(g['alturas']! as Map<String, int>),
        'exemplos': (g['ecras']! as Set<String>).take(3).toList(),
        // Quantos ecrãs medidos passariam a fasquia com esta causa corrigida: sozinha, e junto com o
        // fundo da página (que falha em quase todos).
        'passariam': blockers.where((s) => s.every((k) => k == g['chave'])).length,
        'passariamComFundo': blockers.where((s) => s.every((k) => k == g['chave'] || k == 'fundo')).length,
      },
  ];
  out.sort((a, b) {
    final n = (b['vezes']! as int).compareTo(a['vezes']! as int);
    return n != 0 ? n : (b['ecras']! as int).compareTo(a['ecras']! as int);
  });
  return out;
}

/// A chave de uma causa: o widget do original, o componente e o defeito ([kind], a chave nas medidas).
String causeKey(Map t, String kind) => '${t['de'] ?? '—'}\t${t['para'] ?? '—'}\t$kind';

/// O que impede um ecrã medido de passar a fasquia: as causas (ver [causeKey]) dos textos em
/// falta, cortados e com outra altura de linha, 'fundo' se o fundo difere e 'tamanho' se só abriu
/// num dos tamanhos. Vazio = passa.
Set<String> blockersOf(Map<String, Object?> e) {
  final out = <String>{if (e['motivo'] != null) 'tamanho'};
  for (final m in (e['tamanhos'] as Map? ?? const {}).values.cast<Map>()) {
    if (m['fundosDiferentes'] == 1) out.add('fundo');
    for (final kind in const ['emFalta', 'foraDaVista', 'alturaDeLinha']) {
      for (final t in (m[kind] as List? ?? const []).cast<Map>()) {
        out.add(causeKey(t, kind));
      }
    }
  }
  return out;
}

/// Junta os projetos medidos num relatório: totais por projeto, total geral e os piores ecrãs.
Map<String, Object?> buildReport(List<Map<String, Object?>> projects, double tolerance) {
  Map<String, Object?> totals(Iterable<Map<String, Object?>> screens) {
    final measured = screens.where((e) => e['estado'] == 'medido').toList();
    int state(String s) => screens.where((e) => e['estado'] == s).length;
    double? mean(Iterable<num?> values) {
      final present = values.nonNulls.toList();
      return present.isEmpty ? null : present.reduce((a, b) => a + b) / present.length;
    }

    final nota = mean(measured.map((e) => e['nota'] as num?));
    return {
      'formularios': screens.length,
      'medidos': measured.length,
      'semOriginal': state('sem original'),
      'semTeste': state('sem teste'),
      'originalComDefeito': state('original com defeito'),
      'convertidoNaoAbre': state('convertido não abre'),
      for (final k in _countKeys) k: _sum(measured, k),
      'passariamComFundo': measured.where((e) => blockersOf(e).every((k) => k == 'fundo')).length,
      'defeitos': _sum(measured, 'defeitos'),
      // A fasquia da 1.0: quantos ecrãs medidos passam e, dos outros, quantos por cada motivo.
      'passam': measured.where((e) => (e['fasquia'] as Map?)?['passa'] == true).length,
      'naoPassamPor': {
        for (final r in barReasons)
          r: measured.where((e) => ((e['fasquia'] as Map?)?['motivos'] as List? ?? const []).contains(r)).length,
      },
      'naoMedidos': screens.length - measured.length,
      // Um original que não abre é defeito do projeto de origem: não conta contra o importador.
      'foraDaConta': state('original com defeito'),
      'originalNaoAbreNoArnes': state('original não abre no arnês'),
      'comAdaptacao': measured.where((e) => e['adaptacao'] != null).length,
      'semDefeitos': measured.where((e) => e['defeitos'] == 0).length,
      // As notas do projeto: a média das dos ecrãs medidos.
      'nota': nota?.round(),
      'notas': {
        for (final k in _scoreKeys)
          k: switch (mean(measured.map((e) => (e['notas'] as Map?)?[k] as num?))) {
            final v? => _round3(v),
            _ => null,
          },
      },
    };
  }

  List<Map<String, Object?>> screensOf(Map<String, Object?> pr) => (pr['ecras']! as List).cast<Map<String, Object?>>();
  final all = [
    for (final pr in projects)
      for (final e in screensOf(pr)) {...e, 'projeto': pr['projeto']},
  ];
  // Os piores: a nota mais baixa primeiro; com a mesma nota, o que tem mais defeitos.
  final worst = all.where((e) => e['estado'] == 'medido' && (e['defeitos']! as int) > 0).toList()
    ..sort((a, b) {
      final na = (a['nota'] as int?) ?? 101, nb = (b['nota'] as int?) ?? 101;
      return na != nb ? na.compareTo(nb) : (b['defeitos']! as int).compareTo(a['defeitos']! as int);
    });
  return {
    'nota':
        'Fidelidade dos ecrãs convertidos (tool/fidelidade.dart). Só medida: não fecha nada. '
        'As contagens somam os tamanhos: cada ecrã é medido a ${sizes.map((s) => '${s.$1}×${s.$2}').join(' e a ')}. '
        'As notas vão de 0 a 1 (a do ecrã, de 0 a 100, é a média das quatro).',
    'tolerancia': tolerance,
    'toleranciaCor': colorTolerance,
    'tamanhos': [for (final (w, h) in sizes) '${w}x$h'],
    'total': totals(all),
    // Para fora (regra do Líder): só os projetos de terceiros.
    'totalTerceiros': totals([
      for (final pr in projects)
        if (!ownProjects.contains(pr['projeto'])) ...screensOf(pr),
    ]),
    'causas': causesOf(all),
    'projetos': [
      for (final pr in projects)
        {
          'projeto': pr['projeto'],
          'falhou': ?pr['falhou'],
          'letra': ?pr['letra'],
          'total': totals(screensOf(pr)),
          'ecras': pr['ecras'],
        },
    ],
    'piores': [
      for (final e in worst.take(10))
        {
          'projeto': e['projeto'],
          'form': e['form'],
          'classe': e['classe'],
          'nota': e['nota'],
          'notas': e['notas'],
          'defeitos': e['defeitos'],
          for (final k in _defectKeys) k: e[k],
        },
    ],
  };
}

String _pct(Object? v) => v == null ? '—' : '${((v as num) * 100).round()}';

List<String> _cells(Map<String, Object?> t) {
  final n = t['notas']! as Map;
  return [
    '${t['formularios']}',
    '${t['medidos']}',
    '${t['nota'] ?? '—'}',
    _pct(n['blocos']),
    _pct(n['texto']),
    _pct(n['posicao']),
    _pct(n['cor']),
    '${t['textos']}',
    '${t['emFalta']}',
    '${t['aMais']}',
    '${t['foraDaVista']}',
    '${t['deslocados']}',
    '${t['deslocadosPrimeiros']}',
    '${t['deslocadosRepetidos']}',
    '${t['tamanho']}',
    '${t['textoDiferente']}',
    '${t['corDiferente']}',
    '${t['fundosDiferentes']}',
  ];
}

const _columns = [
  'form.',
  'medidos',
  'nota',
  'blocos',
  'texto',
  'posição',
  'cor',
  'textos',
  'em falta',
  'a mais',
  'escond.',
  'desloc.',
  '1.os',
  'repet.',
  'tamanho',
  'txt dif.',
  'cor dif.',
  'fundos',
];

/// A tabela dos totais por projeto, em texto (para o terminal).
String summaryTable(Map<String, Object?> report) {
  String row(String name, List<String> cells) => '  ${name.padRight(14)}${cells.map((c) => c.padLeft(9)).join()}';
  return [
    row('projeto', _columns),
    for (final pr in (report['projetos']! as List).cast<Map<String, Object?>>())
      row('${pr['projeto']}', _cells(pr['total']! as Map<String, Object?>)),
    row('TOTAL', _cells(report['total']! as Map<String, Object?>)),
  ].join('\n');
}

/// A linha do relatório com o código medido (ver [measuredCode]).
String codeLine(Object? code) {
  if (code is! Map || '${code['commit'] ?? ''}'.isEmpty) {
    return '**Código medido:** desconhecido (sem git, ou a pasta não é a raiz da sua árvore do git).';
  }
  final changed = (code['alterados'] as List? ?? const []).cast<Object?>();
  return '**Código medido:** HEAD `${code['commit']}`, '
      '${changed.isEmpty ? 'sem alterações' : 'com alterações em ${changed.map((f) => '`$f`').join(', ')}'}.';
}

/// O relatório em Markdown: totais, os piores ecrãs e, por projeto, cada ecrã com o que difere.
String renderReport(Map<String, Object?> report) {
  final b = StringBuffer();
  final projects = (report['projetos']! as List).cast<Map<String, Object?>>();
  final total = report['total']! as Map<String, Object?>;
  final tolerance = _n((report['tolerancia']! as num).toDouble());
  b
    ..writeln('# Fidelidade dos ecrãs convertidos')
    ..writeln()
    ..writeln(
      'Cada formulário convertido é aberto ao lado do ecrã original, com a mesma app à volta, a '
      '${(report['tamanhos']! as List).map((s) => '$s'.replaceAll('x', '×')).join(' e a ')}. Compara-se o que '
      'está à vista: os textos e os ícones (retângulo das letras e cor), as caixas pintadas e a cor de fundo. '
      'É só medida: não fecha nada.',
    )
    ..writeln()
    ..writeln(codeLine(report['codigo']))
    ..writeln()
    ..writeln(converterLine((report['nativo'] as Map?)?['gerado'], report['conversorDepois']))
    ..writeln()
    ..writeln(
      '**Ler com a percentagem nativa.** O que fica num TWidgetHost corre o código original e passa por '
      'construção; a fidelidade de um projeto só diz alguma coisa ao lado do seu **Nativo %** (componentes '
      'convertidos sobre convertidos mais nós em TWidgetHost, do portão que gerou as cópias medidas'
      '${switch ((report['nativo'] as Map?)?['gerado']) {
        final g? => ', gerado a $g',
        _ => '',
      }}). Exemplo: um projeto '
      'com 100 e 4 % nativo passa quase só pelo código original. "Passa" quer dizer que passa a comparação '
      'visual com o original, dentro das tolerâncias abaixo; não quer dizer igual.',
    )
    ..writeln()
    ..writeln(
      '- **Notas** (de 0 a 100; as do Design2Code sem a do CLIP): **blocos** = área dos textos emparelhados sobre '
      'a área de todos; **texto** = semelhança dos pares; **posição** = quão perto estão os centros; **cor** = '
      'quão perto estão as cores do texto. A nota do ecrã é a média das quatro; a do projeto, a média dos ecrãs.',
    )
    ..writeln(
      '- **Defeitos** (os do GVT; as contagens somam os dois tamanhos): em falta, a mais, deslocado (x ou y '
      'diferem mais de $tolerance px), tamanho diferente (largura ou altura), texto diferente, cor diferente '
      '(ΔE acima de ${_n((report['toleranciaCor']! as num).toDouble())}). Um par pode ter mais do que um defeito.',
    )
    ..writeln()
    ..writeln(
      '| Projeto | Formulários | Medidos | Nota | Blocos | Texto | Posição | Cor | Textos do original | Em falta | '
      'A mais | Fora da vista | Deslocados | Dos quais primeiros | Que repetem o passo | Tamanho | '
      'Texto diferente | Cor diferente | Fundos diferentes | Nativo % |',
    )
    ..writeln('|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|');
  final native = report['nativo'];
  String nativeCell(Iterable<String> slugs) => switch (nativeShare(native, slugs)) {
    final v? => _n((v * 1000).round() / 10),
    _ => '—',
  };
  final slugs = [for (final pr in projects) '${pr['projeto']}'];
  for (final pr in projects) {
    b.writeln(
      '| ${pr['projeto']} | ${_cells(pr['total']! as Map<String, Object?>).join(' | ')} | '
      '${nativeCell(['${pr['projeto']}'])} |',
    );
  }
  b
    ..writeln('| **Total** | ${_cells(total).map((c) => '**$c**').join(' | ')} | **${nativeCell(slugs)}** |')
    ..writeln()
    ..writeln(
      'Caixas pintadas (cartões, botões, campos; emparelhadas pela mais próxima, mais ruidosas do que os textos):',
    )
    ..writeln()
    ..writeln('| Projeto | Caixas do original | Em falta | A mais | Deslocadas | Tamanho | Cor diferente |')
    ..writeln('|---|---|---|---|---|---|---|');
  List<String> boxCells(Map<String, Object?> t) => [
    for (final k in const ['caixas', 'caixasEmFalta', 'caixasAMais', 'caixasDeslocadas', 'caixasTamanho', 'caixasCor'])
      '${t[k]}',
  ];
  for (final pr in projects) {
    b.writeln('| ${pr['projeto']} | ${boxCells(pr['total']! as Map<String, Object?>).join(' | ')} |');
  }
  b
    ..writeln('| **Total** | ${boxCells(total).map((c) => '**$c**').join(' | ')} |')
    ..writeln()
    ..writeln(
      'Ecrãs medidos sem nenhum defeito: ${total['semDefeitos']} de ${total['medidos']}. Não medidos: '
      '${total['semOriginal']} sem original que se possa abrir, ${total['semTeste']} sem teste do portão, '
      '${total['originalComDefeito']} com o original com defeito (não abre no teste; fora da conta), '
      '${total['convertidoNaoAbre']} em que o convertido não abre.',
    )
    ..writeln()
    ..writeln(
      'Banco inteiro: ${totalSentence(total)} Dos medidos, ${total['comAdaptacao']} com adaptação (o original '
      'abriu-se por uma função pública na cópia ou com valores de exemplo; o que o ecrã desenha é o mesmo).',
    )
    ..writeln()
    ..writeln(
      'Só projetos de terceiros (sem ${(ownProjects.toList()..sort()).join(', ')}): '
      '${totalSentence((report['totalTerceiros'] as Map?)?.cast<String, Object?>() ?? const {})}',
    )
    ..writeln()
    ..writeln(
      '${publicSentence((report['totalTerceiros'] as Map?)?.cast<String, Object?>() ?? const {}, slugs.where((s) => !ownProjects.contains(s)).length, nativeShare(native, slugs.where((s) => !ownProjects.contains(s))))} ${converterMark((native as Map?)?['gerado'])}',
    )
    ..writeln()
    ..writeln(setsTable(slugs, native))
    ..writeln()
    ..writeln(
      'Dos deslocados, os **primeiros** são onde um desvio começa; os que **repetem o passo** têm a mesma '
      'mudança de distância ao vizinho de cima que outro mais acima no mesmo ecrã (as linhas seguintes de uma '
      'lista em que todas ficaram com a mesma altura errada); os restantes foram arrastados.',
    )
    ..writeln()
    ..writeln('## Fasquia da 1.0')
    ..writeln()
    ..writeln(
      'Um ecrã medido passa quando não tem nenhum texto do original em falta nem cortado (fora da vista), o fundo '
      'da página é igual e as alturas de linha são iguais dentro de $tolerance px (a distância de cada texto ao '
      'vizinho de cima, nos dois tamanhos e na página inteira: abaixo da janela contam os textos que os dois lados '
      'desenham). Posições ao píxel, sombras e imagens ficam fora. Um ecrã que só abre '
      'num dos tamanhos não passa. Os não medidos contam à parte, com o motivo na secção de cada projeto.',
    )
    ..writeln()
    ..writeln(
      '**Ecrãs que passam a fasquia: ${total['passam']} de ${total['medidos']} medidos** '
      '(${total['naoMedidos']} não medidos, de ${total['formularios']} formulários).',
    )
    ..writeln()
    ..writeln(
      '| Projeto | Formulários | Medidos | Passam | ${barReasons.map((r) => 'Não passam: $r').join(' | ')} | '
      'Não medidos |',
    )
    ..writeln('|---|---|---|---|${barReasons.map((_) => '---|').join()}---|');
  List<String> barCells(Map<String, Object?> t) => [
    '${t['formularios']}',
    '${t['medidos']}',
    '${t['passam']}',
    for (final r in barReasons) '${(t['naoPassamPor']! as Map)[r]}',
    '${t['naoMedidos']}',
  ];
  for (final pr in projects) {
    b.writeln('| ${pr['projeto']} | ${barCells(pr['total']! as Map<String, Object?>).join(' | ')} |');
  }
  b
    ..writeln('| **Total** | ${barCells(total).map((c) => '**$c**').join(' | ')} |')
    ..writeln()
    ..writeln('Um ecrã pode não passar por mais do que um motivo.')
    ..writeln()
    ..writeln('Com o fundo da página igual passariam ${total['passariamComFundo']} de ${total['medidos']}.')
    ..writeln();
  final causes = (report['causas'] as List? ?? const []).cast<Map<String, Object?>>();
  final unlock = causes.where((g) => (g['passariamComFundo']! as int) > (total['passariamComFundo']! as int)).toList()
    ..sort((a, b) => (b['passariamComFundo']! as int).compareTo(a['passariamComFundo']! as int));
  if (unlock.isNotEmpty) {
    b
      ..writeln('As causas que, corrigidas junto com o fundo, mais ecrãs fazem passar:')
      ..writeln()
      ..writeln('| Original → componente | Defeito | Ecrãs | Vezes | Passariam (esta + fundo) |')
      ..writeln('|---|---|---|---|---|');
    for (final g in unlock.take(15)) {
      b.writeln(
        '| `${g['de']}` → `${g['para']}` | ${g['defeito']} | ${g['ecras']} | ${g['vezes']} | '
        '${g['passariamComFundo']} |',
      );
    }
    b.writeln();
  }
  b
    ..writeln('## Por causa')
    ..writeln();
  if (causes.isEmpty) {
    b.writeln('Nenhum defeito.');
  } else {
    const most = 60;
    b
      ..writeln(
        'Os defeitos agrupados pelo widget do original e pelo componente que o convertido pôs no lugar dele, do '
        'mais repetido para o menos. O widget é o primeiro com nome, criado no código do projeto, que contém o '
        'texto ou a caixa; o componente é o TControl mais próximo que o contém ("—" = não há: o texto é do '
        'próprio formulário, ou só existe de um lado). "Vezes" soma os dois tamanhos; os deslocados arrastados '
        'não entram. O desvio típico é o mais comum do grupo (nos deslocados, o passo: quanto mudou a distância ao '
        'vizinho de cima) e, entre parênteses, quantas vezes aparece. A altura é a do widget e a do componente. '
        '"Passariam" é quantos ecrãs medidos passariam a fasquia com esta causa corrigida, sozinha e junto com o '
        'fundo da página (hoje passam ${total['passam']}).',
      )
      ..writeln()
      ..writeln(
        '| # | Original → componente | Defeito | Ecrãs | Vezes | Desvio típico | Altura típica | Passariam | '
        'Com o fundo | Por exemplo |',
      )
      ..writeln('|---|---|---|---|---|---|---|---|---|---|');
    for (var i = 0; i < causes.length && i < most; i++) {
      final g = causes[i];
      final typical = g['desvioTipico'] == null ? '—' : '${g['desvioTipico']} (${g['desvioTipicoVezes']})';
      b.writeln(
        '| ${i + 1} | `${g['de']}` → `${g['para']}` | ${g['defeito']} | ${g['ecras']} | ${g['vezes']} | $typical | '
        '${g['alturaTipica'] ?? '—'} | ${g['passariam']} | ${g['passariamComFundo']} | '
        '${(g['exemplos']! as List).join(', ')} |',
      );
    }
    if (causes.length > most) {
      b
        ..writeln()
        ..writeln(
          'E mais ${causes.length - most} causas, com menos vezes (estão todas no `fidelidade.json`, em `causas`).',
        );
    }
  }
  b
    ..writeln()
    ..writeln('## Os piores ecrãs')
    ..writeln();
  final worst = (report['piores']! as List).cast<Map<String, Object?>>();
  if (worst.isEmpty) {
    b.writeln('Nenhum ecrã medido tem defeitos.');
  } else {
    b
      ..writeln('Da nota mais baixa para a mais alta.')
      ..writeln()
      ..writeln(
        '| # | Projeto | Formulário | Original | Nota | Blocos | Texto | Posição | Cor | Em falta | Deslocados | '
        'Tamanho | Fundos |',
      )
      ..writeln('|---|---|---|---|---|---|---|---|---|---|---|---|---|');
    for (var i = 0; i < worst.length; i++) {
      final e = worst[i], n = e['notas']! as Map;
      b.writeln(
        '| ${i + 1} | ${e['projeto']} | ${e['form']} | `${e['classe']}` | ${e['nota'] ?? '—'} | ${_pct(n['blocos'])} | '
        '${_pct(n['texto'])} | ${_pct(n['posicao'])} | ${_pct(n['cor'])} | ${e['emFalta']} | ${e['deslocados']} | '
        '${e['tamanho']} | ${e['fundosDiferentes']} |',
      );
    }
  }
  for (final pr in projects) {
    b
      ..writeln()
      ..writeln('## ${pr['projeto']}')
      ..writeln();
    if (pr['falhou'] != null) {
      b.writeln('Não medido: ${pr['falhou']}.');
      continue;
    }
    if (pr['letra'] != null) {
      b
        ..writeln('Letra: ${pr['letra']}.')
        ..writeln();
    }
    final screens = (pr['ecras']! as List).cast<Map<String, Object?>>();
    final measured = screens.where((e) => e['estado'] == 'medido').toList()
      ..sort((a, b) => ((a['nota'] as int?) ?? 101).compareTo((b['nota'] as int?) ?? 101));
    final prTotal = pr['total']! as Map<String, Object?>;
    final failing = measured.where((e) => (e['fasquia'] as Map?)?['passa'] == false).toList();
    b
      ..writeln('Ecrãs que passam a fasquia da 1.0: ${prTotal['passam']} de ${prTotal['medidos']} medidos.')
      ..writeln();
    if (failing.isNotEmpty) {
      b
        ..writeln('Não passam (${failing.length}):')
        ..writeln();
      for (final e in failing) {
        b.writeln('- ${e['form']}: ${(e['fasquia']! as Map)['porque']}');
      }
      b.writeln();
    }
    final clean = measured.where((e) => e['defeitos'] == 0).map((e) => '${e['form']}').toList();
    for (final e in measured.where((e) => e['defeitos'] != 0)) {
      final n = e['notas']! as Map;
      b
        ..writeln('### ${e['form']} (`${e['classe']}`, ${e['ficheiro']})')
        ..writeln()
        ..writeln(switch (e['fasquia']) {
          {'passa': true} => 'Fasquia da 1.0: passa.',
          final Map f => 'Fasquia da 1.0: não passa (${f['porque']}).',
          _ => 'Fasquia da 1.0: —',
        })
        ..writeln()
        ..writeln(
          'Nota ${e['nota'] ?? '—'} (blocos ${_pct(n['blocos'])}, texto ${_pct(n['texto'])}, posição '
          '${_pct(n['posicao'])}, cor ${_pct(n['cor'])}). Em ${e['textos']} textos: ${e['emFalta']} em falta, '
          '${e['aMais']} a mais, ${e['deslocados']} deslocados, ${e['tamanho']} com outro tamanho, '
          '${e['textoDiferente']} com outro texto, ${e['corDiferente']} com outra cor.'
          '${e['motivo'] == null ? '' : ' Só num tamanho: ${e['motivo']}.'}',
        )
        ..writeln();
      (e['tamanhos']! as Map).forEach((size, m) => _renderSize(b, '$size', (m as Map).cast<String, Object?>()));
    }
    if (clean.isNotEmpty) {
      b
        ..writeln('Sem defeitos (${clean.length}): ${clean.join(', ')}.')
        ..writeln();
    }
    final rest = screens.where((e) => e['estado'] != 'medido').toList();
    if (rest.isNotEmpty) {
      b
        ..writeln('Não medidos (${rest.length}):')
        ..writeln();
      for (final e in rest) {
        final tag = e['estado'] == 'original com defeito' ? 'original com defeito: ' : '';
        b.writeln('- ${e['form']} (`${e['classe']}`): $tag${e['motivo']}');
      }
    }
  }
  return b.toString();
}

void _renderSize(StringBuffer b, String size, Map<String, Object?> m) {
  List<Map> list(String key) => (m[key]! as List).cast<Map>();
  final notes = [
    if (m['fundosDiferentes'] == 1) 'fundo ${m['fundoOriginal']} no original e ${m['fundoConvertido']} no convertido',
    if (m['transbordoOriginal'] == true) 'o original transborda',
    if (m['transbordoConvertido'] == true) 'o convertido transborda',
  ];
  const textKinds = [
    ('emFalta', 'em falta'),
    ('aMais', 'a mais'),
    ('foraDaVista', 'fora da vista'),
    ('deslocados', 'deslocado'),
    ('alturaDeLinha', 'altura de linha'),
    ('tamanho', 'tamanho diferente'),
    ('recuo', 'recuo diferente dentro da caixa'),
    ('textoDiferente', 'texto diferente'),
    ('corDiferente', 'cor diferente'),
  ];
  const boxKinds = [
    ('caixasEmFalta', 'caixa em falta'),
    ('caixasAMais', 'caixa a mais'),
    ('caixasDeslocadas', 'caixa deslocada'),
    ('caixasTamanho', 'caixa com outro tamanho'),
    ('caixasCor', 'caixa com outra cor'),
  ];
  if (notes.isEmpty && [...textKinds, ...boxKinds].every((k) => list(k.$1).isEmpty)) return;
  b
    ..writeln('**${size.replaceAll('x', '×')}**${notes.isEmpty ? '' : ': ${notes.join('; ')}'}')
    ..writeln();
  String line(Map t) {
    final name = t['t'] == null ? '' : '"${t['t']}" ';
    String owner(String side) => t[side] == null
        ? ''
        : '`${t[side]}`${t['${side}Altura'] == null ? '' : ' de ${_n((t['${side}Altura'] as num).toDouble())}'}';
    final owners = [owner('de'), owner('para')].where((s) => s.isNotEmpty).join(' → ');
    final whose = owners.isEmpty ? '' : ' [$owners]';
    final step = t['passo'] == null ? '' : '; passo ${t['passo']}';
    return t['original'] == null
        ? '${name}em ${_box([t['x'], t['y'], t['w'], t['h']])}$whose'
        : '$name${t['oQue']}$step (original ${_box(t['original'] as List)}, convertido '
              '${_box(t['convertido'] as List)})$whose';
  }

  for (final (key, title) in [...textKinds, ...boxKinds]) {
    final all = list(key);
    // (dos deslocados, só os que começam um passo: os que o repetem e os arrastados contam-se no fim)
    final items = key == 'deslocados'
        ? all.where((t) => t['arrastado'] != true && t['repetido'] != true).toList()
        : all;
    final again = all.where((t) => t['repetido'] == true).length;
    final limit = key.startsWith('caixas') ? 5 : 10;
    for (final t in items.take(limit)) {
      b.writeln('- $title: ${line(t)}');
    }
    if (items.length > limit) b.writeln('- … e mais ${items.length - limit} ($title)');
    if (again > 0) b.writeln('- … e mais $again que repetem um passo de cima (a mesma causa outra vez)');
    if (all.length > items.length + again) {
      b.writeln(
        '- … e mais ${all.length - items.length - again} arrastados (guardaram a distância ao vizinho de cima)',
      );
    }
  }
  b.writeln();
}

/// Se o main.dart [source] monta um CupertinoApp (fora dos comentários): o original mede-se dentro
/// dele, e não na MaterialApp do portão (o tema e o estilo de texto por omissão são outros).
bool usesCupertinoApp(String source) {
  final code = source
      .split('\n')
      .map((l) {
        final c = l.indexOf('//');
        return c < 0 ? l : l.substring(0, c);
      })
      .join('\n');
  return RegExp(r'\bCupertinoApp(\.router)?\s*\(').hasMatch(code);
}
