// Fase 2 do importador: cada caso reduzido de tool/banco/padroes/lib/screens/erros_banco.dart
// tem aqui a sua expectativa. O portão (tool/portao.dart) confirma depois que o código gerado
// compila e que o formulário abre; estes testes dizem o que o importador tem de escrever.
// (o analisador do Dart: o primeiro caso de cada ficheiro carrega o SDK e o Flutter, e com os
// ficheiros em paralelo passava dos 30 s de omissão; o lote 31, 11/12)
@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:dartrad_studio/core/limites_importacao.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

final _source = File('tool/banco/padroes/lib/screens/erros_banco.dart').readAsStringSync();
final _result = importFlutterSource(_source, sourceImport: '../screens/erros_banco.dart');

/// O ecrã importado a partir da classe [className]; o código tem de ser Dart válido.
ImportedScreen _screen(String className) {
  final s = _result.screens.firstWhere((s) => s.className == className);
  final errors = parseString(content: s.code, throwIfDiagnostics: false).errors;
  expect(errors, isEmpty, reason: 'a unidade de ${s.form.name} tem erros de sintaxe');
  return s;
}

void main() {
  // (a cache do analisador partilhada no ficheiro: o SDK e o Flutter analisam-se uma vez)
  setUpAll(shareAnalysisCache);

  test('botão flutuante condicional: importa sem exceção e fica ancorado em baixo à direita', () {
    final s = _screen('FabScreen');
    final fab = s.form.children.last;
    expect(fab.prop('Anchors'), ['akRight', 'akBottom']);
    // O ramo `null` do ternário não pode virar um builder que devolve null.
    expect(s.code, isNot(contains('=> null;')));
    expect(s.code, contains('builder = (context) => const SizedBox.shrink();'));
  });

  test('parâmetro do widget e campo do State com o mesmo nome: uma só definição', () {
    final s = _screen('PickerScreen');
    // Mesmo tipo e sem valor inicial: fica só o parâmetro, e `x = widget.x;` sai.
    expect(RegExp(r'late int selectedIndex;').allMatches(s.code), hasLength(1));
    expect(s.code, isNot(contains('selectedIndex = selectedIndex;')));
    // Tipos diferentes: o parâmetro muda de nome e o campo do State lê-o.
    expect(s.code, contains('late double scaleParam; // era um parâmetro do widget'));
    expect(s.code, contains(r"late final String scale = 'x${scaleParam.toStringAsFixed(1)}';"));
    expect(s.todos.join('\n'), contains('`scale` → `scaleParam`'));
  });

  test('setState(() => expr,) com vírgula final: a vírgula não passa para o evento', () {
    final s = _screen('ResetScreen'); // _screen já exige Dart válido
    expect(s.code, contains("editUrl.text = 'https://exemplo.pt'; _updateTexts();"));
    expect(s.code, contains('_count++; _updateTexts();'));
    expect(s.code, contains('if (_count > 3) { _testing = true; _updateTexts(); }'));
    expect(s.code, isNot(contains(',;')));
  });

  test('Checkbox de três estados (bool?): o estado indefinido mostra-se por marcar', () {
    final s = _screen('TriStateScreen');
    expect(s.code, contains('tileOption1.checked = isChecked ?? false;'));
    // Um bool simples fica como estava (sem `?? false`, que daria um aviso). (A caixa de três
    // estados fica um TCheckBox; a outra é uma linha, um TListTile.)
    expect(s.code, contains('tileOption2.checked = plain;'));
  });

  test('if (x case final y?) numa lista de filhos: fica como está, num host', () {
    final s = _screen('NoteScreen');
    expect(s.code, contains('(context) => Column(children: [if (note case final note?) Text(note)]);'));
    expect(s.code, contains(r"[if (count case final n? when n > 0) Text('Sao $n') else const Text('Nenhuma')]"));
    // Não é uma condição de Visible (dava `visible = note`, um String? num bool).
    expect(s.code, isNot(contains('.visible = note')));
    expect(s.code, isNot(contains('.visible = count')));
  });

  test('campo static de um widget privado que virou cartão: vai para o formulário', () {
    final s = _screen('ReviewScreen');
    expect(s.code, contains("static const names = {'item': 'Item', 'total': 'Total'};"));
    expect(s.code, contains('names[column] ?? column'));
  });

  test('variável do build embrulhada em si mesma: dentro dos ramos vale o valor inicial', () {
    final s = _screen('FramedScreen'); // sem a correção, a conversão não acabava (stack overflow)
    // O ramo que fica num host leva o valor inicial no lugar de `bar`, que já não existe.
    expect(
      s.code,
      contains("(context) => LabeledBox(label: 'Barra', child: const LinearProgressIndicator(value: 0.5));"),
    );
    expect(s.code, isNot(contains('child: bar')));
    // Três ramos: com moldura, com etiqueta, e a barra sozinha.
    expect(s.code, contains('final estadoBar = (framed)'));
  });

  test('o widget passado inteiro a outro (widget: widget): o formulário refá-lo com os parâmetros', () {
    final s = _screen('SearchScreen');
    // (o _SearchSummary está dentro de um ListenableBuilder convertido: é um cartão)
    expect(s.code, contains('_cardSearchSummary(widget: SearchScreen(query: query, limit: limit))'));
    expect(s.code, isNot(contains('widget: widget')));
  });

  test('um botão como corpo inteiro da página: fica com o tamanho dele, no canto (não enche a página)', () {
    final s = _screen('PickScreen');
    // (no Flutter, o body do Scaffold tem restrições soltas: o TextButton fica com o tamanho do
    // texto, em cima à esquerda; alClient, o texto ficava ao meio da página)
    final button = s.form.descendants.firstWhere((c) => c.type == 'TButton');
    expect(button.props['Align'], isNot('alClient'));
    expect(button.props['AutoSize'], isTrue);
    final page = s.form.children.firstWhere((c) => c.children.contains(button));
    expect(page.type, 'TFlowPanel');
    expect(page.props['Align'], 'alClient');
    expect(page.props['AlignItems'], 'faStart');
  });

  test('a cor de uma caixa que vem de um parâmetro do widget é dada no código, não fica a do tema', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.backgroundColor, this.other});
  final Color backgroundColor;
  final Color? other;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DecoratedBox(decoration: BoxDecoration(color: backgroundColor), child: const Text('Fundo')),
        Container(color: other, child: const Text('Outro')),
        Container(color: Colors.red, child: const Text('Escrita')),
      ],
    );
  }
}
""").screens.single;
    // (o material_3_demo/FormRailTransition e FormBarTransition: `DecoratedBox(color:
    // widget.backgroundColor)` ficava com a cor do tema, com a nota "a rever")
    expect(s.code, contains('.color = backgroundColor;'));
    expect(s.code, contains('.color = other;'));
    expect(s.todos.where((t) => t.contains('não convertida')), isEmpty, reason: s.todos.join('\n'));
    final boxes = s.form.descendants.where((c) => c.type == 'TFlowPanel' && c.props.containsKey('Color')).toList();
    expect(boxes.map((b) => b.props['Color']), [isNot(isNull)], reason: 'só a escrita fica no desenho');
  });

  test('a cor do código numa caixa sem filho (uma linha) também; uma variável do build fica com a nota', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.lineColor});
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    final Color local = lineColor;
    return Column(
      children: [
        Container(height: 1, color: lineColor),
        Container(color: local, child: const Text('Local')),
      ],
    );
  }
}
""").screens.single;
    final line = s.form.descendants.firstWhere((c) => c.type == 'TPanel');
    expect(s.code, contains('${line.name[0].toLowerCase()}${line.name.substring(1)}.color = lineColor;'));
    expect(line.props.containsKey('Color'), isFalse);
    expect(s.code, isNot(contains('.color = local;')));
    expect(s.todos.join('\n'), contains('`local` não convertida'));
  });

  test('o FloatingActionButton é o botão flutuante do runtime (bsFab), no canto a 16 do Flutter', () {
    ImportedScreen screen(String fab, {bool bar = false}) => importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: const Text('Corpo'),
      floatingActionButton: $fab,
      ${bar ? "bottomNavigationBar: NavigationBar(destinations: const [NavigationDestination(icon: Icon(Icons.home), label: 'A'), NavigationDestination(icon: Icon(Icons.list), label: 'B')])," : ''}
    );
  }
}
""").screens.single;
    CompModel fabOf(ImportedScreen s) => s.form.children.firstWhere((c) => c.type == 'TButton');
    // (a NavigationBar fica em baixo e com o aspeto do Flutter também nos ecrãs largos: WideStyle
    // False, do lote m4m7, ao lado do MoveToTopWhenWide)
    final nav = screen('FloatingActionButton(onPressed: () {}, child: const Icon(Icons.add))', bar: true)
        .form
        .descendants
        .firstWhere((c) => c.type == 'TNavigationBar');
    expect(nav.props['MoveToTopWhenWide'], isFalse);
    expect(nav.props['WideStyle'], isFalse);
    final plain = fabOf(screen('FloatingActionButton(onPressed: () {}, child: const Icon(Icons.add))'));
    expect(plain.props['Style'], 'bsFab');
    expect(plain.props['Icon'], 'add');
    expect(plain.props.containsKey('FlutterMetrics'), isFalse);
    // (o canto de baixo à direita da caixa a 16 das margens do formulário de 400 × 800, como o
    // Flutter põe o botão: o runtime desenha-o nesse canto, com o tamanho dele)
    final l = plain.props['Left']! as num, t = plain.props['Top']! as num;
    expect(l + (plain.props['Width']! as num), 384);
    expect(t + (plain.props['Height']! as num), 784);
    expect(plain.props['Anchors'], ['akRight', 'akBottom']);
    final ext = fabOf(screen("FloatingActionButton.extended(onPressed: () {}, icon: const Icon(Icons.edit), label: const Text('Criar'))"));
    expect(ext.props['Style'], 'bsFab');
    expect(ext.props['Caption'], 'Criar');
    expect((ext.props['Left']! as num) + (ext.props['Width']! as num), 384);
    expect(fabOf(screen('FloatingActionButton.small(onPressed: () {}, child: const Icon(Icons.add))')).props['Style'], 'bsFabSmall');
    final large = fabOf(screen('FloatingActionButton.large(onPressed: () {}, child: const Icon(Icons.add))'));
    expect(large.props['Style'], 'bsFabLarge');
    expect((large.props['Top']! as num) + (large.props['Height']! as num), 784);
    // com a barra de navegação em baixo (80), o botão fica por cima dela
    final withBar = fabOf(screen('FloatingActionButton(onPressed: () {}, child: const Icon(Icons.add))', bar: true));
    expect((withBar.props['Top']! as num) + (withBar.props['Height']! as num), 704);
  });

  test('um texto ao centro sem largura dada tem a largura de que precisa, até à do sítio', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Padding(padding: EdgeInsets.all(32.0), child: Text('Um texto comprido ao centro.'))),
    );
  }
}
""").screens.single;
    // (no Flutter o Center dá ao filho a largura toda, solta: o texto fica com a largura dele e só
    // parte quando não cabe; com os 300 de omissão partia em 3 linhas a 1280 px)
    String tree(CompModel c, [String pad = '']) =>
        '$pad${c.type} ${c.props}\n${c.children.map((k) => tree(k, '$pad  ')).join()}';
    final label = s.form.descendants.firstWhere((c) => c.type == 'TLabel');
    expect(label.props['AutoSize'], isTrue, reason: tree(s.form));
    final padded = s.form.descendants.firstWhere((c) => c.children.contains(label));
    expect(padded.props['ContentWidth'], isTrue, reason: tree(s.form));
    expect(padded.props['AlignItems'], 'faStart', reason: tree(s.form));
  });

  test('um texto ao centro com maxLines, ou um painel com dois filhos, fica como estava', () {
    ImportedScreen screen(String child) => importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: $child));
  }
}
""").screens.single;
    final cut = screen("Text('Um texto', maxLines: 1, overflow: TextOverflow.ellipsis)");
    expect(cut.form.descendants.firstWhere((c) => c.type == 'TLabel').props['AutoSize'], isNot(isTrue));
    final two = screen("Column(mainAxisSize: MainAxisSize.min, children: [Text('Um'), Text('Dois')])");
    expect(two.form.descendants.where((c) => c.props['ContentWidth'] == true), isEmpty);
    // (numa caixa com largura, o texto parte nessa largura)
    final boxed = screen("SizedBox(width: 200, child: Text('Um texto comprido numa caixa'))");
    expect(boxed.form.descendants.where((c) => c.props['ContentWidth'] == true), isEmpty);
  });

  test('um SegmentedButton sozinho como página fica com o tamanho dele, em cima à esquerda', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  int day = 0;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<int>(
      segments: const [ButtonSegment(value: 0, label: Text('Day')), ButtonSegment(value: 1, label: Text('Week'))],
      selected: {day},
      onSelectionChanged: (s) => setState(() => day = s.first),
    );
  }
}
""").screens.single;
    final seg = s.form.descendants.firstWhere((c) => c.type == 'TSegmentedButton');
    expect(seg.props['Align'], isNot('alClient'));
    expect(seg.props.containsKey('AutoSize'), isFalse, reason: 'com FlutterMetrics já tem o tamanho dele');
    final page = s.form.children.firstWhere((c) => c.children.contains(seg));
    expect(page.props['Align'], 'alClient');
    expect(page.props['AlignItems'], 'faStart');
    // (um segmentado dentro de uma coluna não é o corpo: fica como estava, sem a página à volta)
    final inColumn = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      const Text('Período'),
      SegmentedButton<int>(segments: const [ButtonSegment(value: 0, label: Text('Day'))], selected: const {0}, onSelectionChanged: (_) {}),
    ]);
  }
}
""").screens.single;
    expect(inColumn.form.descendants.where((c) => c.name.startsWith('Pagina')), isEmpty);
  });

  test('a largura do SegmentedButton: todos os segmentos com a do mais largo', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      SegmentedButton<int>(
        segments: const [
          ButtonSegment(value: 0, label: Text('Day'), icon: Icon(Icons.calendar_view_day)),
          ButtonSegment(value: 1, label: Text('Week'), icon: Icon(Icons.calendar_view_week)),
          ButtonSegment(value: 2, label: Text('Month'), icon: Icon(Icons.calendar_view_month)),
          ButtonSegment(value: 3, label: Text('Year'), icon: Icon(Icons.calendar_today)),
        ],
        selected: const {0},
        onSelectionChanged: (_) {},
      ),
    ]);
  }
}
""").screens.single;
    // (o "Month" do material_3_demo/FormSegmentedButtons partia-se em duas linhas: a soma de cada
    // um dava menos do que 4 vezes o mais largo, que é o que o SegmentedButton usa)
    final seg = s.form.descendants.firstWhere((c) => c.type == 'TSegmentedButton');
    // o mais largo: 24 de margens, 5 letras de 8,5 e 30 do ícone (o ✓ fica no lugar dele)
    expect(seg.props['Width'], (2 + 4 * (24 + 8.5 * 5 + 30)).ceil());
  });

  test('numa coluna, um Wrap e a moldura de um widget com estado enchem a largura (não os 360)', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class Choice extends StatefulWidget {
  const Choice({super.key});

  @override
  State<Choice> createState() => _ChoiceState();
}

class _ChoiceState extends State<Choice> {
  int day = 0;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<int>(
      segments: const [ButtonSegment(value: 0, label: Text('Day')), ButtonSegment(value: 1, label: Text('Month'))],
      selected: {day},
      onSelectionChanged: (s) => setState(() => day = s.first),
    );
  }
}

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Wrap(spacing: 10, children: [ActionChip(label: const Text('A'), onPressed: () {})]),
          const Choice(),
        ],
      ),
    );
  }
}
""").screens.firstWhere((s) => s.className == 'DemoScreen');
    // (os chips do material_3_demo/FormChips mudavam de linha nos 360 da coluna, e o segmentado do
    // FormSegmentedButtons, numa moldura de 360, partia o "Month" em duas linhas)
    final wrap = s.form.descendants.firstWhere((c) => c.props['Wrap'] == true);
    expect(wrap.props['Align'], 'alTop');
    final holder = s.form.descendants.firstWhere((c) => c.name.startsWith('Moldura'));
    expect(holder.props['Align'], 'alTop');
  });

  test('PopScope(canPop: false) à volta do Scaffold: a página é nativa e o Voltar vai para o OnCloseQuery', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class BookingScreen extends StatelessWidget {
  const BookingScreen({super.key});

  void goHome() {}

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, r) {
        if (!didPop) goHome();
      },
      child: Scaffold(body: Column(children: const [Text('Viagem')])),
    );
  }
}
""").screens.single;
    // (os ecrãs do compass_app ficavam inteiros num host por causa do PopScope)
    expect(s.hosted, 0);
    expect(s.form.descendants.any((c) => c.type == 'TLabel' && c.props['Caption'] == 'Viagem'), isTrue);
    expect(s.form.events['OnCloseQuery'], 'formCloseQuery');
    expect(s.code, contains('void formCloseQuery(TComponent sender) {\n    canClose = false;\n    goHome();'));
  });

  test('um PopScope que lê o didPop no que faz fica como estava, num host', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class BookingScreen extends StatelessWidget {
  const BookingScreen({super.key});

  void log(bool b) {}

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, r) {
        if (!didPop) log(didPop);
      },
      child: Scaffold(body: Column(children: const [Text('Viagem')])),
    );
  }
}
""").screens.single;
    expect(s.form.events.containsKey('OnCloseQuery'), isFalse);
    expect(s.hosted, greaterThan(0));
  });

  test('um estilo lido de uma variável com o textTheme (t.labelMedium) dá a letra do tema', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class KpiScreen extends StatelessWidget {
  const KpiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(children: [
      Text('Executado', style: t.labelMedium),
      Text('1,00 €', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
    ]);
  }
}
""").screens.single;
    // (os KPI de uma app real ficavam com a letra de omissão, 14 em vez de 12, e desciam)
    final rotulo = s.form.descendants.firstWhere((c) => c.props['Caption'] == 'Executado');
    expect(rotulo.props['Font.Size'], 12);
    final valor = s.form.descendants.firstWhere((c) => c.props['Caption'] == '1,00 €');
    expect(valor.props['Font.Size'], 22);
  });

  test('os cartões de textos num Wrap têm a largura do conteúdo (não 360, um por linha)', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class Kpi extends StatelessWidget {
  const Kpi(this.rotulo, this.valor, {super.key});
  final String rotulo, valor;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(rotulo, style: t.labelMedium),
      Text(valor, style: t.titleLarge),
    ]);
  }
}

class ResumoScreen extends StatelessWidget {
  const ResumoScreen({super.key, required this.total});
  final String total;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(spacing: 32, children: [Kpi('Contratado', total), Kpi('Falta', total)]),
      ),
    );
  }
}
""").screens.firstWhere((s) => s.className == 'ResumoScreen');
    // (os KPI do _Resumo de uma app real ficavam um por linha, com 360 cada)
    final holders = s.form.descendants.where((c) => c.name.startsWith('CartaoKpi')).toList();
    expect(holders, hasLength(2));
    for (final h in holders) {
      expect(h.props['ContentWidth'], isTrue);
    }
    expect(s.code, contains('_cardKpiRow('));
    expect(s.code, contains('contentWidth = true'));
  });

  test('uma coluna de textos com crossAxisAlignment: stretch numa linha fica como estava', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class EsticaScreen extends StatelessWidget {
  const EsticaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: const [Text('Executado'), Text('1,00 €')]),
    ]);
  }
}
""").screens.single;
    final col = s.form.descendants.firstWhere((c) => c.type == 'TFlowPanel' && c.props['Direction'] == 'fdColumn');
    expect(col.props['AlignItems'], 'faStretch');
    expect(col.props.containsKey('ContentWidth'), isFalse);
  });

  test('um Wrap sem crossAxisAlignment põe os filhos em cima (faStart), como no Flutter', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class ChipsScreen extends StatelessWidget {
  const ChipsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 8, children: const [Text('A'), Text('B')]);
  }
}
""").screens.single;
    final wrap = s.form.descendants.firstWhere((c) => c.props['Wrap'] == true);
    expect(wrap.props['AlignItems'], 'faStart');
  });

  test('uma função local do build num Wrap: a variante para uma linha, com os estilos do build', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class BaseScreen extends StatelessWidget {
  const BaseScreen({super.key, required this.total});
  final String total;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget k(String r, String v) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(r, style: t.labelMedium), Text(v, style: t.titleMedium)]);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(spacing: 28, children: [k('Contratado', total), k('Falta', total)]),
      ),
    );
  }
}
""").screens.single;
    // (os KPI do _BaseCartao de uma app real ficavam um por linha, com a letra de omissão)
    final holders = s.form.descendants.where((c) => c.name.startsWith('CartaoK')).toList();
    expect(holders, hasLength(2));
    for (final h in holders) {
      expect(h.props['ContentWidth'], isTrue);
    }
    expect(s.code, contains('_kCardRow('));
    expect(s.code, contains('fontSize = 12'));
    expect(s.code, contains('fontSize = 16'));
    expect(s.code, contains('contentWidth = true'));
  });

  test('numa coluna que não estica, o SwitchListTile e o Slider enchem a largura (alTop)', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class ControlosScreen extends StatefulWidget {
  const ControlosScreen({super.key});

  @override
  State<ControlosScreen> createState() => _ControlosScreenState();
}

class _ControlosScreenState extends State<ControlosScreen> {
  bool ew = false;
  double receita = 0;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('E se…'),
      Slider(value: receita, min: -20, max: 20, onChanged: (v) => setState(() => receita = v)),
      SwitchListTile(title: const Text('Cliente aprova os EW identificados'), value: ew, onChanged: (v) => setState(() => ew = v)),
    ]);
  }
}
""").screens.single;
    final tile = s.form.descendants.firstWhere((c) => c.type == 'TListTile');
    expect(tile.props['Align'], 'alTop');
    final slider = s.form.descendants.firstWhere((c) => c.type == 'TTrackBar');
    expect(slider.props['Align'], 'alTop');
  });

  test('numa coluna, o cartão de uma função local que devolve Padding(Row) enche a largura; os itens de um for veem os estilos', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class RodapeScreen extends StatelessWidget {
  const RodapeScreen({super.key, required this.caps, required this.total});
  final Map<String, String> caps;
  final String total;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    Widget linha(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: Row(children: [Expanded(child: Text(k, style: tt.bodyMedium)), Text(v, style: tt.bodyMedium)]),
        );
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Wrap(spacing: 24, children: [
          for (final e in caps.entries) Text('Cap. \${e.key}: \${e.value}', style: tt.bodySmall),
        ]),
      ),
      SizedBox(
        width: 420,
        child: Column(children: [linha('TOTAL (BOQ)', total), linha('LÍQUIDO A FATURAR', total)]),
      ),
    ]);
  }
}
""").screens.single;
    // (as linhas do _Rodape de uma app real ficavam com 360 ao centro dos 420, e os "Cap." com 14)
    final linhas = s.form.descendants.where((c) => c.name.startsWith('CartaoLinha')).toList();
    expect(linhas, hasLength(2));
    for (final l in linhas) {
      expect(l.props['Align'], 'alTop');
    }
    expect(s.code, contains('fontSize = 12'));
  });

  test('o cardTheme do ThemeData dá a borda e o raio aos cartões (m4-importador-1-1-12)', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

final tema = ThemeData(
  cardTheme: CardThemeData(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: const BorderSide(color: Color(0xFFCCCCCC), width: 2),
    ),
  ),
);

class CartaoScreen extends StatelessWidget {
  const CartaoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: const [
      Card(child: Text('Com o tema')),
      Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(20))), child: Text('Escrito')),
    ]);
  }
}
""").screens.single;
    final cards = s.form.descendants.where((c) => c.props['Elevation'] != null).toList();
    expect(cards, hasLength(2));
    expect(cards[0].props['BorderRadius'], 8);
    expect(cards[0].props['BorderColor'], '#FFCCCCCC');
    expect(cards[0].props['BorderWidth'], 2);
    // (o shape escrito no Card ganha ao do tema)
    expect(cards[1].props['BorderRadius'], 20);
    expect(cards[1].props.containsKey('BorderColor'), isFalse);
  });

  test('sem cardTheme, o cartão fica com o raio 12 e sem borda', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class CartaoScreen extends StatelessWidget {
  const CartaoScreen({super.key});

  @override
  Widget build(BuildContext context) => const Card(child: Text('Sem tema'));
}
""").screens.single;
    final card = s.form.descendants.firstWhere((c) => c.props['Elevation'] != null);
    expect(card.props['BorderRadius'], 12);
    expect(card.props.containsKey('BorderColor'), isFalse);
    expect(card.props.containsKey('BorderWidth'), isFalse);
  });

  test('Container(child: Row(crossAxisAlignment: start)): a linha fica com faStart', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class RodapeScreen extends StatelessWidget {
  const RodapeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: const [
        Expanded(child: Text('Cap. 1')),
        Text('TOTAL'),
      ]),
    );
  }
}
""").screens.single;
    // (o rodapé de uma app real descia para o meio da página: o AlignItems da linha perdia-se)
    final row = s.form.descendants.firstWhere((c) => c.type == 'TFlowPanel' && c.props['Direction'] == 'fdRow');
    expect(row.props['AlignItems'], 'faStart');
  });

  test('os botões .icon: o ícone no TButton e o iconAlignment no IconPosition (m4-importador-1-1-10)', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class BotoesScreen extends StatelessWidget {
  const BotoesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TextButton.icon(onPressed: () {}, icon: const Icon(Icons.add), label: const Text('Juntar')),
      FilledButton.icon(
        onPressed: () {},
        icon: const Icon(Icons.arrow_forward),
        iconAlignment: IconAlignment.end,
        label: const Text('Seguinte'),
      ),
      OutlinedButton.icon(
        onPressed: () {},
        style: OutlinedButton.styleFrom(iconAlignment: IconAlignment.end),
        icon: const Icon(Icons.open_in_new),
        label: const Text('Abrir'),
      ),
      ElevatedButton.icon(
        onPressed: () {},
        iconAlignment: IconAlignment.start,
        icon: const Icon(Icons.save),
        label: const Text('Gravar'),
      ),
    ]);
  }
}
""").screens.single;
    Map<String, Object?> btn(String caption) =>
        s.form.descendants.firstWhere((c) => c.type == 'TButton' && c.props['Caption'] == caption).props;
    expect(btn('Juntar')['Icon'], 'add');
    expect(btn('Juntar').containsKey('IconPosition'), isFalse, reason: 'ipLeft é a omissão');
    expect(btn('Juntar')['FlutterMetrics'], isTrue);
    expect(btn('Seguinte')['Icon'], 'arrow_forward');
    expect(btn('Seguinte')['IconPosition'], 'ipRight');
    expect(btn('Abrir')['IconPosition'], 'ipRight');
    expect(btn('Gravar').containsKey('IconPosition'), isFalse);
  });

  test('o runSpacing escrito de um Wrap é o RunGap (também na lista dos itens de um for); sem ele, nada', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class KpisScreen extends StatelessWidget {
  const KpisScreen({super.key, required this.nomes});
  final List<String> nomes;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Wrap(spacing: 28, runSpacing: 10, children: const [Text('A'), Text('B')]),
      Wrap(spacing: 32, runSpacing: 0, children: [for (final n in nomes) Text(n)]),
      Wrap(spacing: 8, children: const [Text('C')]),
    ]);
  }
}
""").screens.single;
    // (os KPI do _BaseCartao e do _Resumo de uma app real desciam 18 e 20 px na 2.ª linha)
    final wraps = s.form.descendants.where((c) => c.props['Wrap'] == true).toList();
    expect(wraps.first.props['Gap'], 28);
    expect(wraps.first.props['RunGap'], 10);
    expect(wraps.where((w) => w.props['RunGap'] == 0), isNotEmpty, reason: 'um 0 escrito vale');
    final semRun = wraps.firstWhere((w) => w.props['Gap'] == 8);
    expect(semRun.props.containsKey('RunGap'), isFalse);
  });

  test('a borda escrita no Card: Colors.black12 converte-se; uma cor condicional dá a nota da borda', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class FotoScreen extends StatelessWidget {
  const FotoScreen({super.key, required this.focused});
  final bool focused;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Card(shape: RoundedRectangleBorder(side: const BorderSide(color: Colors.black12)), child: const Text('Foto')),
      Card(
        shape: RoundedRectangleBorder(side: BorderSide(color: focused ? Colors.blue : Colors.grey.shade300, width: 2)),
        child: const Text('Estudo'),
      ),
    ]);
  }
}
""").screens.single;
    final cards = s.form.descendants.where((c) => c.props['Elevation'] != null).toList();
    expect(cards[0].props['BorderColor'], '#1F000000');
    expect(cards[0].props['BorderWidth'], 1);
    expect(cards[1].props.containsKey('BorderColor'), isFalse);
    expect(cards[1].props.containsKey('BorderWidth'), isFalse);
    expect(s.todos.where((t) => t.contains('Cor `')), isEmpty, reason: 'sem a nota genérica da cor');
    expect(s.todos.where((t) => t.startsWith('A borda do cartão')), hasLength(1));
  });

  test('a gaveta do Scaffold: Drawer → TDrawer com o conteúdo; NavigationDrawer → TDrawer com o host (m4-importador-1-1-13)', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class CasaScreen extends StatelessWidget {
  const CasaScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Casa')),
    drawer: Drawer(child: ListView(children: const [ListTile(title: Text('Início')), ListTile(title: Text('Definições'))])),
    body: const Text('Corpo'),
  );
}

class NavScreen extends StatefulWidget {
  const NavScreen({super.key});

  @override
  State<NavScreen> createState() => _NavScreenState();
}

