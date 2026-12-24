// As chaves das listas (as duas regressões do v15 de uma app real, reduzidas): o formulário importado
// só refaz os itens de uma lista quando a "chave" dela muda. A chave tem de ter a coleção de
// origem do iterável E as variáveis que os itens leem (a tradução, a língua, a data de hoje):
// uma sem a outra dá uma lista que não muda de língua, ou onde um elemento novo não aparece.
//
// Os testes de comportamento destes ecrãs estão em test/comportamento/ (correm no portão).
// Não é uma app: é só material de teste.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Os textos da interface pela língua do contexto (como um AppLocalizations gerado).
class Words {
  const Words(this.board, this.earlier, this.pinned, this.publishedOn, this.series, this.others, this.none);
  final String board;
  final String earlier;
  final String pinned;
  final String publishedOn;
  final String series;
  final String others;
  final String none;

  static const pt = Words('Avisos', 'Anteriores', 'Fixado', 'Publicado em', 'Séries', 'Outros estudos', 'Nada');
  static const en = Words('Notices', 'Earlier', 'Pinned', 'Published on', 'Series', 'Other studies', 'Nothing');

  static Words of(BuildContext context) => Localizations.localeOf(context).languageCode == 'en' ? en : pt;
}

/// A data de hoje (na app real vem de um relógio com o fuso da igreja).
class Clock {
  Clock(this.today);
  String today;
}

extension WordsContext on BuildContext {
  String get uiLang => Localizations.localeOf(this).languageCode;
  String clockToday() => read<Clock>().today;
}

// ---------------------------------------------------------------- Avisos (v15, regressão 1)

class Post {
  const Post(this.title, this.day, {this.pinned = false});
  final String title;
  final String day;
  final bool pinned;
}

class PostGroups {
  PostGroups(this.current, this.previous);
  final List<Post> current;
  final List<Post> previous;
}

/// Um objeto novo a cada chamada (como o groupNotices da app): o que conta são os argumentos.
PostGroups groupPosts(List<Post> posts, String today) => PostGroups(
  [
    for (final p in posts)
      if (p.day.compareTo(today) >= 0) p,
  ],
  [
    for (final p in posts)
      if (p.day.compareTo(today) < 0) p,
  ],
);

class PostsModel extends ChangeNotifier {
  PostsModel(this.posts);
  List<Post> posts;
  bool loading = false;

  void add(Post p) {
    posts = [...posts, p];
    notifyListeners();
  }

  void touch() => notifyListeners();
}

/// A lista é sobre `groups.current` (um objeto calculado por uma chamada) e o cartão lê a
/// tradução e a língua no build() dele, não no do ecrã.
class BoardScreen extends StatelessWidget {
  const BoardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = Words.of(context);
    final vm = context.watch<PostsModel>();
    final today = context.clockToday();

    List<Widget> body;
    if (vm.loading) {
      body = const [SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))];
    } else {
      final groups = groupPosts(vm.posts, today);
      if (groups.current.isEmpty && groups.previous.isEmpty) {
        body = [SliverFillRemaining(hasScrollBody: false, child: Center(child: Text(l10n.none)))];
      } else {
        body = [
          SliverList.separated(
            itemCount: groups.current.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _PostCard(item: groups.current[i], today: today),
          ),
          if (groups.previous.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(padding: const EdgeInsets.only(top: 24, bottom: 8), child: Text(l10n.earlier)),
            ),
            SliverList.separated(
              itemCount: groups.previous.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _PostCard(item: groups.previous[i], today: today),
            ),
          ],
        ];
      }
    }
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(title: Text(l10n.board)),
          ...body,
        ],
      ),
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({required this.item, required this.today});

  final Post item;
  final String today;

  @override
  Widget build(BuildContext context) {
    final l10n = Words.of(context);
    final lang = context.uiLang;
    final ended = item.day.compareTo(today) < 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.title, style: Theme.of(context).textTheme.titleMedium),
            if (item.pinned) Text(l10n.pinned),
            Text('${l10n.publishedOn} ${item.day} ($lang)${ended ? ' *' : ''}'),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Estudos (v15, regressão 2)

class Section {
  const Section(this.title, this.studies);
  final String? title;
  final List<String> studies;
}

/// Os dados estão dentro do controller, que é sempre o mesmo objeto: `sectionsFor` não é uma
/// função só dos argumentos.
class SeriesController extends ChangeNotifier {
  SeriesController(this._sections);
  List<Section> _sections;

  List<Section> sectionsFor(String lang, {required String todayIso}) => _sections;

  void add(Section s) {
    _sections = [..._sections, s];
    notifyListeners();
  }

  void touch() => notifyListeners();
}

class SeriesScreen extends StatelessWidget {
  const SeriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = Words.of(context);
    final c = context.watch<SeriesController>();
    final lang = context.uiLang;
    final sections = c.sectionsFor(lang, todayIso: context.clockToday());

    Widget body;
    if (sections.isEmpty) {
      body = Center(child: Text(l10n.none));
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _Legend(count: sections.length),
          for (final section in sections) ...[
            if (section.title != null)
              _SeriesHeader(title: section.title!)
            else
              Padding(padding: const EdgeInsets.only(top: 20, bottom: 4), child: Text(l10n.others)),
            for (final s in section.studies) _StudyRow(title: s, todayIso: context.clockToday()),
          ],
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.series)),
      body: body,
    );
  }
}

/// Um cartão posto no ecrã fora de uma lista, que lê a tradução no build() dele: com os mesmos
/// argumentos, noutra língua é outro.
class _Legend extends StatelessWidget {
  const _Legend({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = Words.of(context);
    return Text('${l10n.series}: $count');
  }
}

class _SeriesHeader extends StatelessWidget {
  const _SeriesHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 4),
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}

class _StudyRow extends StatelessWidget {
  const _StudyRow({required this.title, required this.todayIso});
  final String title;
  final String todayIso;

  @override
  Widget build(BuildContext context) {
    final lang = context.uiLang;
    return ListTile(title: Text(title), subtitle: Text('$todayIso ($lang)'));
  }
}
