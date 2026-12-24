// Casos reduzidos dos erros que o banco de importação encontrou em projetos reais (fase 2).
// Cada classe reproduz UM defeito do importador: entra aqui a falhar, corrige-se o importador
// e o portão (tool/portao.dart) fica a vigiar que não volta. Não é uma app: é material de teste.
import 'package:flutter/material.dart';

// ---------------------------------------------------------------- botão flutuante condicional
// Duas apps reais (ui/shell.dart e ui/accounts_page.dart): o importador rebentava
// com "_Map<String, Object?> is not a subtype of Map<String, Object>" quando o
// floatingActionButton do Scaffold era um ternário com null (`cond ? botão : null`); e o ramo
// null virava um TWidgetHost com `builder = (context) => null`, que não compila
// (um projeto real: form_linha_item).

class FabScreen extends StatelessWidget {
  const FabScreen({super.key, required this.canAdd});
  final bool canAdd;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contas')),
      floatingActionButton: canAdd
          ? FloatingActionButton.extended(
              onPressed: () {},
              icon: const Icon(Icons.add),
              label: const Text('Nova conta'),
            )
          : null,
      body: const Center(child: Text('Sem contas')),
    );
  }
}

// ---------------------------------------------------------------- hosts que não devolvem um Widget
// compass_app (result_card, booking_header) e platform_channels (home): `children:` com uma
// lista calculada (`x.map(...).toList()`) virava `builder = (context) => <a lista>`.
// app real (chart_card): um `Widget?` opcional virava `builder = (context) => legend`.

class TagsScreen extends StatefulWidget {
  const TagsScreen({super.key, required this.tags, this.legend});
  final List<String> tags;
  final Widget? legend;

  @override
  State<TagsScreen> createState() => _TagsScreenState();
}

class _TagsScreenState extends State<TagsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Wrap(spacing: 4, children: widget.tags.map((t) => Chip(label: Text(t))).toList()),
          if (widget.legend != null) Padding(padding: const EdgeInsets.only(top: 8), child: widget.legend),
        ],
      ),
    );
  }
}

class TilesScreen extends StatelessWidget {
  const TilesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Demos')),
      body: ListView(children: demoTitles.map((t) => ListTile(title: Text(t))).toList()),
    );
  }
}

List<String> demoTitles = ['MethodChannel', 'EventChannel'];

// ---------------------------------------------------------------- parametro e campo com o mesmo nome
// material_3_demo (NavigationBars, NavigationTransition), date_planner (EventEditor) e
// cupertino_gallery (SettingsPage): o State tem um campo com o nome de um parametro do widget.
// No formulario os dois ficavam na mesma classe: "The name 'selectedIndex' is already defined".

class PickerScreen extends StatefulWidget {
  const PickerScreen({super.key, required this.selectedIndex, required this.scale});
  final int selectedIndex;
  final double scale;

  @override
  State<PickerScreen> createState() => _PickerScreenState();
}

class _PickerScreenState extends State<PickerScreen> {
  // Mesmo tipo, sem valor inicial: e so uma copia do parametro.
  late int selectedIndex;
  // Outro tipo e com valor inicial: os dois tem de existir.
  late final String scale = 'x${widget.scale.toStringAsFixed(1)}';