class _NavScreenState extends State<NavScreen> {
  int i = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Nav')),
    drawer: NavigationDrawer(
      selectedIndex: i,
      onDestinationSelected: (v) => setState(() => i = v),
      children: const [NavigationDrawerDestination(icon: Icon(Icons.home), label: Text('Início'))],
    ),
    body: const Text('Corpo'),
  );
}
""");
    final casa = s.screens.firstWhere((x) => x.className == 'CasaScreen');
    final drawer = casa.form.descendants.firstWhere((c) => c.type == 'TDrawer');
    expect(drawer.props['Width'], 304);
    expect(drawer.descendants.where((c) => c.type == 'TListTile'), hasLength(2));
    expect(casa.form.descendants.where((c) => c.name.startsWith('BtnMenu')), isEmpty, reason: 'o runtime põe o botão');
    expect(casa.todos.where((t) => t.contains('drawer')), isEmpty);
    final nav = s.screens.firstWhere((x) => x.className == 'NavScreen');
    final navDrawer = nav.form.descendants.firstWhere((c) => c.type == 'TDrawer');
    expect(navDrawer.props['Width'], 360);
    expect(navDrawer.children.single.type, 'TWidgetHost');
  });

  test('a gaveta por variável (widget.x, getter, classe da app) segue até ao Drawer; sem valor no ficheiro, a nota fica', () {
    final r = importFlutterSource(
      File('tool/banco/padroes/lib/screens/gaveta_variavel.dart').readAsStringSync(),
      sourceImport: '../screens/gaveta_variavel.dart',
    );
    CompModel gaveta(String cls) =>
        r.screens.firstWhere((x) => x.className == cls).form.descendants.firstWhere((c) => c.type == 'TDrawer');
    final parametro = gaveta('GavetaParametroScreen');
    expect(parametro.props['Width'], 304);
    expect(parametro.props['Color'], isNotNull, reason: 'o backgroundColor de quem cria o ecrã');
    expect(parametro.descendants.where((c) => c.type == 'TListTile'), hasLength(2));
    final getter = gaveta('GavetaGetterScreen');
    expect(getter.props['Width'], 280);
    expect(getter.descendants.where((c) => c.type == 'TListTile'), hasLength(2));
    expect(gaveta('GavetaClasseScreen').descendants.where((c) => c.type == 'TListTile'), hasLength(3));
    for (final cls in ['GavetaParametroScreen', 'GavetaGetterScreen', 'GavetaClasseScreen']) {
      expect(r.screens.firstWhere((x) => x.className == cls).todos.where((t) => t.contains('drawer')), isEmpty,
          reason: cls);
    }
    final desconhecida = r.screens.firstWhere((x) => x.className == 'GavetaDesconhecidaScreen');
    expect(desconhecida.form.descendants.where((c) => c.type == 'TDrawer'), isEmpty, reason: 'nunca uma gaveta inventada');
    expect(desconhecida.todos.where((t) => t.contains('drawer')), hasLength(1), reason: 'a nota não se cala');
  });

  test('um Card que é o ecrã, só com uma Row: a Row enche-o, ao centro, e a coluna em Expanded estica (AlignSelf)', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class InfoTile extends StatelessWidget {
  const InfoTile({super.key, required this.title, required this.value});
  final String title, value;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        const Icon(Icons.chevron_right),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title), Text(value)])),
        Text(value),
      ]),
    ),
  );
}
""").screens.single;
    // (o uma app real, FormInfoTile: no Flutter, com o cartão a encher, a linha enche-o, o ícone e o
    // valor ficam ao centro e o título em cima)
    final row = s.form.descendants.firstWhere((c) => c.type == 'TFlowPanel' && c.props['Direction'] == 'fdRow');
    expect(row.props['Align'], 'alClient');
    expect(row.props['AlignItems'], 'faCenter');
    final col = row.children.firstWhere((c) => c.type == 'TFlowPanel');
    expect(col.props['AlignSelf'], 'asStretch');
  });

  test('frações: o flex do Expanded e do Flexible e o FractionallySizedBox (m4-importador-1-1-16)', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class FracaoScreen extends StatelessWidget {
  const FracaoScreen({super.key});

  @override
  Widget build(BuildContext context) => Column(children: [
    Row(children: const [
      Expanded(flex: 2, child: Text('Dois')),
      Expanded(child: Text('Um')),
      Flexible(flex: 3, child: Card(child: Text('Solto'))),
    ]),
    const FractionallySizedBox(widthFactor: 0.5, child: Card(child: Text('Metade'))),
  ]);
}
""").screens.single;
    Map<String, Object?> byText(String t) =>
        s.form.descendants.firstWhere((c) => c.props['Caption'] == t).props;
    expect(byText('Dois')['Flex'], 2);
    expect(byText('Um').containsKey('Flex'), isFalse, reason: 'sem flex: o alClient, que é o 1');
    final solto = s.form.descendants.firstWhere((c) => c.props['Flex'] == 3).props;
    expect(solto['FlexFit'], 'ffLoose');
    final metade = s.form.descendants.firstWhere((c) => c.props['WidthFactor'] != null).props;
    expect(metade['WidthFactor'], 0.5);
  });

  test('um Flexible solto com uma fração no sentido dele fica solto: a caixa leva só a fração da parte (m4-importador-1-1-1)', () {
    // (o platform_channels/FormPlatformImageDemo: o alClient, apertado, enchia a parte toda e o botão
    // descia 176 px; no Flutter a caixa fica com 60 % do que sobra e a coluna centra-se)
    ImportedScreen one(String body) => importFlutterSource("""
import 'package:flutter/material.dart';

class FracaoSoltaScreen extends StatelessWidget {
  const FracaoSoltaScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(body: $body);
}
""").screens.single;
    Map<String, Object?> panelOf(ImportedScreen s, String caption) {
      final label = s.form.descendants.firstWhere((c) => c.props['Caption'] == caption);
      return s.form.descendants.firstWhere((c) => c.children.contains(label)).props;
    }

    final coluna = one(
      "Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Flexible(child: "
      "FractionallySizedBox(widthFactor: 1, heightFactor: 0.6, child: Card(child: Text('Imagem')))), "
      "const SizedBox(height: 16), FilledButton(onPressed: () {}, child: const Text('Get Image'))]))",
    );
    final imagem = panelOf(coluna, 'Imagem');
    expect(imagem['HeightFactor'], 0.6);
    expect(imagem['Flex'], 1);
    expect(imagem['FlexFit'], 'ffLoose');
    // numa linha, a fração da largura
    final linha = one(
      "Row(children: [Flexible(child: FractionallySizedBox(widthFactor: 0.5, child: Card(child: Text('Meia')))), "
      "const Text('Resto')])",
    );
    final meia = panelOf(linha, 'Meia');
    expect(meia['Flex'], 1);
    expect(meia['FlexFit'], 'ffLoose');
    // o controlo: um Flexible sem fração fica como estava (o alClient)
    final sem = one("Column(children: [Flexible(child: Card(child: Text('Cheio'))), const Text('Fim')])");
    expect(panelOf(sem, 'Cheio').containsKey('Flex'), isFalse);
    // e um Expanded com fração continua apertado (a fração dentro da parte toda)
    final apertado = one(
      "Column(children: [Expanded(child: FractionallySizedBox(heightFactor: 0.5, child: Card(child: Text('Metade')))), "
      "const Text('Fim')])",
    );
    expect(panelOf(apertado, 'Metade').containsKey('FlexFit'), isFalse);
  });

  test('slivers: SliverAppBar que se mexe → TScrollHeader; SliverGrid → secção ssGrid; SliverFillRemaining → ssFill (m4-importador-1-1-17)', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class SlivScreen extends StatelessWidget {
  const SlivScreen({super.key});

  @override
  Widget build(BuildContext context) => CustomScrollView(slivers: [
    SliverAppBar(pinned: true, expandedHeight: 120, title: const Text('Álbum'), actions: [IconButton(icon: const Icon(Icons.search), onPressed: () {})]),
    SliverGrid.count(crossAxisCount: 3, mainAxisExtent: 80, mainAxisSpacing: 4, crossAxisSpacing: 4, children: const [Text('A'), Text('B'), Text('C')]),
    const SliverFillRemaining(child: Center(child: Text('Fim'))),
  ]);
}
""").screens.single;
    final header = s.form.descendants.firstWhere((c) => c.type == 'TScrollHeader');
    expect(header.props['Caption'], 'Álbum');
    expect(header.props['Pinned'], isTrue);
    expect(header.props['ExpandedHeight'], 120);
    expect(header.children.single.type, 'TIconButton');
    final grid = s.form.descendants.firstWhere((c) => c.type == 'TScrollSection' && c.props['Kind'] == 'ssGrid');
    expect(grid.props['Columns'], 3);
    expect(grid.props['ItemHeight'], 80);
    expect(grid.props['Gap'], 4);
    expect(grid.children, hasLength(3));
    expect(s.form.descendants.where((c) => c.type == 'TScrollSection' && c.props['Kind'] == 'ssFill'), hasLength(1));
  });

  test('ListView.separated/builder → TItemList com o itemBuilder como modelo (m4-importador-1-1-15, fatia 3)', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class ListaScreen extends StatelessWidget {
  const ListaScreen({super.key, required this.nomes});
  final List<String> nomes;

  @override
  Widget build(BuildContext context) => ListView.separated(
    itemCount: nomes.length,
    separatorBuilder: (_, __) => const Divider(height: 1),
    itemBuilder: (context, i) => ListTile(title: Text(nomes[i]), subtitle: const Text('Membro')),
  );
}

class ToqueScreen extends StatelessWidget {
  const ToqueScreen({super.key, required this.nomes});
  final List<String> nomes;

  @override
  Widget build(BuildContext context) => ListView.builder(
    itemCount: nomes.length,
    itemBuilder: (context, i) => ListTile(title: Text(nomes[i]), onTap: () {}),
  );
}
""");
    final lista = s.screens.firstWhere((x) => x.className == 'ListaScreen');
    final il = lista.form.descendants.firstWhere((c) => c.type == 'TItemList');
    expect(il.props['Separator'], 'isDivider');
    expect(il.props['SeparatorSize'], 1);
    expect(il.children.single.type, 'TListTile');
    final itemListVar = il.name[0].toLowerCase() + il.name.substring(1);
    expect(lista.code, contains('$itemListVar.itemCount = nomes.length;'));
    expect(lista.code, contains('$itemListVar.onItem = (item) {'));
    expect(lista.code, contains('final i = item.index;'));
    expect(lista.code, contains('$itemListVar.refresh();'));
    expect(lista.code, contains("as TListTile)"));
    // (com eventos no item, a Lista de cartões em código de antes)
    final toque = s.screens.firstWhere((x) => x.className == 'ToqueScreen');
    expect(toque.form.descendants.where((c) => c.type == 'TItemList'), isEmpty);
  });

  test('host estruturado: o embrulho fica em código e o filho é convertido (m4-importador-1-1-18)', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class CapaScreen extends StatelessWidget {
  const CapaScreen({super.key, required this.titulo});
  final String titulo;

  @override
  Widget build(BuildContext context) => Column(children: [
    Dismissible(key: const ValueKey('capa'), child: Column(children: [Text(titulo), const Text('Capa')])),
    // (o FittedBox e o AspectRatio ficam opacos: dão ao filho limites que a coluna do buildChild
    // não aceita, DECISÃO do Líder)
    FittedBox(child: Row(children: const [Icon(Icons.star), Text('Escala')])),
  ]);
}
""").screens.single;
    final hosts = s.form.descendants.where((c) => c.type == 'TWidgetHost').toList();
    expect(hosts, hasLength(2));
    final dismissible = hosts.firstWhere((h) => h.name.contains('Dismissible'));
    expect(dismissible.children, hasLength(1), reason: 'o filho convertido: host estruturado');
    expect(hosts.firstWhere((h) => h.name.contains('Fitted')).children, isEmpty, reason: 'opaco');
    expect(s.form.descendants.any((c) => c.type == 'TLabel' && c.props['Caption'] == 'Capa'), isTrue);
    expect(s.code, contains("child: hostDismissible.buildChild(context))"));
  });

  test('host estruturado: um const à frente do embrulho sai (com o buildChild não compilava)', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class CartaScreen extends StatelessWidget {
  const CartaScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const Dismissible(key: ValueKey('carta'), child: Column(children: [Text('Carta')]));
}
""").screens.single;
    // (o FormTiltedCards do compass não compilava: "Methods can't be invoked in constant expressions")
    expect(s.code, contains('=> Dismissible(key: ValueKey('));
    expect(s.code, isNot(contains('const Dismissible(')));
  });

  test('LayoutBuilder com o ternário sobre maxWidth → TLayoutBox (m4-importador-1-1-19)', () {
    ImportedScreen one(String builder) => importFlutterSource("""
import 'package:flutter/material.dart';

const kLargo = 700.0;

class LargoScreen extends StatelessWidget {
  const LargoScreen({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: $builder);
}
""").screens.single;
    // >= K: o primeiro ramo a partir de K, o segundo abaixo; exato, sem nota
    final a = one("(context, c) => c.maxWidth >= kLargo ? const Text('Largo') : const Text('Estreito')");
    final box = a.form.descendants.firstWhere((x) => x.type == 'TLayoutBox');
    expect(box.children.first.props['VisibleFromWidth'], 700);
    expect(box.children.last.props['VisibleUntilWidth'], 700);
    expect(a.hosted, 0);
    expect(a.todos.where((t) => t.contains('LayoutBuilder')), isEmpty);
    // < K num bloco com if/return: o contrário
    final b = one("(context, c) { if (c.maxWidth < 600) return const Text('Estreito'); return const Text('Largo'); }");
    final box2 = b.form.descendants.firstWhere((x) => x.type == 'TLayoutBox');
    expect(box2.children.first.props['VisibleUntilWidth'], 600);
    expect(box2.children.last.props['VisibleFromWidth'], 600);
    // > K: converte-se, com a nota (difere em K)
    final c = one("(context, c) => c.maxWidth > 500 ? const Text('Largo') : const Text('Estreito')");
    expect(c.form.descendants.where((x) => x.type == 'TLayoutBox'), hasLength(1));
    expect(c.todos.where((t) => t.contains('LayoutBuilder')), hasLength(1));
    // um ramo que lê a largura (c.maxWidth * 0.5): fica no host
    final d = one("(context, c) => c.maxWidth >= 700 ? SizedBox(width: c.maxWidth / 2, child: const Text('Metade')) : const Text('Toda')");
    expect(d.form.descendants.where((x) => x.type == 'TLayoutBox'), isEmpty);
    expect(d.hosted, 1);
    // a comparação numa variável (m4-importador-1-1-25, opção A): o mesmo TLayoutBox
    final e = one("(context, c) { final largo = c.maxWidth >= 700; return largo ? const Text('Largo') : const Text('Estreito'); }");
    final box3 = e.form.descendants.firstWhere((x) => x.type == 'TLayoutBox');
    expect(box3.children.first.props['VisibleFromWidth'], 700);
    expect(box3.children.last.props['VisibleUntilWidth'], 700);
    final f = one("(context, c) { final largo = c.maxWidth >= 700; if (!largo) return const Text('Estreito'); return const Text('Largo'); }");
    final box4 = f.form.descendants.firstWhere((x) => x.type == 'TLayoutBox');
    expect(box4.children.first.props['VisibleUntilWidth'], 700, reason: 'o ! troca os ramos');
    expect(box4.children.last.props['VisibleFromWidth'], 700);
    // a variável lida num ramo: fica no host
    final g = one("(context, c) { final largo = c.maxWidth >= 700; return largo ? Text('L \$largo') : const Text('E'); }");
    expect(g.form.descendants.where((x) => x.type == 'TLayoutBox'), isEmpty);
    // (o degrau 9) widgets guardados em locais e usados só nos dois ramos, a forma dos dois painel_ecra
    // de um projeto real: o mesmo TLayoutBox, com os locais convertidos nos ramos
    final l = one(
      "(context, c) { final largo = c.maxWidth >= 1100; final curva = Card(child: Text('Curva')); "
      "final fat = Card(child: Text('Fat')); "
      "return largo ? Row(children: [Expanded(child: curva), Expanded(child: fat)]) : Column(children: [curva, fat]); }",
    );
    expect(l.form.descendants.where((x) => x.type == 'TLayoutBox'), hasLength(1));
    expect(l.hosted, 0);
    expect(l.form.descendants.where((x) => x.props['Caption'] == 'Curva'), hasLength(2), reason: 'um em cada ramo');
    // um local que lê a largura, ou usado fora dos ramos (na comparação): fica no host
    final m = one(
      "(context, c) { final largo = c.maxWidth >= 1100; final curva = SizedBox(width: c.maxWidth / 3, child: Text('C')); "
      "return largo ? curva : const Text('E'); }",
    );
    expect(m.form.descendants.where((x) => x.type == 'TLayoutBox'), isEmpty);
    final n = one(
      "(context, c) { final curva = Card(child: Text('C')); final largo = c.maxWidth >= 1100 && curva.key == null; "
      "return largo ? curva : const Text('E'); }",
    );
    expect(n.form.descendants.where((x) => x.type == 'TLayoutBox'), isEmpty, reason: 'o local antes da comparação');
    // (a revisão do degrau 9) um local que lê a variável da comparação, um usado numa closure, um com um
    // handler nos dois ramos (convertia-se duas vezes, com o efeito repetido): fica no host
    for (final b in [
      "(context, c) { final largo = c.maxWidth >= 1100; final curva = Card(child: Text('L \$largo')); return largo ? curva : const Text('E'); }",
      "(context, c) { final largo = c.maxWidth >= 1100; final curva = Card(child: Text('C')); "
          "return largo ? curva : TextButton(onPressed: () => print(curva), child: const Text('E')); }",
      "(context, c) { final largo = c.maxWidth >= 1100; final b = TextButton(onPressed: () {}, child: const Text('B')); "
          "return largo ? Row(children: [b]) : Column(children: [b]); }",
    ]) {
      expect(one(b).form.descendants.where((x) => x.type == 'TLayoutBox'), isEmpty, reason: b);
    }
    // a B2: um LayoutBuilder que não lê as restrições é um Builder (a regra do 37e7309)
    final h = one("(context, constraints) => const Column(children: [Text('Sem medidas')])");
    expect(h.hosted, 0);
    expect(h.form.descendants.where((x) => x.props['Caption'] == 'Sem medidas'), hasLength(1));
    final i = one("(_, __) { return const Text('Bloco'); }");
    expect(i.hosted, 0);
    // a ler as restrições numa largura (a B1 da 1-1-25): um TLayoutBox com a conta no OnLayout
    final w = one("(context, c) => SizedBox(width: c.maxHeight, child: const Text('A'))");
    expect(w.hosted, 0);
    expect(w.form.descendants.where((x) => x.type == 'TLayoutBox'), hasLength(1));
    // a ler o contexto: fica no host
    expect(one("(context, c) => Text('B', style: Theme.of(context).textTheme.bodyLarge)").hosted, 1);
    // (a revisão: no Dart 3.7 só o _ é wildcard; o __ lê-se, e numa interpolação também conta)
    expect(one("(_, __) => Text('\${__.maxWidth}')").hosted, 1);
  });

  test('um item que é um cartão (o TItemList recua): os nós do cartão contam como na Lista de antes', () {
    ImportedScreen one(String list) => importFlutterSource("""
import 'package:flutter/material.dart';

class ItemTile extends StatelessWidget {
  const ItemTile(this.itemNo, {super.key});
  final int itemNo;

  @override
  Widget build(BuildContext context) => ListTile(leading: const Icon(Icons.star), title: Text('Item \$itemNo'));
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => $list;
}
""").screens.firstWhere((s) => s.className == 'HomeScreen');
    // (o FormHome do testing_app passava de 8 para 3 convertidos: a tentativa criava o cartão, e o
    // recuo deixava-o na cache sem os nós contados)
    final builder = one('ListView.builder(itemCount: 100, itemBuilder: (context, index) => ItemTile(index))');
    final column = one('Column(children: [for (var index = 0; index < 100; index++) ItemTile(index)])');
    expect(builder.hosted, 0);
    expect(builder.converted, column.converted);
  });

  test('CupertinoPageScaffold com CupertinoNavigationBar → TForm com PageStyle psCupertino (m4-importador-1-1-14)', () {
    final s = importFlutterSource("""
import 'package:flutter/cupertino.dart';

class DefinicoesPage extends StatelessWidget {
  const DefinicoesPage({super.key});

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    navigationBar: const CupertinoNavigationBar(middle: Text('Definições')),
    child: Column(children: [
      const Text('Conta'),
      const Text('Privacidade'),
      CupertinoButton.filled(onPressed: () {}, child: const Text('Show Sheet')),
    ]),
  );
}
""").screens.single;
    // (os ecrãs do cupertino_gallery ficavam inteiros num host: 286 nós)
    expect(s.form.props['PageStyle'], 'psCupertino');
    expect(s.form.props['TitleBar'], isTrue);
    expect(s.form.props['Caption'], 'Definições');
    final labels = s.form.descendants.where((c) => c.type == 'TLabel').toList();
    expect(labels.map((c) => c.props['Caption']), ['Conta', 'Privacidade']);
    // (a letra do iOS: 17, −0,41, preto; com os 14 do Material ficavam mais pequenos)
    expect(labels.first.props['Font.Size'], 17);
    expect(labels.first.props['Font.Color'], '#FF000000');
    // (o CupertinoButton.filled com um Text passa a TButton bsCupertinoFilled, que o runtime desenha com o
    // do Flutter: fase 2, 10/12; antes ia inteiro para um host)
    final button = s.form.descendants.where((c) => c.type == 'TButton').single;
    expect(button.props['Style'], 'bsCupertinoFilled');
    expect(button.props['Caption'], 'Show Sheet');
    expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), isEmpty);
    expect(s.hosted, 0);
  });

  test('o leading e o trailing da barra do iOS: CupertinoButton com texto → TButton na barra (date_planner/FormEventEditor)', () {
    final s = importFlutterSource("""
import 'package:flutter/cupertino.dart';

class EditorPage extends StatefulWidget {
  const EditorPage({super.key, required this.isNew});
  final bool isNew;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  bool isEditing = false;

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    navigationBar: CupertinoNavigationBar(
      leading: widget.isNew
          ? CupertinoButton(child: const Text('Cancel'), onPressed: () => Navigator.pop(context))
          : CupertinoButton(child: const Text('Voltar'), onPressed: () => Navigator.pop(context)),
      middle: const Text('Evento'),
      trailing: CupertinoButton(
        child: Text(isEditing ? 'Done' : 'Edit'),
        onPressed: () => setState(() => isEditing = !isEditing),
      ),
    ),
    child: const Text('Corpo'),
  );
}
""").screens.single;
    final bar = s.form.descendants.where((c) => c.type == 'TButton' && c.props['InTitleBar'] == true).toList();
    // (antes ficavam de fora, com a nota: os textos Cancel/Edit sumiam do ecrã)
    expect(bar, hasLength(3), reason: 'os dois ramos do leading e o trailing');
    expect(bar.map((c) => c.props['Caption']), containsAll(['Cancel', 'Voltar']));
    expect(s.code, contains(".caption = isEditing ? 'Done' : 'Edit';"));
    expect(s.code, matches(RegExp(r'\.visible = (widget\.)?isNew;')));
    expect(bar.every((c) => c.events['OnClick'] != null), isTrue);
    expect(s.todos.where((t) => t.contains('da barra do iOS')), isEmpty);
    // o leading fica do lado esquerdo da barra (TitleBarSide do Produto, lote 6); o trailing nas ações
    String? side(String caption) => bar.firstWhere((c) => c.props['Caption'] == caption).props['TitleBarSide'] as String?;
    expect(side('Cancel'), 'tsLeading');
    expect(side('Voltar'), 'tsLeading');
    final trailing = bar.where((c) => !const {'Cancel', 'Voltar'}.contains(c.props['Caption']));
    expect(trailing.map((c) => c.props['TitleBarSide']), [isNull], reason: 'o trailing nas ações (a omissão)');
  });

  test('a barra do iOS que não se converte não deixa nada para trás; com returns antecipados, fica guardada', () {
    final r = importFlutterSource("""
import 'package:flutter/cupertino.dart';

class Item {
  final String name;
  const Item(this.name);
}

class FichaPage extends StatefulWidget {
  const FichaPage({super.key, this.item, required this.canBack});
  final Item? item;
  final bool canBack;

  @override
  State<FichaPage> createState() => _FichaPageState();
}

class _FichaPageState extends State<FichaPage> {
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    if (widget.item == null) return const CupertinoActivityIndicator();
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        leading: widget.canBack
            ? CupertinoButton(child: Text(widget.item!.name), onPressed: busy ? null : () => Navigator.pop(context))
            : null,
        middle: Text(widget.item!.name),
        trailing: CupertinoButton(child: Text.rich(TextSpan(text: 'Rico')), onPressed: () {}),
      ),
      child: const Text('Corpo'),
    );
  }
}
""");
    final s = r.screens.single;
    // (o ramo `: null` não se converte: nada do ramo `?` pode ficar nos updates, senão referia um
    // botão que não existe e o código não compilava)
    expect(s.form.descendants.where((c) => c.props['InTitleBar'] == true), isEmpty);
    expect(s.code, isNot(contains('.enabled = ')));
    expect(s.code, isNot(contains('.caption = widget.item')));
    expect(s.code, isNot(contains('TextSpan(text:')), reason: 'um Text.rich não é um texto simples');
    expect(s.todos.where((t) => t.contains('leading da barra do iOS')), hasLength(1));
    expect(s.todos.where((t) => t.contains('trailing da barra do iOS')), hasLength(1));
    // (o título dinâmico só se calcula depois de os returns antecipados não saírem)
    expect(s.code, contains('if (!(item == null)) caption = item!.name;'));
  });

  test(
    'o caso 4.6 do parecer: o título condicional, o spread resolvido, o componente da condição e o modelo repetível',
    () {
      final s = importFlutterSource(
        File('tool/banco/padroes/lib/screens/fluxo.dart').readAsStringSync(),
        sourceImport: '../screens/fluxo.dart',
      ).screens.single;
      final labels = s.form.descendants.where((c) => c.type == 'TLabel').map((c) => c.props['Caption']).toList();
      // 1) o título condicional: os dois ramos editáveis, cada um com a condição
      expect(labels, containsAll(['Compacto', 'Normal']));
      expect(s.code, contains('labelCompacto.visible = '));
      // 2) o spread de uma lista local, resolvido: o item dela é um componente, não um host
      expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), isEmpty, reason: '${s.todos}');
      expect(s.todos.where((t) => t.contains('...extras')), isEmpty);
      // 3) o componente que depende da condição
      expect(labels, contains('Detalhes'));
      expect(s.code, contains('labelDetalhes.visible = !compacto;'));
      // 4) o modelo repetível, com as duas instâncias observadas
      expect(s.code, contains("for (final item in ['A', 'B'])"));
      // (o código original fica como está: a representação é só do formulário)
      expect(File('tool/banco/padroes/lib/screens/fluxo.dart').readAsStringSync(), contains('...extras,'));
    },
  );

  test('o spread de uma lista local só se resolve quando a lista não muda: mexida ou com ...? fica num host', () {
    String ecra(String antes, String spread) => """
import 'package:flutter/material.dart';

class ListaPage extends StatelessWidget {
  const ListaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final extras = [const Text('Extra')];
    $antes
    return Scaffold(body: Column(children: [const Text('Topo'), $spread]));
  }
}
""";
    List<String> hosts(String src) => [
      for (final c in importFlutterSource(src).screens.single.form.descendants)
        if (c.type == 'TWidgetHost') c.name,
    ];
    // a lista só espalhada: os filhos dela, sem host
    expect(hosts(ecra('', '...extras')), isEmpty);
    // mexida antes de se espalhar: com dúvida fica no host
    expect(hosts(ecra("extras.add(const Text('Mais'));", '...extras')), isNotEmpty);
    // passada a outra coisa além do spread: idem
    expect(hosts(ecra('debugPrint(extras.toString());', '...extras')), isNotEmpty);
    // ...? (pode ser nula): idem
    expect(hosts(ecra('', '...?extras')), isNotEmpty);
  });

  test('o GridView.builder é um TItemGrid com as medidas do gridDelegate (lote m4m7, m7-importador-100-9)', () {
    ImportedScreen screen(String grid) => importFlutterSource("""
import 'package:flutter/material.dart';

class GrelhaPage extends StatelessWidget {
  const GrelhaPage({super.key, required this.nomes});
  final List<String> nomes;

  @override
  Widget build(BuildContext context) => Scaffold(body: $grid);
}
""").screens.single;
    CompModel? gridOf(ImportedScreen s) => s.form.descendants.where((c) => c.type == 'TItemGrid').firstOrNull;
    final fixed = screen('''GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 6, childAspectRatio: 0.8),
      itemCount: nomes.length,
      itemBuilder: (context, i) => Card(child: Text(nomes[i])),
    )''');
    final g = gridOf(fixed)!;
    expect(g.props['Columns'], 3);
    expect(g.props['RunSpacing'], 10);
    expect(g.props['Spacing'], 6);
    expect(g.props['ItemAspectRatio'], 0.8);
    expect(g.props['Padding'], 12);
    expect(fixed.code, contains('.itemCount = nomes.length;'));
    expect(g.descendants.where((c) => c.type == 'TLabel'), isNotEmpty, reason: 'o modelo do item');
    // (sem espaços escritos, os do Flutter: 0; sem razão nem altura, a célula quadrada)
    final extent = gridOf(screen('''GridView.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisExtent: 90),
      itemCount: 4,
      itemBuilder: (context, i) => Text('X'),
    )'''))!;
    expect(extent.props['MaxItemWidth'], 200);
    expect(extent.props['ItemHeight'], 90);
    expect(extent.props['Spacing'], 0);
    expect(extent.props['RunSpacing'], 0);
    expect(extent.props['ItemCount'], 4);
    // com dúvida fica no host: um delegate noutra variável, ou a rolar para o lado
    expect(gridOf(screen('GridView.builder(gridDelegate: delegado, itemCount: 2, itemBuilder: (c, i) => Text("X"))')),
        isNull);
    expect(
        gridOf(screen('GridView.builder(scrollDirection: Axis.horizontal, '
            'gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2), '
            'itemCount: 2, itemBuilder: (c, i) => Text("X"))')),
        isNull);
  });

  test('o Builder só com um contexto novo atravessa-se: o filho é convertido (lacunas dos corpora)', () {
    ImportedScreen screen(String b) => importFlutterSource("""
import 'package:flutter/material.dart';

class BPage extends StatelessWidget {
  const BPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(body: $b);
}
""").screens.single;
    List<String> hosts(ImportedScreen s) => [
      for (final c in s.form.descendants)
        if (c.type == 'TWidgetHost') c.name,
    ];
    String? caption(ImportedScreen s) => s.form.descendants.where((c) => c.type == 'TLabel').firstOrNull?.props['Caption'] as String?;
    // o do gallery: um bloco só com o return
    final bloco = screen("Builder(builder: (context) { return Column(children: [Text('A')]); })");
    expect(hosts(bloco), isEmpty);
    expect(caption(bloco), 'A');
    final seta = screen("Builder(builder: (_) => const Text('B'))");
    expect(hosts(seta), isEmpty);
    expect(caption(seta), 'B');
    // com dúvida, no host: um antepassado do próprio build, ou o contexto com outro nome usado no corpo
    expect(hosts(screen("Builder(builder: (context) => TextButton(onPressed: () => Scaffold.of(context).openDrawer(), child: Text('C')))")),
        isNotEmpty);
    expect(hosts(screen("Builder(builder: (ctx) => Text(Theme.of(ctx).platform.name))")), isNotEmpty);
    expect(hosts(screen("Builder(builder: (context) { final x = 1; return Text('D'); })")), isNotEmpty);
    // (a revisão: o que o corpo procura pelo contexto pode ter sido criado por cima, no próprio build,
    // e o importador atravessa o Theme, o MediaQuery… sem os dados)
    expect(
      hosts(screen("Theme(data: ThemeData.dark(), child: Builder(builder: (context) => "
          "Text('E', style: TextStyle(color: Theme.of(context).colorScheme.primary))))")),
      isNotEmpty,
    );
    expect(hosts(screen("Builder(builder: (context) => Text('F', textScaler: MediaQuery.textScalerOf(context)))")), isNotEmpty);
    expect(
      hosts(screen("Builder(builder: (context) => IconButton(onPressed: () => Scaffold\n    .of(context)\n    .openDrawer(), "
          "icon: Icon(Icons.menu)))")),
      isNotEmpty,
      reason: 'o .of partido em linhas',
    );
    expect(hosts(screen("Builder(builder: (context) => Text('G', style: TextStyle(color: context.dependOnInheritedWidgetOfExactType<X>() == null ? null : null)))")),
        isNotEmpty);
    expect(hosts(screen("Builder(key: chave, builder: (context) => Text('H'))")), isNotEmpty, reason: 'a key aponta para ele');
  });

  test('os Animated* atravessados levam a duração e a curva (AnimationDuration e AnimationCurve, lote m4m7)', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class AnimaPage extends StatelessWidget {
  const AnimaPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(children: [
      AnimatedOpacity(opacity: 0.5, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut, child: Text('A')),
      AnimatedPadding(padding: EdgeInsets.zero, duration: Duration(seconds: 1), child: Text('B')),
      AnimatedOpacity(opacity: 1, duration: Duration(milliseconds: 200), curve: Curves.easeInOutCubic, child: Text('C')),
      AnimatedOpacity(opacity: 1, duration: kDuracao, child: Text('D')),
      Opacity(opacity: 0.4, child: Text('E')),
    ]),
  );
}

const kDuracao = Duration(milliseconds: 150);
""").screens.single;
    Map<String, Object?> props(String c) => s.form.descendants.firstWhere((x) => x.props['Caption'] == c).props;
    expect(props('A')['Opacity'], 0.5);
    expect(props('A')['AnimationDuration'], 300);
    expect(props('A')['AnimationCurve'], 'acEaseInOut');
    // (o AnimatedPadding não se atravessa: fica num host estruturado, com a animação no código)
    expect(props('B').containsKey('AnimationDuration'), isFalse);
    expect(s.code, contains('AnimatedPadding('));
    // uma curva fora da lista do runtime: linear, com a nota
    expect(props('C')['AnimationDuration'], 200);
    expect(props('C').containsKey('AnimationCurve'), isFalse);
    expect(s.todos.where((t) => t.contains('Curves.easeInOutCubic')), hasLength(1));
    // uma duração que não está escrita no sítio: sem animação, com a nota
    expect(props('D').containsKey('AnimationDuration'), isFalse);
    expect(s.todos.where((t) => t.contains('kDuracao')), hasLength(1));
    // o Opacity sem animação fica como estava
    expect(props('E').containsKey('AnimationDuration'), isFalse);
  });

  test('na página do iOS, um letterSpacing: 0 escrito fica a 0 (não volta aos −0,41)', () {
    final s = importFlutterSource("""
import 'package:flutter/cupertino.dart';

class EspacoPage extends StatelessWidget {
  const EspacoPage({super.key});

  @override
  Widget build(BuildContext context) => const CupertinoPageScaffold(
    child: Column(children: [
      Text('Zero', style: TextStyle(letterSpacing: 0)),
      Text('Sem estilo'),
    ]),
  );
}
""").screens.single;
    CompModel label(String c) => s.form.descendants.firstWhere((x) => x.props['Caption'] == c);
    expect(label('Zero').props['Font.LetterSpacing'], 0, reason: 'escrito pelo original');
    expect(label('Sem estilo').props['Font.LetterSpacing'], -0.41, reason: 'a letra do iOS');
  });

  test('os limites da análise P2 (o ponto 4.5 do parecer) estão em constantes com nome', () {
    expect(maxMethodInlineDepth, 8);
    expect(maxExpressionsPerScreen, 10000);
    expect(maxSymbolicAlternatives, 16);
    expect(maxFixpointIterations, 8);
    expect(maxPreviewInstances, 50);
    expect(expandUnprovenRecursion, isFalse);
  });

  test('o host opaco diz a causa (a lista 3.5 do parecer)', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class Pintor extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {}
  @override
  bool shouldRepaint(Pintor old) => false;
}

