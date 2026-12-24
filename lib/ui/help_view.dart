// Janela da Ajuda: índice (manual, referência, mais), pesquisa e a página em
// Markdown, com ligações entre páginas, voltar/avançar e "copiar" nos blocos de código.
// As páginas do manual vêm dos assets Docs/ajuda/*.md; a referência é gerada dos
// metadados (lib/core/help_reference.dart). F1 abre a página do componente selecionado.
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:markdown/markdown.dart' as md;

import '../core/help_docs.dart';
import 'theme.dart';
import '../l10n/ide_l10n.dart';

final Map<String, HelpLibrary> _cache = {};

/// Lê as páginas do manual dos assets (uma vez por língua) e junta a referência gerada.
/// As páginas em português estão em Docs/ajuda/, as de outra língua em `Docs/ajuda/<lang>/`
/// com os mesmos nomes; uma página que ainda não exista nessa língua fica em português.
Future<HelpLibrary> loadHelpLibrary([AssetBundle? bundle, String? lang]) async {
  final language = lang ?? ideLanguage.value;
  final cached = _cache[language];
  if (cached != null && bundle == null) return cached;
  final b = bundle ?? rootBundle;
  final manifest = await AssetManifest.loadFromAssetBundle(b);
  final assets = manifest.listAssets();
  final pages = <String, String>{};
  Future<void> read(String dir) async {
    for (final a in assets) {
      if (!a.startsWith(dir) || !a.endsWith('.md') || a.substring(dir.length).contains('/')) continue;
      pages[a.substring(dir.length, a.length - 3)] = await b.loadString(a);
    }
  }

  await read('Docs/ajuda/'); // sem-tr
  var translated = language == 'pt';
  if (!translated) {
    final before = Map.of(pages);
    await read('Docs/ajuda/$language/'); // sem-tr
    translated = pages.keys.any((id) => pages[id] != before[id]);
  }
  final lib = HelpLibrary(pages, lang: translated ? language : 'pt');
  if (bundle == null) _cache[language] = lib;
  return lib;
}

/// Abre a Ajuda na página [page] ('01-comecar', 'referencia/TEdit'…). [highlight] é
/// uma propriedade ou evento a destacar (F1 no inspetor). [onAsk] liga o botão
/// "Perguntar ao assistente" (recebe a pergunta sugerida).
Future<void> showHelp(
  BuildContext context, {
  String? page,
  String? highlight,
  void Function(String question)? onAsk,
}) async {
  final lib = await loadHelpLibrary();
  if (!context.mounted) return;
  await showIdeDialog<void>(
    context,
    (c) => Dialog(
      insetPadding: const EdgeInsets.all(24),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180, maxHeight: 860),
        child: HelpView(library: lib, initialPage: page, highlight: highlight, onAsk: onAsk),
      ),
    ),
  );
}

class HelpView extends StatefulWidget {
  const HelpView({super.key, required this.library, this.initialPage, this.highlight, this.onAsk});
  final HelpLibrary library;
  final String? initialPage;
  final String? highlight;
  final void Function(String question)? onAsk;

  @override
  State<HelpView> createState() => _HelpViewState();
}

class _HelpViewState extends State<HelpView> {
  final _back = <String>[];
  final _forward = <String>[];
  late String _current;
  String? _highlight;
  final _search = TextEditingController();
  final _scroll = ScrollController();
  bool _refOpen = false;