  @override
  void initState() {
    super.initState();
    selectedIndex = widget.selectedIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Text('Escala $scale'),
          Text('Escolhido: $selectedIndex'),
          ElevatedButton(onPressed: () => setState(() => selectedIndex++), child: const Text('Seguinte')),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- setState com virgula final
// outra app real (ui/connection_page.dart): `setState(() => expr,)` com a virgula que o dart
// format poe; a virgula ficava no codigo do evento ("Expected to find ';'").

class ResetScreen extends StatefulWidget {
  const ResetScreen({super.key});

  @override
  State<ResetScreen> createState() => _ResetScreenState();
}

class _ResetScreenState extends State<ResetScreen> {
  final _url = TextEditingController();
  bool _testing = false;
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          TextField(controller: _url),
          Text('Reposto $_count vezes'),
          TextButton(
            onPressed: _testing ? null : () => setState(() => _url.text = 'https://exemplo.pt'),
            child: const Text('Repor URL'),
          ),
          TextButton(
            onPressed: () {
              setState(() => _count++);
              if (_count > 3) setState(() => _testing = true);
            },
            child: const Text('Contar'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Checkbox com bool?
// material_3_demo (component_screen.dart, Checkboxes): `bool? isChecked = true;` numa caixa
// de tres estados; `check.checked = isChecked;` nao compila ("bool? can't be assigned to bool").

class TriStateScreen extends StatefulWidget {
  const TriStateScreen({super.key});

  @override
  State<TriStateScreen> createState() => _TriStateScreenState();
}

class _TriStateScreenState extends State<TriStateScreen> {
  bool? isChecked = true;
  bool plain = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          CheckboxListTile(
            tristate: true,
            value: isChecked,
            title: const Text('Option 1'),
            onChanged: (value) {
              setState(() {
                isChecked = value;
              });
            },
          ),
          CheckboxListTile(
            value: plain,
            title: const Text('Option 2'),
            onChanged: (value) => setState(() => plain = value == true),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- if-case numa lista de filhos
// dynamic_theme (widgets/message_widget.dart): `if (text case final text?) Markdown(data: text)`.
// Lido como uma condicao de Visible dava `visible = text` (String? num bool) e o filho usava
// o `text` do ecra, que pode ser null.

class NoteScreen extends StatelessWidget {
  const NoteScreen({super.key, this.note, this.count});

  final String? note;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Text('Notas'),
          if (note case final note?) Text(note),
          if (count case final n? when n > 0) Text('Sao $n') else const Text('Nenhuma'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- membro estatico de um widget privado
// um projeto real (importacao/importar_ecra.dart): o _Revisao tem `static const nomes = {...}` e
// o build usa `nomes[c.coluna]`. O widget vira um cartao do formulario e o mapa ficava para
// tras ("Undefined name 'nomes'").

class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Text('Revisao'),
          for (final c in const ['item', 'total', 'outra']) _ReviewRow(c),
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow(this.column);

  final String column;

  static const names = {'item': 'Item', 'total': 'Total'};

  @override
  Widget build(BuildContext context) {
    return Row(children: [Text(names[column] ?? column), const Text(':')]);
  }
}

// ---------------------------------------------------------------- variavel do build embrulhada em si mesma
// material_3_demo (component_screen.dart, NavigationBars): `Widget bar = X; if (a) bar =
// Moldura(child: bar);`. Os ramos viravam hosts com `child: bar`, e `bar` ja nao existe
// no formulario ("Undefined name 'navigationBar'").

class FramedScreen extends StatelessWidget {
  const FramedScreen({super.key, this.framed = false, this.padded = false});

  final bool framed;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    Widget bar = const LinearProgressIndicator(value: 0.5);

    if (framed) {
      bar = DecoratedBox(
        decoration: BoxDecoration(border: Border.all()),
        child: bar,
      );
    } else if (padded) {
      bar = LabeledBox(label: 'Barra', child: bar);
    }

    return bar;
  }
}

class LabeledBox extends StatefulWidget {
  const LabeledBox({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  State<LabeledBox> createState() => _LabeledBoxState();
}

class _LabeledBoxState extends State<LabeledBox> {
  bool open = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextButton(onPressed: () => setState(() => open = !open), child: Text(widget.label)),
        if (open) widget.child,
      ],
    );
  }
}

// ---------------------------------------------------------------- o widget passado inteiro
// compass_app (ui/results/widgets/results_screen.dart): o State passa o proprio widget a outro
// (`_AppSearchBar(widget: widget)`). No formulario `widget` nao e o ecra original
// ("Widget Function() can't be assigned to ResultsScreen").

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.query, this.limit = 10});

  final String query;
  final int limit;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: ValueNotifier(busy),
        builder: (context, child) {
          return Column(
            children: [
              _SearchSummary(widget: widget),
              if (busy) const Text('A procurar'),
            ],
          );
        },
      ),
    );
  }
}

class _SearchSummary extends StatelessWidget {
  const _SearchSummary({required this.widget});

  final SearchScreen widget;

  @override
  Widget build(BuildContext context) => Text('${widget.query} (${widget.limit})');
}

// ---------------------------------------------------------------- membro privado de outra classe
// projeto real (ui/chapter_view.dart): o State escreve num campo privado de uma classe publica
// do mesmo ficheiro (`widget.selectionController?._reader = ...`). O formulario fica noutro
// ficheiro e nao lhe chega ("The setter '_reader' isn't defined").