class CausasPage extends StatelessWidget {
  const CausasPage({super.key, required this.conteudo});
  final Widget conteudo;

  @override
  Widget build(BuildContext context) => Column(children: [
    CustomPaint(painter: Pintor(), size: const Size(40, 40)),
    const AndroidView(viewType: 'mapa'),
    PacoteDesconhecido(construir: (context) => const Text('dentro')),
    PacoteDesconhecido2(valor: 3),
    conteudo,
  ]);
}
""").screens.single;
    String nota(String trecho) => s.todos.firstWhere((t) => t.contains('mostra o código original') && t.contains(trecho));
    expect(nota('CustomPaint('), contains('desenho próprio'));
    expect(nota('AndroidView('), contains('interface nativa'));
    expect(nota('PacoteDesconhecido('), contains('builder'));
    expect(nota('PacoteDesconhecido2('), contains('sem regra de conversão'));
    expect(nota('conteudo'), contains('não se resolve aqui'));
  });

  test('o caso 3.4 do parecer: a moldura da app não é opaca, e o LayoutBuilder fica com os dois ramos editáveis', () {
    final r = importFlutterSource(
      File('tool/banco/padroes/lib/screens/host_estruturado.dart').readAsStringSync(),
      sourceImport: '../screens/host_estruturado.dart',
    );
    final s = r.screens.firstWhere((x) => x.className == 'HostEstruturadoDemo');
    // (a escolha pela largura: o TLayoutBox, com a coluna para < 600 e a linha a partir de 600)
    final box = s.form.descendants.where((c) => c.type == 'TLayoutBox').toList();
    expect(box, hasLength(1), reason: 'o LayoutBuilder não se atravessa em silêncio');
    final ramos = box.single.children;
    expect(ramos, hasLength(2));
    expect(ramos.map((c) => c.props['Direction']), containsAll(['fdColumn', 'fdRow']));
    for (final ramo in ramos) {
      expect(ramo.descendants.where((c) => c.type == 'TLabel').map((c) => c.props['Caption']), ['A', 'B'],
          reason: 'os textos de cada ramo ficam editáveis');
    }
    // (a moldura nunca esconde o que está dentro num host opaco)
    final hosts = s.form.descendants.where((c) => c.type == 'TWidgetHost' && c.children.isEmpty);
    expect(hosts, isEmpty, reason: '${hosts.map((h) => h.name)}');
    expect(s.code, isNot(contains('LayoutBuilder(')), reason: 'o LayoutBuilder não fica num host de código');
  });

  test('um cartão de lista numa linha que é um host fica com a largura do widget (date_planner/FormSymbolEditor)', () {
    final s = importFlutterSource("""
import 'package:flutter/cupertino.dart';

enum Cor { vermelho, verde, azul }

class CoresPage extends StatefulWidget {
  const CoresPage({super.key});

  @override
  State<CoresPage> createState() => _CoresPageState();
}

class _CoresPageState extends State<CoresPage> {
  Cor atual = Cor.vermelho;

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    child: Column(children: [
      Row(children: [
        for (Cor cor in Cor.values)
          CupertinoButton(
            padding: EdgeInsets.zero,
            child: const Icon(CupertinoIcons.circle_fill),
            onPressed: () => setState(() => atual = cor),
          ),
      ]),
    ]),
  );
}
""").screens.single;
    // (com os 360 do Width, os 8 botões das cores faziam 2880 px numa linha de 768: "overflowed by
    // 2832 pixels on the right")
    final at = s.code.indexOf('TControl _item1(Cor cor)');
    final card = at < 0 ? null : s.code.substring(at, s.code.indexOf('return ', at));
    expect(card, isNotNull);
    expect(card, contains('contentWidth = true'));
  });

  test('um host com a largura do SizedBox fica com ela numa coluna ao centro; a letra do iOS só na página do iOS', () {
    final r = importFlutterSource("""
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class MenuContextoPage extends StatelessWidget {
  const MenuContextoPage({super.key});

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    navigationBar: const CupertinoNavigationBar(middle: Text('Context Menu')),
    child: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Carrega e mantém:'),
          SizedBox(
            width: 100,
            height: 100,
            child: CupertinoContextMenu(
              actions: <Widget>[CupertinoContextMenuAction(child: const Text('Um'), onPressed: () {})],
              child: Container(color: CupertinoColors.activeBlue),
            ),
          ),
        ],
      ),
    ),
  );
}

