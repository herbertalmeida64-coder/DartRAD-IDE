// Biblioteca da Ajuda: as páginas do manual (Docs/ajuda/*.md, lidas pelo IDE como
// assets) mais a referência gerada dos componentes (help_reference.dart).
// Dá o índice, a pesquisa e a resolução das ligações entre páginas.
// Dart puro (sem Flutter), para se poder testar e usar na linha de comandos.
import 'help_reference.dart';

/// A linha das palavras-chave de uma página ("Palavras-chave: …" ou, nas páginas em inglês,
/// "Keywords: …"): serve a pesquisa e não se mostra.
bool isHelpKeywordsLine(String line) => line.startsWith('Palavras-chave:') || line.startsWith('Keywords:');

/// Uma página da Ajuda.
class HelpPage {
  HelpPage(this.id, this.markdown) {
    final lines = markdown.split('\n');
    title = lines.firstWhere((l) => l.startsWith('# '), orElse: () => '# $id').substring(2).trim();
    final kw = lines.firstWhere(isHelpKeywordsLine, orElse: () => '');
    keywords = kw.isEmpty ? '' : kw.substring(kw.indexOf(':') + 1).trim();
    headings = [
      for (final l in lines)
        if (RegExp(r'^#{2,4} ').hasMatch(l)) l.replaceFirst(RegExp(r'^#+ '), ''),
    ];
  }

  /// '01-comecar', 'faq', 'referencia/TEdit'…
  final String id;
  final String markdown;
  late final String title;
  late final String keywords;
  late final List<String> headings;

  bool get isReference => id.startsWith('referencia/');
}

/// Um resultado de pesquisa.
class HelpHit {
  HelpHit(this.page, this.score, this.snippet);
  final HelpPage page;
  final double score;
  final String snippet;
}

/// Ordem e grupos do índice do manual (o resto vai para "Mais").
const helpManualOrder = [
  '01-comecar',
  '02-o-ide',
  '03-designer',
  '04-codigo-e-eventos',
  '05-layout-que-flui',
  '06-formularios-e-navegacao',
  '07-campos-e-validacao',
  '08-listas-e-dados',
  '09-tema-linguas-arranque',
  '10-unidades-opcionais',
  '11-projetos-flutter-existentes',
  '12-executar-e-compilar',
  '13-assistentes',
  '14-do-delphi-para-o-dartrad',
  '15-receitas',
];

const helpExtraOrder = ['faq', 'atalhos', 'novidades', 'limitacoes'];

class HelpLibrary {
  /// [manual]: id → Markdown das páginas do manual (sem a referência, que é gerada na
  /// língua [lang]: 'pt' ou 'en').
  HelpLibrary(Map<String, String> manual, {this.lang = 'pt'}) {
    for (final e in manual.entries) {
      // As páginas podem vir com CRLF (a cópia de trabalho no Windows): o parser do Markdown não
      // reconhece as tabelas nem as listas com o CR no fim da linha (verificação de 08/12).
      _pages[e.key] = HelpPage(e.key, e.value.replaceAll('\r\n', '\n'));
    }
    for (final id in referencePages().keys) {
      final md = referenceMarkdown(id, lang: lang);
      if (md != null) _pages['referencia/$id'] = HelpPage('referencia/$id', md);
    }
  }

  final String lang;
  final Map<String, HelpPage> _pages = {};

  Iterable<HelpPage> get pages => _pages.values;
  HelpPage? page(String id) => _pages[id];

  List<HelpPage> get manual => [
    for (final id in helpManualOrder) ?_pages[id],
    // Páginas novas que ainda não estão na ordem fixa.
    ..._pages.values.where((p) => !p.isReference && !helpManualOrder.contains(p.id) && !helpExtraOrder.contains(p.id)),
  ];

  List<HelpPage> get extras => [for (final id in helpExtraOrder) ?_pages[id]];

  List<HelpPage> get reference => [
    ?_pages['referencia/indice'],
    ..._pages.values.where((p) => p.isReference && p.id != 'referencia/indice'),
  ];

  /// Página de um componente (ou do formulário/Application), para o F1.
  HelpPage? forType(String type) => _pages['referencia/$type'];