class PickController {
  String? Function()? _reader;

  String? current() => _reader?.call();
}

class PickScreen extends StatefulWidget {
  const PickScreen({super.key, this.controller});

  final PickController? controller;

  @override
  State<PickScreen> createState() => _PickScreenState();
}

class _PickScreenState extends State<PickScreen> {
  String picked = 'nada';

  String? _current() => picked;

  @override
  void initState() {
    super.initState();
    widget.controller?._reader = _current;
  }

  @override
  void dispose() {
    if (widget.controller?._reader == _current) widget.controller?._reader = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TextButton(onPressed: () => setState(() => picked = 'algo'), child: Text('Escolhido: ${_current()}')),
    );
  }
}

// ---------------------------------------------------------------- classe com o nome de uma do Flutter
// material_3_demo (component_screen.dart): o projeto tem a sua classe `Actions`, que no ficheiro
// original tapa a do Flutter. O formulario importa as duas ("The name 'Actions' is defined in
// the libraries ...").

class ShadowScreen extends StatelessWidget {
  const ShadowScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[const Text('Componentes'), const Actions()];
    return Scaffold(body: ListView(children: children));
  }
}

class Actions extends StatefulWidget {
  const Actions({super.key});

  @override
  State<Actions> createState() => _ActionsState();
}

class _ActionsState extends State<Actions> {
  int taps = 0;

  @override
  Widget build(BuildContext context) {
    return TextButton(onPressed: () => setState(() => taps++), child: Text('Tocado $taps vezes'));
  }
}

// ---------------------------------------------------------------- getter do widget usado pelo State
// desktop_photo_search (widgets/split.dart): o widget tem `Key get dividerKey => ...` e o State
// usa `widget.dividerKey`. No formulario `widget.` sai, e o getter nao vinha
// ("Undefined name 'dividerKey'").

class GripScreen extends StatefulWidget {
  const GripScreen({super.key, this.title = 'Divisor'});

  final String title;

  Key get gripKey => Key('$title grip');

  String describe(int taps) => '$title: $taps';

  @override
  State<GripScreen> createState() => _GripScreenState();
}

class _GripScreenState extends State<GripScreen> {
  int taps = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        key: widget.gripKey,
        onTap: () => setState(() => taps++),
        child: Text(widget.describe(taps)),
      ),
    );
  }
}

// ---------------------------------------------------------------- espacador na ponta de uma linha
// um projeto real (cabecalho das tabelas): a linha de titulos acaba num `SizedBox(width: 28)`,
// que reserva o lugar do botao de cada linha de dados. Era o unico espacador e virava o Gap do
// painel: 28 px entre TODOS os titulos, e a linha deixava de caber ("RenderFlex overflowed").