class MaterialPage extends StatelessWidget {
  const MaterialPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Column(children: [Text('Material')])));
}
""");
    final ios = r.screens.firstWhere((x) => x.className == 'MenuContextoPage');
    final host = ios.form.descendants.singleWhere((c) => c.type == 'TWidgetHost');
    // (com ContentWidth, o Container sem medidas do CupertinoContextMenu esticava aos 400 da coluna)
    expect(host.props['Width'], 100);
    expect(host.props['Height'], 100);
    expect(host.props.containsKey('ContentWidth'), isFalse);
    expect(ios.form.descendants.firstWhere((c) => c.type == 'TLabel').props['Font.Size'], 17);
    final material = r.screens.firstWhere((x) => x.className == 'MaterialPage');
    final label = material.form.descendants.firstWhere((c) => c.type == 'TLabel');
    expect(label.props.containsKey('Font.Size'), isFalse, reason: 'fora da página do iOS, a letra é a do Material');
    expect(label.props.containsKey('Font.Color'), isFalse);
  });

  test('o spacing de um Wrap numa constante de topo (smallSpacing) é o Gap', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

const smallSpacing = 10.0;

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Wrap(
        spacing: smallSpacing,
        runSpacing: smallSpacing,
        children: [ActionChip(label: const Text('A'), onPressed: () {}), ActionChip(label: const Text('B'), onPressed: () {})],
      ),
    );
  }
}
""").screens.single;
    // (com o _number ficava Gap 0: as linhas de chips do material_3_demo/FormChips 10 mais juntas)
    final wrap = s.form.descendants.firstWhere((c) => c.props['Wrap'] == true);
    expect(wrap.props['Gap'], 10);
    // e muda de linha na largura do sítio, como o Wrap do Flutter (com os 360 mudava antes)
    expect(wrap.props['ContentWidth'], isTrue);
  });

  test('um botão numa caixa com tamanho, como corpo da página, fica como estava', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: SizedBox(width: 200, height: 48, child: ElevatedButton(onPressed: () {}, child: const Text('Ir'))));
  }
}
""").screens.single;
    final button = s.form.descendants.firstWhere((c) => c.type == 'TButton');
    expect(button.props['AutoSize'], isNot(isTrue));
    expect(s.form.descendants.where((c) => c.type == 'TFlowPanel' && c.props['AlignItems'] == 'faStart'), isEmpty);
  });

  test('membro privado de uma classe de outro ficheiro: a instrução fica em comentário, com nota', () {
    final s = _screen('PickScreen');
    expect(s.code, contains('// A REVER: controller?._reader = _current;'));
    expect(s.code, contains('// A REVER: if (controller?._reader == _current) controller?._reader = null;'));
    // Fora dos comentários já não há nenhum `_reader`.
    final live = s.code.split('\n').where((l) => !l.trimLeft().startsWith('//'));
    expect(live.where((l) => l.contains('_reader')), isEmpty);
    expect(s.todos.join('\n'), contains('`_reader`, um membro privado de `PickController`'));
  });

  test('classe do projeto com o nome de uma do Flutter (Actions): o import do Flutter leva hide', () {
    // Sem os tipos resolvidos não se sabe que o nome choca: o import fica como estava.
    expect(_screen('ShadowScreen').code, contains("import 'package:flutter/material.dart';"));
    // Com eles (o banco e o IDE resolvem o ficheiro com o analisador do Dart):
    final resolved = importFlutterSource(
      _source,
      sourceImport: '../screens/erros_banco.dart',
      resolved: const ResolvedTypes({}, {}, {
        'Actions': {'package:flutter/material.dart'},
      }),
    );
    final shadow = resolved.screens.firstWhere((s) => s.className == 'ShadowScreen');
    expect(shadow.code, contains("import 'package:flutter/material.dart' hide Actions;"));
    expect(shadow.code, contains('const Actions()'));
    // Um ecrã que não usa o nome não precisa do hide.
    final fab = resolved.screens.firstWhere((s) => s.className == 'FabScreen');
    expect(fab.code, isNot(contains('hide Actions')));
  });

  test('getters e métodos do widget que o State usa por widget.x: vêm para o formulário', () {
    final s = _screen('GripScreen');
    expect(s.code, contains(r"Key get gripKey => Key('$title grip'); // era do widget"));
    expect(s.code, contains(r"String describe(int taps) => '$title: $taps'; // era do widget"));
    expect(s.code, isNot(contains('widget.')));
    // O createState não vem.
    expect(s.code, isNot(contains('createState')));
  });

  test('ficheiro em package:material_ui: os hosts levam o Material dessa biblioteca', () {
    String screen(String import) =>
        '''
import '$import';

class TilesScreen extends StatelessWidget {
  const TilesScreen({super.key, required this.names});
  final List<String> names;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [if (names.firstOrNull case final n?) ListTile(title: Text(n))]),
    );
  }
}
''';
    String builders(String import) =>
        importFlutterSource(screen(import)).screens.single.code
            .split('\n')
            .where((l) => l.contains('.builder = (context)'))
            .join('\n');
    // O Scaffold do original dava o Material; o formulário dá o do Flutter, que não serve aos
    // widgets do material_ui (são classes diferentes).
    final mui = builders('package:material_ui/material_ui.dart');
    expect(mui, isNotEmpty);
    expect(mui, contains('(context) => Material(type: MaterialType.transparency, child: '));
    // Com o Material do Flutter não é preciso: fica como estava.
    final flutter = builders('package:flutter/material.dart');
    expect(flutter, isNotEmpty);
    expect(flutter, isNot(contains('MaterialType.transparency')));
  });

  test('espaçador na ponta de uma linha: é um filho, não o Gap do painel', () {
    final s = _screen('HeaderScreen');
    Map<String, Object?>? find(List<dynamic> nodes, bool Function(dynamic) ok) {
      for (final n in nodes) {
        if (ok(n)) return n.props as Map<String, Object?>;
        final r = find(n.children as List<dynamic>, ok);
        if (r != null) return r;
      }
      return null;
    }

    // A linha dos títulos tem os cinco filhos e nenhum Gap.
    final row = find(s.form.children, (n) => (n.children as List).length == 5);
    expect(row, isNotNull, reason: 'o espaçador do fim tem de continuar a ser um filho');
    // E os títulos ficam encostados, como na Row original (sem Gap escrito valia o do painel, 8).
    expect(row!['Gap'], 0);
    // O espaçador entre a linha e o texto continua a ser o Gap da coluna.
    final column = find(s.form.children, (n) => n.props['Gap'] == 8);
    expect(column, isNotNull);
  });

  test('título da AppBar depois de um return antecipado: só se calcula quando o return não saiu', () {
    final s = _screen('TitleScreen');
    expect(s.code, contains('if (!(owner == null)) caption = owner!.toUpperCase();'));
  });

  test('Spacer numa linha: um painel vazio que ocupa o que sobra, não um host', () {
    final s = _screen('SpacerScreen');
    expect(s.code, isNot(contains('Spacer()')));
    final spacers = s.form.descendants.where((c) => c.name.startsWith('Spacer')).toList();
    expect(spacers, hasLength(1));
    expect(spacers.single.type, 'TPanel');
    expect(spacers.single.prop('Align'), 'alClient');
  });

  test('didChangeDependencies que enche campos late: o corpo vai para o formCreate', () {
    final s = _screen('SlideScreen');
    final create = s.code.substring(s.code.indexOf('void formCreate('));
    expect(create, contains('final ltr = Directionality.of(context) == TextDirection.ltr;'));
    expect(create, contains('shift = Offset(ltr ? distance : -distance, 0);'));
    expect(s.code, isNot(contains('// @override')));
    expect(s.code, isNot(contains('super.didChangeDependencies')));
    expect(s.todos.join('\n'), contains('O didChangeDependencies() passou para o formCreate'));
  });

  test('AspectRatio e AnimatedContainer com tamanho: ficam inteiros num host, com o filho lá dentro', () {
    final s = _screen('SquareScreen');
    expect(s.code, contains('(context) => AspectRatio('));
    expect(s.code, contains('(context) => AnimatedContainer('));
    expect(s.code, contains('width: side,'));
    // O botão continua a ser um componente.
    expect(s.form.descendants.where((c) => c.type == 'TButton'), hasLength(1));
  });

  test('sliver que fica num host: leva um CustomScrollView à volta, sem rolar', () {
    final s = _screen('SliverScreen');
    expect(
      s.code,
      contains(
        '(context) => CustomScrollView(shrinkWrap: true, primary: false, '
        'physics: const NeverScrollableScrollPhysics(), slivers: [SliverLayoutBuilder(',
      ),
    );
  });

  test('parâmetro do widget com valor por omissão: o campo do formulário começa com ele', () {
    final s = _screen('ChartScreen');
    expect(s.code, contains('double barHeight = 120; // era um parâmetro do widget (com este valor por omissão)'));
    expect(s.code, contains("String label = 'Vendas'; // era um parâmetro do widget (com este valor por omissão)"));
    expect(s.code, isNot(contains('late double barHeight')));
    // Sem valor por omissão continua a ser late: quem abre o formulário tem de o dar.
    expect(s.code, contains('late String? note; // era um parâmetro do widget: dá-lhe o valor antes de show()'));
  });

  test('lista que rola para o lado: um TScrollBox com Horizontal (desde a fase 2; antes num host)', () {
    final s = _screen('RibbonScreen');
    expect(s.code, isNot(contains('(context) => SingleChildScrollView(')));
    final box = s.form.descendants.where((c) => c.type == 'TScrollBox').single;
    expect(box.prop('Horizontal'), isTrue);
    // (a linha lá dentro fica com a largura do conteúdo: numa largura fixa transbordava)
    final row = box.children.single;
    printOnFailure('${row.type} ${row.props}');
    expect(row.type == 'TWidgetHost' ? row.prop('ContentWidth') : row.prop('Direction'), row.type == 'TWidgetHost' ? isTrue : 'fdRow');
  });

  test('Stack com filhos Positioned: fica inteiro num host, com a caixa que lhe dá o tamanho', () {
    final s = _screen('FloatScreen');
    final builders = s.code.split('\n').where((l) => l.contains('.builder = (context)')).toList();
    expect(builders, hasLength(1));
    expect(builders.single, contains('(context) => SizedBox('));
    expect(s.code, contains('child: Stack('));
  });

  test('Stack com Positioned atrás de um DefaultTextStyle: a caixa com o tamanho vai com ele', () {
    final s = _screen('SwatchScreen');
    final builders = s.code.split('\n').where((l) => l.contains('.builder = (context)')).toList();
    expect(builders, hasLength(1));
    expect(builders.single, contains('(context) => Container('));
    expect(s.code, contains('height: side,'));
  });

  test('GridView: fica inteira num host que enche o que sobra (não vira uma coluna)', () {
    final s = _screen('PaletteScreen');
    expect(s.code, contains('(context) => GridView.count('));
    final host = s.form.descendants.where((c) => c.type == 'TWidgetHost').single;
    expect(host.prop('Align'), 'alClient');
  });

  test('colunas estreitas e interruptores soltos numa linha: ficam da largura do conteúdo', () {
    final s = _screen('TogglesScreen');
    final panels = s.form.descendants.where((c) => c.type == 'TFlowPanel');
    expect(panels.where((c) => c.prop('Width') == 48), hasLength(4));
    for (final c in s.form.descendants.where((c) => c.type == 'TSwitch')) {
      expect(c.prop('Width'), 60, reason: c.name);
    }
    expect(s.form.descendants.where((c) => c.type == 'TCheckBox').single.prop('Width'), 40);
  });

  test('altura dada por quem está à volta: chega à moldura, à grelha e à coluna num Center', () {
    final s = _screen('RailScreen');
    // SizedBox(height: 300, child: moldura): o painel da moldura tem a altura e não AutoSize.
    final frame = s.form.descendants.firstWhere((c) => c.name.startsWith('Moldura'));
    expect(frame.prop('Height'), 300);
    expect(frame.prop('AutoSize'), false);
    expect(
      s.code,
      contains('if ((c is TFrame || c is TScrollBox) && (panel.align == TAlign.alClient || !panel.autoSize)) {'),
    );
    // ConstrainedBox com altura à volta de uma grelha: vai com ela para o host.
    expect(s.code, contains('(context) => ConstrainedBox('));
    expect(s.code, contains('constraints: const BoxConstraints(maxHeight: 150),'));

    // Center(child: Column(children: [Expanded(…)])): a coluna enche o Center.
    final shelf = _screen('ShelfScreen');
    final column = shelf.form.descendants.firstWhere((c) => c.name.startsWith('Column'));
    expect(column.prop('Align'), 'alClient');
  });

  test('NavigationDrawer: um TNavigationBar nbDrawer com os destinos (desde a fase 2; antes num host)', () {
    final s = _screen('DrawerScreen');
    expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), isEmpty);
    expect(s.code, isNot(contains('(context) => NavigationDrawer(')));
    final nav = s.form.descendants.where((c) => c.type == 'TNavigationBar').single;
    expect(nav.prop('Style'), 'nbDrawer');
    expect(nav.children.where((c) => c.type == 'TNavItem'), hasLength(2));
  });

  test('SliverFillRemaining sem filho: não vai para um host (não há nada para mostrar)', () {
    // (o BarsScreen, onde isto apareceu, tem a lista numa caixa com altura: agora vai inteira para
    // um host, ver o teste a seguir; aqui a lista é a página)
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: CustomScrollView(slivers: [SliverToBoxAdapter(child: Text('Barras')), SliverFillRemaining()]),
    );
  }
}
""").screens.single;
    expect(s.code, isNot(contains('SliverFillRemaining')));
    expect(s.form.descendants.where((c) => c.type == 'TPanel' && c.prop('Height') == 0), hasLength(1));
  });

  test('uma lista com SliverAppBar numa caixa com altura (não a página) vai inteira para um host', () {
    final s = _screen('BarsScreen');
    final host = s.form.descendants.where((c) => c.type == 'TWidgetHost').single;
    expect(host.prop('AutoSize'), true, reason: 'a altura é a da caixa (100), que vai no host');
    expect(s.code, contains('SizedBox('));
    expect(s.code, contains('SliverAppBar.medium('));
  });

  test('coluna centrada: fica com a largura do Center e os hosts com a do conteúdo', () {
    final s = _screen('GroupScreen');
    final center = s.form.descendants.firstWhere((c) => c.name.startsWith('Center'));
    expect(center.prop('AlignItems'), 'faStretch');
    final column = center.children.single;
    expect(column.prop('AlignItems'), 'faCenter');
    final host = s.form.descendants.where((c) => c.type == 'TWidgetHost').single;
    expect(host.prop('ContentWidth'), true);
  });

  test('widget numa variável do build: um host novo não a leva no código', () {
    final s = _screen('WeekScreen');
    // A lista horizontal usa `body`, que é convertida noutra saída do build: não vai para um host.
    expect(s.code, isNot(contains('Expanded(child: body)')));
    expect(s.code, isNot(contains('scrollDirection: Axis.horizontal')));
  });

  test('um host devolve sempre um Widget: uma lista calculada vai numa coluna', () {
    // (uma lista que o importador não sabe pôr como Lista: o map leva uma função pelo nome)
    const src = r"""
import 'package:flutter/material.dart';

class NamesScreen extends StatelessWidget {
  const NamesScreen({super.key, this.names = const ['Ana', 'Rui']});

  final List<String> names;

  Widget _tile(String name) => ListTile(title: Text(name));

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: ListView(children: names.map(_tile).toList()));
  }
}
""";
    final names = importFlutterSource(src).screens.single;
    expect(parseString(content: names.code, throwIfDiagnostics: false).errors, isEmpty);
    final builders = RegExp(r'\.builder = \(context\) => (.*);').allMatches(names.code).map((m) => m[1]!).toList();
    expect(builders, isNotEmpty);
    for (final b in builders.where((b) => b.contains('.toList()'))) {
      expect(b, startsWith('Column('), reason: b);
    }
    // (as que ele sabe converter já não vão para um host: ver o grupo das raízes de host)
    for (final name in ['TagsScreen', 'TilesScreen']) {
      expect(_screen(name).code, isNot(contains('.toList()')), reason: name);
    }
    // Um `Widget?` opcional (child: widget.legend) mostra-se como nada quando é null.
    expect(_screen('TagsScreen').code, contains('builder = (context) => legend ?? const SizedBox.shrink();'));
  });

  // As duas regressões do v15 de uma app real (tool/banco/padroes/lib/screens/chaves_listas.dart). O
  // que os formulários FAZEM com estas chaves está nos testes de comportamento da fixture
  // (test/comportamento/, que correm no portão); aqui fica o texto que o importador escreve.
  group('chave de uma lista: a coleção de origem MAIS o que os itens leem', () {
    final source = File('tool/banco/padroes/lib/screens/chaves_listas.dart').readAsStringSync();
    final result = importFlutterSource(source, sourceImport: '../screens/chaves_listas.dart');

    /// A chave com que o painel [panel] do ecrã [className] se enche (o 2.º argumento do _put).
    List<String> key(String className, String panel) {
      final s = result.screens.firstWhere((s) => s.className == className);
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      final m = RegExp('_put\\($panel, \\[(.*?)\\], \\(\\) =>').firstMatch(s.code);
      expect(m, isNotNull, reason: 'não há _put($panel, …) em ${s.form.name}');
      return m![1]!.split(', ');
    }

    test('o cartão lê a tradução e a língua no build() dele: entram na chave da lista', () {
      for (final panel in ['listaCurrent', 'listaPrevious']) {
        final k = key('BoardScreen', panel);
        // a coleção de origem (os argumentos do groupPosts; com os tipos resolvidos, como no
        // banco, a lista vai elemento a elemento: `for (final k in vm.posts) k`) …
        expect(k.first, anyOf('vm.posts', 'for (final k in vm.posts) k'), reason: panel);
        expect(k, contains('today'), reason: panel);
        // … e o que o _PostCard vai buscar ao contexto: a tradução (que o ecrã já tem em l10n)
        // e a língua (que o ecrã não guarda).
        expect(k, containsAll(['l10n', 'context.uiLang']), reason: panel);
      }
    });

    test('coleção que vem de um método de um objeto: a chave são os elementos, não os argumentos', () {
      final k = key('SeriesScreen', 'listaSections');
      // `c.sectionsFor(lang, …)`: os dados estão no controller, que é sempre o mesmo objeto.
      expect(k.first, 'for (final section in sections) section');
      expect(k, containsAll(['l10n', 'lang']));
      // o dia que as linhas dos estudos recebem (`todayIso: context.clockToday()`)
      expect(k, contains('context.clockToday()'));
    });

    test('cartão fora de uma lista: os argumentos e a tradução que ele lê', () {
      expect(key('SeriesScreen', 'cartaoLegend'), ['sections.length', 'l10n']);
    });
  });

  // tool/banco/padroes/lib/screens/abrir_com_dados.dart: formulários que só deixaram de abrir
  // quando o teste de abertura do portão passou a dar-lhes dados (os originais abrem).
  group('abrir com dados: o que transbordava', () {
    final source = File('tool/banco/padroes/lib/screens/abrir_com_dados.dart').readAsStringSync();
    final result = importFlutterSource(source, sourceImport: '../screens/abrir_com_dados.dart');
    ImportedScreen screen(String className) {
      final s = result.screens.firstWhere((s) => s.className == className);
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    test('botão flutuante condicional: o painel de estados tem a altura de um FAB', () {
      final fab = screen('FabStateScreen').form.children.last;
      expect(fab.type, 'TFlowPanel');
      // (com os 25 de omissão o botão de 40 transbordava 15 px)
      expect(fab.prop('Height'), 56);
      expect(fab.prop('AlignItems'), 'faEnd');
      expect(fab.prop('Anchors'), ['akRight', 'akBottom']);
    });

    test('FittedBox à volta de uma caixa de 902 px: painel com ScaleContent (o conteúdo é reduzido à escala)', () {
      final s = screen('ScaledPreviewScreen');
      // (m4-importador-1-1-48, DECISÃO b do Líder: antes ficava inteiro num host, porque sem a escala os
      // 902 px não cabiam e num host estruturado ficava sem largura; o TFlowPanel com ScaleContent
      // reduz o conteúdo como o FittedBox. O portão abre-o com dados: «abrir com dados».)
      expect(s.code, isNot(contains('=> FittedBox(')));
      expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), isEmpty);
      final scaled = s.form.descendants.where((c) => c.props['ScaleContent'] != null).toList();
      expect(scaled, hasLength(1));
      expect(scaled.single.type, 'TFlowPanel');
      // (o FittedBox é a raiz do build de um ecrã: a página dá-lhe as duas medidas e ele escala com o fit
      // do original; o painel de fora enche a página e a caixa com a cor fica lá dentro, na medida do desenho)
      expect(scaled.single.prop('ScaleContent'), 'csFitWidth');
      expect(scaled.single.prop('Width'), 902);
      expect(scaled.single.props['Align'], 'alClient');
      expect(scaled.single.props['Color'], isNull);
      expect(s.form.descendants.where((c) => c.prop('Caption') == 'Primary'), hasLength(1));
    });

    test('ramo null de um ternário numa linha: o host não ocupa largura', () {
      final s = screen('TableRowScreen');
      final empty = s.form.descendants.where((c) => c.type == 'TWidgetHost').toList();
      expect(empty, hasLength(1));
      expect(empty.single.prop('ContentWidth'), true);
      expect(s.code, contains('builder = (context) => const SizedBox.shrink();'));
    });
  });

  // tool/banco/padroes/lib/screens/construtores.dart: o ListenableBuilder convertido no sítio (o
  // formulário ouve o Listenable) e os casos que ficam num TWidgetHost. O comportamento está em
  // tool/banco/padroes/test/comportamento/construtores_test.dart (corre no portão).
  group('ListenableBuilder', () {
    final source = File('tool/banco/padroes/lib/screens/construtores.dart').readAsStringSync();
    final result = importFlutterSource(source, sourceImport: '../screens/construtores.dart');
    ImportedScreen screen(String className) {
      final s = result.screens.firstWhere((s) => s.className == className);
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    Iterable<String> hosts(ImportedScreen s) =>
        s.form.descendants.where((c) => c.type == 'TWidgetHost').map((c) => c.name);

    test('o formulário ouve o Listenable (liga-se no _updateTexts) e larga-o no OnClose', () {
      final s = screen('TripsScreen');
      expect(hosts(s), isEmpty);
      // um campo, um contador de avisos e um método por Listenable ouvido
      expect(s.code, contains('Listenable? _listenable;'));
      expect(s.code, contains('_listenable = _listenTo(_listenable, _vm.load, _listenableChanged);'));
      expect(s.code, contains('Listenable _listenTo(Listenable? old, Listenable now, VoidCallback changed)'));
      expect(s.code, contains('_listenable?.removeListener(_listenableChanged);'));
      expect(s.code, contains('_listenableVersion++;'));
      expect(s.form.events['OnClose'], 'formClose');
      // o `child` (outro ListenableBuilder, que ouve o modelo) entra no ramo que o devolvia
      expect(s.code, contains('_listenable2 = _listenTo(_listenable2, _vm, _listenable2Changed);'));
      expect(s.code, contains('_listenable2?.removeListener(_listenable2Changed);'));
      expect(s.code, isNot(contains('child!')));
    });

    test('os returns antecipados do builder viram ramos de estado', () {
      final s = screen('TripsScreen');
      final states = s.form.descendants.firstWhere((c) => c.name.startsWith('Estados'));
      expect(states.children, hasLength(2));
      expect(s.code, contains('(_vm.load.completed) ? 0 : 1;'));
      // três ramos: dois returns antecipados e o último
      final b = screen('BookingScreen');
      expect(b.form.descendants.firstWhere((c) => c.name.startsWith('Estados')).children, hasLength(3));
      expect(b.code, contains('_listenTo(_listenable, Listenable.merge([_vm.save, _vm.load]), _listenableChanged);'));
    });

    test('builder de uma expressão: o que mudava com o modelo fica no _updateTexts', () {
      final s = screen('ShareScreen');
      expect(hosts(s), isEmpty);
      expect(s.form.descendants.where((c) => c.type == 'TButton'), hasLength(2));
      expect(s.code, contains('.enabled = _vm.selected != null;'));
      expect(s.code, contains("_vm.selected == null ? 'Escolhe uma viagem' : 'Partilhar \${_vm.selected}'"));
    });

    test('variável do builder: um campo, calculado antes de se escolher o ramo', () {
      final s = screen('SelectedScreen');
      expect(hosts(s), isEmpty);
      expect(s.code, contains('trip; // era uma variável do builder do ListenableBuilder'));
      final assign = s.code.indexOf('trip = _vm.selected;'), state = s.code.indexOf('final estadoTrip =');
      expect(assign, greaterThan(0));
      expect(state, greaterThan(assign));
      // depois do `if (trip == null) return …;` o Dart promovia-a; num campo leva o `!`
      expect(s.code, contains('trip!.length'));
    });

    test('child usado dentro de outro widget: fica num host, com o motivo', () {
      final s = screen('FadedScreen');
      expect(hosts(s), hasLength(1));
      expect(s.code, isNot(contains('addListener')));
      expect(s.todos.join('\n'), contains('usa o `child` dentro de outro widget'));
    });

    test('listenable que é uma variável do build(): liga-se depois de ela ser calculada', () {
      final s = screen('LocalListenableScreen');
      expect(hosts(s), isEmpty);
      // (no OnCreate a variável ainda não existe: o _prepareBuild corre no início do _updateTexts)
      expect(s.code, contains('_listenable = _listenTo(_listenable, command, _listenableChanged);'));
      expect(s.code.indexOf('_prepareBuild();'), lessThan(s.code.indexOf('_listenTo(_listenable, command')));
    });

    test('um widget do ficheiro dentro do builder: o cartão leva a contagem dos avisos na chave', () {
      final s = screen('SummaryScreen');
      expect(hosts(s), isEmpty);
      // o modelo é sempre o mesmo objeto: só com ele na chave o cartão nunca se refazia
      expect(s.code, contains('[_vm, _listenableVersion]'));
    });

    test('num item de uma lista (um cartão): fica como estava, não há OnClose onde o largar', () {
      const src = '''
import 'package:flutter/material.dart';

class CommandsScreen extends StatelessWidget {
  const CommandsScreen({super.key, required this.commands});
  final List<ValueNotifier<bool>> commands;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: [
          for (final c in commands)
            ListenableBuilder(listenable: c, builder: (context, _) => Text(c.value ? 'ligado' : 'desligado')),
        ],
      ),
    );
  }
}
''';
      final s = importFlutterSource(src).screens.single;
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      expect(s.code, contains('ListenableBuilder('));
      expect(s.code, isNot(contains('addListener')));
    });
  });

  // Os FutureBuilder que ficavam inteiros num host (tool/banco/padroes/lib/screens/
  // construtores_future.dart; o comportamento prova-se no portão, com os testes de
  // test/comportamento/construtores_future_test.dart da fixture).
  group('FutureBuilder: o Future trocado, o ramo com variáveis, o snapshot inteiro', () {
    final source = File('tool/banco/padroes/lib/screens/construtores_future.dart').readAsStringSync();
    final result = importFlutterSource(source, sourceImport: '../screens/construtores_future.dart');
    ImportedScreen screen(String className) {
      final s = result.screens.firstWhere((s) => s.className == className);
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    Iterable<String> hosts(ImportedScreen s) =>
        s.form.descendants.where((c) => c.type == 'TWidgetHost').map((c) => c.name);

    test('o Future é um campo do ecrã: o _updateTexts recomeça o _fbLoad() quando o trocam', () {
      final s = screen('VersePageScreen');
      expect(hosts(s), isEmpty);
      expect(s.code, contains('Object? _fbFuture;'));
      expect(s.code, contains('if (!identical(_fbFuture, _future)) _fbLoad();'));
      // o resultado de um Future que entretanto foi trocado deita-se fora
      expect(s.code, contains('if (!identical(_fbFuture, asked)) return;'));
      // o "tentar de novo" fica como no original: troca o Future e refaz os textos
      expect(s.code, contains('_future = _load();\n    _updateTexts();'));
      // (como no FutureBuilder, o erro só sai quando o Future seguinte acaba)
      expect(s.code, isNot(contains('_fbError = null;\n    _updateTexts();')));
    });

    test('variável dentro do ramo do erro: um campo, dado só com as condições desse ramo', () {
      final s = screen('VersePageScreen');
      // Object?, como o snap.error; num campo o `is` já não promove, por isso leva o `as`
      expect(s.code, contains('Object? err; // era uma variável do builder do FutureBuilder'));
      expect(s.code, contains('if (!_fbLoading && _fbError != null) {\n      err = _fbError'));
      expect(s.code, contains('if (!_fbLoading && _fbError == null) {\n      v = _fbData!;'));
      expect(
        s.code,
        contains("_describe(err is VerseException ? (err as VerseException) : VerseException('Erro: \$err'));"),
      );
    });

    test('o snapshot passado inteiro a um método: refaz-se do que o _fbLoad() guardou', () {
      final s = screen('VersePanelScreen');
      expect(s.code, contains('AsyncSnapshot<String> get _fbSnapshot {'));
      // o método tem returns antecipados (não dá um cartão): fica num host, mas só ele
      expect(hosts(s), hasLength(1));
      expect(s.code, contains('(context) => _buildContent(context, _fbSnapshot);'));
      // a declaração do parâmetro do método fica como estava
      expect(s.code, contains('Widget _buildContent(BuildContext context, AsyncSnapshot<String> snap) {'));
      // as variáveis do builder antes do return: dadas no _updateTexts, sem condições
      expect(s.code, contains('    v = _fbData;\n'));
      expect(s.code, contains("caption = size == null ? reference : '\$reference · \$size';"));
      // e o host redesenha-se com o estado novo
      expect(s.code, contains('host1.refresh();'));
    });

    test('Future que pode ser null e cadeia if / else if: ConnectionState.none é "sem Future"', () {
      final s = screen('PictureScreen');
      expect(hosts(s), isEmpty);
      expect(s.code, contains('bool _fbLoading = false;'), reason: 'sem Future não está a carregar');
      expect(s.code, contains('_fbLoading = asked != null;'));
      expect(s.code, contains('if (asked == null) return;'));
      expect(
        s.code,
        contains(
          'final estadoDados = (_fbFuture == null)\n        ? 0\n        : (_fbError != null)\n        ? 1\n'
          '        : ((_fbFuture != null && !_fbLoading))\n        ? 2\n        : 3;',
        ),
      );
      expect(s.code, contains('caption = (_fbError as VerseException).message;'));
    });

    test('future: uma chamada (um Future novo a cada build): carrega uma vez, no OnCreate, como antes', () {
      const src = '''
import 'package:flutter/material.dart';

class NewsScreen extends StatelessWidget {
  const NewsScreen({super.key});

  Future<String> _load() async => 'novas';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<String>(
        future: _load(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.done) return Text(snap.data ?? '');
          return const Text('A carregar');
        },
      ),
    );
  }
}
''';
      final s = importFlutterSource(src).screens.single;
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      expect(s.hosted, 0);
      expect(s.code, contains('_fbData = await (_load());'));
      expect(s.code, contains('_fbLoad(); // carrega os dados'));
      expect(s.code, isNot(contains('_fbFuture')));
      // == ConnectionState.done (antes ficava num host)
      expect(s.code, contains('(!_fbLoading)'));
    });
  });

  // O AnimatedBuilder é o nome antigo do ListenableBuilder: converte-se como ele quando ouve um
  // notifier, e fica num host quando ouve uma animação (ou quando não se sabe o que ouve).
  group('AnimatedBuilder', () {
    final source = File('tool/banco/padroes/lib/screens/construtores_animated.dart').readAsStringSync();
    final result = importFlutterSource(source, sourceImport: '../screens/construtores_animated.dart');
    ImportedScreen screen(String className) {
      final s = result.screens.firstWhere((s) => s.className == className);
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    test('a ouvir um ValueNotifier: o formulário ouve-o, como num ListenableBuilder', () {
      final s = screen('SendScreen');
      expect(s.hosted, 0);
      expect(s.code, contains('_listenable = _listenTo(_listenable, _loading, _listenableChanged);'));
      expect(s.code, contains('_listenable?.removeListener(_listenableChanged);'));
      expect(s.code, contains('final estadoValue = (_loading.value) ? 0 : 1;'));
      expect(s.todos.join('\n'), contains('O `AnimatedBuilder` de `_loading` foi convertido'));
    });

    test('a raiz do build() com uma variável do builder', () {
      final s = screen('MessagesScreen');
      expect(s.hosted, 0);
      expect(s.code, contains('// era uma variável do builder do AnimatedBuilder'));
      expect(s.code, contains('reversed = _messages.value.reversed.toList();'));
    });

    test('Listenable.merge de notifiers: converte-se', () {
      final s = screen('StyleScreen');
      expect(s.hosted, 0);
      expect(s.code, contains('_listenTo(_listenable, Listenable.merge([_size, _bold]), _listenableChanged);'));
    });

    test('uma animação a sério (AnimationController): fica num host, com o motivo', () {
      final s = screen('PulseScreen');
      expect(s.hosted, 1);
      expect(s.code, isNot(contains('addListener')));
      expect(s.todos.join('\n'), contains('o animation é uma animação, que avisa a cada quadro'));
    });

    test('não se sabe o que ouve (ou o merge tem uma animação): fica num host', () {
      const src = '''
import 'package:flutter/material.dart';

class GlowScreen extends StatelessWidget {
  const GlowScreen({super.key, required this.pulse, required this.fade, required this.flag});
  final dynamic pulse;
  final Animation<double> fade;
  final ValueNotifier<bool> flag;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          AnimatedBuilder(animation: pulse, builder: (context, _) => const Text('um')),
          AnimatedBuilder(animation: Listenable.merge([flag, fade]), builder: (context, _) => const Text('dois')),
          ListenableBuilder(listenable: Listenable.merge([flag, fade]), builder: (context, _) => const Text('tres')),
        ],
      ),
    );
  }
}
''';
      final s = importFlutterSource(src).screens.single;
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      expect(s.hosted, 3);
      expect(s.code, isNot(contains('_listenTo')));
      final notes = s.todos.join('\n');
      expect(notes, contains('não se sabe se o animation é uma animação'));
      expect(notes, contains('o animation é uma animação, que avisa a cada quadro'));
      expect(notes, contains('o listenable é uma animação, que avisa a cada quadro'));
    });
  });

  test('Text.rich (um TextSpan com vários estilos): fica num host, não num TLabel', () {
    const src = r'''
import 'package:flutter/material.dart';

class PriceScreen extends StatelessWidget {
  const PriceScreen({super.key, required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Text('Preço'),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
                TextSpan(text: value),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
''';
    final s = importFlutterSource(src).screens.single;
    expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
    // (dava `label.caption = TextSpan(…)`, que não compila: o Caption é um texto só)
    expect(s.code, isNot(contains('caption = TextSpan')));
    expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), hasLength(1));
    expect(s.code, contains('(context) => Text.rich('));
  });

  test('CupertinoListSection numa coluna que não estica: um TFlowPanel com largura, não um TScrollBox', () {
    const src = '''
import 'package:flutter/cupertino.dart';
import 'task_line.dart';

class EventScreen extends StatelessWidget {
  const EventScreen({super.key, required this.tasks});
  final List<String> tasks;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Jantar'),
          CupertinoListSection(
            margin: EdgeInsets.zero,
            header: const Text('Tarefas'),
            children: [for (final t in tasks) TaskLine(text: t)],
          ),
        ],
      ),
    );
  }
}
''';
    final s = importFlutterSource(src).screens.single;
    expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
    // (o nome tem "List" e virava um TScrollBox sem Width nem Height: numa coluna que não estica
    // ficava com 75×25 e a linha lá dentro, com 43 px, transbordava. A secção não rola.)
    expect(s.form.descendants.where((c) => c.type == 'TScrollBox'), isEmpty);
    final lista = s.form.descendants.firstWhere((c) => c.name.startsWith('Lista'));
    final section = s.form.descendants.firstWhere((c) => c.children.contains(lista));
    expect(section.type, 'TFlowPanel');
    expect(section.props['Width'], 360);
    // (o cabeçalho numa caixa com as margens do Cupertino: 22 em cima, 20 dos lados, 6 em baixo)
    final header = section.children.first;
    expect(header.props['PaddingTop'], 22);
    expect(header.children.single.props['Caption'], 'Tarefas');
    expect(header.children.single.props['Font.Size'], 13);
    expect(section.props['Gap'], 0);
  });

  group('achados da Tenda no ecrã da Música', () {
    final source = File('tool/banco/padroes/lib/screens/musica_tenda.dart').readAsStringSync();
    final result = importFlutterSource(
      source,
      sourceImport: '../screens/musica_tenda.dart',
      // (o que o IDE e o portão dão ao importador: as larguras máximas dos widgets do projeto)
      maxWidths: maxWidthIndex('tool/banco/padroes'),
    );
    ImportedScreen screen(String className) {
      final s = result.screens.firstWhere((s) => s.className == className);
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    test('variável local de um cartão testada por um if: `!` só dentro de closures', () {
      final code = screen('PlayingLinksScreen').code;
      // (fora de uma closure o Dart promove a local: `links[playing!]` era um aviso)
      final put = code.split('\n').firstWhere((l) => l.contains('_put(') && l.contains('links[playing'));
      // (a closure é `() => […]`, ou `() { final f = …; return [f]; }` numa moldura que se refresca: 1-1-49)
      final key = put.substring(0, put.indexOf('() '));
      final closure = put.substring(put.indexOf('() '));
      expect(key, contains('links[playing]'));
      expect(key, isNot(contains('playing!')));
      // (na closure faz falta: a variável é atribuída no ciclo e o Dart não a promove lá dentro)
      expect(closure, contains('links[playing!]'));
    });

    test('o título de uma AppBar que não é a raiz: numa barra com 16 de margem', () {
      final form = screen('WideTitleScreen').form;
      final title = form.descendants.firstWhere((c) => c.props['Caption'] == 'Música');
      final bar = form.descendants.firstWhere((c) => c.children.contains(title));
      // (encostado ao lado do ecrã, o título começava em x=0; na AppBar começa em x=16)
      expect(bar.type, 'TFlowPanel');
      expect(bar.props['Padding'], 16);
    });

    test('Align + ConstrainedBox(maxWidth): um TFlowPanel com MaxContentWidth', () {
      final form = screen('CenteredBoxScreen').form;
      final boxes = form.descendants.where((c) => c.props['MaxContentWidth'] != null).toList();
      expect(boxes, hasLength(2));
      // (a) escrito no ecrã, com Padding(16) à volta: a margem conta dentro da largura máxima
      expect(boxes[0].props['MaxContentWidth'], 560 + 2 * 16);
      expect(boxes[0].props['Padding'], 16);
      // (b) dentro de um widget da app, que está noutro ficheiro: a largura vem do índice
      expect(boxes[1].props['MaxContentWidth'], 560);
    });

    test('o índice das larguras máximas lê os dois padrões nos widgets do projeto', () {
      final index = maxWidthIndex('tool/banco/padroes');
      // ConstrainedBox(constraints: BoxConstraints(maxWidth: 560))
      expect(index['CenteredBar'], 560);
      // LayoutBuilder com a margem (largura - maxWidth) / 2; o maxWidth é um campo do widget
      // com valor por omissão no construtor, que é uma constante do pacote
      expect(index['CenteredList'], 720);
    });

    test('um widget da app que centra por LayoutBuilder: TScrollBox com MaxContentWidth', () {
      final form = screen('ReadingListScreen').form;
      final scroll = form.descendants.firstWhere((c) => c.type == 'TScrollBox');
      expect(scroll.props['MaxContentWidth'], 720);
      expect(scroll.props['Padding'], 16);
    });
  });

  // A barra das abas (o que o formulário FAZ a 1280 px está em test/comportamento/
  // musica_tenda_test.dart, casos 2 e 5).
  group('barra das abas: TabsFill e TabBarMaxWidth do TPageControl', () {
    final source = File('tool/banco/padroes/lib/screens/musica_tenda.dart').readAsStringSync();
    final result = importFlutterSource(
      source,
      sourceImport: '../screens/musica_tenda.dart',
      maxWidths: maxWidthIndex('tool/banco/padroes'),
    );
    tabs(String className) => result.screens
        .firstWhere((s) => s.className == className)
        .form
        .descendants
        .firstWhere((c) => c.type == 'TPageControl');

    inline(String bar, {Map<String, double> maxWidths = const {}}) => importFlutterSource("""
import 'package:flutter/material.dart';

class TabsScreen extends StatelessWidget {
  const TabsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(title: const Text('Abas'), bottom: $bar),
        body: const TabBarView(children: [Text('um'), Text('dois')]),
      ),
    );
  }
}
""", maxWidths: maxWidths).screens.single.form.descendants.firstWhere((c) => c.type == 'TPageControl');

    test('a TabBar do Flutter reparte a largura pelas abas: TabsFill', () {
      final pc = tabs('WideTitleScreen');
      expect(pc.prop('TabsFill'), true);
      // (ocupa a largura toda: sem largura máxima)
      expect(pc.props.containsKey('TabBarMaxWidth'), isFalse);
    });

    test('uma TabBar que desliza (isScrollable) fica como estava: abas com a largura do texto', () {
      final pc = inline("const TabBar(isScrollable: true, tabs: [Tab(text: 'Um'), Tab(text: 'Dois')])");
      expect(pc.props.containsKey('TabsFill'), isFalse);
      expect(pc.props.containsKey('TabBarMaxWidth'), isFalse);
      // (e `isScrollable: false` é a TabBar normal)
      final fixed = inline("const TabBar(isScrollable: false, tabs: [Tab(text: 'Um'), Tab(text: 'Dois')])");
      expect(fixed.prop('TabsFill'), true);
    });

    test('a barra de um widget da app que a centra: TabBarMaxWidth com a largura das abas', () {
      // (560 da caixa menos 4 de cada lado da faixa de fundo: as abas ficam com 552)
      expect(maxWidthIndex('tool/banco/padroes')['CenteredTabs'], 552);
      final pc = tabs('CenteredTabsScreen');
      expect(pc.prop('TabsFill'), true);
      expect(pc.prop('TabBarMaxWidth'), 552);
    });

    test('um widget da app com abas e sem largura máxima conhecida: só o TabsFill', () {
      final pc = inline("const AppTabs(tabs: [Tab(text: 'Um'), Tab(text: 'Dois')])");
      expect(pc.prop('TabsFill'), true);
      expect(pc.props.containsKey('TabBarMaxWidth'), isFalse);
      final known = inline(
        "const AppTabs(tabs: [Tab(text: 'Um'), Tab(text: 'Dois')])",
        maxWidths: const {'AppTabs': 480},
      );
      expect(known.prop('TabBarMaxWidth'), 480);
    });
  });

  group('larguras da Tenda a 1280 px (achados A, B e C): os 360 de omissão', () {
    final source = File('tool/banco/padroes/lib/screens/larguras_tenda.dart').readAsStringSync();
    final result = importFlutterSource(
      source,
      sourceImport: '../screens/larguras_tenda.dart',
      maxWidths: maxWidthIndex('tool/banco/padroes'),
    );
    ImportedScreen screen(String className) {
      final s = result.screens.firstWhere((s) => s.className == className);
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    ImportedScreen inline(String body) {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: $body);
  }
}
""").screens.single;
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    test('A: uma coluna só de campos de texto estica-os, alinhe como alinhar', () {
      // (no Flutter um campo de texto enche a coluna; com os 360 de omissão numa coluna ao
      // centro, os campos do login ficavam com 360 em vez dos 480 da coluna)
      final s = screen('LoginFieldsScreen');
      final column = s.form.descendants.firstWhere((c) => c.children.any((k) => k.name == 'EditEmail'));
      expect(column.prop('AlignItems'), 'faStretch');
      // Com um filho que não enche (um botão ao centro), a coluna alinha como alinhava.
      final mixed = inline(
        'Column(children: [const TextField(), ElevatedButton(onPressed: () {}, child: const Text("Ok"))])',
      );
      final mixedColumn = mixed.form.descendants.firstWhere((c) => c.children.any((k) => k.type == 'TEdit'));
      expect(mixedColumn.prop('AlignItems'), 'faCenter');
      // E com `crossAxisAlignment: start` também os estica (os campos enchem na mesma).
      final start = inline(
        'Column(crossAxisAlignment: CrossAxisAlignment.start, '
        'children: [const TextField(), const SizedBox(height: 4), const TextField(maxLines: 3)])',
      );
      final startColumn = start.form.descendants.firstWhere((c) => c.children.any((k) => k.type == 'TEdit'));
      expect(startColumn.prop('AlignItems'), 'faStretch');
    });

    test('B: o widget da app no trailing e no leading de um ListTile fica com a largura dele', () {
      final code = screen('WideSectionsScreen').code;
      // (dois hosts no cartão de cada linha: a pílula por baixo do título e a da direita)
      final hosts = RegExp(r'final hostStatePill\d* = TWidgetHost\(\)[^;]*;').allMatches(code).toList();
      expect(hosts, hasLength(2));
      for (final h in hosts) {
        expect(h[0], contains('contentWidth = true'));
      }
      final lead = inline('ListView(children: [ListTile(leading: StatusPill(), title: Text("a"))])');
      expect(lead.form.descendants.firstWhere((c) => c.type == 'TWidgetHost').prop('ContentWidth'), true);
    });

    test('B: Align(centerLeft) encosta o filho à esquerda (não o centra)', () {
      final code = screen('WideSectionsScreen').code;
      expect(code, matches(RegExp(r'final center\d* = TFlowPanel\(\)[^;]*alignItems = TFlowAlign\.faStart;')));
      for (final (alignment, expected) in [
        ('Alignment.centerLeft', 'faStart'),
        ('Alignment.topLeft', 'faStart'),
        ('AlignmentDirectional.centerStart', 'faStart'),
        ('Alignment.centerRight', 'faEnd'),
        ('Alignment.bottomRight', 'faEnd'),
        ('AlignmentDirectional.centerEnd', 'faEnd'),
        ('Alignment.center', 'faCenter'),
        ('Alignment.topCenter', 'faCenter'),
      ]) {
        final s = inline('Align(alignment: $alignment, child: const Text("x"))');
        final panel = s.form.descendants.firstWhere((c) => c.children.any((k) => k.type == 'TLabel'));
        expect(panel.prop('AlignItems'), expected, reason: alignment);
      }
      // Sem alignment (e o Center) ficam ao centro, como estavam.
      final plain = inline('Align(child: const Text("x"))');
      expect(
        plain.form.descendants.firstWhere((c) => c.children.any((k) => k.type == 'TLabel')).prop('AlignItems'),
        'faCenter',
      );
    });

    test('C: o widget da app dentro de um Center fica com o tamanho dele', () {
      // (preso aos 360 do Width, um logótipo de 150 crescia para 360)
      final s = screen('CenteredLogoScreen');
      final host = s.form.descendants.firstWhere((c) => c.type == 'TWidgetHost');
      expect(host.prop('ContentWidth'), true);
      // O mesmo num Align.
      final aligned = inline('Align(alignment: Alignment.centerRight, child: StatusPill())');
      expect(aligned.form.descendants.firstWhere((c) => c.type == 'TWidgetHost').prop('ContentWidth'), true);
    });
  });

  group('SegmentedButton do Material 3 → TSegmentedButton', () {
    final source = File('tool/banco/padroes/lib/screens/segmentos.dart').readAsStringSync();
    final result = importFlutterSource(source, sourceImport: '../screens/segmentos.dart');
    ImportedScreen screen(String className) {
      final s = result.screens.firstWhere((s) => s.className == className);
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    ImportedScreen inline(String body, {String fields = ''}) {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  int _n = 0;
  $fields

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: ListView(children: [$body]));
  }
}
""").screens.single;
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    CompModel segmented(ImportedScreen s) => s.form.descendants.singleWhere((c) => c.type == 'TSegmentedButton');
    // (o nome do campo do componente no código: `Segmented` → `segmented`)
    String field(CompModel c) => c.name[0].toLowerCase() + c.name.substring(1);
    Iterable<CompModel> hosts(ImportedScreen s) => s.form.descendants.where((c) => c.type == 'TWidgetHost');

    test('opções fixas e um enum: os textos, os ícones e o valor escolhido', () {
      final s = screen('PeriodScreen');
      final c = segmented(s), f = field(c);
      expect(hosts(s), isEmpty);
      expect(c.prop('Items'), ['Mês', 'Trimestre', 'Ano', 'Datas']);
      expect(c.prop('Icons'), ['', '', '', 'date_range']);
      expect(c.prop('ShowSelectedIcon'), false);
      expect(c.prop('MultiSelect'), false);
      const values = '[Period.month, Period.quarter, Period.year, Period.custom]';
      // O estado manda no que o botão mostra escolhido…
      expect(s.code, contains('$f.itemIndex = $values.indexOf(_period);'));
      // …e no handler o Set do original (`v.first`) é o valor do segmento escolhido.
      expect(s.code, contains('_period = $values[$f.itemIndex];'));
      expect(s.code, contains('if ($values[$f.itemIndex] == Period.custom)'));
      expect(s.code, isNot(contains('v.first')));
    });

    test('um bool em dois segmentos; `cond ? null : handler` desliga o botão', () {
      final s = screen('DayWeekScreen');
      final c = segmented(s), f = field(c);
      expect(c.prop('Items'), ['Dia', 'Semana']);
      expect(c.prop('Icons'), isEmpty);
      expect(c.prop('ShowSelectedIcon'), true);
      expect(s.code, contains('$f.itemIndex = [false, true].indexOf(_week);'));
      expect(s.code, contains('_week = [false, true][$f.itemIndex];'));
      expect(s.code, contains('$f.enabled = !(_locked);'));
    });

    test('as opções vêm de uma lista: os textos e os valores são calculados', () {
      final s = screen('AreaScreen');
      final c = segmented(s), f = field(c);
      expect(hosts(s), isEmpty);
      expect(c.prop('Items'), isEmpty);
      expect(s.code, contains('$f.items.assign([for (final a in _areas) a.\$2]);'));
      expect(s.code, contains('$f.itemIndex = [for (final a in _areas) a.\$1].indexOf(_areaId);'));
      expect(s.code, contains('_areaId = [for (final a in _areas) a.\$1][$f.itemIndex];'));
      // (os textos têm de estar postos antes de se escolher a opção)
      expect(s.code.indexOf('$f.items.assign('), lessThan(s.code.indexOf('$f.itemIndex = ')));
    });

    test('várias escolhas: o Set do estado vai e vem pelos índices', () {
      final s = screen('SizesScreen');
      final c = segmented(s), f = field(c);
      expect(c.prop('Items'), ['S', 'M', 'L']);
      expect(c.prop('MultiSelect'), true);
      const values = "['S', 'M', 'L']";
      expect(
        s.code,
        contains('$f.selectedIndexes = {for (final (i, v) in $values.indexed) if (_sizes.contains(v)) i};'),
      );
      expect(s.code, contains('_sizes = {for (final i in $f.selectedIndexes) $values[i]};'));
    });

    test('uma escolha que pode ficar vazia continua em código copiado, com a razão', () {
      final s = screen('OptionalScreen');
      expect(s.form.descendants.where((c) => c.type == 'TSegmentedButton'), isEmpty);
      expect(hosts(s), hasLength(1));
      expect(s.todos.join('\n'), contains('emptySelectionAllowed'));
    });

    test('o que o TSegmentedButton não mostra fica em código copiado', () {
      const one = "selected: {_n}, onSelectionChanged: (s) => setState(() => _n = s.first)";
      // Um ícone com cor (uma bolinha da cor da área): o TSegmentedButton só leva o ícone.
      final coloured = inline(
        'SegmentedButton<int>(segments: const [ButtonSegment(value: 0, label: Text("A"), '
        'icon: Icon(Icons.circle, color: Colors.red)), ButtonSegment(value: 1, label: Text("B"))], $one)',
      );
      expect(coloured.form.descendants.where((c) => c.type == 'TSegmentedButton'), isEmpty);
      expect(hosts(coloured), hasLength(1));
      // Um segmento só com ícone (sem texto).
      final bare = inline(
        'SegmentedButton<int>(segments: const [ButtonSegment(value: 0, icon: Icon(Icons.list)), '
        'ButtonSegment(value: 1, icon: Icon(Icons.grid_view))], $one)',
      );
      expect(bare.form.descendants.where((c) => c.type == 'TSegmentedButton'), isEmpty);
      // Um segmento desligado.
      final off = inline(
        'SegmentedButton<int>(segments: const [ButtonSegment(value: 0, label: Text("A")), '
        'ButtonSegment(value: 1, label: Text("B"), enabled: false)], $one)',
      );
      expect(off.form.descendants.where((c) => c.type == 'TSegmentedButton'), isEmpty);
      // As opções numa variável: não se sabe quais são.
      final variable = inline(
        'SegmentedButton<int>(segments: _segments, $one)',
        fields: 'final _segments = const [ButtonSegment(value: 0, label: Text("A"))];',
      );
      expect(variable.form.descendants.where((c) => c.type == 'TSegmentedButton'), isEmpty);
    });

    test('textos calculados com opções fixas, e o `style:` fica de fora com um aviso', () {
      final s = inline(
        'SegmentedButton<int>(segments: [ButtonSegment(value: 10, label: Text("n \$_n")), '
        'ButtonSegment(value: 20, label: const Text("B"))], selected: {_n}, '
        'style: const ButtonStyle(visualDensity: VisualDensity.compact), '
        'onSelectionChanged: (s) => setState(() => _n = s.first))',
      );
      final c = segmented(s), f = field(c);
      expect(s.code, contains('$f.items.assign(["n \$_n", "B"]);'));
      expect(s.code, contains('$f.itemIndex = [10, 20].indexOf(_n);'));
      expect(s.todos.join('\n'), contains('style'));
    });

    test('com textos fixos a largura é a dos segmentos, não os 360 de omissão', () {
      // (no trailing de um ListTile, um botão com 360 de largura empurrava o título)
      final s = inline(
        'ListTile(title: const Text("Tema"), trailing: SegmentedButton<int>(segments: const ['
        'ButtonSegment(value: 0, label: Text("Sistema")), ButtonSegment(value: 1, label: Text("Claro")), '
        'ButtonSegment(value: 2, label: Text("Escuro"))], selected: {_n}, '
        'onSelectionChanged: (s) => setState(() => _n = s.first)))',
      );
      final width = segmented(s).prop('Width')! as num;
      // (o SegmentedButton dá aos três a largura do mais largo, o "Sistema" escolhido com o ✓:
      // 3 × (24 + 7 × 8,5 + 30) + 2; a soma de cada um, cerca de 260, ficava curta e partia o
      // texto do mais largo, o "Month" do material_3_demo/FormSegmentedButtons)
      expect(width, 343);
      // Com os textos calculados não se sabe: fica a largura de omissão.
      expect(segmented(screen('AreaScreen')).prop('Width'), 360);
    });
  });

  group('código copiado: a coluna à volta de vários filhos e o ecrã que chama o próprio build', () {
    final source = File('tool/banco/padroes/lib/screens/hosts_filhos.dart').readAsStringSync();
    final result = importFlutterSource(source, sourceImport: '../screens/hosts_filhos.dart');
    ImportedScreen screen(String className) {
      final s = result.screens.firstWhere((s) => s.className == className);
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    ImportedScreen inline(String body) {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: $body);
  }
}
""").screens.single;
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    const hours = r"for (var h = 8; h < 11; h++) Text('$h:00')";

    test('a coluna do host alinha os filhos como a coluna de onde vieram', () {
      // (sem isto ficava `Column(children: […])`, que os centra)
      expect(
        screen('StretchHoursScreen').code,
        contains('Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [$hours])'),
      );
      for (final (cross, expected) in [
        ('start', 'crossAxisAlignment: CrossAxisAlignment.start, '),
        ('end', 'crossAxisAlignment: CrossAxisAlignment.end, '),
        ('center', ''),
      ]) {
        final s = inline("Column(crossAxisAlignment: CrossAxisAlignment.$cross, children: [const Text('a'), $hours])");
        expect(s.code, contains('Column(${expected}children: [$hours])'), reason: cross);
      }
      // Sem `crossAxisAlignment` a coluna do Flutter centra: fica como estava.
      final plain = inline("Column(children: [const Text('a'), $hours])");
      expect(plain.code, contains('Column(children: [$hours])'));
    });

    test('numa lista que rola os filhos esticam', () {
      expect(
        screen('ListHoursScreen').code,
        contains(
          "Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (var h = 20; h < 23; h++) Text('\$h:00')])",
        ),
      );
    });

    test('numa linha e num Wrap fica como estava', () {
      final row = inline("Row(children: [const Text('a'), $hours])");
      expect(row.code, contains('Row(children: [$hours])'));
      final wrap = inline("Wrap(children: [const Text('a'), $hours])");
      expect(wrap.code, contains('children: [$hours])'));
      expect(wrap.code, isNot(contains('crossAxisAlignment')));
    });

    test('o ecrã que se embrulha no próprio DefaultTabController: sem o ramo que chamava o build', () {
      final s = screen('SelfTabsScreen');
      // (o formulário não tem `build`: `Builder(builder: build)` não compilava; e o ramo, num
      // host, desenhava o ecrã outra vez por baixo da barra)
      expect(s.code, isNot(contains('builder: build)')));
      expect(s.code, isNot(contains('SelfTabsScreen(')));
    });

    test('o ecrã que se embrulha noutra coisa (um Theme) mostra o widget original nesse sítio', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, this.dark = false});
  final bool dark;

  @override
  Widget build(BuildContext context) {
    if (!dark) return Theme(data: ThemeData.dark(), child: Builder(builder: build));
    return const Scaffold(body: Text('Corpo'));
  }
}
""").screens.single;
      // (o Theme também mudava os componentes nativos, que não o recebem: o ramo fica num host)
      expect(s.code, isNot(contains('builder: build)')));
      expect(s.code, contains('Builder(builder: (context) => DemoScreen(dark: dark))'));
      expect(s.todos.join('\n'), contains('próprio `build`'));
    });

    test('um `build:` de outra coisa e um `build(…)` de outro objeto ficam como estavam', () {
      final s = inline('Column(children: [Maker(build: (c) => const Text("a")), other.build(context), ...items()])');
      expect(s.code, contains('Maker(build: (c) => const Text("a"))'));
      expect(s.code, contains('other.build(context)'));
    });
  });

  group('Justify: o mainAxisAlignment de uma Row ou Column e o alignment de um Wrap', () {
    final source = File('tool/banco/padroes/lib/screens/justify.dart').readAsStringSync();
    final result = importFlutterSource(source, sourceImport: '../screens/justify.dart');
    ImportedScreen screen(String className) {
      final s = result.screens.firstWhere((s) => s.className == className);
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    ImportedScreen inline(String body) {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: $body);
  }
}
""").screens.single;
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    /// O painel que tem o componente com este texto.
    CompModel panelOf(ImportedScreen s, String caption) => s.form.descendants.firstWhere(
      (c) => c.type == 'TFlowPanel' && c.children.any((k) => k.props['Caption'] == caption),
    );

    test('linhas: center, end e spaceBetween passam a Justify; start e nada ficam como estavam', () {
      final s = screen('JustifyRowsScreen');
      expect(panelOf(s, 'Ao centro').props['Justify'], 'fjCenter');
      expect(panelOf(s, 'Guardar').props['Justify'], 'fjEnd');
      expect(panelOf(s, 'Total').props['Justify'], 'fjSpaceBetween');
      expect(panelOf(s, 'Ao início').props.containsKey('Justify'), isFalse);
      expect(panelOf(s, 'Sem nada').props.containsKey('Justify'), isFalse);
      for (final row in ['Ao centro', 'Guardar', 'Total']) {
        expect(panelOf(s, row).props['Direction'], 'fdRow', reason: row);
      }
    });

    // (m4-importador-1-2-35: o TFlowPanel tem fjSpaceAround e fjSpaceEvenly desde a m4-importador-1-2-28;
    // antes ficavam ao início, com a nota «não tem equivalente no Justify»)
    test('spaceEvenly e spaceAround passam a fjSpaceEvenly e fjSpaceAround, sem nota', () {
      final s = screen('JustifyRowsScreen');
      expect(panelOf(s, 'Espalhado um').props['Justify'], 'fjSpaceEvenly');
      expect(s.todos.join('\n'), isNot(contains('equivalente no Justify')));
      final around = inline("Wrap(alignment: WrapAlignment.spaceAround, children: [Text('a'), Text('b')])");
      expect(around.form.descendants.where((c) => c.props['Justify'] == 'fjSpaceAround'), hasLength(1));
      expect(around.todos.join('\n'), isNot(contains('equivalente no Justify')));
      // Sem `mainAxisAlignment` não há nota nenhuma.
      expect(inline("Row(children: [Text('a'), Text('b')])").todos.join('\n'), isNot(contains('Justify')));
    });

    test('colunas: a que é o corpo da página, com Padding e dentro de um SafeArea', () {
      final column = screen('JustifyColumnScreen');
      expect(panelOf(column, 'Nada por aqui').props['Justify'], 'fjCenter');
      expect(panelOf(column, 'Nada por aqui').props['Align'], 'alClient');
      final padded = screen('JustifyPaddedScreen');
      expect(panelOf(padded, 'Em cima').props['Justify'], 'fjSpaceBetween');
      expect(panelOf(padded, 'Em cima').props['Align'], 'alClient');
      expect(panelOf(padded, 'Em cima').props['Padding'], 24);
      final end = screen('JustifyEndScreen');
      expect(panelOf(end, 'Versão 1.0').props['Justify'], 'fjEnd');
      expect(panelOf(end, 'Versão 1.0').props['Align'], 'alClient');
    });

    test('Wrap: o alignment', () {
      final s = screen('JustifyWrapScreen');
      expect(panelOf(s, 'Centro um').props['Justify'], 'fjCenter');
      expect(panelOf(s, 'Fim um').props['Justify'], 'fjEnd');
      expect(panelOf(s, 'Repartido um').props['Justify'], 'fjSpaceBetween');
      expect(panelOf(s, 'Início um').props.containsKey('Justify'), isFalse);
      expect(panelOf(s, 'Centro um').props['Wrap'], isTrue);
    });

    test('a coluna dentro de um Center ocupa a altura dele, para ter o que repartir', () {
      // (no Flutter uma Column ocupa a altura toda do Center; do tamanho do conteúdo, o Justify
      // não fazia nada)
      final s = screen('JustifyCounterScreen');
      final column = panelOf(s, 'Mais uma');
      expect(column.props['Justify'], 'fjCenter');
      expect(column.props['Align'], 'alClient');
      // Sem mainAxisAlignment a coluna do Center fica como estava, do tamanho do conteúdo.
      final plain = inline("Center(child: Column(children: [Text('a'), Text('b')]))");
      expect(panelOf(plain, 'a').props.containsKey('Align'), isFalse);
    });

    test('uma Column com mainAxisSize: min fica do tamanho dos filhos: não leva Justify', () {
      final s = inline(
        "Center(child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, "
        "children: [Text('a'), Text('b')]))",
      );
      expect(panelOf(s, 'a').props.containsKey('Justify'), isFalse);
      expect(panelOf(s, 'a').props.containsKey('Align'), isFalse);
      // Numa Row o `min` não muda nada: esticada pela coluna, reparte o que sobra.
      final row = inline(
        "ListView(children: [Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.end, "
        "children: [Text('a'), Text('b')])])",
      );
      expect(panelOf(row, 'a').props['Justify'], 'fjEnd');
    });

    test('a coluna dentro de uma caixa ou de um cartão ocupa a altura dela', () {
      final card = panelOf(screen('JustifyCardScreen'), 'Vendas do mês');
      expect(card.props['Justify'], 'fjCenter');
      expect(card.props['Align'], 'alClient');
      final box = inline(
        "Container(color: Colors.amber, padding: const EdgeInsets.all(30), child: Column("
        "mainAxisAlignment: MainAxisAlignment.end, children: [Text('a'), Text('b')]))",
      );
      expect(panelOf(box, 'a').props['Justify'], 'fjEnd');
      expect(panelOf(box, 'a').props['Align'], 'alClient');
      // Sem mainAxisAlignment a coluna da caixa fica como estava.
      final plain = inline("Card(child: Column(children: [Text('a'), Text('b')]))");
      expect(panelOf(plain, 'a').props.containsKey('Align'), isFalse);
    });

    test('a coluna num Expanded: alClient e Justify', () {
      final s = screen('JustifyExpandedScreen');
      final inner = panelOf(s, 'No meio do resto');
      expect(inner.props['Justify'], 'fjCenter');
      expect(inner.props['Align'], 'alClient');
    });
  });

  group('menus: PopupMenuButton e MenuAnchor → TPopupMenu com um botão com DropDownMenu', () {
    final source = File('tool/banco/padroes/lib/screens/menus.dart').readAsStringSync();
    final result = importFlutterSource(source, sourceImport: '../screens/menus.dart');
    ImportedScreen screen(String className) {
      final s = result.screens.firstWhere((s) => s.className == className);
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    ImportedScreen inline(String body, {String members = ''}) {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  String _last = '';
  $members

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [$body, Text(_last)]));
  }
}
""").screens.single;
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    /// Os menus do formulário (são componentes dele, não de um painel) e o botão que abre [menu].
    List<CompModel> menusOf(ImportedScreen s) => [
      for (final c in s.form.children)
        if (c.type == 'TPopupMenu') c,
    ];
    CompModel buttonOf(ImportedScreen s, CompModel menu) =>
        s.form.descendants.firstWhere((c) => c.props['DropDownMenu'] == menu.name);
    List<String> hosts(ImportedScreen s) => [
      for (final c in s.form.descendants)
        if (c.type == 'TWidgetHost') c.name,
    ];

    test('PopupMenuButton com onSelected: um item por PopupMenuItem, o separador e o if', () {
      final s = screen('MenuPopupScreen');
      expect(hosts(s), isEmpty);
      final menu = menusOf(s).single;
      expect([for (final i in menu.children) i.type], everyElement('TMenuItem'));
      expect([for (final i in menu.children) i.props['Caption']], ['Editar', 'Apagar', '-', 'Arquivar']);
      expect([for (final i in menu.children) i.name], ['MenuEditar', 'MenuApagar', 'MenuSep1', 'MenuArquivar']);
      final button = buttonOf(s, menu);
      expect(button.type, 'TIconButton');
      expect(button.props['Icon'], 'more_vert'); // os três pontos do Flutter
      expect(button.events, isEmpty);
      // O onSelected, com o value de cada item no lugar do parâmetro.
      expect(menu.children[0].events['OnClick'], 'menuEditarClick');
      expect(s.code, contains("_last = 'editar';"));
      expect(s.code, contains("_last = 'apagar';"));
      // O `if (_admin)` à volta do item: a visibilidade dele, refeita no _updateTexts.
      expect(s.code, contains('menuArquivar.visible = _admin;'));
      expect(s.code, isNot(contains('PopupMenuButton')));
    });

    test('ícone e dica do botão; itens com onTap, ícone (Row ou ListTile) e desligado', () {
      final s = screen('MenuTapScreen');
      expect(hosts(s), isEmpty);
      final menu = menusOf(s).single;
      final button = buttonOf(s, menu);
      expect(button.props['Icon'], 'sort');
      expect(button.props['Hint'], 'Ordenar');
      expect([for (final i in menu.children) i.props['Caption']], ['Por nome', 'Por data', 'Por tamanho']);
      expect([for (final i in menu.children) i.props['Icon']], ['sort_by_alpha', 'schedule', null]);
      expect([for (final i in menu.children) i.props['Enabled']], [null, null, false]);
      expect(menu.children[2].events, isEmpty);
      expect(s.code, contains("_order = 'nome'"));
      expect(s.code, contains("_order = 'data'"));
    });

    test('child: Text(…): um TButton com o texto; onSelected num método; a lista com return', () {
      final s = screen('MenuChildScreen');
      final menu = menusOf(s).single;
      final button = buttonOf(s, menu);
      expect(button.type, 'TButton');
      expect(button.props['Caption'], 'Opções');
      expect(s.code, contains('_pick(1);'));
      expect(s.code, contains('_pick(2);'));
    });

    test('MenuAnchor: o botão do builder fica sem o toque que abria o menu; itens dentro de itens', () {
      final s = screen('MenuAnchorScreen');
      expect(hosts(s), isEmpty);
      final menus = menusOf(s);
      expect(menus, hasLength(2));
      final first = buttonOf(s, menus[0]);
      expect(first.type, 'TButton');
      expect(first.props['Caption'], 'Mostrar menu');
      expect(first.events, isEmpty);
      expect([for (final i in menus[0].children) i.props['Caption']], ['Pessoas', 'Desligado', 'Mais']);
      expect(menus[0].children[0].props['Icon'], 'people_alt_outlined');
      expect(menus[0].children[1].props['Enabled'], isFalse); // sem onPressed
      expect([for (final i in menus[0].children[2].children) i.props['Caption']], ['Dentro']);
      expect(menus[0].children[2].events, isEmpty);
      final second = buttonOf(s, menus[1]);
      expect(second.type, 'TIconButton');
      expect(second.props['Icon'], 'more_horiz');
      expect(second.events, isEmpty);
      // O código que abria e fechava o menu não fica em lado nenhum.
      expect(s.code, isNot(contains('controller')));
      expect(s.code, contains("_picked = 'Dentro'"));
      expect(s.todos.join('\n'), contains('itens dentro de itens (SubmenuButton)'));
      // Os menus ficam uns ao lado dos outros no desenho.
      expect([for (final m in menus) m.props['Left']], [8, 48]);
    });

    test('onSelected com um switch-expressão: vai entre parênteses, como instrução', () {
      final s = screen('MenuSwitchScreen');
      expect(menusOf(s).single.children, hasLength(2));
      expect(s.code, contains("(switch ('juntar') {"));
      expect(s.code, contains("(switch ('limpar') {"));
    });

    test('fica num host: itens gerados em código, outro widget, offset (o visto próprio já converte)', () {
      final s = screen('MenuHostScreen');
      // (desde 10/12 o CheckedPopupMenuItem passa a um TMenuItem com Checked: um menu, dois hosts)
      expect(menusOf(s), hasLength(1));
      expect(hosts(s), hasLength(2));
      final notes = s.todos.join('\n');
      expect(notes, contains('os itens do menu não estão escritos no sítio'));
      expect(notes, contains('não tem `offset`'));
    });

    test('fica num host: onSelected com um item sem value ou com onTap; botão que não é texto', () {
      const item = "PopupMenuItem(child: Text('a'))";
      final noValue = inline(
        "PopupMenuButton<String>(onSelected: (v) => setState(() => _last = v), itemBuilder: (_) => [$item])",
      );
      expect(hosts(noValue), hasLength(1));
      expect(noValue.todos.join('\n'), contains('`onSelected` e um item com `onTap` ou sem `value`'));
      final chip = inline("PopupMenuButton<String>(itemBuilder: (_) => [$item], child: Chip(label: Text('x')))");
      expect(hosts(chip), hasLength(1));
      expect(chip.todos.join('\n'), contains('o botão do menu não é um texto nem um ícone'));
    });

    test('MenuAnchor cujo botão faz mais do que abrir o menu, ou com controller de fora: host', () {
      final more = inline(
        "MenuAnchor(builder: (context, controller, child) => TextButton(onPressed: () { _last = 'x'; "
        "controller.open(); }, child: Text('Abrir')), menuChildren: [MenuItemButton(onPressed: () {}, child: Text('a'))])",
      );
      expect(hosts(more), hasLength(1));
      expect(more.form.children.any((c) => c.type == 'TPopupMenu'), isFalse);
      final outside = inline(
        "MenuAnchor(controller: _menu, builder: (context, controller, child) => TextButton(onPressed: "
        "() => controller.open(), child: Text('Abrir')), menuChildren: [MenuItemButton(onPressed: () {}, child: Text('a'))])",
        members: 'final _menu = MenuController();',
      );
      expect(hosts(outside), hasLength(1));
      expect(outside.todos.join('\n'), contains('não tem `controller`'));
    });

    test('num cartão de uma lista fica como estava (o menu é um componente do formulário)', () {
      final s = inline(
        "Expanded(child: ListView.builder(itemCount: 3, itemBuilder: (context, i) => Row(children: [Text('Linha'), "
        "PopupMenuButton<String>(onSelected: (v) => setState(() => _last = v), "
        "itemBuilder: (_) => [PopupMenuItem(value: 'a', child: Text('a'))])])))",
      );
      expect(s.form.children.any((c) => c.type == 'TPopupMenu'), isFalse);
      expect(s.code, contains('PopupMenuButton<String>('));
    });
  });

  test('um AlertDialog aberto por um ecrã (showDialog) passa a formulário de diálogo à parte (lacuna 5)', () {
    FlutterImportResult import(String onPressed) => importFlutterSource("""
import 'package:flutter/material.dart';

class FiltroPage extends StatefulWidget {
  const FiltroPage({super.key});

  @override
  State<FiltroPage> createState() => _FiltroPageState();
}

class _FiltroPageState extends State<FiltroPage> {
  String nome = 'x';

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TextButton(onPressed: $onPressed, child: const Text('Abrir')),
  );
}
""");
    final r = import('''() => showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Filtro'),
        content: const Column(mainAxisSize: MainAxisSize.min, children: [Text('Por data'), Text('Por nome')]),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar'))],
      ),
    )''');
    expect(r.screens, hasLength(2));
    final page = r.screens.firstWhere((s) => s.className == 'FiltroPage');
    final dlg = r.screens.firstWhere((s) => s.className != 'FiltroPage');
    expect(dlg.form.props['DialogAutoHeight'], isTrue, reason: 'a regra do ecrã que é um diálogo');
    expect(dlg.form.props['Caption'], 'Filtro');
    expect(dlg.form.descendants.map((c) => c.props['Caption']), containsAll(['Por data', 'Por nome', 'Fechar']));
    expect(page.code, contains('().showModal()'));
    expect(page.code, isNot(contains('showDialog')));
    // com dúvida fica como estava: o diálogo lê nomes do ecrã (o campo nome), ou é só um texto (o
    // confirmDlg e o showMessage já tratam esses)
    final le = import('''() => showDialog(context: context, builder: (ctx) => AlertDialog(
      content: Column(children: [Text(nome)]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
    ))''');
    expect(le.screens, hasLength(1));
    expect(le.screens.single.code, contains('showDialog('));
    // (a revisão: com dúvida fica como estava)
    const alerta = "AlertDialog(content: const Column(children: [Text('Z')]), "
        "actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))])";
    for (final onPressed in [
      // outro argumento do showDialog (barrierDismissible)
      '() => showDialog(context: context, barrierDismissible: false, builder: (ctx) => $alerta)',
      // o resultado é usado
      '() async { final r = await showDialog<bool>(context: context, builder: (ctx) => $alerta); print(r); }',
      // this
      "() => showDialog(context: context, builder: (ctx) => AlertDialog(content: Column(children: [Text(this.nome)])))",
      // o nome do ecrã lido fora de um closure que o volta a declarar
      "() => showDialog(context: context, builder: (ctx) => AlertDialog(content: Column(children: [Text(nome), ...['a'].map((nome) => Text(nome))])))",
      // o context do ecrã dentro do diálogo
      "() => showDialog(context: context, builder: (ctx) => AlertDialog(content: const Column(children: [Text('Y')]), "
          "actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))]))",
    ]) {
      expect(import(onPressed).screens, hasLength(1), reason: onPressed);
    }
    // a mesma chamada duas vezes: um diálogo só
    final dois = importFlutterSource("""
import 'package:flutter/material.dart';

class DoisPage extends StatelessWidget {
  const DoisPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(children: [
      TextButton(onPressed: () => showDialog(context: context, builder: (ctx) => $alerta), child: const Text('1')),
      TextButton(onPressed: () => showDialog(context: context, builder: (ctx) => $alerta), child: const Text('2')),
    ]),
  );
}
""");
    expect(dois.screens, hasLength(2));
    // o ctx troca-se só onde é o parâmetro (nunca num texto)
    final txt = import("() => showDialog(context: context, builder: (ctx) => AlertDialog(content: const Column(children: [Text('ctx')]), "
        "actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))]))");
    expect(txt.screens.firstWhere((s) => s.className != 'FiltroPage').form.descendants.map((c) => c.props['Caption']), contains('ctx'));
  });

  group('diálogos: um widget que é um AlertDialog ou um Dialog → formulário em modo de diálogo', () {
    final source = File('tool/banco/padroes/lib/screens/dialogos.dart').readAsStringSync();
    final result = importFlutterSource(source, sourceImport: '../screens/dialogos.dart');
    ImportedScreen screen(String className) {
      final s = result.screens.firstWhere((s) => s.className == className);
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    List<String> hosts(ImportedScreen s) => [
      for (final c in s.form.descendants)
        if (c.type == 'TWidgetHost') c.name,
    ];

    test('AlertDialog: o título no Caption, o conteúdo alClient com 24 e os botões alBottom ao fim', () {
      final s = screen('ConfirmDeleteDialog');
      expect(hosts(s), isEmpty);
      expect(s.form.props['DialogAutoHeight'], isTrue);
      expect(s.form.props['Caption'], 'Apagar conta?');
      expect(s.form.props['TitleBar'], isTrue);
      expect(s.form.children, hasLength(2));
      final content = s.form.children[0], actions = s.form.children[1];
      expect(content.type, 'TFlowPanel');
      expect(content.props['Align'], 'alClient');
      expect(content.props['Padding'], 24);
      expect(content.children.single.props['Caption'], 'Não se pode desfazer.');
      expect(actions.type, 'TFlowPanel');
      expect(actions.props['Align'], 'alBottom');
      expect(actions.props['Direction'], 'fdRow');
      expect(actions.props['Justify'], 'fjEnd');
      expect(actions.props['Padding'], 24, reason: 'o actionsPadding do M3: 24 dos lados e em baixo');
      expect(actions.props['PaddingTop'], 0);
      expect(actions.props['Gap'], 8);
      expect([for (final b in actions.children) b.props['Caption']], ['Cancelar', 'Apagar']);
      expect([for (final b in actions.children) b.type], everyElement('TButton'));
      // Navigator.pop(context, valor) → close(valor): é o que o showModal devolve.
      expect(s.code, contains('close(false);'));
      expect(s.code, contains('close(true);'));
      expect(s.code, isNot(contains('AlertDialog')));
      expect(s.todos.join('\n'), contains('abre-se com `await TFormConfirmDeleteDialog().showModal()`'));
    });

    test('DialogContentWidth: com qualquer largura no conteúdo fica como estava; sem conteúdo, também a do conteúdo', () {
      Object? flag(String content) => importFlutterSource("""
import 'package:flutter/material.dart';

const kW = 300.0;

class Dlg extends StatelessWidget {
  const Dlg({super.key});

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('T'),
    ${content.isEmpty ? '' : 'content: $content,'}
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
  );
}
""").screens.single.form.props['DialogContentWidth'];
      expect(flag('SizedBox(width: double.maxFinite, child: Text("A"))'), isNull, reason: 'a largura máxima, não a do conteúdo');
      expect(flag('SizedBox(width: kW, child: Text("A"))'), isNull);
      expect(flag('Container(width: 300, child: Text("A"))'), isNull);
      expect(flag('ConstrainedBox(constraints: BoxConstraints(maxWidth: 300), child: Text("A"))'), isNull);
      expect(flag('Text("A")'), isTrue);
      expect(flag(''), isTrue, reason: 'só com título e botões: a largura do conteúdo, como no Flutter');
    });

    test('a largura do AlertDialog: a do conteúdo sem SizedBox(width:) (DialogContentWidth, lote m4m7)', () {
      expect(screen('ConfirmDeleteDialog').form.props['DialogContentWidth'], isTrue);
      // (com a largura escrita, é essa; um Dialog(child:) não tem a regra do AlertDialog)
      expect(screen('RenameDialog').form.props.containsKey('DialogContentWidth'), isFalse);
      expect(screen('AboutBoxDialog').form.props.containsKey('DialogContentWidth'), isFalse);
    });

    test('com estado: o título calculado, a largura do SizedBox do conteúdo, o campo e o erro', () {
      final s = screen('RenameDialog');
      expect(hosts(s), isEmpty);
      expect(s.form.props['DialogAutoHeight'], isTrue);
      expect(s.form.props['Caption'], '');
      expect(s.code, contains("caption = isNew ? 'Novo nome' : 'Mudar o nome';"));
      // 320 do conteúdo mais 24 de cada lado.
      expect(s.form.props['Width'], 368);
      final content = s.form.children[0];
      expect(content.props['Align'], 'alClient');
      expect(content.props['Padding'], 24);
      expect(s.form.descendants.where((c) => c.type == 'TEdit'), hasLength(1));
      final actions = s.form.children[1];
      expect([for (final b in actions.children) b.props['Caption']], ['Desistir', 'Guardar']);
      expect(s.code, contains('close();'));
      expect(s.code, contains('close(text);'));
    });

    test('Dialog(child: …): sem título, sem linha de botões e sem margem a mais', () {
      final s = screen('AboutBoxDialog');
      expect(hosts(s), isEmpty);
      expect(s.form.props['DialogAutoHeight'], isTrue);
      expect(s.form.props['TitleBar'], isFalse);
      expect(s.form.children, hasLength(1));
      final content = s.form.children.single;
      expect(content.props['Align'], 'alClient');
      expect(content.props['Padding'], 24); // a do Padding do original, não a de um AlertDialog
      expect(s.code, contains('close();'));
    });

    test('actionsAlignment é o Justify da linha dos botões', () {
      final actions = screen('NoticeDialog').form.children[1];
      expect(actions.props['Justify'], 'fjCenter');
    });

    test('fica como estava, com a razão: icon, título que não é texto e scrollable', () {
      for (final (name, why) in [
        ('IconDialog', 'não tem `icon`'),
        ('RowTitleDialog', 'o título não é um texto'),
        ('ScrollableDialog', 'não tem `scrollable`'),
      ]) {
        final s = screen(name);
        expect(s.form.props.containsKey('DialogAutoHeight'), isFalse, reason: name);
        expect(hosts(s), hasLength(1), reason: name);
        expect(s.code, contains('AlertDialog('), reason: name);
        expect(s.todos.join('\n'), contains('é um diálogo (`AlertDialog`) e ficou em código copiado: '), reason: name);
        expect(s.todos.join('\n'), contains(why), reason: name);
      }
    });
  });

  group('avisos do banco: o `!` de um campo que no cartão passou a parâmetro', () {
    final source = File('tool/banco/padroes/lib/screens/avisos_banco.dart').readAsStringSync();
    final code = importFlutterSource(source, sourceImport: '../screens/avisos_banco.dart').screens.single.code;

    /// O corpo do cartão feito de [className] (até ao cartão seguinte).
    String card(String className) {
      final start = code.indexOf('_card$className(');
      expect(start, greaterThan(0), reason: 'não há cartão de $className');
      final end = code.indexOf('/// Cartão feito em código', start);
      return code.substring(start, end < 0 ? code.length : end);
    }

    test('o código gerado é Dart válido', () {
      expect(parseString(content: code, throwIfDiagnostics: false).errors, isEmpty);
    });

    test('debaixo de `if (x != null)`: sem `!`', () {
      expect(card('Kpi'), contains('if (sub != null)'));
      expect(card('Kpi'), isNot(contains('sub!')));
    });

    test('à direita de `x != null &&` e debaixo do if: sem `!`', () {
      expect(card('KpiLong'), contains('sub != null && sub.isNotEmpty'));
      expect(card('KpiLong'), isNot(contains('sub!')));
    });

    test('numa conta antes do return, à direita de `x != null &&`: sem `!`', () {
      expect(card('FileLine'), contains('file != null && !_same(file, int.tryParse(shown) ?? file)'));
    });

    test('sem guarda, o primeiro `!` fica; o seguinte, que ele já promoveu, sai', () {
      expect(card('DemoTile'), contains('demo!.name'));
      expect(card('DemoTile'), isNot(contains('demo!.route')));
      expect(card('DemoTile'), contains('demo.route'));
    });
  });

  group('tipos em falta que o importador punha (banco)', () {
    test('constantes static sem tipo da classe do StatefulWidget não viram parâmetros', () {
      final source = File('tool/banco/padroes/lib/screens/tipos_banco.dart').readAsStringSync();
      final s = importFlutterSource(
        source,
        sourceImport: '../screens/tipos_banco.dart',
      ).screens.firstWhere((s) => s.className == 'NewsTabScreen');
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      // (ficavam `late dynamic title;` e `late dynamic tabIcon;`, que ninguém lia)
      expect(s.code, isNot(contains('dynamic')));
      expect(s.code, isNot(contains(' title;')));
      expect(s.code, isNot(contains(' tabIcon;')));
      // (o State continua a lê-las pela classe original; as dele ficam no formulário)
      expect(s.code, contains('NewsTabScreen.tabIcon'));
      expect(s.code, contains('static const _itemsLength = 3;'));
    });

    test('variáveis do build declaradas por um padrão de objeto: o tipo vem do analisador', () async {
      final tmp = await Directory.systemTemp.createTemp('dartrad_padrao');
      addTearDown(() => tmp.delete(recursive: true));
      final root = tmp.path;
      File('$root/pubspec.yaml').writeAsStringSync('name: padrao_app\nenvironment:\n  sdk: ^3.7.0\n');
      File('$root/.dart_tool/package_config.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(
          '{"configVersion":2,"packages":[{"name":"padrao_app","rootUri":"../","packageUri":"lib/","languageVersion":"3.7"}]}',
        );
      final screen = File('$root/lib/screen.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync(File('tool/banco/padroes/lib/screens/tipos_banco.dart').readAsStringSync());
      final resolved = await resolveTypes(screen.path);
      expect(resolved.isEmpty, isFalse);
      final s = importFlutterSource(
        screen.readAsStringSync(),
        sourceImport: '../screen.dart',
        resolved: resolved,
      ).screens.firstWhere((s) => s.className == 'TripSummaryScreen');
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      expect(s.code, isNot(contains('dynamic')));
      expect(s.code, contains('String? continent; // era uma variável do build()'));
      expect(s.code, contains('int? guests; // era uma variável do build()'));
      expect(s.code, contains('late int nights; // era uma variável do build()'));
    });
  });

  group('dropPromotedBangs', () {
    test('um campo da classe não é promovido: o `!` fica', () {
      const code = '''
class A {
  String? sub;
  int f() {
    if (sub != null) return sub!.length;
    return 0;
  }
}
''';
      expect(dropPromotedBangs(code), code);
    });

    test('uma variável local atribuída mais tarde fica como estava', () {
      const code = '''
int f(List<String> xs) {
  String? last;
  for (final x in xs) {
    last = x;
  }
  if (last != null) {
    return (() => last!.length)();
  }
  return 0;
}
''';
      expect(dropPromotedBangs(code), code);
    });

    test('um parâmetro sem guarda fica com o `!`', () {
      const code = 'int f(String? s) => s!.length;\n';
      expect(dropPromotedBangs(code), code);
    });

    test('depois de `if (x == null) return;` o parâmetro está promovido', () {
      const code = '''
int f(String? s) {
  if (s == null) return 0;
  return s!.length;
}
''';
      expect(dropPromotedBangs(code), code.replaceFirst('s!.length', 's.length'));
    });

    test('no ramo certo de um ternário e no else de um if', () {
      const code = '''
int f(String? s, String? t) {
  final a = s != null ? s!.length : 0;
  if (t == null) {
    return a;
  } else {
    return t!.length;
  }
}
''';
      expect(dropPromotedBangs(code), code.replaceFirst('s!.length', 's.length').replaceFirst('t!.length', 't.length'));
    });

    test('`x != null || …` não promove', () {
      const code = 'bool f(String? s, bool b) => (s != null || b) && s!.isEmpty;\n';
      expect(dropPromotedBangs(code), code);
    });
  });

  // Raízes de host que só dependiam do importador (tool/banco/padroes/lib/screens/
  // raizes_host.dart). O que os formulários FAZEM está nos testes de comportamento da fixture
  // (test/comportamento/raizes_host_test.dart, que correm no portão); aqui fica o que o importador
  // escreve.
  group('raízes de host que só dependiam do importador', () {
    final source = File('tool/banco/padroes/lib/screens/raizes_host.dart').readAsStringSync();
    final result = importFlutterSource(source, sourceImport: '../screens/raizes_host.dart');
    ImportedScreen screen(String className) {
      final s = result.screens.firstWhere((s) => s.className == className);
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    ImportedScreen inline(String body, {String fields = ''}) {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, this.titles = const ['A', 'B']});

  final List<String> titles;
$fields
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: $body);
  }
}
""").screens.single;
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    List<String> hosts(ImportedScreen s) => [
      for (final c in s.form.descendants)
        if (c.type == 'TWidgetHost') c.name,
    ];

    test('1: ...[A, B].expand((w) => [w, espaço]): os filhos e os espaços, sem host', () {
      final s = screen('SpacedFieldsScreen');
      expect(hosts(s), isEmpty);
      expect(s.code, isNot(contains('.expand(')));
      final scroll = s.form.descendants.firstWhere((c) => c.type == 'TScrollBox');
      // (filho, espaço, filho, espaço…: cinco filhos e cinco espaços de 24)
      expect(scroll.children, hasLength(10));
      final spacers = [
        for (final c in scroll.children)
          if (c.name.startsWith('Spacer')) c.prop('Height'),
      ];
      expect(spacers, [24, 24, 24, 24, 24]);
      // O espaço é o dos espaçadores: o Gap de omissão do TScrollBox (8) somava-se a cada um.
      expect(scroll.prop('Gap'), 0);
      // (o interruptor de um dos filhos continua a mudar o texto de outro)
      expect(s.code, contains('_news = '));
      expect(s.code, contains("_news ? 'Vais receber novidades' : 'Sem novidades'"));
    });

    test('1: Row(spaceBetween) com uma coluna e um botão: a coluna fica com o que sobra', () {
      // (um dos filhos do caso 1, como o seletor de data do form_app: com a coluna nos 360 de
      // omissão e o botão ao lado, a linha transbordava e o formulário não abria)
      final s = screen('SpacedFieldsScreen');
      final row = s.form.descendants.firstWhere(
        (c) => c.type == 'TFlowPanel' && c.prop('Direction') == 'fdRow' && c.children.any((k) => k.type == 'TButton'),
      );
      expect(row.children, hasLength(2));
      expect(row.children.first.prop('Direction'), 'fdColumn');
      expect(row.children.first.prop('Align'), 'alClient');
      // Com outro alinhamento, ou com mais filhos, a coluna fica como estava.
      for (final other in [
        'Row(children: [Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("a")]), Text("b")])',
        'Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: ['
            'Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("a")]), Text("b"), Text("c")])',
      ]) {
        final column = inline(other).form.descendants.firstWhere((c) => c.prop('Direction') == 'fdColumn');
        expect(column.prop('Align'), isNot('alClient'), reason: other);
      }
    });

    test('1: o que a função devolve lê o filho: fica como estava, num host', () {
      final s = inline(
        'Column(children: [...[const Text("a"), const Text("b")].expand((w) => [w, Center(child: w)])])',
      );
      expect(hosts(s), hasLength(1));
      expect(s.code, contains('.expand('));
    });

    test('2: children: itens.map((x) => Tile(x)).toList(): uma Lista com um cartão por item', () {
      final s = screen('MappedTilesScreen');
      expect(hosts(s), isEmpty);
      expect(s.todos.join('\n'), isNot(contains('Os filhos não eram uma lista fixa')));
      expect(s.code, contains('() => [for (final demo in _demos) _item1(demo)]'));
      // (o toque de cada item leva o item dele)
      expect(s.code, contains('_opened = demo.name;'));
      final lista = s.form.descendants.firstWhere((c) => c.name.startsWith('Lista'));
      // Os ListTile de um ListView ficam encostados.
      expect(lista.prop('Gap'), 0);
    });

    test('2: num Wrap, a Lista também muda de linha, com o spacing do Wrap', () {
      final s = _screen('TagsScreen');
      final lista = s.form.descendants.firstWhere((c) => c.name.startsWith('Lista'));
      expect(lista.prop('Wrap'), true);
      expect(lista.prop('Direction'), 'fdRow');
      expect(lista.prop('Gap'), 4);
    });

    test('3: ListView.builder com variáveis antes do return: vão para o princípio do cartão', () {
      final s = screen('PreludeBuilderScreen');
      expect(hosts(s), isEmpty);
      // (um TItemList: as variáveis vão para o princípio do onItem, com o i do item, e a lista
      // refaz-se a cada _updateTexts; m4-importador-1-1-15)
      expect(s.code, contains('final i = item.index;'));
      expect(s.code, contains('final a = an[i];'));
      expect(s.code, contains("final where = a.cells.isEmpty ? 'sem células' : a.cells.join(', ');"));
      expect(s.code, contains('itemCount = an.length;'));
      expect(s.form.descendants.firstWhere((c) => c.type == 'TItemList').prop('Gap'), 0);
    });

    test('3: com um return antecipado no corpo, ou a rolar ao contrário ou para o lado: fica num host', () {
      const early =
          'ListView.builder(itemCount: titles.length, itemBuilder: (context, i) {'
          ' if (i == 0) return const Text("primeiro"); return ListTile(title: Text(titles[i])); })';
      expect(hosts(inline(early)), hasLength(1));
      const reversed =
          'ListView.builder(reverse: true, itemCount: titles.length, itemBuilder: (context, i) => Text(titles[i]))';
      expect(hosts(inline(reversed)), hasLength(1));
      const sideways =
          'ListView.builder(scrollDirection: Axis.horizontal, itemCount: titles.length,'
          ' itemBuilder: (context, i) => Text(titles[i]))';
      expect(hosts(inline(sideways)), hasLength(1));
    });

    test('3: o espaço entre os itens é o do original (0; 8 com Card; o do separador)', () {
      // (um TItemList: o Gap entre os itens de um .builder; num .separated, o tamanho do separador)
      num? gap(String list) {
        final all = inline(list).form.descendants;
        // (um item que vai para um host, um widget que o ficheiro não tem: a Lista de cartões em
        // código de antes, com o Gap dela)
        final il = all.where((c) => c.type == 'TItemList').firstOrNull;
        if (il == null) return all.firstWhere((c) => c.name.startsWith('Lista')).prop('Gap') as num?;
        return (il.prop('Separator') == 'isNone' ? il.prop('Gap') : il.prop('SeparatorSize')) as num?;
      }
      expect(gap('ListView.builder(itemCount: titles.length, itemBuilder: (context, i) => Text(titles[i]))'), 0);
      // (um Card traz 4 de margem à volta, 8 entre dois: é a Margin de cada cartão, não o Gap)
      expect(
        gap('ListView.builder(itemCount: titles.length, itemBuilder: (context, i) => Card(child: Text(titles[i])))'),
        0,
      );
      expect(
        gap(
          'ListView.separated(itemCount: titles.length, itemBuilder: (context, i) => Text(titles[i]),'
          ' separatorBuilder: (context, i) => const SizedBox(height: 12))',
        ),
        12,
      );
      // (o Divider: a linha do TItemList, com os 16 dele; um widget da app que pode trazer a margem
      // dele: o de omissão, 8)
      expect(
        gap(
          'ListView.separated(itemCount: titles.length, itemBuilder: (context, i) => Text(titles[i]),'
          ' separatorBuilder: (context, i) => const Divider())',
        ),
        16,
      );
      expect(gap('ListView.builder(itemCount: titles.length, itemBuilder: (context, i) => AppLine(titles[i]))'), 8);
    });

    test('4: for (var i = 0; i < n; i++): uma Lista com um cartão por índice', () {
      final s = screen('IndexedLinksScreen');
      expect(hosts(s), isEmpty);
      expect(s.code, contains('() => [for (var i = 0; i < _links.length; i++) _item1(i)]'));
      expect(s.code, contains('TControl _item1(int i) {'));
      // (cada botão leva o índice dele)
      expect(s.code, contains('_open = i;'));
      // A ordem dos filhos é a do original: o texto, a Lista, o texto.
      final scroll = s.form.descendants.firstWhere((c) => c.type == 'TScrollBox');
      expect([for (final c in scroll.children) c.name], ['LabelHinosDeDomingo', 'ListaLinks', 'LabelNenhumAberto']);
    });

    test('4: um ciclo que não começa em 0, salta ou tem o limite a depender do índice: fica num host', () {
      for (final loop in [
        'for (var i = 1; i < titles.length; i++)',
        'for (var i = 0; i < titles.length; i += 2)',
        'for (var i = 0; i <= titles.length - 1; i++)',
        'for (var i = titles.length - 1; i >= 0; i--)',
      ]) {
        final s = inline('Column(children: [$loop Text(titles[i])])');
        expect(hosts(s), hasLength(1), reason: loop);
      }
    });

    test('5: num Wrap, um item que é um de vários (if/else, ternário) fica num host', () {
      // (o grupo de links da Música de uma app real: convertido, cada item era um painel de estados
      // com a largura fixa, um botão por linha, e os botões perdiam a legenda)
      final s = screen('WrappedLinksScreen');
      expect(hosts(s), hasLength(1));
      expect(s.form.descendants.where((c) => c.name.startsWith('Lista')), isEmpty);
      // O host mostra o Wrap do original, com os dois botões.
      expect(s.code, contains('Wrap('));
      expect(s.code, contains('_PlayHere('));
      expect(s.code, contains('_OpenOutside('));
      // O mesmo com um ternário, e com um widget do ficheiro cujo build devolve um ternário.
      for (final item in [
        'titles[i].isEmpty ? Chip(label: Text("-")) : ActionChip(label: Text(titles[i]), onPressed: () {})',
        '_Pick(title: titles[i])',
      ]) {
        final w = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, this.titles = const ['A', 'B']});

  final List<String> titles;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Wrap(children: [for (var i = 0; i < titles.length; i++) $item]));
  }
}

class _Pick extends StatelessWidget {
  const _Pick({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return title.isEmpty ? const Chip(label: Text('-')) : Chip(label: Text(title));
  }
}
""").screens.firstWhere((x) => x.className == 'DemoScreen');
        expect(hosts(w), hasLength(1), reason: item);
      }
      // O mesmo com `for (final x in xs)`, que já se convertia antes e tinha o mesmo defeito.
      final each = screen('WrappedTagsScreen');
      expect(hosts(each), hasLength(1));
      expect(each.form.descendants.where((c) => c.name.startsWith('Lista')), isEmpty);
      expect(each.code, contains('for (final link in _links)'));
      expect(each.code, contains('_PlayHere('));
      // Um item só (um botão, um chip) converte-se, e a Lista muda de linha como o Wrap.
      final one = inline(
        'Wrap(spacing: 8, children: [for (var i = 0; i < titles.length; i++) '
        'OutlinedButton(onPressed: () {}, child: Text(titles[i]))])',
      );
      expect(hosts(one), isEmpty);
      final lista = one.form.descendants.firstWhere((c) => c.name.startsWith('Lista'));
      expect(lista.prop('Wrap'), true);
      expect(lista.prop('Gap'), 8);
      // Numa coluna o item de vários converte-se como antes (a largura é a da coluna).
      final column = inline(
        'Column(children: [for (var i = 0; i < titles.length; i++) '
        'if (titles[i].isEmpty) const Text("-") else Text(titles[i])])',
      );
      expect(hosts(column), isEmpty);
    });

    test('espaçadores escritos numa lista que rola: o Gap de omissão não se soma a eles', () {
      // (alturas diferentes: ficam como filhos, e o espaço entre os filhos é só o deles)
      final s = inline(
        'ListView(children: const [Text("a"), SizedBox(height: 4), Text("b"), SizedBox(height: 20), Text("c")])',
      );
      final scroll = s.form.descendants.firstWhere((c) => c.type == 'TScrollBox');
      expect(scroll.children, hasLength(5));
      expect(scroll.prop('Gap'), 0);
      // Iguais e entre os filhos: são o Gap, como antes.
      final even = inline(
        'ListView(children: const [Text("a"), SizedBox(height: 12), Text("b"), SizedBox(height: 12), Text("c")])',
      );
      final evenScroll = even.form.descendants.firstWhere((c) => c.type == 'TScrollBox');
      expect(evenScroll.children, hasLength(3));
      expect(evenScroll.prop('Gap'), 12);
    });
  });

  test('um host lê um campo que um setState muda: o _updateTexts redesenha-o', () {
    const src = '''
import 'package:flutter/material.dart';

class DialScreen extends StatefulWidget {
  const DialScreen({super.key});
  @override
  State<DialScreen> createState() => _DialScreenState();
}

class _DialScreenState extends State<DialScreen> {
  double _turns = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          RotationTransition(turns: AlwaysStoppedAnimation(_turns), child: const Icon(Icons.refresh)),
          TextButton(onPressed: () => setState(() => _turns += 0.25), child: const Text('Rodar')),
        ],
      ),
    );
  }
}
''';
    final s = importFlutterSource(src).screens.single;
    expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
    final host = s.form.descendants.firstWhere((c) => c.type == 'TWidgetHost').name;
    // (sem isto o host ficava com o valor do OnCreate: o setState do original redesenhava tudo)
    expect(s.code, contains('${host[0].toLowerCase()}${host.substring(1)}.refresh();'));
  });

  group('fidelidade (achados da Tenda de 05/12)', () {
    ImportedScreen of(String file, String className) {
      final source = File('tool/banco/padroes/lib/screens/$file').readAsStringSync();
      final s = importFlutterSource(
        source,
        sourceImport: '../screens/$file',
      ).screens.firstWhere((s) => s.className == className);
      expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
      return s;
    }

    test('D: uma SliverList numa página com slivers é uma coluna, não outra área que rola', () {
      final s = of('slivers_listas.dart', 'SliverNoticesScreen');
      final scrolls = s.form.descendants.where((c) => c.type == 'TScrollBox').toList();
      expect(scrolls, hasLength(1), reason: 'só a página rola');
      final page = scrolls.single;
      // O CustomScrollView não tem margem nem espaço entre os filhos.
      expect(page.props['Padding'], 0);
      expect(page.props['Gap'], 0);
      final lists = page.children.where((c) => c.name.startsWith('Lista')).toList();
      expect(lists.map((c) => c.type), ['TFlowPanel', 'TFlowPanel']);
      // separated: o espaço do separador; builder com caixas sem margem: encostadas.
      expect(lists.map((c) => c.props['Gap']), [12, 0]);
      expect(s.todos.where((t) => t.contains('CustomScrollView')), isEmpty);
    });

    test('D: com SliverPadding, a margem fica na coluna da lista', () {
      final s = of('slivers_listas.dart', 'SliverPaddedNoticesScreen');
      expect(s.form.descendants.where((c) => c.type == 'TScrollBox'), hasLength(1));
      final list = s.form.descendants.firstWhere((c) => c.name.startsWith('Lista'));
      expect(list.props['Padding'], 16);
      expect(list.props['Gap'], 8);
    });

    test('F1: o fundo do formulário é a superfície do tema, ou a cor do Scaffold', () {
      expect(of('fundo.dart', 'PlainBackgroundScreen').form.props['Color'], 'clSurface');
      expect(of('fundo.dart', 'TintedBackgroundScreen').form.props['Color'], '#FFFFF8E1');
    });

    test('E1: CheckboxListTile com subtitle é um TListTile com os dois textos e a caixa', () {
      final s = of('caixas_linha.dart', 'RoleTilesScreen');
      final tile = s.form.descendants.firstWhere((c) => c.name == 'TileLider');
      expect(tile.type, 'TListTile');
      expect(tile.props['Caption'], 'Líder');
      expect(tile.props['Subtitle'], 'Pode criar estudos, marcar encontros e ver os pedidos do grupo todo.');
      expect(tile.props['Control'], 'tcCheckBox');
      // tocar na linha muda o Checked e corre o que o onChanged fazia, com o checked no lugar do valor
      expect(tile.events['OnChange'], isNotNull);
      // `v ?? false` com o checked, que nunca é nulo, deixava código morto
      expect(s.code, isNot(contains('.checked ?? false')));
    });

    test('E1: SwitchListTile com secondary: o ícone de um lado e o interruptor do outro', () {
      final s = of('caixas_linha.dart', 'AlertTilesScreen');
      final tile = s.form.descendants.firstWhere((c) => c.type == 'TListTile');
      expect(tile.props['Control'], 'tcSwitch');
      expect(tile.props['Icon'], isNotNull);
    });

    test('F2: SliverAppBar.large à cabeça da página é o LargeTitle do formulário', () {
      final s = of('titulo_grande.dart', 'LargeTitleScreen');
      expect(s.form.props['LargeTitle'], 'ltLarge');
      expect(s.form.props['TitleBar'], true);
      expect(s.form.props['Caption'], 'Avisos');
      // o TitleBarHeight não conta com o título grande (a barra tem 64): não se põe
      expect(s.form.props.containsKey('TitleBarHeight'), isFalse);
      // a página é um TScrollBox alClient, sem um texto com o título lá dentro
      final page = s.form.children.first;
      expect(page.type, 'TScrollBox');
      expect(page.props['Align'], 'alClient');
      expect(s.form.descendants.where((c) => c.props['Caption'] == 'Avisos'), isEmpty);
      expect(s.form.descendants.where((c) => c.type.startsWith('_')), isEmpty);
    });

    test('F2: .medium com o título num parâmetro, e a página que é um widget da app', () {
      final m = of('titulo_grande.dart', 'MediumTitleScreen');
      expect(m.form.props['LargeTitle'], 'ltMedium');
      expect(m.code, contains('caption = nameValue;'));
      final source = File('tool/banco/padroes/lib/screens/titulo_grande.dart').readAsStringSync();
      final a = importFlutterSource(
        source,
        sourceImport: '../screens/titulo_grande.dart',
        cards: cardIndex('tool/banco/padroes'),
      ).screens.firstWhere((s) => s.className == 'AppPageTitleScreen');
      expect(a.form.props['LargeTitle'], 'ltLarge');
      expect(a.form.props['Caption'], 'Estudos');
      expect(a.form.children.first.props['Padding'], 0);
    });

    test('F7: os botões de uma página com título grande vão para a barra (no formulário e na moldura)', () {
      final source = File('tool/banco/padroes/lib/screens/detalhe_moldura.dart').readAsStringSync();
      final r = importFlutterSource(
        source,
        sourceImport: '../screens/detalhe_moldura.dart',
        cards: cardIndex('tool/banco/padroes'),
      );
      final page = r.screens.firstWhere((s) => s.className == 'ActionsPageScreen');
      expect(page.form.props['LargeTitle'], 'ltLarge');
      final share = page.form.descendants.firstWhere((c) => c.type == 'TIconButton');
      expect(share.props['InTitleBar'], isTrue);
      expect(share.props['Icon'], 'share');
      // Na moldura: o ramo que rola liga a barra grande do formulário e os botões dela; nada de
      // texto parado no topo.
      final framed = r.screens.firstWhere((s) => s.className == 'FramedDetailScreen');
      expect(framed.code, contains('form.titleBar = '));
      expect(framed.code, contains('form.largeTitle = '));
      expect(framed.code, contains("form.caption = 'Avisos';"));
      expect(framed.code, contains('inTitleBar = true'));
      expect(framed.code, isNot(contains('TituloGrande')));
    });

    test('um SizedBox sem filho fica com 0 na medida que não tem (o shrink, só a largura numa coluna)', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text('A'),
        const SizedBox.shrink(),
        const Text('B'),
        const SizedBox(width: 40),
        const Text('C'),
        const SizedBox(),
        const Text('D'),
        SizedBox(height: kGap),
        const Text('E'),
        const SizedBox.expand(),
      ],
    );
  }
}