  /// Resolve uma ligação [href] escrita na página [fromId] ('05-layout.md',
  /// 'referencia/TEdit.md', '../faq.md', 'TFlowPanel.md#x'). null = ligação externa
  /// ou página inexistente.
  String? resolve(String fromId, String href) {
    if (href.contains('://') || href.startsWith('mailto:')) return null;
    var path = href.split('#').first;
    if (path.isEmpty) return fromId;
    if (path.endsWith('.md')) path = path.substring(0, path.length - 3);
    final base = fromId.contains('/') ? fromId.substring(0, fromId.lastIndexOf('/')).split('/') : <String>[];
    final parts = [...base];
    for (final seg in path.split('/')) {
      if (seg == '..') {
        if (parts.isNotEmpty) parts.removeLast();
      } else if (seg != '.' && seg.isNotEmpty) {
        parts.add(seg);
      }
    }
    final id = parts.join('/');
    if (_pages.containsKey(id)) return id;
    // Uma ligação a um componente a partir do manual sem o prefixo.
    if (_pages.containsKey('referencia/$id')) return 'referencia/$id';
    return null;
  }

  /// Pesquisa por palavras: título (peso maior), palavras-chave, títulos de secção e texto.
  /// Ignora acentos e maiúsculas; termos com 3+ letras também contam como prefixo.
  List<HelpHit> search(String query, {int limit = 30}) {
    final terms = helpTokens(query).where((t) => t.length >= 2).toList();
    if (terms.isEmpty) return const [];
    final hits = <HelpHit>[];
    for (final p in _pages.values) {
      final title = helpTokens(p.title);
      final kw = helpTokens(p.keywords);
      final heads = helpTokens(p.headings.join(' '));
      final body = helpTokens(p.markdown);
      var score = 0.0;
      var matched = 0;
      for (final t in terms) {
        bool m(String w) => helpMatches(w, t);
        final s =
            (title.where(m).isNotEmpty ? 10 : 0) +
            (kw.where(m).isNotEmpty ? 6 : 0) +
            (heads.where(m).isNotEmpty ? 3 : 0) +
            (body.where(m).length.clamp(0, 6) * 0.5);
        if (s > 0) matched++;
        score += s;
      }
      if (score == 0) continue;
      // Páginas que têm TODOS os termos ficam à frente.
      score *= matched / terms.length;
      if (matched == terms.length) score += 5;
      hits.add(HelpHit(p, score, _snippet(p, terms)));
    }
    hits.sort((a, b) => b.score.compareTo(a.score));
    return hits.take(limit).toList();
  }

  String _snippet(HelpPage p, List<String> terms) {
    for (final line in p.markdown.split('\n')) {
      if (line.startsWith('#') || isHelpKeywordsLine(line) || line.trim().isEmpty) continue;
      final toks = helpTokens(line);
      if (terms.any((t) => toks.any((w) => helpMatches(w, t)))) {
        final clean = plainMarkdownLine(line);
        return clean.length > 160 ? '${clean.substring(0, 157)}…' : clean;
      }
    }
    return '';
  }
}

const _accents = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'é': 'e', 'ê': 'e', 'è': 'e', 'í': 'i', 'ì': 'i', //
  'ó': 'o', 'ô': 'o', 'õ': 'o', 'ò': 'o', 'ö': 'o', 'ú': 'u', 'ù': 'u', 'ü': 'u', 'ç': 'c',
};

/// Se a palavra [w] do texto corresponde ao termo [t] da pesquisa: igual, começa por
/// ele (3+ letras) ou tem o mesmo radical (as primeiras letras, sem a terminação:
/// "numerico" encontra "numeros", "validacao" encontra "validar").
bool helpMatches(String w, String t) {
  if (w == t) return true;
  if (t.length >= 3 && w.startsWith(t)) return true;
  if (t.length >= 6) {
    final stem = t.substring(0, t.length - 3 < 5 ? 5 : t.length - 3);
    return w.startsWith(stem);
  }
  return false;
}

/// Palavras de um texto, em minúsculas e sem acentos.
List<String> helpTokens(String s) {
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final c = String.fromCharCode(r);
    b.write(_accents[c] ?? c);
  }
  return RegExp(r'[a-z0-9_]+').allMatches(b.toString()).map((m) => m.group(0)!).toList();
}

/// Uma linha de Markdown como texto simples (para o resumo dos resultados da pesquisa): sem a
/// marca de lista ou de citação, com as ligações reduzidas ao texto, e sem ênfases nem código.
String plainMarkdownLine(String line) => line
    .replaceFirst(RegExp(r'^\s*(?:[-*+]|\d+\.|>)\s+'), '')
    .replaceAllMapped(RegExp(r'!?\[([^\]]*)\]\([^)]*\)'), (m) => m[1]!)
    .replaceAll(RegExp(r'[`*|]|__'), '')
    .trim();