  @override
  void initState() {
    super.initState();
    _current = widget.library.page(widget.initialPage ?? '') != null ? widget.initialPage! : '01-comecar';
    _highlight = widget.highlight;
    _refOpen = _current.startsWith('referencia/');
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _go(String id, {bool record = true}) {
    if (id == _current) return;
    setState(() {
      if (record) {
        _back.add(_current);
        _forward.clear();
      }
      _current = id;
      _highlight = null;
      if (id.startsWith('referencia/')) _refOpen = true;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _goBack() {
    if (_back.isEmpty) return;
    _forward.add(_current);
    _go(_back.removeLast(), record: false);
  }

  void _goForward() {
    if (_forward.isEmpty) return;
    _back.add(_current);
    _go(_forward.removeLast(), record: false);
  }

  @override
  Widget build(BuildContext context) {
    final col = IdeColors.of(context);
    final page = widget.library.page(_current)!;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): _goBack,
        const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): _goForward,
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop(),
      },
      child: Focus(
        autofocus: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: 280, child: _sidebar(col)),
            VerticalDivider(width: 1, color: col.border),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _toolbar(col, page),
                  Divider(height: 1, color: col.border),
                  Expanded(
                    child: SelectionArea(
                      child: ListView(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(32, 20, 32, 40),
                        children: [
                          if (_highlight != null) _highlightBox(col, page),
                          if (ideLanguage.value != widget.library.lang)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                tr('O manual ainda só existe em português.'),
                                style: TextStyle(color: col.textMuted, fontStyle: FontStyle.italic),
                              ),
                            ),
                          MarkdownView(
                            key: ValueKey(_current),
                            markdown: page.markdown,
                            onLink: (href) {
                              final id = widget.library.resolve(_current, href);
                              if (id != null) _go(id);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// F1 no inspetor: a explicação da propriedade/evento, por cima da página.
  Widget _highlightBox(IdeColors col, HelpPage page) {
    final h = _highlight!;
    String find(String md) => md.split('\n').firstWhere((l) => l.startsWith('| $h |'), orElse: () => '');
    // As propriedades comuns (Left, Font.Size…) estão na página "Propriedades comuns".
    var line = find(page.markdown);
    if (line.isEmpty) line = find(widget.library.page('referencia/comuns')?.markdown ?? '');
    final cells = line.split('|').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    final text = cells.isEmpty ? '' : cells.last.replaceAll('`', '');
    final code = cells.length > 1 ? cells[1].replaceAll('`', '') : '';
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: col.selection,
        borderRadius: BorderRadius.circular(IdeDims.radiusLarge),
        border: Border.all(color: col.accent.withValues(alpha: 0.4)),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: h,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (code.isNotEmpty)
              TextSpan(
                text: trf('  (em código: {0})', [code]),
                style: TextStyle(color: col.textMuted),
              ),
            TextSpan(text: text.isEmpty ? '' : '\n$text'),
          ],
        ),
      ),
    );
  }

  Widget _toolbar(IdeColors col, HelpPage page) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          IconButton(
            tooltip: tr('Voltar (Alt+←)'),
            icon: const Icon(Icons.arrow_back),
            onPressed: _back.isEmpty ? null : _goBack,
          ),
          IconButton(
            tooltip: tr('Avançar (Alt+→)'),
            icon: const Icon(Icons.arrow_forward),
            onPressed: _forward.isEmpty ? null : _goForward,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              page.title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (widget.onAsk != null)
            TextButton.icon(
              icon: const Icon(Icons.auto_awesome_outlined, size: 18),
              label: Text(tr('Perguntar ao assistente')),
              onPressed: () {
                final q = page.isReference
                    ? trf('Explica-me o {0} do DartRAD com um exemplo.', [page.title])
                    : trf('Tenho uma dúvida sobre "{0}": ', [page.title]);
                Navigator.of(context).pop();
                widget.onAsk!(q);
              },
            ),
          IconButton(
            tooltip: tr('Fechar (Esc)'),
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _sidebar(IdeColors col) {
    final q = _search.text.trim();
    final hits = q.isEmpty ? const <HelpHit>[] : widget.library.search(q);
    return Material(
      color: col.surfaceAlt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.search, size: 18),
                hintText: tr('Pesquisar na Ajuda'),
                suffixIcon: q.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () => setState(() => _search.clear()),
                      ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (hits.isNotEmpty) _go(hits.first.page.id);
              },
            ),
          ),
          Expanded(
            child: q.isNotEmpty
                ? (hits.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(trf('Nada encontrado para "{0}".', [q]), style: TextStyle(color: col.textMuted)),
                        )
                      : ListView(
                          children: [
                            for (final h in hits)
                              ListTile(
                                dense: true,
                                selected: h.page.id == _current,
                                title: Text(h.page.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                                subtitle: h.snippet.isEmpty
                                    ? null
                                    : Text(h.snippet, maxLines: 2, overflow: TextOverflow.ellipsis),
                                onTap: () => _go(h.page.id),
                              ),
                          ],
                        ))
                : ListView(
                    children: [
                      _group(col, tr('Manual')),
                      for (final p in widget.library.manual) _entry(p),
                      _group(col, tr('Mais')),
                      for (final p in widget.library.extras) _entry(p),
                      ExpansionTile(
                        initiallyExpanded: _refOpen,
                        dense: true,
                        title: Text(
                          tr('Referência dos componentes'),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        children: [for (final p in widget.library.reference) _entry(p, indent: true)],
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _group(IdeColors col, String t) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Text(
      t.toUpperCase(),
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: col.textMuted, letterSpacing: 0.6),
    ),
  );

  Widget _entry(HelpPage p, {bool indent = false}) => ListTile(
    dense: true,
    visualDensity: VisualDensity.compact,
    contentPadding: EdgeInsets.only(left: indent ? 28 : 16, right: 8),
    selected: p.id == _current,
    title: Text(p.id == 'referencia/indice' ? tr('Índice') : p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
    onTap: () => _go(p.id),
  );
}

// -----------------------------------------------------------------------------
// Markdown → widgets (títulos, parágrafos, listas, tabelas, citações, código).
// -----------------------------------------------------------------------------

class MarkdownView extends StatefulWidget {
  const MarkdownView({super.key, required this.markdown, required this.onLink});
  final String markdown;
  final void Function(String href) onLink;

  @override
  State<MarkdownView> createState() => _MarkdownViewState();
}

class _MarkdownViewState extends State<MarkdownView> {
  final _recognizers = <GestureRecognizer>[];
  late List<md.Node> _nodes;

  @override
  void initState() {
    super.initState();
    _parse();
  }

  @override
  void didUpdateWidget(MarkdownView old) {
    super.didUpdateWidget(old);
    if (old.markdown != widget.markdown) _parse();
  }

  void _parse() {
    // A linha "Palavras-chave:" serve a pesquisa; não se mostra.
    final src = widget.markdown.split('\n').where((l) => !isHelpKeywordsLine(l)).join('\n');
    _nodes = md.Document(extensionSet: md.ExtensionSet.gitHubFlavored, encodeHtml: false).parseLines(src.split('\n'));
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
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final n in _nodes) _block(context, n)],
    );
  }

  TextStyle _base(BuildContext c) =>
      TextStyle(fontSize: 14, height: 1.5, color: IdeColors.of(c).text, fontFamily: IdeDims.uiFont);

  Widget _block(BuildContext c, md.Node n, {int depth = 0}) {
    final col = IdeColors.of(c);
    if (n is md.Text) return Text(n.text, style: _base(c));
    final e = n as md.Element;
    switch (e.tag) {
      case 'h1' || 'h2' || 'h3' || 'h4':
        final size = {'h1': 24.0, 'h2': 19.0, 'h3': 16.0, 'h4': 14.0}[e.tag]!;
        return Padding(
          padding: EdgeInsets.only(top: e.tag == 'h1' ? 0 : 18, bottom: 8),
          child: Text.rich(
            _inline(
              c,
              e.children ?? const [],
              _base(c).copyWith(fontSize: size, fontWeight: FontWeight.w700, height: 1.25),
            ),
          ),
        );
      case 'p':
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text.rich(_inline(c, e.children ?? const [], _base(c))),
        );
      case 'ul' || 'ol':
        var i = 0;
        return Padding(
          padding: EdgeInsets.only(bottom: 10, left: depth == 0 ? 4 : 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final li in (e.children ?? const <md.Node>[]).whereType<md.Element>())
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 22,
                        child: Text(e.tag == 'ol' ? '${++i}.' : '•', style: _base(c).copyWith(color: col.textMuted)),
                      ),
                      Expanded(child: _listItem(c, li, depth)),
                    ],
                  ),
                ),
            ],
          ),
        );
      case 'pre':
        final code = e.textContent.replaceAll(RegExp(r'\n$'), '');
        return _CodeBlock(code: code);
      case 'blockquote':
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: col.accent, width: 3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final ch in e.children ?? const <md.Node>[]) _block(c, ch)],
          ),
        );
      case 'table':
        return _table(c, e);
      case 'hr':
        return Divider(color: col.border, height: 24);
      default:
        return Text.rich(_inline(c, e.children ?? const [], _base(c)));
    }
  }

  Widget _listItem(BuildContext c, md.Element li, int depth) {
    final kids = li.children ?? const <md.Node>[];
    final inline = <md.Node>[];
    final blocks = <Widget>[];
    void flush() {
      if (inline.isEmpty) return;
      blocks.add(Text.rich(_inline(c, List.of(inline), _base(c))));
      inline.clear();
    }

    for (final k in kids) {
      if (k is md.Element && const {'ul', 'ol', 'pre', 'p', 'blockquote', 'table'}.contains(k.tag)) {
        flush();
        blocks.add(
          k.tag == 'p' ? Text.rich(_inline(c, k.children ?? const [], _base(c))) : _block(c, k, depth: depth + 1),
        );
      } else {
        inline.add(k);
      }
    }
    flush();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: blocks);
  }

  Widget _table(BuildContext c, md.Element e) {
    final col = IdeColors.of(c);
    final rows = <List<md.Element>>[];
    var headerRows = 0;
    for (final section in (e.children ?? const <md.Node>[]).whereType<md.Element>()) {
      for (final tr in (section.children ?? const <md.Node>[]).whereType<md.Element>()) {
        rows.add((tr.children ?? const <md.Node>[]).whereType<md.Element>().toList());
        if (section.tag == 'thead') headerRows++;
      }
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    final n = rows.map((r) => r.length).reduce((a, b) => a > b ? a : b);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Table(
        border: TableBorder.all(color: col.border),
        defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
        columnWidths: n >= 4 ? {n - 1: const FlexColumnWidth(3)} : null,
        children: [
          for (var i = 0; i < rows.length; i++)
            TableRow(
              decoration: BoxDecoration(color: i < headerRows ? col.header : null),
              children: [
                for (var j = 0; j < n; j++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    child: j < rows[i].length
                        ? Text.rich(
                            _inline(
                              c,
                              rows[i][j].children ?? const [],
                              _base(c).copyWith(fontSize: 13, fontWeight: i < headerRows ? FontWeight.w600 : null),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  InlineSpan _inline(BuildContext c, List<md.Node> nodes, TextStyle style) {
    final col = IdeColors.of(c);
    final spans = <InlineSpan>[];
    for (final n in nodes) {
      if (n is md.Text) {
        spans.add(TextSpan(text: _unescape(n.text)));
        continue;
      }
      final e = n as md.Element;
      switch (e.tag) {
        case 'strong':
          spans.add(_inline(c, e.children ?? const [], style.copyWith(fontWeight: FontWeight.w700)));
        case 'em':
          spans.add(_inline(c, e.children ?? const [], style.copyWith(fontStyle: FontStyle.italic)));
        case 'code':
          spans.add(
            TextSpan(
              text: _unescape(e.textContent),
              style: style.copyWith(
                fontFamily: IdeDims.monoFont,
                fontSize: (style.fontSize ?? 14) - 1,
                backgroundColor: col.readOnlyBg,
              ),
            ),
          );
        case 'a':
          final href = e.attributes['href'] ?? '';
          final r = TapGestureRecognizer()..onTap = () => widget.onLink(href);
          _recognizers.add(r);
          spans.add(
            TextSpan(
              children: [
                _inline(
                  c,
                  e.children ?? const [],
                  style.copyWith(color: col.accent, decoration: TextDecoration.underline),
                ),
              ],
              recognizer: r,
            ),
          );
        case 'br':
          spans.add(const TextSpan(text: '\n'));
        default:
          spans.add(_inline(c, e.children ?? const [], style));
      }
    }
    return TextSpan(style: style, children: spans);
  }

  static String _unescape(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'");
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock({required this.code});
  final String code;

  @override
  Widget build(BuildContext context) {
    final col = IdeColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: col.readOnlyBg,
        border: Border.all(color: col.border),
        borderRadius: BorderRadius.circular(IdeDims.radius),
      ),
      child: Stack(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 10, 44, 10),
            child: Text(
              code,
              style: TextStyle(fontFamily: IdeDims.monoFont, fontSize: 13, height: 1.45, color: col.text),
            ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: IconButton(
              tooltip: tr('Copiar'),
              iconSize: 16,
              icon: const Icon(Icons.copy),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: code));
                ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(tr('Código copiado'))));
              },
            ),
          ),
        ],
      ),
    );
  }
}