const double kGap = 12;
""").screens.single;
      final spacers = s.form.descendants.where((c) => c.name.startsWith('Spacer')).toList();
      expect(spacers, hasLength(5));
      expect([spacers[0].props['Width'], spacers[0].props['Height']], [0, 0], reason: 'SizedBox.shrink()');
      expect([spacers[1].props['Width'], spacers[1].props['Height']], [40, 0], reason: 'SizedBox(width: 40)');
      expect([spacers[2].props['Width'], spacers[2].props['Height']], [0, 0], reason: 'SizedBox()');
      expect(spacers[3].props['Height'], isNot(0), reason: 'height: kGap está escrita: não some');
      expect(spacers[4].props['Height'], 8, reason: 'o .expand fica como estava');
    });

    test('o controller que começa com o valor de um parâmetro passa esse texto ao campo', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key, required this.name});
  final String name;

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  late final _name = TextEditingController(text: widget.name);

  @override
  Widget build(BuildContext context) {
    return TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nome'));
  }
}
""").screens.single;
      // (o parâmetro `name` passa a `nameValue`: o TForm já tem um `name`)
      expect(s.code, matches(RegExp(r'edit\w*\.text = nameValue;')), reason: s.code);
    });

    test('o texto do controller vem antes do initState: uma atribuição lá ganha', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key, required this.title});
  final String title;

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  late final _c = TextEditingController(text: widget.title);

  @override
  void initState() {
    super.initState();
    _c.text = 'guardado';
  }

  @override
  Widget build(BuildContext context) => TextField(controller: _c);
}
""").screens.single;
      final start = s.code.indexOf(RegExp(r'edit\w*\.text = title\w*;'));
      final saved = s.code.indexOf(RegExp(r"edit\w*\.text = 'guardado';"));
      expect(start, greaterThan(-1), reason: s.code);
      expect(saved, greaterThan(start), reason: s.code);
    });

    test('a decoração de uma função da app dá a dica ao campo (decorationFunctions)', () {
      const fn = """