class HeaderScreen extends StatelessWidget {
  const HeaderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Row(
            children: const [
              SizedBox(width: 90, child: Text('Artigo')),
              SizedBox(width: 90, child: Text('Largura')),
              SizedBox(width: 90, child: Text('Altura')),
              SizedBox(width: 90, child: Text('Total')),
              SizedBox(width: 28),
            ],
          ),
          const SizedBox(height: 8),
          const Text('Sem linhas'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- titulo depois de um return antecipado
// navigation_and_routing (book_details.dart): `if (book == null) return ...;` e so depois o
// Scaffold com `AppBar(title: Text(book!.title))`. A legenda ia para o _updateTexts fora da
// guarda e rebentava ao abrir sem livro ("Null check operator used on a null value").

class TitleScreen extends StatelessWidget {
  const TitleScreen({super.key, this.owner});

  final String? owner;

  @override
  Widget build(BuildContext context) {
    if (owner == null) {
      return const Scaffold(body: Center(child: Text('Sem nome.')));
    }
    return Scaffold(
      appBar: AppBar(title: Text(owner!.toUpperCase())),
      body: Center(child: Text(owner!)),
    );
  }
}

// ---------------------------------------------------------------- Spacer numa linha
// date_planner (symbol_editor.dart): `Row(children: [Text, const Spacer(), Icon])`. O Spacer ia
// para um TWidgetHost, fora da linha: "Incorrect use of ParentDataWidget" ao abrir.

class SpacerScreen extends StatelessWidget {
  const SpacerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Row(children: const [Text('Simbolo'), Spacer(), Icon(Icons.star)]),
          const Text('Escolhe um'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- campos late cheios no didChangeDependencies
// material_3_demo (component_screen.dart, RailTransition): os campos `late` enchem-se no
// didChangeDependencies (precisam do Directionality). O metodo ficava em comentario e o
// formulario rebentava ao abrir ("LateInitializationError: Field 'offsetAnimation'").

class SlideScreen extends StatefulWidget {
  const SlideScreen({super.key, this.distance = 24});

  final double distance;

  @override
  State<SlideScreen> createState() => _SlideScreenState();
}

class _SlideScreenState extends State<SlideScreen> {
  late Offset shift;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ltr = Directionality.of(context) == TextDirection.ltr;
    shift = Offset(ltr ? widget.distance : -widget.distance, 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Transform.translate(offset: shift, child: const Text('Deslocado')),
    );
  }
}

// ---------------------------------------------------------------- embrulho que da o tamanho ao filho
// animations (carousel.dart, expand_card.dart): `AspectRatio(aspectRatio: 1, child: PageView)` e
// `AnimatedContainer(width: size, height: size, child: ... Stack ...)`. O embrulho era
// atravessado e o filho ficava sem altura: "Horizontal viewport was given unbounded height",
// "A Stack requires bounded constraints".

class SquareScreen extends StatefulWidget {
  const SquareScreen({super.key});

  @override
  State<SquareScreen> createState() => _SquareScreenState();
}

class _SquareScreenState extends State<SquareScreen> {
  bool big = false;

  double get side => big ? 200 : 100;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          AspectRatio(aspectRatio: 2, child: PageView(children: const [Text('Um'), Text('Dois')])),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: side,
            height: side,
            child: Stack(
              children: const [Positioned.fill(child: ColoredBox(color: Colors.teal))],
            ),
          ),
          TextButton(onPressed: () => setState(() => big = !big), child: const Text('Mudar')),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- sliver que fica num host
// material_3_demo (elevation_screen.dart) e cupertino_gallery: um sliver que o importador nao
// converte (SliverLayoutBuilder, CupertinoSliverNavigationBar) ia sozinho para um TWidgetHost,
// que e uma caixa: "A RenderConstrainedBox expected a child of type RenderBox".

class SliverScreen extends StatelessWidget {
  const SliverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: Text('Topo')),
          SliverLayoutBuilder(
            builder: (context, constraints) =>
                SliverToBoxAdapter(child: Text('Largura ${constraints.crossAxisExtent.round()}')),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- parametro com valor por omissao
// app real (charts.dart): `const RevenueByAreaChart(this.series, {this.height = 260})`. O
// campo do formulario ficava `late double height;`, sem o 260: quem abria o formulario sem lhe
// dar altura tinha um LateInitializationError (e o portao, com 1.0 de exemplo, um grafico que
// nao cabia).

class ChartScreen extends StatelessWidget {
  const ChartScreen({super.key, this.barHeight = 120, this.label = 'Vendas', this.note});

  final double barHeight;
  final String label;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Text(label),
          SizedBox(
            height: barHeight,
            child: const ColoredBox(color: Colors.indigo),
          ),
          if (note != null) Text(note!),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- lista que rola para o lado
// material_3_demo (component_screen.dart, Buttons): `SingleChildScrollView(scrollDirection:
// Axis.horizontal, child: Row(...))`. Virava um TScrollBox, que so rola na vertical, e a linha
// transbordava ("A RenderFlex overflowed by 140 pixels on the right").

class RibbonScreen extends StatelessWidget {
  const RibbonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Text('Atalhos'),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [for (var i = 0; i < 12; i++) SizedBox(width: 120, child: Text('Atalho $i'))]),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Stack com filhos Positioned
// animations (animated_positioned.dart): `SizedBox(height: size.height, width: size.width, child:
// Stack(children: [AnimatedPositioned(...)]))`. O Stack virava uma coluna e o AnimatedPositioned
// ia sozinho para um host: "Incorrect use of ParentDataWidget".

class FloatScreen extends StatefulWidget {
  const FloatScreen({super.key});

  @override
  State<FloatScreen> createState() => _FloatScreenState();
}

class _FloatScreenState extends State<FloatScreen> {
  double top = 20;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    // (como no original: a barra guardada numa variavel, e o Stack le-lhe a altura)
    final appBar = AppBar(title: const Text('Flutua'));
    return Scaffold(
      appBar: appBar,
      body: SizedBox(
        height: size.height / 2,
        width: size.width,
        child: Stack(
          children: [
            AnimatedPositioned(
              top: top,
              left: 20,
              duration: const Duration(milliseconds: 300),
              child: TextButton(
                onPressed: () => setState(() => top += appBar.preferredSize.height),
                child: const Text('Desce'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// material_3_demo (color_box.dart): o mesmo com um DefaultTextStyle entre a caixa e o Stack, e a
// caixa com o tamanho que vem nos parametros. O Stack ia sozinho para o host, sem tamanho: "A
// Stack requires bounded constraints from its parent".

class SwatchScreen extends StatelessWidget {
  const SwatchScreen({super.key, this.side = 120});

  final double side;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Container(
            color: Colors.teal,
            height: side,
            width: side,
            child: DefaultTextStyle(
              style: const TextStyle(color: Colors.white),
              child: Stack(
                children: const [
                  Positioned(top: 10, left: 10, child: Text('A')),
                  Positioned(bottom: 10, right: 10, child: Text('1')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- grelha
// date_planner (symbol_editor.dart): `Expanded(child: GridView.count(crossAxisCount: 6, children:
// [for (...) botao]))`. A grelha virava uma coluna (um icone por linha) que nao rolava e a pagina
// transbordava ("A RenderFlex overflowed by 216 pixels on the bottom").

class PaletteScreen extends StatelessWidget {
  const PaletteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Text('Escolhe um simbolo'),
          Expanded(
            child: GridView.count(
              crossAxisCount: 6,
              children: [for (var i = 0; i < 60; i++) SizedBox(height: 48, child: Text('$i'))],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- colunas estreitas numa linha
// material_3_demo (IconToggleButtons, Switches): `Row(children: [Column(children: [IconButton,
// IconButton]), Column(...), ...])` e `Row(children: [Switch, Switch])`. Cada coluna e cada
// interruptor ficavam com 360 de largura e a linha transbordava ("A RenderFlex overflowed by 640
// pixels on the right").

class TogglesScreen extends StatefulWidget {
  const TogglesScreen({super.key});

  @override
  State<TogglesScreen> createState() => _TogglesScreenState();
}

class _TogglesScreenState extends State<TogglesScreen> {
  bool a = false;
  bool b = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  IconButton(icon: const Icon(Icons.settings), onPressed: () => setState(() => a = !a)),
                  const IconButton(icon: Icon(Icons.settings), onPressed: null),
                ],
              ),
              Column(
                children: [
                  IconButton(icon: const Icon(Icons.star), onPressed: () => setState(() => b = !b)),
                  const IconButton(icon: Icon(Icons.star), onPressed: null),
                ],
              ),
              Column(
                children: [
                  IconButton(icon: const Icon(Icons.home), onPressed: () {}),
                  const IconButton(icon: Icon(Icons.home), onPressed: null),
                ],
              ),
              Column(
                children: [
                  IconButton(icon: const Icon(Icons.add), onPressed: () {}),
                  const IconButton(icon: Icon(Icons.add), onPressed: null),
                ],
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Switch(value: a, onChanged: (v) => setState(() => a = v)),
              Switch(value: b, onChanged: (v) => setState(() => b = v)),
              Checkbox(value: a, onChanged: (v) => setState(() => a = v == true)),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- altura dada por quem esta a volta
// Tres formas de a altura nao chegar ao que precisa dela:
// - material_3_demo (NavigationRails): `SizedBox(height: 420, child: NavigationRailSection())`, um
//   widget com estado que vira moldura. O painel da moldura ficava com AutoSize e a altura nao
//   valia ("RenderFlex children have non-zero flex but incoming height constraints are unbounded");
// - material_3_demo (Carousels, ExpandedImageColorAction): `ConstrainedBox(constraints:
//   BoxConstraints(maxHeight: 150), child: GridView.count(...))`. A caixa era atravessada
//   ("Vertical viewport was given unbounded height");
// - navigation_and_routing (AuthorDetailsScreen): `Center(child: Column(children: [Expanded(child:
//   lista)]))`. A coluna ficava do tamanho do conteudo (o mesmo erro).

class RailScreen extends StatelessWidget {
  const RailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Text('Barra lateral'),
          const SizedBox(height: 300, child: _RailSection()),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 150),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: GridView.count(crossAxisCount: 3, children: List.generate(6, (i) => Text('$i'))),
            ),
          ),
        ],
      ),
    );
  }
}

class _RailSection extends StatefulWidget {
  const _RailSection();

  @override
  State<_RailSection> createState() => _RailSectionState();
}

class _RailSectionState extends State<_RailSection> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    return NavigationRail(
      selectedIndex: index,
      onDestinationSelected: (i) => setState(() => index = i),
      destinations: const [
        NavigationRailDestination(icon: Icon(Icons.home), label: Text('Inicio')),
        NavigationRailDestination(icon: Icon(Icons.star), label: Text('Favoritos')),
      ],
    );
  }
}

class ShelfScreen extends StatelessWidget {
  const ShelfScreen({super.key, this.titles = const ['A', 'B', 'C']});

  final List<String> titles;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: titles.length,
                itemBuilder: (context, i) => ListTile(title: Text(titles[i]), onTap: () {}),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- gaveta de navegacao
// material_3_demo (NavigationDrawerSection): `NavigationDrawer(children: [Padding(...),
// NavigationDrawerDestination(...), ...])`. A gaveta virava uma coluna e cada destino ia sozinho
// para um host: "Navigation destinations need a _NavigationDrawer...".

class DrawerScreen extends StatefulWidget {
  const DrawerScreen({super.key});

  @override
  State<DrawerScreen> createState() => _DrawerScreenState();
}

class _DrawerScreenState extends State<DrawerScreen> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NavigationDrawer(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        children: const [
          Padding(padding: EdgeInsets.all(16), child: Text('Correio')),
          NavigationDrawerDestination(icon: Icon(Icons.inbox), label: Text('Entrada')),
          NavigationDrawerDestination(icon: Icon(Icons.send), label: Text('Enviados')),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- SliverFillRemaining sem filho
// material_3_demo (TopAppBars): `SizedBox(height: 100, child: CustomScrollView(slivers: [
// SliverAppBar.medium(...), const SliverFillRemaining()]))`. O SliverFillRemaining vazio ia para um
// host com a sua lista do tamanho do conteudo a volta: "paintedChildSize.isFinite".

class BarsScreen extends StatelessWidget {
  const BarsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Text('Barras'),
          SizedBox(
            height: 100,
            child: CustomScrollView(
              slivers: [
                SliverAppBar.medium(title: const Text('Media'), actions: const [Icon(Icons.more_vert)]),
                const SliverFillRemaining(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- coluna centrada mais larga que 360
// material_3_demo (Actions, ComponentGroupDecoration): `Center(child: Column(children: [Text(label),
// ...children]))`, com filhos cuja linha de titulo passa dos 360. No Flutter a coluna vai ate a
// largura do Center; presa aos 360 de omissao, a linha transbordava ("A RenderFlex overflowed by 37
// pixels on the right").

class GroupScreen extends StatelessWidget {
  const GroupScreen({
    super.key,
    this.sections = const [_GroupTitle('Botoes flutuantes e botoes de icone'), _GroupTitle('Seletores')],
  });

  final List<Widget> sections;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Column(children: [const Text('Acoes'), ...sections])),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [Text(label), const Icon(Icons.info_outline, size: 16)],
    );
  }
}

// ---------------------------------------------------------------- widget numa variavel, dentro de um host novo
// app real (TimeGrid): `final body = SingleChildScrollView(...)`, usado em tres saidas do
// build; uma delas dentro de um SingleChildScrollView horizontal. A lista horizontal ia inteira
// para um host (regra da lista que rola para o lado) e levava `body` no codigo, mas a variavel,
// convertida noutra saida, ja nao existia: "Undefined name 'body'".

class WeekScreen extends StatelessWidget {
  const WeekScreen({super.key, this.days = 1, this.dayWidth});

  final int days;
  final double? dayWidth;

  @override
  Widget build(BuildContext context) {
    final body = SingleChildScrollView(child: Column(children: [for (var h = 8; h < 20; h++) Text('$h:00')]));
    final width = dayWidth;
    if (days > 1 && width != null) {
      return Scaffold(
        body: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: 44 + width * days,
            child: Column(
              children: [
                const Text('Semana'),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(body: body);
  }
}