import 'package:flutter/material.dart';
InputDecoration fieldDecoration(BuildContext context, String hintText) {
  return InputDecoration(hintText: hintText, border: const OutlineInputBorder());
}
InputDecoration labelled(String label) => InputDecoration(labelText: label);
InputDecoration plain() => const InputDecoration();
""";
      // (e as medidas fixas: a moldura do OutlineInputBorder)
      expect(decorationFunctions(fn), {'fieldDecoration#hint': 1, 'fieldDecoration#outlined': 1, 'labelled#label': 0});
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return TextField(decoration: fieldDecoration(context, 'Enter your API key'));
  }
}
""", cards: decorationFunctions(fn)).screens.single;
      final edit = s.form.descendants.firstWhere((c) => c.type == 'TEdit');
      expect(edit.props['TextHint'], 'Enter your API key');
      expect(edit.props['Outlined'], isTrue);
    });

    test('a decoração do campo nas propriedades do M3: Outlined, BorderRadius, Filled, ContentPadding', () {
      ImportedScreen screen(String field) => importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [$field]);
  }
}
""").screens.single;
      // (o ApiKey do dynamic_theme e a Descrição do form_app: com a moldura do campo denso ficavam
      // 6 a 35 px mais baixos)
      final edit = screen(
        "const TextField(decoration: InputDecoration(border: OutlineInputBorder(borderRadius: "
        "BorderRadius.all(Radius.circular(14))), filled: true, contentPadding: EdgeInsets.all(15)))",
      ).form.descendants.firstWhere((c) => c.type == 'TEdit');
      expect(edit.props['FlutterMetrics'], isTrue);
      expect(edit.props['Outlined'], isTrue);
      expect(edit.props['BorderRadius'], 14);
      expect(edit.props['Filled'], isTrue);
      expect(edit.props['ContentPadding'], 15);
      // o TMemo também, com as medidas do Flutter (era o campo denso, de letra 14)
      final memo = screen(
        "const TextField(maxLines: 5, decoration: InputDecoration(border: OutlineInputBorder(), labelText: 'Descrição'))",
      ).form.descendants.firstWhere((c) => c.type == 'TMemo');
      expect(memo.props['FlutterMetrics'], isTrue);
      expect(memo.props['Outlined'], isTrue);
      expect(memo.props.containsKey('BorderRadius'), isFalse, reason: 'sem raio dado, o do Flutter');
      // uma margem com lados diferentes: um por lado (era a nota, as 3 de um projeto real)
      final sym = screen(
        "const TextField(decoration: InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)))",
      );
      final symEdit = sym.form.descendants.firstWhere((c) => c.type == 'TEdit');
      expect(symEdit.props.containsKey('ContentPadding'), isFalse);
      expect(
        [for (final s in ['Left', 'Top', 'Right', 'Bottom']) symEdit.props['ContentPadding$s']],
        [12, 8, 12, 8],
      );
      expect(sym.todos.join('\n'), isNot(contains('contentPadding')));
      // o only (os lados que faltam são 0) e o zero
      final only = screen(
        "const TextField(decoration: InputDecoration(contentPadding: EdgeInsets.only(left: 4, bottom: 2)))",
      ).form.descendants.firstWhere((c) => c.type == 'TEdit');
      expect([for (final s in ['Left', 'Top', 'Right', 'Bottom']) only.props['ContentPadding$s']], [4, 0, 0, 2]);
      final zero = screen(
        'const TextField(decoration: InputDecoration(contentPadding: EdgeInsets.zero))',
      ).form.descendants.firstWhere((c) => c.type == 'TEdit');
      expect(zero.props['ContentPadding'], 0);
      // o fromLTRB, um por lado
      final ltrb = screen(
        'const TextField(decoration: InputDecoration(contentPadding: EdgeInsets.fromLTRB(1, 2, 3, 4)))',
      ).form.descendants.firstWhere((c) => c.type == 'TEdit');
      expect([for (final s in ['Left', 'Top', 'Right', 'Bottom']) ltrb.props['ContentPadding$s']], [1, 2, 3, 4]);
      // um ternário que acaba no EdgeInsets.zero não é o zero: fica a nota, não 0
      final cond = screen(
        'TextField(decoration: InputDecoration(contentPadding: 1 > 0 ? const EdgeInsets.all(8) : EdgeInsets.zero))',
      );
      expect(cond.form.descendants.firstWhere((c) => c.type == 'TEdit').props.containsKey('ContentPadding'), isFalse);
      // um valor do código não tem conversão: fica a nota
      final live = screen(
        'TextField(decoration: InputDecoration(contentPadding: EdgeInsets.all(MediaQuery.sizeOf(context).width / 20)))',
      );
      expect(live.todos.join('\n'), contains('não é um EdgeInsets com números escritos'));
      // o filled com fillColor: a cor vai para a Color do campo
      final fill = screen(
        "const TextField(decoration: InputDecoration(filled: true, fillColor: Colors.amber))",
      ).form.descendants.firstWhere((c) => c.type == 'TEdit');
      expect(fill.props['Filled'], isTrue);
      expect(fill.props['Color'], isNotNull);
    });

    test('a função de decoração da app com raio e margem (o ApiKey) dá as medidas ao campo', () {
      const fn = """
import 'package:flutter/material.dart';
InputDecoration textFieldDecoration(BuildContext context, String hintText) => InputDecoration(
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  contentPadding: const EdgeInsets.all(15),
  hintText: hintText,
);
""";
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return TextField(decoration: textFieldDecoration(context, 'Enter your API key'));
  }
}
""", cards: decorationFunctions(fn)).screens.single;
      final edit = s.form.descendants.firstWhere((c) => c.type == 'TEdit');
      expect(edit.props['TextHint'], 'Enter your API key');
      expect(edit.props['Outlined'], isTrue);
      expect(edit.props['BorderRadius'], 14);
      expect(edit.props['ContentPadding'], 15);
    });

    test('um TextField de várias linhas com maxLength leva o contador no TMemo (ShowCounter)', () {
      ImportedScreen screen(String field) => importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [$field]);
  }
}
""").screens.single;
      final memo = screen('const TextField(maxLines: 4, maxLength: 120)').form.descendants.firstWhere((c) => c.type == 'TMemo');
      expect(memo.props['MaxLength'], 120);
      expect(memo.props['ShowCounter'], isTrue);
      // escondido com counterText: '' fica sem contador, como no campo de uma linha
      final hidden = screen(
        "const TextField(maxLines: 4, maxLength: 120, decoration: InputDecoration(counterText: ''))",
      ).form.descendants.firstWhere((c) => c.type == 'TMemo');
      expect(hidden.props.containsKey('ShowCounter'), isFalse);
    });

    test('ListTile num for com CircleAvatar(child: Icon(icon)): o AvatarIcon dado no código', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [(Icons.content_cut, 'Serviços'), (Icons.payments, 'Despesas')];
    return ListView(
      children: [
        for (final (icon, title) in items)
          ListTile(leading: CircleAvatar(child: Icon(icon)), title: Text(title)),
      ],
    );
  }
}
""").screens.single;
      // (o uma app real, FormMore: as linhas ficavam painéis, com o ícone de 24 em vez do avatar)
      expect(s.code, contains('.avatarIcon = icon;'), reason: s.code);
      // um nome com "icon" que não é um ícone (`iconName`, uma String) não vai para o avatarIcon
      final named = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [('a', 'Serviços')];
    return ListView(
      children: [
        for (final (iconName, title) in items)
          ListTile(leading: CircleAvatar(child: Icon(iconName)), title: Text(title)),
      ],
    );
  }
}
""").screens.single;
      expect(named.code, isNot(contains('.avatarIcon = iconName;')));
    });

    test('ListTile com CircleAvatar(child: Icon(x)): o AvatarIcon do TListTile', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        ListTile(leading: CircleAvatar(backgroundColor: Colors.blue, child: Icon(Icons.person)), title: Text('Clientes')),
      ],
    );
  }
}
""").screens.single;
      // (as linhas do uma app real, FormMore ficavam painéis, com o ícone de 24 em vez do avatar)
      final tile = s.form.descendants.firstWhere((c) => c.type == 'TListTile');
      expect(tile.props['AvatarIcon'], 'person');
      expect(tile.props['AvatarColor'], isNotNull);
    });

    test('o suffixIcon que é um widget do ficheiro a devolver um IconButton dá o SuffixIcon e o clique', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  final _text = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return TextField(controller: _text, decoration: InputDecoration(suffixIcon: _ClearButton(controller: _text)));
  }
}

class _ClearButton extends StatelessWidget {
  const _ClearButton({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => IconButton(icon: const Icon(Icons.clear), onPressed: () => controller.clear());
}
""").screens.single;
      final edit = s.form.descendants.firstWhere((c) => c.type == 'TEdit');
      expect(edit.props['SuffixIcon'], 'clear');
      expect(edit.events['OnSuffixClick'], isNotNull);
      final handler = RegExp('void ${edit.events['OnSuffixClick']}\\(TComponent sender\\) \\{([^}]*)\\}')
          .firstMatch(s.code);
      expect(handler?[1], contains('${edit.name[0].toLowerCase()}${edit.name.substring(1)}.clear()'), reason: s.code);
    });

    test('a TabBar no bottom da AppBar, sem páginas: as abas no topo (TabsOnly; num host se a regra não a cobre)', () {
      String src(String extra) => """
import 'package:flutter/material.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 2, vsync: this);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Livros'),
        bottom: TabBar(
          controller: _tabs,$extra
          tabs: const [Tab(text: 'Um', icon: Icon(Icons.people)), Tab(text: 'Dois', icon: Icon(Icons.list))],
        ),
      ),
      body: const Text('Corpo'),
    );
  }
}
""";
      // (desde a fase 2: com o controller do ecrã e abas escritas, um TPageControl com TabsOnly)
      final s = importFlutterSource(src('')).screens.single;
      final abas = s.form.children.firstWhere((c) => c.type == 'TPageControl');
      expect(abas.props['Align'], 'alTop');
      expect(abas.props['TabsOnly'], isTrue);
      expect(abas.props['Height'], 74);
      // (com o que a regra não cobre, uma cor, fica num host no topo, como antes)
      final h = importFlutterSource(src('\n          labelColor: Colors.red,')).screens.single;
      final host = h.form.children.firstWhere((c) => c.type == 'TWidgetHost');
      expect(host.props['Align'], 'alTop');
      expect(host.props['Height'], 72);
      expect(h.code, contains('TabBar('));
    });

    test('o ecrã que se embrulha no próprio DefaultTabController: a barra e o corpo, sem o ramo do build', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, this.tabs = const [Tab(text: 'Um'), Tab(text: 'Dois')]});
  final List<Widget> tabs;

  @override
  Widget build(BuildContext context) {
    if (DefaultTabController.maybeOf(context) == null) {
      return DefaultTabController(length: tabs.length, child: Builder(builder: build));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Separadores'), bottom: TabBar(tabs: tabs)),
      body: const Center(child: Text('Corpo')),
    );
  }
}
""").screens.single;
      // (o ramo do `if` chamava o build outra vez: um host com o ecrã inteiro por baixo da barra)
      expect(s.code, isNot(contains('DemoScreen(')));
      final hosts = s.form.descendants.where((c) => c.type == 'TWidgetHost').toList();
      expect(hosts, hasLength(1));
      expect(hosts.single.props['Align'], 'alTop');
      expect(hosts.single.props['Height'], 48);
      // a TabBar do host tem o controlador de que o ecrã se embrulhava
      expect(s.code, contains('DefaultTabController(length: tabs.length, child: TabBar(tabs: tabs))'));
      expect(s.form.descendants.any((c) => c.type == 'TLabel' && c.props['Caption'] == 'Corpo'), isTrue);
    });

    test('o mesmo embrulho com páginas (TabBarView): fica como estava, o ramo num host', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (DefaultTabController.maybeOf(context) == null) {
      return DefaultTabController(length: 2, child: Builder(builder: build));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Separadores'), bottom: const TabBar(tabs: [Tab(text: 'Um'), Tab(text: 'Dois')])),
      body: const TabBarView(children: [Text('um'), Text('dois')]),
    );
  }
}
""").screens.single;
      expect(s.code, contains('DemoScreen('));
    });

    test('a NavigationBar com destinos de um for vai para um host no fundo; o FAB num host fica no canto', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, this.own = false});
  final bool own;
  static const _tabs = [(icon: Icons.home, label: 'Início'), (icon: Icons.list, label: 'Mais')];

  @override
  Widget build(BuildContext context) {
    final fab = own ? null : FloatingActionButton.extended(onPressed: () {}, label: const Text('Novo'));
    return Scaffold(
      body: const Text('Corpo'),
      floatingActionButton: fab,
      bottomNavigationBar: NavigationBar(
        destinations: [for (final t in _tabs) NavigationDestination(icon: Icon(t.icon), label: t.label)],
      ),
    );
  }
}
""").screens.single;
      // (a barra é nativa: o for sobre a lista constante dá um TNavItem por registo)
      final nav = s.form.children.firstWhere((c) => c.type == 'TNavigationBar');
      expect(nav.props['Align'], 'alBottom');
      expect(
        [for (final i in nav.children) (i.props['Caption'], i.props['Icon'])],
        [('Início', 'home'), ('Mais', 'list')],
      );
      final hosts = s.form.children.where((c) => c.type == 'TWidgetHost').toList();
      final fab = hosts.firstWhere((c) => c.props['Anchors'] != null);
      expect([fab.props['Left'], fab.props['Width']], [144, 240]);
      expect(s.code, contains('Align(alignment: Alignment.bottomRight, child: fab)'));
    });

    test('um widget só com child à volta do Scaffold: a página é o Scaffold (barra e FAB)', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Notice(
      child: Scaffold(
        appBar: AppBar(title: const Text('Fotografias')),
        body: const Text('Procura com o botão'),
        floatingActionButton: FloatingActionButton(onPressed: () {}, child: const Icon(Icons.search)),
      ),
    );
  }
}
""").screens.single;
      expect(s.form.props['TitleBar'], isTrue);
      expect(s.form.props['Caption'], 'Fotografias');
      expect(s.form.descendants.where((c) => c.props['Icon'] == 'search'), hasLength(1));
      expect(s.todos.join('\n'), contains('`Notice` à volta do Scaffold'));
    });

    test('a largura de um SizedBox numa constante conta (o cartão estreito)', () {
      final s = importFlutterSource(
        """
import 'package:flutter/material.dart';

const double cardWidth = 115;

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Wrap(children: [SizedBox(width: cardWidth, child: Card(child: Text('Elevado')))]);
  }
}
""",
        cards: const {'cardWidth#num': 115},
      ).screens.single;
      final card = s.form.descendants.singleWhere((c) => c.props['Width'] == 115);
      // (é o próprio cartão, e uma caixa com a largura, não uma linha que encolhe: a coluna de
      // dentro estica-se a ela)
      expect(card.props['Elevation'], isNotNull);
      expect(
        s.form.descendants.where((c) => c.props['Direction'] == 'fdRow' && c.props['AutoSize'] == true),
        isEmpty,
      );
    });

    test('um Material do tipo cartão é um cartão; com elevação e sem tipo, atravessa-se', () {
      Iterable<Map<String, Object?>> cards(String body) => importFlutterSource(
        """
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return $body;
  }
}
""",
      ).screens.single.form.descendants.map((c) => c.props).where((p) => p.containsKey('Elevation'));
      final card = cards("const Material(type: MaterialType.card, child: Text('Nível'))");
      expect(card, hasLength(1));
      expect(card.single['Elevation'], 0); // (sem elevação, como no Flutter)
      expect(cards("const Material(elevation: 8, child: Text('Barra'))"), isEmpty);
    });

    test('um TMemo sem minLines começa com as linhas do Flutter (maxLines, ou 1 com null)', () {
      Object? minLines(String field) => importFlutterSource(
        """
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const $field;
  }
}
""",
      ).screens.single.form.descendants.singleWhere((c) => c.type == 'TMemo').props['MinLines'];
      expect(minLines('TextField(maxLines: 5)'), 5);
      expect(minLines('TextField(maxLines: null)'), 1);
      expect(minLines('TextField(maxLines: 6, minLines: 2)'), 2);
    });

    test('um campo de várias linhas (TMemo) fica com o rótulo e a dica', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TextField(
      maxLines: 5,
      decoration: InputDecoration(labelText: 'Description', hintText: 'Enter a description...'),
    );
  }
}
""").screens.single;
      final memo = s.form.descendants.firstWhere((c) => c.type == 'TMemo');
      expect(memo.props['LabelText'], 'Description');
      expect(memo.props['TextHint'], 'Enter a description...');
    });

    test('um carrossel num host enche a coluna que não estica (Align alTop)', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Carrossel'),
          ConstrainedBox(
            constraints: const BoxConstraints.tightFor(height: 150),
            child: CarouselView(itemExtent: 180, children: List<Widget>.generate(20, (i) => Text('Item \$i'))),
          ),
        ],
      ),
    );
  }
}
""").screens.single;
      final host = s.form.descendants.firstWhere((c) => c.type == 'TWidgetHost');
      expect(host.props['Align'], 'alTop', reason: 'o carrossel enche a largura');
    });

    test('F7: uma moldura num formulário que já tem AppBar não lhe mexe na barra', () {
      final r = importFlutterSource(
        """
import 'package:flutter/material.dart';
import '../widgets/paginas.dart';

class HostedDetailScreen extends StatelessWidget {
  const HostedDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('Início')), body: const _DetailView());
  }
}

class _DetailView extends StatefulWidget {
  const _DetailView();

  @override
  State<_DetailView> createState() => _DetailViewState();
}

class _DetailViewState extends State<_DetailView> {
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: Text('A carregar'));
    return ActionsTitlePage(
      title: 'Avisos',
      actions: [IconButton(icon: const Icon(Icons.share), onPressed: () => setState(() => _loading = true))],
      slivers: const [SliverToBoxAdapter(child: Text('Corpo'))],
    );
  }
}
""",
        sourceImport: '../screens/hosted.dart',
        cards: cardIndex('tool/banco/padroes'),
      );
      final s = r.screens.single;
      expect(s.form.props['TitleBar'], isTrue);
      expect(s.form.props['Caption'], 'Início');
      expect(s.code, contains('extends TFrame'), reason: 'a vista do detalhe é uma moldura');
      expect(s.code, isNot(contains('form.titleBar')), reason: 'a barra do formulário não se desliga');
      expect(s.code, isNot(contains('form.largeTitle')));
    });

    test('F2: com uma AppBar já lá, o título grande fica um texto parado, com uma nota', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Painel')),
      body: CustomScrollView(
        slivers: [
          const SliverAppBar.large(title: Text('Avisos')),
          const SliverToBoxAdapter(child: Text('Corpo')),
        ],
      ),
    );
  }
}
""").screens.single;
      expect(s.form.props.containsKey('LargeTitle'), isFalse);
      expect(s.form.props['Caption'], 'Painel');
      final label = s.form.descendants.firstWhere((c) => c.props['Caption'] == 'Avisos');
      expect(label.type, 'TLabel');
      expect(label.props['Font.Size'], 28);
      // a altura de linha do headlineMedium da SliverAppBar.large (28 × 1,29)
      expect(label.props['Font.LineHeight'], 36.12);
      // o espaço que a SliverAppBar.large deixa por baixo do título (expandedTitlePadding: 28)
      final holder = s.form.descendants.firstWhere((c) => c.children.contains(label));
      expect(holder.props['PaddingBottom'], 28);
      expect(s.todos.where((t) => t.contains('título grande')), hasLength(1));
      expect(s.form.descendants.where((c) => c.type.startsWith('_')), isEmpty);
    });

    test('a AppBar do Flutter tem 56 de altura, ou o toolbarHeight: TitleBarHeight', () {
      expect(of('titulo_grande.dart', 'PlainBarScreen').form.props['TitleBarHeight'], 56);
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(toolbarHeight: 72, title: const Text('Alta')),
      body: const Text('Corpo'),
    );
  }
}
""").screens.single;
      expect(s.form.props['TitleBarHeight'], 72);
    });

    test('I1: um widget da app que devolve um Card passa a cartão, com a margem de dentro', () {
      final source = File('tool/banco/padroes/lib/screens/larguras_tenda.dart').readAsStringSync();
      final known = (maxWidthIndex('tool/banco/padroes'), cardIndex('tool/banco/padroes'));
      expect(known.$2['TitledSection'], 12);
      // a lista da app tem a margem por fora da largura máxima
      expect(known.$1['WideList'], 820);
      expect(known.$1.containsKey('WideList#outer'), isTrue);
      final s = importFlutterSource(
        source,
        sourceImport: '../screens/larguras_tenda.dart',
        maxWidths: known.$1,
        cards: known.$2,
      ).screens.firstWhere((s) => s.className == 'WideSectionsScreen');
      final sections = s.form.descendants.where((c) => c.props['Elevation'] == 1).toList();
      expect(sections, hasLength(2));
      expect(sections.map((c) => c.type).toSet(), {'TFlowPanel'});
      expect(sections.first.props['Padding'], 12);
      // (a cor de omissão do Card do Material 3: surfaceContainerLow)
      expect(sections.first.props['Color'], 'clSurfaceContainerLow');
      // 820 de conteúdo mais os 12 de margem de cada lado (o fromLTRB(12, 12, 12, 96) do ListView
      // do WideList, que o índice lê; antes ficava a margem de omissão, 16)
      final page = s.form.descendants.firstWhere((c) => c.props['MaxContentWidth'] != null);
      expect(page.props['MaxContentWidth'], 844);
      expect([page.props['Padding'], page.props['PaddingBottom']], [12, 96]);
    });

    test('os estilos do tema não ligam o negrito; o fontWeight de 600 ou mais, sim', () {
      final plain = of('letras_tema.dart', 'ThemeTextsScreen');
      final labels = plain.form.descendants.where((c) => c.type == 'TLabel').toList();
      expect(labels.where((c) => c.props['Font.Bold'] == true), isEmpty);
      expect(labels.firstWhere((c) => c.props['Caption'] == 'Cabeçalho médio').props['Font.Size'], 28);
      final weighted = of('letras_tema.dart', 'WeightedTextsScreen');
      Object? bold(String caption) =>
          weighted.form.descendants.firstWhere((c) => c.props['Caption'] == caption).props['Font.Bold'];
      expect(bold('Título carregado'), true);
      expect(bold('Título seiscentos'), true);
      expect(bold('Título normal'), false);
      expect(bold('Solto carregado'), true);
      // O peso exato: 500 nos titleMedium, titleSmall e label* do tema; nada nos headline* e no
      // titleLarge; o do código quando o pede (o 700 é o negrito, o 400 é o normal).
      Object? weight(ImportedScreen s, String caption) =>
          s.form.descendants.firstWhere((c) => c.props['Caption'] == caption).props['Font.Weight'];
      expect(weight(plain, 'Título médio'), 500);
      expect(weight(plain, 'Título pequeno'), 500);
      expect(weight(plain, 'Título grande'), isNull);
      expect(weight(plain, 'Cabeçalho médio'), isNull);
      expect(weight(weighted, 'Título seiscentos'), 600);
      expect(weight(weighted, 'Título carregado'), isNull);
      expect(weight(weighted, 'Título normal'), isNull, reason: 'o w400 tira o 500 do titleMedium');
    });

    test('a imagem cujo errorBuilder devolve um SizedBox vazio leva HideWhenEmpty (e AutoSize)', () {
      for (final name in ['BrokenBytesScreen', 'MissingPhotoScreen']) {
        final image = of('imagens_vazias.dart', name).form.descendants.firstWhere((c) => c.type == 'TImage');
        expect(image.props['HideWhenEmpty'], true, reason: name);
        // width: double.infinity sem height: a altura é a das proporções da imagem
        expect(image.props['AutoSize'], true, reason: name);
      }
    });

    test('M1: a faixa das abas de um widget da app (margens e altura) vai para o TPageControl', () {
      final widths = maxWidthIndex('tool/banco/padroes');
      expect(widths['CenteredTabs#tabMargin'], 20);
      expect(widths['CenteredTabs#tabHeight'], 40);
      expect(widths['CenteredTabs#tabTop'], 8);
      expect(widths['CenteredTabs#tabBottom'], 14);
      final source = File('tool/banco/padroes/lib/screens/musica_tenda.dart').readAsStringSync();
      final tabs = importFlutterSource(source, sourceImport: '../screens/musica_tenda.dart', maxWidths: widths).screens
          .firstWhere((s) => s.className == 'CenteredTabsScreen')
          .form
          .descendants
          .firstWhere((c) => c.type == 'TPageControl');
      expect(tabs.props['TabBarMargin'], 20);
      expect(tabs.props['TabBarHeight'], 40);
      expect(tabs.props['TabBarMarginTop'], 8);
      expect(tabs.props['TabBarMarginBottom'], 14);
      expect(tabs.props['TabBarMaxWidth'], 552);
    });

    test('os botões e os campos do Material levam as medidas do Flutter; o labelText vai para o rótulo', () {
      final buttons = of('medidas_flutter.dart', 'MetricsButtonsScreen').form.descendants;
      final btns = buttons.where((c) => c.type == 'TButton').toList();
      expect(btns.map((c) => c.props['Style']), ['bsText', 'bsFilled', 'bsElevated', 'bsOutlined']);
      expect(btns.map((c) => c.props['FlutterMetrics']), everyElement(isTrue));
      expect(btns.map((c) => c.props['AutoSize']), everyElement(isTrue));
      final fields = of(
        'medidas_flutter.dart',
        'MetricsFieldsScreen',
      ).form.descendants.where((c) => c.type == 'TEdit').toList();
      expect(fields.map((c) => c.props['FlutterMetrics']), [true, true]);
      expect(fields.map((c) => c.props['LabelText']), ['Nome', null]);
      expect(fields.map((c) => c.props['TextHint']), [null, 'Procurar']);
      // O FAB tem outra forma: fica sem as medidas dos botões.
      final fab = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [FloatingActionButton(onPressed: () {}, child: const Text('Mais'))]);
  }
}
""").screens.single.form.descendants.firstWhere((c) => c.type == 'TButton');
      expect(fab.props.containsKey('FlutterMetrics'), isFalse);
    });

    test('a secção da app com ícones ao lado do título: a linha vem com o TIcon e a dica', () {
      final s = of('secao_icone.dart', 'InfoSectionScreen');
      final row = s.form.descendants.firstWhere((c) => c.name == 'LinhaTitulo');
      expect(row.props['Direction'], 'fdRow');
      expect(row.props['Justify'], 'fjCenter');
      expect(row.children.map((c) => c.type), ['TLabel', 'TIcon']);
      expect(row.children[0].props['Caption'], 'Botões comuns');
      expect(row.children[0].props['Font.Bold'], isNull, reason: 'o titleMedium não é negrito');
      expect(row.children[1].props['Icon'], 'info_outline');
      expect(row.children[1].props['Hint'], 'Usa o TextButton ou o FilledButton');
      expect(row.children[1].props['Width'], 26, reason: '16 do ícone e 5 de margem de cada lado');
      // A linha tem a altura de linha do titleMedium (24), como a Row do Flutter; a secção não
      // tem espaço entre a linha e o cartão, e a margem é a do Padding à cabeça do build (4).
      expect(row.props['Height'], 24);
      final section = s.form.descendants.firstWhere((c) => c.children.contains(row));
      expect(section.props['Gap'], 0);
      expect(section.props['Padding'], 4);
      // O Card onde a secção põe o filho vem à volta dele, com a cor do Card do Material 3.
      final card = s.form.descendants.firstWhere((c) => c.props['BorderRadius'] == 12);
      expect(card.props['Elevation'], 1);
      expect(card.props['Color'], 'clSurfaceContainerLow');
      expect(card.props['Padding'], 16);
      expect(card.children.single.props['Caption'], 'Conteúdo da secção');
    });

    test('ListTile com ícones e textos: um TListTile; com outra coisa ao lado, a linha de antes', () {
      final s = of('linhas_lista.dart', 'ListTilesScreen');
      final tiles = s.form.descendants.where((c) => c.type == 'TListTile').toList();
      expect(tiles.map((c) => c.props['Caption']), ['Ana', 'Rui', 'Só título']);
      expect(tiles.map((c) => c.props['Subtitle']), ['Tesoureira', null, null]);
      expect(tiles[0].props['Icon'], 'person');
      expect(tiles[0].props['TrailingIcon'], 'chevron_right');
      expect(tiles[0].events['OnClick'], isNotNull);
      expect(tiles[1].props['TrailingText'], '3');
      expect(tiles.every((c) => !c.props.containsKey('Height')), isTrue);
      final other = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        ListTile(leading: const CircleAvatar(child: Text('A')), title: const Text('Ana')),
        ListTile(title: const Text('Rui'), tileColor: Colors.red),
      ],
    );
  }
}
""").screens.single.form.descendants;
      expect(other.where((c) => c.type == 'TListTile').map((c) => c.props['AvatarText']), [
        'A',
      ], reason: 'o avatar cabe (AvatarText); a cor de fundo não');
    });

    test('ListView e a Column de um SingleChildScrollView: Gap 0, ou o spacing da Column', () {
      expect(of('linhas_lista.dart', 'PlainListScreen').form.children.single.props['Gap'], 0);
      expect(of('linhas_lista.dart', 'SpacedColumnScreen').form.children.single.props['Gap'], 12);
    });

    test('a linha dos botões de um diálogo tem a altura deles, para abrir também como página', () {
      final source = File('tool/banco/padroes/lib/screens/dialogos.dart').readAsStringSync();
      final s = importFlutterSource(
        source,
        sourceImport: '../screens/dialogos.dart',
      ).screens.firstWhere((s) => s.className == 'ConfirmDeleteDialog');
      final bar = s.form.children.firstWhere((c) => c.props['Align'] == 'alBottom');
      expect(bar.props['Height'], 64);
      // o conteúdo com o contentPadding do AlertDialog do M3 com título: 24 dos lados e em baixo, 16 em cima
      final content = s.form.children.firstWhere((c) => c.props['Align'] == 'alClient');
      expect([content.props['Padding'], content.props['PaddingTop']], [24, 16]);
      expect(content.props.containsKey('PaddingVertical'), isFalse);
    });

    test('as peças do Produto: ações na barra, ícones nos campos, botão à direita da linha, margem', () {
      final actions = of('pecas_produto.dart', 'ActionsScreen').form;
      final bar = actions.children.where((c) => c.props['InTitleBar'] == true).toList();
      expect(bar.map((c) => c.type), ['TIconButton', 'TIconButton']);
      expect(bar.map((c) => c.props['Icon']), ['search', 'settings']);
      expect(bar[1].props['Hint'], 'Definições');

      final fields = of(
        'pecas_produto.dart',
        'FieldIconsScreen',
      ).form.descendants.where((c) => c.type == 'TEdit').toList();
      expect(fields[0].props['PrefixIcon'], 'search');
      expect(fields[1].props['SuffixIcon'], 'clear');
      expect(fields[1].events['OnSuffixClick'], isNotNull);
      expect(fields[2].props['PasswordToggle'], true);
      expect(fields[2].props['Password'], true);

      final fav = of('pecas_produto.dart', 'FavoriteTileScreen');
      final tile = fav.form.descendants.firstWhere((c) => c.type == 'TListTile');
      expect(tile.events['OnTrailingClick'], isNotNull);
      expect(fav.code, contains('trailingIcon = _favorite ? Icons.favorite : Icons.favorite_border;'));

      final cards = of('pecas_produto.dart', 'CardsScreen').form.descendants.where((c) => c.props['Elevation'] == 1);
      expect(cards.map((c) => c.props['Margin']), [4, 4]);
    });

    test('o que corta as listas: ListView num sliver, ao centro e por baixo de uma secção', () {
      ImportedScreen screen(String c) {
        final source = File('tool/banco/padroes/lib/screens/slivers_listas.dart').readAsStringSync();
        return importFlutterSource(
          source,
          sourceImport: '../screens/slivers_listas.dart',
        ).screens.firstWhere((s) => s.className == c);
      }

      // num SliverFillRemaining: a secção ssFill dá-lhe a altura do resto da vista, e a lista rola
      // dentro dela, como no original (m4-importador-1-1-17; antes era uma coluna, que com uma lista
      // comprida transbordava: o FormWidgets do cupertino_gallery, 252 px)
      final fill = screen('FillRemainingListScreen').form.descendants;
      final section = fill.firstWhere((c) => c.type == 'TScrollSection' && c.props['Kind'] == 'ssFill');
      expect(section.descendants.where((c) => c.type == 'TScrollBox'), hasLength(1));
      // ao centro com largura máxima, e por baixo do título de uma secção: enche o que sobra
      for (final c in ['CenteredListPageScreen', 'TitledListPageScreen']) {
        final list = screen(c).form.descendants.firstWhere((x) => x.type == 'TScrollBox');
        expect(list.props['Align'], 'alClient', reason: c);
      }
    });

    test('o ícone e a dica de um IconButton que dependem do estado vão para o código', () {
      final s = of('pecas_produto.dart', 'ToggleIconScreen');
      expect(s.code, contains('.icon = _table ? Icons.bar_chart : Icons.table_rows;'));
      expect(s.code, contains(".hint = _table ? 'Ver gráfico' : 'Ver tabela';"));
      expect(s.code, contains('.icon = _dark ? Icons.dark_mode : Icons.light_mode;'));
    });

    test('achados da ronda da Tenda: botão tonal, espaços por filho, cartão com o Padding numa variável', () {
      final tonal = of('medidas_flutter.dart', 'TonalButtonsScreen').form.descendants.where((c) => c.type == 'TButton');
      expect(tonal.map((c) => c.props['Caption']), ['Ler a política completa', 'Mais tarde']);
      expect(tonal.first.props['Icon'], 'open_in_new');
      expect(tonal.map((c) => c.props['Color']), everyElement('clSecondaryContainer'));

      final card = of('linhas_lista.dart', 'NoticeCardScreen').form.children.single;
      expect(card.props['Gap'], 0, reason: 'os espaços ficam como filhos (12, e os 6 e 10 dentro dos ifs)');

      final study = of('linhas_lista.dart', 'StudyCardsScreen');
      expect(study.code, contains('..padding = 0..borderRadius = 12'));
    });

    test('segunda ronda da Tenda: segmentado do Flutter, contador do maxLength, pílula', () {
      final sc = of('medidas_flutter.dart', 'SegmentsCounterScreen').form.descendants;
      final seg = sc.firstWhere((c) => c.type == 'TSegmentedButton');
      expect(seg.props['FlutterMetrics'], isTrue);
      expect(seg.props.containsKey('Height'), isFalse, reason: 'sem altura fixa');
      final field = sc.firstWhere((c) => c.type == 'TEdit');
      expect(field.props['ShowCounter'], isTrue);
      expect(field.props['MaxLength'], 120);
      final pill = of('linhas_lista.dart', 'PillScreen');
      final row = pill.form.descendants.firstWhere((c) => c.props['Direction'] == 'fdRow');
      expect(row.props['Padding'], 10, reason: 'a horizontal');
      expect(row.props['PaddingVertical'], 5, reason: 'a vertical');
    });

    test('o helperText com interpolação vai para o código', () {
      final s = of('medidas_flutter.dart', 'HelperFieldScreen');
      expect(s.code, contains(r".helperText = 'Mínimo $kMinPassword caracteres';"));
    });

    test('margens por lado (PaddingVertical) e o contentPadding das linhas (ContentPadding)', () {
      final s = of('linhas_lista.dart', 'SidePaddingScreen');
      final all = s.form.descendants.toList();
      final card = all.firstWhere((c) => c.props['PaddingVertical'] == 12);
      expect(card.props['Padding'], 14);
      final tile = all.firstWhere((c) => c.type == 'TListTile');
      expect(tile.props['ContentPadding'], 0);
      final row = all.firstWhere((c) => c.name.startsWith('TileCorreio'));
      expect(row.props['Padding'], 0);
      expect(row.props['PaddingVertical'], 8);
    });

    test('numa lista que rola, as margens de cima e de baixo à parte (fromLTRB(16, 8, 16, 24))', () {
      final scroll = of('linhas_lista.dart', 'TopPaddingListScreen').form.children.single;
      expect(scroll.props['Padding'], 16);
      expect(scroll.props['PaddingTop'], 8);
      expect(scroll.props['PaddingBottom'], 24);
      expect(scroll.props.containsKey('PaddingVertical'), isFalse);
    });

    test('margens de cima e de baixo à parte (PaddingTop, PaddingBottom), só as que diferem', () {
      final all = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 16, top: 4, bottom: 20),
          child: Column(children: const [Text('a'), Text('b')]),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
          child: Column(children: const [Text('c'), Text('d')]),
        ),
      ],
    );
  }
}
""").screens.single.form.descendants.toList();
      final a = all.firstWhere((c) => c.props['PaddingTop'] == 4);
      expect([a.props['Padding'], a.props['PaddingBottom']], [16, 20]);
      final b = all.firstWhere((c) => c.props['PaddingTop'] == 0);
      expect(b.props['Padding'], 12);
      expect(b.props.containsKey('PaddingBottom'), isFalse, reason: 'a de baixo é a do Padding');
    });

    test('a linha das ações de um AlertDialog: 24 dos lados e em baixo, 0 em cima, 8 entre botões', () {
      final source = File('tool/banco/padroes/lib/screens/dialogos.dart').readAsStringSync();
      final s = importFlutterSource(
        source,
        sourceImport: '../screens/dialogos.dart',
      ).screens.firstWhere((s) => s.className == 'ConfirmDeleteDialog');
      final bar = s.form.children.firstWhere((c) => c.props['Align'] == 'alBottom');
      expect([bar.props['Padding'], bar.props['PaddingTop'], bar.props['Gap']], [24, 0, 8]);
      expect(bar.props.containsKey('PaddingBottom'), isFalse, reason: 'a de baixo é a do Padding (24)');
      expect(bar.props['Height'], 64, reason: '40 do botão e 24 em baixo');
    });

    test('o avatar de um ListTile (AvatarColor, AvatarText, AvatarImage)', () {
      final tiles = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        ListTile(leading: CircleAvatar(backgroundColor: Colors.teal, child: Text('A')), title: Text('Ana')),
        ListTile(leading: CircleAvatar(backgroundImage: NetworkImage('https://x.pt/r.png')), title: Text('Rui')),
        ListTile(leading: CircleAvatar(backgroundImage: AssetImage('img/eva.png')), title: Text('Eva')),
      ],
    );
  }
}
""").screens.single.form.descendants.where((c) => c.type == 'TListTile').toList();
      expect(tiles, hasLength(3));
      expect(tiles[0].props['AvatarText'], 'A');
      expect(tiles[0].props['AvatarColor'], isNotNull);
      expect(tiles[0].props.containsKey('Icon'), isFalse);
      expect(tiles[1].props['AvatarImage'], 'https://x.pt/r.png');
      expect(tiles[2].props['AvatarImage'], 'img/eva.png');
    });

    test('RadioListTile, num RadioGroup ou com o groupValue, → TListTile com tcRadio e GroupName', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  String petType = 'Dog';
  int size = 1;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        RadioGroup(
          groupValue: petType,
          onChanged: (value) {
            setState(() {
              petType = value!;
            });
          },
          child: Column(
            children: [
              RadioListTile<String>(title: const Text('Dog'), value: 'Dog'),
              RadioListTile<String>(title: const Text('Cat'), value: 'Cat'),
            ],
          ),
        ),
        RadioListTile<int>(
          title: const Text('Pequeno'),
          value: 1,
          groupValue: size,
          onChanged: (v) => setState(() => size = v!),
        ),
      ],
    );
  }
}
""").screens.single;
      final tiles = s.form.descendants.where((c) => c.type == 'TListTile').toList();
      expect(tiles.map((c) => c.props['Caption']), ['Dog', 'Cat', 'Pequeno']);
      expect(tiles.map((c) => c.props['Control']), everyElement('tcRadio'));
      expect(tiles.map((c) => c.props['GroupName']), ['petType', 'petType', 'size']);
      expect(tiles.map((c) => c.events['OnChange']), everyElement(isNotNull));
      expect(s.code, contains(".checked = petType == 'Dog';"));
      expect(s.code, contains('.checked = size == 1;'));
      expect(s.code, contains("petType = 'Dog';"));
      expect(s.code, contains('size = 1'));
      expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), isEmpty);
    });

    test('a BottomAppBar do Scaffold (bottomNavigationBar) → barra em baixo com o conteúdo', () {
      const bar = """
      bottomNavigationBar: BottomAppBar(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            Expanded(child: TextField(controller: controller)),
            IconButton(onPressed: () {}, icon: const Icon(Icons.send)),
          ],
        ),
      ),""";
      ImportedScreen import(String build) => importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  final controller = TextEditingController();
  final ValueNotifier<int> messages = ValueNotifier(0);

  @override
  Widget build(BuildContext context) {
    $build
  }
}
""").screens.single;
      final top = import('return Scaffold(appBar: AppBar(title: const Text(\'Chat\')), body: const Text(\'x\'),$bar);');
      final nested = import(
        'return AnimatedBuilder(animation: messages, builder: (context, child) { return Scaffold('
        'appBar: AppBar(title: const Text(\'Chat\')), body: Text(messages.value.toString()),$bar); });',
      );
      for (final s in [top, nested]) {
        final panel = s.form.descendants.firstWhere((c) => c.name.startsWith('BarraBaixo'));
        expect(panel.props['Height'], 80);
        expect(panel.props['Padding'], 8);
        expect(panel.props['Color'], 'clSurfaceContainer');
        expect(panel.descendants.map((c) => c.type), containsAll(['TEdit', 'TIconButton']));
        expect(s.todos.where((t) => t.contains('bottomNavigationBar')), isEmpty);
      }
      expect(top.form.descendants.firstWhere((c) => c.name.startsWith('BarraBaixo')).props['Align'], 'alBottom');
    });

    // m4-importador-1-2-21, grupo F: o ScaffoldExample3 do material_ui tem o recorte para o botão
    // flutuante (`shape: CircularNotchedRectangle()`). A barra não se convertia e o corpo centrado
    // descia 40 (metade dos 80 que faltavam em baixo).
    test('a BottomAppBar com o recorte do botão flutuante (shape, notchMargin) também é barra, com uma nota', () {
      final s = importFlutterSource('''
import 'package:flutter/material.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sample Code')),
      body: Center(child: Text('You have pressed the button \$_count times.')),
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 6,
        child: Container(height: 50.0),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => setState(() {
          _count++;
        }),
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}
''').screens.single;
      final panel = s.form.descendants.firstWhere((c) => c.name.startsWith('BarraBaixo'));
      expect(panel.props['Height'], 80);
      expect(panel.props['Color'], 'clSurfaceContainer');
      expect(s.todos.where((t) => t.contains('bottomNavigationBar')), isEmpty, reason: s.todos.join('\n'));
      final nota = s.todos.where((t) => t.contains('recorte')).toList();
      expect(nota, hasLength(1), reason: s.todos.join('\n'));
      expect(nota.single, isNot(contains('`')));
    });

    test('o estilo do tema escrito em várias linhas (Theme.of(context)\\n.textTheme\\n.titleLarge)', () {
      final label = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Text('Earlier',
        style: Theme.of(context)
            .textTheme
            .titleLarge
            ?.copyWith(fontWeight: FontWeight.w800));
  }
}
""").screens.single.form.descendants.singleWhere((c) => c.type == 'TLabel');
      expect(label.props['Font.Size'], 22);
      expect(label.props['Font.LineHeight'], isNotNull);
    });

    test('um ícone numa caixa de tamanho fixo fica ao meio dela (Container 64×64 com Icon 32)', () {
      final box = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(22)),
        child: const ExcludeSemantics(child: Icon(Icons.lock_outline, size: 32)),
      ),
    );
  }
}
""").screens.single.form.descendants.firstWhere((c) => c.props['Height'] == 64);
      expect([box.props['Justify'], box.props['AlignItems'], box.props['AutoSize']], ['fjCenter', 'faCenter', false]);
      expect(box.children.single.type, 'TIcon');
    });

    test('Avisos: o if ...[ ] dentro de um body = [...], o texto com MaxLines numa coluna que não estica', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.empty, required this.old});

  final bool empty;
  final bool old;

  @override
  Widget build(BuildContext context) {
    List<Widget> body;
    if (empty) {
      body = const [SliverToBoxAdapter(child: Text('Nada'))];
    } else {
      body = [
        const SliverToBoxAdapter(child: Text('Topo')),
        if (old) ...[
          const SliverToBoxAdapter(child: Text('Anteriores')),
          const SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text('Uma prévia comprida', maxLines: 3, overflow: TextOverflow.ellipsis)],
            ),
          ),
        ],
      ];
    }
    return CustomScrollView(slivers: [const SliverToBoxAdapter(child: Text('Estado')), ...body]);
  }
}
""").screens.single;
      // o grupo do if ...[ ] dentro da lista do body: sem o 8 de omissão
      final groups = s.form.descendants.where((c) => c.name.startsWith('Grupo')).toList();
      expect(groups, isNotEmpty);
      expect(groups.map((c) => c.props['Gap']), everyElement(0));
      // o texto com MaxLines numa coluna que não estica: a largura da coluna
      final preview = s.form.descendants.firstWhere((c) => c.props['Caption'] == 'Uma prévia comprida');
      expect([preview.props['MaxLines'], preview.props['Align']], [3, 'alTop']);
    });

    test('o grupo de um if ...[ ] numa coluna que não estica tem a largura dela e alinha como ela', () {
      final group = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.preview});

  final String preview;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Título'),
        if (preview.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(preview, maxLines: 3, overflow: TextOverflow.ellipsis),
        ],
      ],
    );
  }
}
""").screens.single.form.descendants.firstWhere((c) => c.name.startsWith('Grupo'));
      expect([group.props['Align'], group.props['AlignItems']], ['alTop', 'faStart']);
    });

    test('espaço entre letras do tema, altura mínima do botão e limite de linhas do texto', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      children: [
        Text('Corpo grande', style: theme.textTheme.bodyLarge),
        Text('Título', style: theme.textTheme.titleLarge),
        Text('Largo', style: const TextStyle(fontSize: 14, letterSpacing: 1.2)),
        Text('Prévia comprida', maxLines: 3, overflow: TextOverflow.ellipsis),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: () {},
          child: const Text('Entrar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () {},
          child: const Text('Enviar'),
        ),
      ],
    );
  }
}
""").screens.single;
      Map<String, Object?> p(String caption) =>
          s.form.descendants.firstWhere((c) => c.props['Caption'] == caption).props;
      expect(p('Corpo grande')['Font.LetterSpacing'], 0.5);
      expect(p('Título').containsKey('Font.LetterSpacing'), isFalse, reason: 'o titleLarge tem 0');
      expect(p('Largo')['Font.LetterSpacing'], 1.2);
      expect(p('Prévia comprida')['MaxLines'], 3);
      expect(p('Entrar')['MinHeight'], 52);
      expect(p('Enviar')['MinHeight'], 48);
    });

    test('uma cor do esquema guardado numa variável (final scheme = …colorScheme) é convertida', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: const [Icon(Icons.event_busy), Text('Encerrado')]),
    );
  }
}
""").screens.single;
      final pill = s.form.descendants.firstWhere((c) => c.props['BorderRadius'] == 20);
      expect(pill.props['Color'], 'clSurfaceContainerHighest');
      expect(s.todos.where((t) => t.startsWith('Cor ')), isEmpty);
    });

    test('o título grande de uma página com returns antecipados vai para o formulário (barra e LargeTitle)', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return const Center(child: Text('Indisponível'));
    return CustomScrollView(
      slivers: [
        const SliverAppBar.large(title: Text('Avisos')),
        const SliverToBoxAdapter(child: Text('Primeiro aviso')),
      ],
    );
  }
}
""").screens.single;
      expect(s.form.props['TitleBar'], isTrue);
      expect(s.form.props['LargeTitle'], 'ltLarge');
      expect(s.form.props['Caption'], 'Avisos');
      expect(s.form.descendants.map((c) => c.props['Caption']), isNot(contains('Avisos')));
    });

    test('ListTile em linha de painel: o subtítulo que é uma coluna tem a largura; 72 com duas linhas', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Correio'),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [Text('Verificado agora'), Text('Detalhe comprido')],
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Envio'),
          subtitle: const Text('Início: 10:00'),
          trailing: StatePill(label: 'ok'),
        ),
      ],
    );
  }
}
""").screens.single;
      final rows = s.form.descendants
          .where((c) => c.name.startsWith('Tile') && c.props['Direction'] == 'fdRow')
          .toList();
      expect(rows, hasLength(2));
      final subCol = rows[0].descendants.firstWhere(
        (c) => c.type == 'TFlowPanel' && c.props['Direction'] != 'fdRow' && !c.name.startsWith('TileText'),
      );
      expect(subCol.props['Align'], 'alTop', reason: 'a coluna do subtítulo enche a largura');
      // (o ListTile do Material 3: 8 em cima e em baixo e 72 de altura mínima com subtítulo, com
      // o conteúdo ao centro; um subtítulo de várias linhas passa dos 72)
      for (final r in rows) {
        expect(r.props['PaddingVertical'], 8, reason: '${r.name}: o minVerticalPadding');
        expect(r.props['MinHeight'], 72, reason: '${r.name}: a altura mínima com subtítulo');
      }
    });

    test('a linha de painel de um ListTile só com título tem 56 de altura mínima (48 com dense)', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';
import 'package:demo/widgets/pill.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        ListTile(title: Text('Normal'), trailing: Pill(label: 'a')),
        ListTile(dense: true, title: Text('Denso'), trailing: Pill(label: 'b')),
      ],
    );
  }
}
""").screens.single;
      final rows = s.form.descendants
          .where((c) => c.name.startsWith('Tile') && c.props['Direction'] == 'fdRow')
          .toList();
      expect(rows, hasLength(2));
      expect(rows[0].props['MinHeight'], 56);
      expect(rows[1].props['MinHeight'], 48);
    });

    test('ConstrainedBox(constraints: BoxConstraints(minHeight: 72)) à volta de uma Row dá o MinHeight', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: const Row(children: [Icon(Icons.info_outline), Text('Linha')]),
        ),
      ],
    );
  }
}
""").screens.single;
      final row = s.form.descendants.firstWhere((c) => c.props['Direction'] == 'fdRow');
      expect(row.props['MinHeight'], 72);
    });

    test('Estudos: a margem por lado de um widget da app e as listas de um for sem espaço', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.sections});

  final List<List<String>> sections;

  @override
  Widget build(BuildContext context) {
    return AppList(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        for (final section in sections) ...[
          const Text('Série'),
          for (final s in section) StudyTile(name: s),
        ],
      ],
    );
  }
}
""").screens.single;
      final list = s.form.children.single;
      expect([list.props['Padding'], list.props['PaddingTop'], list.props['PaddingBottom']], [16, 8, 24]);
      // as Listas dos for e o grupo de cada item: sem o 8 de omissão
      final made = s.form.descendants.where((c) => c.name.startsWith('Lista')).toList();
      expect(made, isNotEmpty);
      expect(made.map((c) => c.props['Gap']), everyElement(0));
      expect(s.code, isNot(contains('..gap = 8')));
    });

    test('um Padding à volta de um cartão fica por fora dele (não aumenta o cartão)', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Card(margin: EdgeInsets.zero, child: Text('Estudo')),
        ),
        Text('Seguinte'),
      ],
    );
  }
}
""").screens.single;
      final card = s.form.descendants.firstWhere((c) => c.props['Elevation'] == 1);
      expect(card.props.containsKey('PaddingBottom'), isFalse, reason: 'o cartão não cresce');
      final holder = s.form.descendants.firstWhere((c) => c.children.contains(card));
      expect(holder.props['PaddingBottom'], 8, reason: 'o espaço fica por fora');
    });

    test('uma imagem a toda a largura numa coluna que não estica enche a largura (Align alTop)', () {
      final s = importFlutterSource("""
import 'dart:typed_data';
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.cover});
  final Uint8List cover;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(cover, width: double.infinity, fit: BoxFit.cover),
          ),
        ),
        const Text('Título', textAlign: TextAlign.center),
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text('Quatro semanas de leituras para a preparação do Natal, uma por domingo.'),
        ),
      ],
    );
  }
}
""").screens.single;
      final image = s.form.descendants.firstWhere((c) => c.type == 'TImage');
      expect(image.props['AutoSize'], isTrue);
      final column = s.form.descendants.firstWhere((c) => c.props['AlignItems'] == 'faStart');
      final holder = column.children.firstWhere((c) => c == image || c.descendants.contains(image));
      expect(holder.props['Align'], 'alTop', reason: 'no Flutter a imagem pede a largura toda da coluna');
      // Um texto alinhado à esquerda parte as linhas na largura da coluna (e numa linha fica igual);
      // um texto centrado fica com a largura dele (a toda a largura mudava de sítio).
      final described = column.children.firstWhere(
        (c) => c.descendants.any((d) => '${d.props['Caption']}'.startsWith('Quatro semanas')),
      );
      expect(described.props['Align'], 'alTop', reason: 'a descrição parte na largura da coluna');
      final title = column.children.firstWhere((c) => c.props['Caption'] == 'Título');
      expect(title.props['Align'], isNull, reason: 'o texto centrado fica com a largura dele');
    });

    test('uma coluna à esquerda só com textos continua a encolher ao conteúdo (sem alTop)', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text('Nome'), Padding(padding: EdgeInsets.only(top: 4), child: Text('Função'))],
        ),
        const Spacer(),
        IconButton(onPressed: () {}, icon: const Icon(Icons.edit)),
      ],
    );
  }
}
""").screens.single;
      final column = s.form.descendants.firstWhere((c) => c.props['AlignItems'] == 'faStart');
      for (final c in column.children) {
        expect(c.props['Align'], isNull, reason: '${c.name}: sem um irmão que encha, a coluna não estica');
      }
    });

    test('a imagem a toda a largura dentro do FutureBuilder de um cartão também enche a coluna', () {
      final s = importFlutterSource("""
import 'dart:typed_data';
import 'package:flutter/material.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  final Future<Uint8List?> _cover = Future.value(null);

  @override
  Widget build(BuildContext context) {
    return ListView(children: [_Header(title: 'Série', cover: _cover), const Text('Mensagem')]);
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.cover});
  final String title;
  final Future<Uint8List?> cover;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FutureBuilder<Uint8List?>(
          future: cover,
          builder: (context, snap) {
            final bytes = snap.data;
            if (bytes == null) return const SizedBox.shrink();
            return Image.memory(bytes, width: double.infinity, fit: BoxFit.cover);
          },
        ),
        Text(title),
      ],
    );
  }
}
""").screens.single;
      // (o cartão é feito em código: o painel dos estados do FutureBuilder, que tem a imagem,
      // leva o alTop)
      final holder = RegExp(r'final (\w+) = TFlowPanel\(\)([^\n]*);\n(?:[^\n]*\n)*?\s*\1\.add\(image\w*\);')
          .firstMatch(s.code);
      expect(holder, isNotNull, reason: s.code);
      expect(holder![2], contains('..align = TAlign.alTop'), reason: s.code);
    });

    test('uma margem escrita com uma constante (EdgeInsets.symmetric(vertical: smallSpacing)) conta', () {
      final s = importFlutterSource(
        """
import 'package:flutter/material.dart';

const smallSpacing = 10.0;

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: smallSpacing),
          child: Column(children: const [Text('Botões'), Text('Exemplo')]),
        ),
        Padding(
          padding: const EdgeInsets.all(kOther),
          child: Column(children: const [Text('Outro'), Text('Mais')]),
        ),
      ],
    );
  }
}
""",
        cards: const {'kOther#num': 6},
      ).screens.single;
      final cols = s.form.descendants.where((c) => c.type == 'TFlowPanel' && c.children.length == 2).toList();
      expect([cols[0].props['Padding'], cols[0].props['PaddingVertical']], [0, 10]);
      expect(cols[1].props['Padding'], 6, reason: 'a constante de outro ficheiro, pelo índice');
    });

    test('numa linha: o painel de estados tem a largura do conteúdo; Padding só à direita fica à direita', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.ready});

  final bool ready;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ready
            ? const Padding(padding: EdgeInsets.only(right: 12), child: Icon(Icons.image, size: 72))
            : const SizedBox.shrink(),
        const Expanded(child: Text('Título do estudo')),
      ],
    );
  }
}
""").screens.single;
      final states = s.form.descendants.firstWhere((c) => c.name.startsWith('Estados'));
      expect(states.props['AutoSize'], isTrue, reason: 'numa linha, a largura do conteúdo');
      final box = s.form.descendants.firstWhere((c) => c.children.any((k) => k.type == 'TIcon'));
      expect(box.props['Padding'], 0, reason: 'nada à esquerda');
      expect(box.children.last.props['Width'], 12, reason: 'os 12 à direita, num espaçador');
    });

    test('uma ação da AppBar dentro de um Padding ou de um Tooltip também vai para a barra', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Form'),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextButton(child: const Text('Submit'), onPressed: () {}),
          ),
          Tooltip(
            message: 'Procurar',
            child: IconButton(icon: const Icon(Icons.search), onPressed: () {}),
          ),
        ],
      ),
      body: const Text('x'),
    );
  }
}
""").screens.single;
      final bar = s.form.children.where((c) => c.props['InTitleBar'] == true).toList();
      expect(bar.map((c) => c.type), ['TButton', 'TIconButton']);
      expect(bar.first.props['Caption'], 'Submit');
      expect(bar.last.props['Hint'], 'Procurar');
      expect(s.todos.where((t) => t.contains('Ações da AppBar')), isEmpty);
    });

    test('o leading da AppBar e o botão da gaveta vão para a esquerda da barra (TitleBarSide)', () {
      ImportedScreen import(String scaffold, {Map<String, double> cards = const {}}) => importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return $scaffold;
  }
}
""", cards: cards).screens.single;
      // um IconButton no leading
      final a = import(
        "Scaffold(appBar: AppBar(leading: IconButton(icon: const Icon(Icons.close), onPressed: () {}), "
        "title: const Text('Editar')), body: const Text('x'))",
      );
      final la = a.form.children.where((c) => c.props['TitleBarSide'] == 'tsLeading').toList();
      expect(la.map((c) => [c.type, c.props['Icon'], c.props['InTitleBar']]), [
        ['TIconButton', 'close', true],
      ]);
      expect(la.single.events['OnClick'], isNotNull);
      // uma gaveta sem leading: um TDrawer (m4-importador-1-1-13); o botão do menu é o do runtime,
      // sem nota
      final b = import(
        "Scaffold(appBar: AppBar(title: const Text('Painel')), drawer: const Drawer(), body: const Text('x'))",
      );
      expect(b.form.children.where((c) => c.props['TitleBarSide'] == 'tsLeading'), isEmpty);
      expect(b.form.children.where((c) => c.type == 'TDrawer'), hasLength(1));
      expect(b.todos.join('\n'), isNot(contains('drawer')));
      // numa moldura da app com gaveta (o AdminScaffold): o mesmo
      final c = import(
        "PanelScaffold(title: 'Equipe', body: const Text('x'))",
        cards: const {'PanelScaffold#scaffold': 1, 'PanelScaffold#drawer': 1},
      );
      expect(c.form.children.where((x) => x.props['TitleBarSide'] == 'tsLeading').map((x) => x.props['Icon']), [
        'menu',
      ]);
    });

    test('um widget da app que embrulha um Scaffold com AppBar dá a barra de título do formulário', () {
      // (o índice: o PanelScaffold do padroes, widgets/paineis.dart)
      expect(cardIndex('tool/banco/padroes')['PanelScaffold#scaffold'], 1);
      final s = importFlutterSource(
        """
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PanelScaffold(
      title: 'Equipe',
      actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: () {})],
      body: ListView(children: const [Text('Quem tem acesso')]),
    );
  }
}
""",
        cards: const {'PanelScaffold#scaffold': 1},
      ).screens.single;
      expect(s.form.props['TitleBar'], isTrue);
      expect(s.form.props['Caption'], 'Equipe');
      expect(s.form.children.where((c) => c.props['InTitleBar'] == true), hasLength(1));
      expect(s.form.descendants.map((c) => c.props['Caption']), isNot(contains('Equipe')));
    });

    test('botão .icon com o ícone trocado por uma espera (_busy ? spinner : Icon): fica o ícone', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.busy});

  final bool busy;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: busy ? null : () {},
      icon: busy
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.send_outlined),
      label: const Text('Enviar convite'),
    );
  }
}
""").screens.single;
      final btn = s.form.descendants.singleWhere((c) => c.type == 'TButton');
      expect(btn.props['Icon'], 'send_outlined');
      expect(s.todos.join('\n'), contains('espera'));
    });

    test('secção da app com title e subtitle: os dois textos por cima dos filhos', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return AppSection(
      title: 'Senha',
      subtitle: email.isEmpty ? null : 'Conta: \$email',
      children: const [Text('Nova senha')],
    );
  }
}
""").screens.single;
      final captions = s.form.descendants.map((c) => c.props['Caption']).whereType<String>().toList();
      expect(captions.first, 'Senha');
      expect(captions, contains('Nova senha'));
      // (um subtítulo que pode ser null: o texto do outro ramo, e à vista só quando há)
      expect(s.code, contains("caption = 'Conta: \$email';"));
      expect(s.code, contains('.visible = !(email.isEmpty);'));
      expect(s.code, isNot(contains('? null')));
    });

    test('return Scaffold(appBar…) antecipado num build que acaba noutra página: fica o título', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(appBar: AppBar(title: const Text('Avisos')), body: const Text('A carregar'));
    }
    return AppPage(children: const [Text('Conteúdo')]);
  }
}
""").screens.single;
      final captions = s.form.descendants.map((c) => c.props['Caption']).toList();
      expect(captions, contains('Avisos'));
      expect(captions, contains('A carregar'));
    });

    test('botão com minimumSize: Size.fromHeight(48) → a toda a largura e com 48 (a Privacidade)', () {
      final btn = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          icon: const Icon(Icons.open_in_new),
          label: const Text('Ler a política'),
          onPressed: () {},
        ),
      ],
    );
  }
}
""").screens.single.form.descendants.singleWhere((c) => c.type == 'TButton');
      expect([btn.props['Height'], btn.props['AutoSize'], btn.props['Align']], [48, false, 'alTop']);
    });

    test('a lista de um body escolhido por ifs (body = [...]) fica sem espaço entre os filhos', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.empty});

  final bool empty;

  @override
  Widget build(BuildContext context) {
    List<Widget> body;
    if (empty) {
      body = const [SliverToBoxAdapter(child: Text('Nada'))];
    } else {
      body = const [
        SliverToBoxAdapter(child: Text('Cabeçalho')),
        SliverToBoxAdapter(child: Text('Linha')),
      ];
    }
    return CustomScrollView(slivers: [const SliverToBoxAdapter(child: Text('Topo')), ...body]);
  }
}
""").screens.single;
      final groups = s.form.descendants.where((c) => c.name.startsWith('Grupo')).toList();
      expect(groups, isNotEmpty);
      expect(groups.map((c) => c.props['Gap']), everyElement(0));
    });

    test('o grupo de um if (c) ...[A, B] tem o Gap da coluna onde está (a Igreja: +8)', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.show});

  final bool show;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const Text('a'),
        const SizedBox(height: 16),
        const Text('b'),
        if (show) ...[const Text('Quem somos'), const Text('Apresentação')],
      ],
    );
  }
}
""").screens.single;
      final list = s.form.children.single;
      expect(list.props['Gap'], 0);
      final group = list.children.firstWhere((c) => c.name.startsWith('Grupo'));
      expect(group.props['Gap'], 0, reason: 'sem Gap ficava o de omissão do TFlowPanel (8)');
    });

    test('o Slider → TTrackBar com os 48 px do Slider do Flutter', () {
      final bar = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(children: [Slider(value: 0.5, onChanged: (v) {})]);
  }
}
""").screens.single.form.descendants.singleWhere((c) => c.type == 'TTrackBar');
      expect(bar.props['Height'], 48);
    });

    test('o Divider ocupa a altura dele (16, ou o height), com a linha ao meio', () {
      final kids = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(children: const [Text('a'), Divider(), Text('b'), Divider(height: 1), Text('c')]);
  }
}
""").screens.single.form.children.single.children;
      final d1 = kids[1], d2 = kids[3];
      expect([d1.props['Height'], d1.props['Justify']], [16, 'fjCenter']);
      expect(d1.children.single.props['Height'], 1);
      expect(d1.children.single.props['Color'], 'clOutlineVariant');
      expect(d2.props['Height'], 1);
      expect(d1.props['AutoSize'], isFalse, reason: 'senão encolhia à linha');
    });

    test('Card(margin: EdgeInsets.only(bottom: 10)): sem Margin nos quatro lados, 10 só em baixo', () {
      final kids = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        Text('a'),
        Card(margin: EdgeInsets.only(bottom: 10), child: Text('b')),
        Card(margin: EdgeInsets.all(8), child: Text('c')),
      ],
    );
  }
}
""").screens.single.form.children.single.children;
      expect(kids[1].props['PaddingBottom'], 10);
      expect(kids[1].props.containsKey('PaddingTop'), isFalse);
      expect(kids[1].children.single.props.containsKey('Margin'), isFalse);
      expect(kids[1].children.single.props['Elevation'], 1);
      expect(kids[2].props['Margin'], 8);
    });

    test('lista da app com espaçadores: Gap 0; cartão da app com margem só em baixo: PaddingBottom', () {
      final s = importFlutterSource(
        """
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppList(
        children: [
          const Text('a'),
          const SizedBox(height: 12),
          const AppCard(children: [Text('b')]),
          const AppCard(children: [Text('c')]),
        ],
      ),
    );
  }
}
""",
        cards: const {'AppCard': 12, 'AppCard#marginBottom': 12},
      ).screens.single;
      final list = s.form.descendants.firstWhere((c) => c.type == 'TScrollBox');
      expect(list.props['Gap'], 0, reason: 'os espaçadores escritos são o espaço');
      final wraps = list.children.where((c) => c.props['PaddingBottom'] == 12).toList();
      expect(wraps, hasLength(2), reason: 'a margem de baixo de cada cartão');
      expect(wraps.first.children.single.props['Elevation'], 1);
    });

    test('Center(child: Column(…)) não centra na vertical: a coluna enche a altura (BookDetails)', () {
      Object? justify(String body) => importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: $body);
  }
}
""").screens.single.form.descendants.firstWhere((c) => c.name.startsWith('Center')).props['Justify'];
      expect(justify("Center(child: Column(children: const [Text('a'), Text('b')]))"), isNull);
      expect(
        justify("Center(child: Column(mainAxisSize: MainAxisSize.min, children: const [Text('a'), Text('b')]))"),
        'fjCenter',
      );
      expect(justify("const Center(child: Text('a'))"), 'fjCenter');
    });

    test('ActionChip, FilterChip e InputChip → TChip (ckAction, ckFilter, ckInput, este desde 10/12)', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  bool isFiltered = true;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      children: [
        ActionChip(label: const Text('Assist'), avatar: const Icon(Icons.event), onPressed: () {}),
        FilterChip(
          label: const Text('Filter'),
          selected: isFiltered,
          onSelected: (selected) {
            setState(() => isFiltered = selected);
          },
        ),
        const ActionChip(label: Text('Suggestion')),
        FilterChip(label: const Text('Off'), selected: false, onSelected: null),
        InputChip(label: const Text('Input'), onDeleted: () {}),
      ],
    );
  }
}
""").screens.single;
      final chips = s.form.descendants.where((c) => c.type == 'TChip').toList();
      expect(chips.map((c) => c.props['Caption']), ['Assist', 'Filter', 'Suggestion', 'Off', 'Input']);
      expect(chips.map((c) => c.props['Kind']), ['ckAction', 'ckFilter', 'ckAction', 'ckFilter', 'ckInput']);
      expect(chips[0].props['Icon'], 'event');
      expect(chips[0].events['OnClick'], isNotNull);
      expect(chips[1].events['OnClick'], isNotNull);
      expect(s.code, contains('.checked = isFiltered;'));
      expect(s.code, contains('isFiltered = chipFilter.checked'));
      expect(chips[2].props['Enabled'], isFalse, reason: 'sem onPressed');
      expect(chips[3].props['Enabled'], isFalse, reason: 'onSelected: null');
      // com as medidas do chip do Flutter (48 com a área de toque): com os 25 do TChip, as linhas
      // seguintes subiam 6 a 33 (o material_3_demo/FormChips)
      expect(chips.map((c) => c.props['FlutterMetrics']), everyElement(isTrue));
      expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), isEmpty, reason: 'o InputChip já converte');
      expect(chips[4].events['OnDelete'], isNotNull);
    });

    test('um espaçador numa constante (const colDivider = SizedBox(height: 10)) é o SizedBox', () {
      String source(String a, String b) =>
          """
import 'package:flutter/material.dart';

const colDivider = SizedBox(height: 10);

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text('a'),
        $a,
        Row(children: [const Text('b'), $b, const Text('c')]),
      ],
    );
  }
}
""";
      List<String> shape(FlutterImportResult r) => [
        for (final c in r.screens.single.form.descendants) '${c.type} ${c.props['Width']} ${c.props['Height']}',
      ];
      final literal = importFlutterSource(source('const SizedBox(height: 10)', 'const SizedBox(width: 20)'));
      // a de cima no mesmo ficheiro; a de baixo noutro ficheiro da app (pelo índice)
      final named = importFlutterSource(source('colDivider', 'rowDivider'), cards: const {'rowDivider#sizedW': 20});
      expect(named.screens.single.form.descendants.where((c) => c.type == 'TWidgetHost'), isEmpty);
      expect(shape(named), shape(literal));
      // com o tipo escrito (const Widget divider = SizedBox(height: 10))
      expect(spacerConsts('const Widget divider = SizedBox(height: 10);'), {'divider#sizedH': 10});
    });

    test('a NavigationBar do Scaffold → TNavigationBar com um TNavItem por destino', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Text('Página \$_index'),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Contas'),
          NavigationDestination(icon: Icon(Icons.link_outlined), label: 'Ligação'),
        ],
      ),
    );
  }
}
""").screens.single;
      final bar = s.form.descendants.singleWhere((c) => c.type == 'TNavigationBar');
      expect(bar.props['Align'], 'alBottom');
      expect(bar.children.map((c) => c.type), ['TNavItem', 'TNavItem']);
      expect(bar.children.map((c) => c.props['Caption']), ['Contas', 'Ligação']);
      expect(bar.children.map((c) => c.props['Icon']), ['people_outline', 'link_outlined']);
      expect(bar.children.first.props['SelectedIcon'], 'people');
      expect(bar.events['OnChange'], isNotNull);
      expect(s.code, contains('.itemIndex = _index;'));
      expect(s.code, contains('_index = navigationBar'));
      expect(s.todos.where((t) => t.contains('bottomNavigationBar')), isEmpty);
    });

    test('a cor do avatar que vem do código (Colors.primaries[i]) vai para o _updateTexts', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.n});

  final int n;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(backgroundColor: Colors.primaries[n % Colors.primaries.length]),
      title: const Text('Item'),
    );
  }
}
""").screens.single;
      final tile = s.form.descendants.singleWhere((c) => c.type == 'TListTile');
      expect(tile.props.containsKey('AvatarColor'), isFalse);
      expect(s.code, contains('.avatarColor = Colors.primaries[n % Colors.primaries.length];'));
      expect(s.todos.where((t) => t.startsWith('Cor ')), isEmpty);
    });

    test('um avatar com uma cor que não cabe fica como estava, sem a nota da cor', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.n});

  final int n;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(backgroundColor: pick(n)),
      title: const Text('Item'),
    );
  }
}
""").screens.single;
      expect(s.form.descendants.where((c) => c.type == 'TListTile'), isEmpty);
      expect(s.todos.where((t) => t.startsWith('Cor ')), isEmpty);
    });

    test('um botão com texto nas ações da AppBar vai para a barra (TButton com InTitleBar)', () {
      final s = importFlutterSource("""
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  void _save() {}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar'),
        actions: [
          IconButton(icon: const Icon(Icons.search), onPressed: () {}),
          TextButton.icon(icon: const Icon(Icons.save), label: const Text('Guardar'), onPressed: _save),
          TextButton(onPressed: () {}, child: const Text('Sair')),
        ],
      ),
      body: const Text('x'),
    );
  }
}
""").screens.single;
      final bar = s.form.children.where((c) => c.props['InTitleBar'] == true).toList();
      expect(bar.map((c) => c.type), ['TIconButton', 'TButton', 'TButton']);
      expect(bar[1].props['Caption'], 'Guardar');
      expect(bar[1].props['Icon'], 'save');
      expect(bar[1].props['Style'], 'bsText');
      expect(bar[1].props['FlutterMetrics'], isTrue);
      expect(bar[1].events['OnClick'], isNotNull);
      expect(bar[2].props['Caption'], 'Sair');
      expect(s.todos.where((t) => t.contains('Ações da AppBar')), isEmpty);
    });

    test('a altura de linha (Font.LineHeight) dos estilos do tema, o tamanho × a height exata', () {
      Object? line(ImportedScreen s, String caption) =>
          s.form.descendants.firstWhere((c) => c.props['Caption'] == caption).props['Font.LineHeight'];
      final plain = of('letras_tema.dart', 'ThemeTextsScreen');
      expect(line(plain, 'Título médio'), 24, reason: '16 × 1,50');
      expect(line(plain, 'Cabeçalho médio'), 36.12, reason: '28 × 1,29');
      expect(line(plain, 'Título grande'), 27.94, reason: '22 × 1,27');
      final weighted = of('letras_tema.dart', 'WeightedTextsScreen');
      expect(line(weighted, 'Título seiscentos'), 24, reason: 'o copyWith(fontWeight) mantém a do estilo');
      expect(line(weighted, 'Solto carregado'), isNull, reason: 'um TextStyle sem height: a natural');
    });

    test('um campo numa coluna que não estica, sozinho ou num Padding, enche a largura (alTop)', () {
      final all = of('medidas_flutter.dart', 'WideFieldScreen').form.descendants.toList();
      final box = all.firstWhere((c) => c.children.length == 1 && c.children.single.type == 'TEdit');
      expect(box.props['Align'], 'alTop', reason: 'o Padding à volta do primeiro campo');
      final loose = all.where((c) => c.type == 'TEdit').last;
      expect(loose.props['Align'], 'alTop', reason: 'o segundo campo, solto');
    });

    test('E2: a linha de cada membro conserva a caixa e o título com a altura natural', () {
      final s = of('caixas_linha.dart', 'MemberTilesScreen');
      final tiles = s.form.descendants.where((c) => c.type == 'TListTile').toList();
      expect(tiles.every((c) => !c.props.containsKey('Height') && !c.props.containsKey('Subtitle')), isTrue);
      expect(tiles.map((c) => c.props['Control']), ['tcCheckBox', 'tcCheckBox']);
      expect(tiles.map((c) => c.props['Caption']), ['Ana', 'Rui']);
      // as linhas encostam umas às outras, como no ListView
      expect(s.form.children.single.props['Gap'], 0);
    });
  });
}
