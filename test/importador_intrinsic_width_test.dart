// m4-importador-1-1-48: o IntrinsicWidth numa linha dá à coluna a largura do filho mais largo (ContentWidth).
// Era atravessado, e no material_3_demo/FormButtons cada coluna de botões ficava com os 360 de omissão: as
// três colunas da linha que rola passavam da vista (texto cortado na medida de fidelidade).
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _one(String classes, String body) => importFlutterSource("""
import 'package:flutter/material.dart';

$classes

class BotoesScreen extends StatelessWidget {
  const BotoesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(body: $body);
}
""").screens.firstWhere((s) => s.className == 'BotoesScreen');

void main() {
  test('numa linha que rola, a coluna dentro do IntrinsicWidth fica com a largura do conteúdo', () {
    final s = _one(
      '',
      "SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: ["
          "IntrinsicWidth(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: ["
          "ElevatedButton(onPressed: () {}, child: const Text('Elevated')), "
          "FilledButton(onPressed: () {}, child: const Text('Filled tonal'))])), "
          "IntrinsicWidth(child: Column(children: [TextButton(onPressed: () {}, child: const Text('Text'))]))]))",
    );
    final colunas = s.form.descendants.where((c) => c.type == 'TFlowPanel' && c.props['ContentWidth'] == true);
    expect(colunas, hasLength(2), reason: s.form.descendants.map((c) => '${c.type} ${c.props}').join('\n'));
  });

  test('a forma do material_3_demo: o widget da app repetido na linha vira cartão em código, com contentWidth', () {
    final s = _one(
      '''
class Coluna extends StatelessWidget {
  const Coluna({super.key, required this.isDisabled});
  final bool isDisabled;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 5.0),
    child: IntrinsicWidth(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ElevatedButton(onPressed: isDisabled ? null : () {}, child: const Text('Elevated')),
      OutlinedButton(onPressed: isDisabled ? null : () {}, child: const Text('Outlined')),
    ])),
  );
}
''',
      "SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: const ["
          "Coluna(isDisabled: false), Coluna(isDisabled: true)]))",
    );
    final noForm = s.form.descendants.any((c) => c.type == 'TFlowPanel' && c.props['ContentWidth'] == true);
    expect(noForm || s.code.contains('contentWidth = true'), isTrue, reason: s.code);
    expect(RegExp(r'TFlowPanel\(\)\.\.width = 360(?![^;]*contentWidth)').hasMatch(s.code), isFalse, reason: s.code);
  });

  test('numa coluna (não numa linha) fica como estava: o IntrinsicWidth é atravessado', () {
    final s = _one(
      '',
      "Column(children: [IntrinsicWidth(child: Column(children: [const Text('A'), const Text('Bem mais comprido')]))])",
    );
    expect(s.form.descendants.where((c) => c.props['ContentWidth'] == true), isEmpty);
  });

  test('o FittedBox de uma caixa com medida escrita passa a painel com ScaleContent (o SchemePreview)', () {
    // (o material_3_demo/FormSchemePreview: fitWidth de um Container de 902 px, a 0,44× numa janela de 400; o
    // runtime desenha-o nos 902 e escala-o, TBoxStyle. Antes ia para um host com o ramo a 1×, fora da vista)
    final s = _one(
      '',
      "Column(children: [const Text('Fora'), FittedBox(fit: BoxFit.fitWidth, child: Container(width: 902, "
          "padding: const EdgeInsets.all(16), child: Column(children: const [Text('Primary'), Text('Secondary')])))])",
    );
    expect(s.hosted, 0, reason: s.form.descendants.map((c) => '${c.type} ${c.props}').join('\n'));
    final escala = s.form.descendants.firstWhere((c) => c.props['ScaleContent'] != null);
    // (numa coluna a largura é solta: o FittedBox só reduz, seja qual for o fit; MEDIUM da Segurança)
    expect(escala.props['ScaleContent'], 'csScaleDown');
    expect(escala.props['Width'], 902);
    expect(escala.props['AlignSelf'], 'asStretch', reason: 'numa coluna, a largura que o FittedBox teria');
    expect(escala.descendants.where((c) => c.props['Caption'] == 'Primary'), hasLength(1));
    // (sem fit escrito, o do Flutter: contain; numa linha fica o fit, com a altura)
    final contain = _one('', "Row(children: [FittedBox(child: SizedBox(width: 600, height: 300, child: const Text('Mapa')))])");
    final c2 = contain.form.descendants.firstWhere((c) => c.props['ScaleContent'] != null);
    expect(c2.props['ScaleContent'], 'csContain');
    expect(c2.props['Height'], 300);
  });

  test('numa coluna, uma caixa com largura e altura escritas fica como estava', () {
    // (MEDIUM da Segurança no b90c4d02: 600x300 numa coluna de 400 dá 400x200 no Flutter; o painel com a
    // altura fixa de 300 deixava 100 px vazios. Sem uma altura que acompanhe a escala, não se converte.)
    final s = _one('', "Column(children: [FittedBox(child: SizedBox(width: 600, height: 300, child: const Text('Mapa')))])");
    expect(s.form.descendants.where((c) => c.props['ScaleContent'] != null), isEmpty);
  });

  test('um desenho pequeno numa coluna não é ampliado; numa linha fica o fit do original', () {
    // (MEDIUM da Segurança no b799ac7f: um SizedBox de 120 numa coluna de 400 ficava 3,3 vezes maior. No
    // Flutter a coluna dá uma largura solta e o FittedBox fica com os 120, à escala 1: o csScaleDown.)
    final col = _one('', "Column(children: [FittedBox(fit: BoxFit.fitWidth, child: SizedBox(width: 120, child: const Text('Selo')))])");
    final a = col.form.descendants.firstWhere((c) => c.props['ScaleContent'] != null);
    expect(a.props['ScaleContent'], 'csScaleDown');
    expect(a.props['Width'], 120);
    // (numa linha a largura não tem limite: o painel fica com os 120 e o fit não chega a ampliar)
    final row = _one('', "Row(children: [FittedBox(fit: BoxFit.contain, child: SizedBox(width: 120, height: 40, child: const Text('Selo')))])");
    final b = row.form.descendants.firstWhere((c) => c.props['ScaleContent'] != null);
    expect(b.props['ScaleContent'], 'csContain');
    expect(b.props['Width'], 120);
    expect(b.props.containsKey('AlignSelf'), isFalse);
  });

  test('os outros FittedBox ficam como estavam: um scaleDown de um texto ou de uma linha tem escala 1', () {
    // (três projetos reais, um deles na tabela larga: o 1334eb8c pô-los num host e as contas desceram)
    for (final b in [
      "FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('12 345 €'))",
      "FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Row(mainAxisSize: MainAxisSize.min, children: const [Text('A'), Text('B')]))",
      "FittedBox(child: const Text('Título'))",
    ]) {
      final s = _one('', 'Column(children: [$b])');
      expect(s.form.descendants.where((c) => c.props['ScaleContent'] != null), isEmpty, reason: b);
    }
  });

  test('numa linha, uma coluna só de widgets da app (hosts) fica com a largura deles, não com os 360', () {
    // (o material_3_demo/FormSchemePreview: colunas de ColorBox de 208 px, de outro ficheiro, em hosts; com os 360 de
    // omissão quatro colunas davam 1440 px num desenho de 902 e as da direita ficavam fora da vista — 24 textos
    // cortados, com e sem o ScaleContent. No Flutter a coluna fica com a largura do filho mais largo.)
    final s = _one(
      '',
      "Row(mainAxisSize: MainAxisSize.min, children: ["
          "Column(mainAxisSize: MainAxisSize.min, children: [ColorBox(label: 'Primary', width: 208), "
          "ColorBox(label: 'On Primary', width: 208), const SizedBox(height: 5), ColorBox(label: 'Container', width: 208)]), "
          "const SizedBox(width: 5), "
          "Column(mainAxisSize: MainAxisSize.min, children: [ColorBox(label: 'Secondary', width: 208)])])",
    );
    final colunas = s.form.descendants
        .where((c) => c.type == 'TFlowPanel' && c.props['Direction'] != 'fdRow' && c.descendants.any((k) => k.type == 'TWidgetHost'))
        .toList();
    expect(colunas, hasLength(2), reason: s.form.descendants.map((c) => '${c.type} ${c.props}').join('\n'));
    for (final c in colunas) {
      expect(c.props['ContentWidth'], isTrue, reason: '${c.name}: ${c.props}');
      for (final h in c.children.where((k) => k.type == 'TWidgetHost')) {
        expect(h.props['ContentWidth'], isTrue, reason: '${h.name}: o host com a largura do widget');
      }
    }
  });

  test('a coluna num Expanded ou numa caixa com largura fica como estava (MEDIUM da Segurança no 1a2944cf)', () {
    // (no Flutter o Expanded e o SizedBox dão a largura à coluna: os hosts esticam com o stretch, e a coluna fica com
    // os 300 do SizedBox)
    final s = _one(
      '',
      "Row(children: ["
          "Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [ColorBox(label: 'A')])), "
          "SizedBox(width: 300, child: Column(children: [ColorBox(label: 'B')]))])",
    );
    final colunas = s.form.descendants
        .where((c) => c.type == 'TFlowPanel' && c.props['Direction'] != 'fdRow' && c.descendants.any((k) => k.type == 'TWidgetHost'))
        .toList();
    expect(colunas, isNotEmpty, reason: s.form.descendants.map((c) => '${c.type} ${c.props}').join('\n'));
    for (final c in colunas) {
      expect(c.props['ContentWidth'], isNot(isTrue), reason: '${c.name}: ${c.props}');
    }
    // (a do Expanded: o stretch fica e o host enche a coluna; o host da caixa de 300 já levava ContentWidth por
    // outra regra, a dos hosts numa linha, antes desta)
    expect(colunas.first.props['AlignItems'], 'faStretch', reason: 'o stretch do Expanded fica');
    for (final h in colunas.first.descendants.where((k) => k.type == 'TWidgetHost')) {
      expect(h.props['ContentWidth'], isNot(isTrue), reason: '${h.name}: ${h.props}');
    }
  });

  test('a cor de um esquema recebido (scheme = widget.scheme) vai para o _updateTexts, não fica a do tema', () {
    // (o material_3_demo/FormSchemePreview: «fundo» na fidelidade; a caixa mostra o esquema claro ou escuro que
    // recebe, e com o surface do tema da app o fundo ficava outro)
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class Previa extends StatefulWidget {
  const Previa({super.key, required this.scheme});
  final ColorScheme scheme;
  @override
  State<Previa> createState() => _PreviaState();
}

class _PreviaState extends State<Previa> {
  @override
  Widget build(BuildContext context) {
    final scheme = widget.scheme;
    return Container(width: 300, decoration: BoxDecoration(color: scheme.surface), child: const Text('Esquema'));
  }
}
""").screens.firstWhere((s) => s.className == 'Previa');
    // num formulário o parâmetro do widget passa a campo (`late ColorScheme scheme`): `widget.scheme` fica `scheme`
    final updates = RegExp(r'void _updateTexts\(\) \{[^}]*\}').firstMatch(s.code)?.group(0) ?? '';
    expect(updates, contains(RegExp(r'\.color = (widget\.)?scheme\.surface;')));
    expect(s.todos.join('\n'), isNot(contains('Cor `scheme.surface` não convertida')));
  });

  test('numa linha, uma coluna com linhas de widgets da app também fica com a largura do conteúdo', () {
    // (o material_3_demo/FormSchemePreview, «altura de linha (34)»: a 1.ª coluna tem linhas de cinco ColorBox; com os 360
    // as caixas espremiam-se (51,7 px em vez de 92,2 à escala) e os rótulos «Surf. Container …» partiam-se)
    final s = _one(
      '',
      "Row(mainAxisSize: MainAxisSize.min, children: ["
          "Column(mainAxisSize: MainAxisSize.min, children: ["
          "Row(mainAxisSize: MainAxisSize.min, children: [ColorBox(label: 'Surface'), ColorBox(label: 'Surface Dim'), ColorBox(label: 'Surface Bright')]), "
          "const SizedBox(height: 5), "
          "Row(children: [ColorBox(label: 'Low'), ColorBox(label: 'High')])]), "
          "const SizedBox(width: 20), "
          "Column(mainAxisSize: MainAxisSize.min, children: [ColorBox(label: 'Error')])])",
    );
    final colunas = s.form.descendants.where((c) => c.type == 'TFlowPanel' && c.props['Direction'] != 'fdRow').toList();
    expect(colunas.where((c) => c.props['ContentWidth'] == true), hasLength(2),
        reason: s.form.descendants.map((c) => '${c.type} ${c.name} ${c.props}').join('\n'));
  });

  test('na raiz do build o FittedBox fica com o fit do original, ao meio, e a cor não enche a página', () {
    // (o material_3_demo/FormSchemePreview: aberto sozinho, a largura é fixa e o fitWidth amplia a 1280;
    // a caixa tem a altura do desenho e à volta fica o fundo da página: «fundo» e «altura de linha (34)»)
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

class Previa extends StatelessWidget {
  const Previa({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme,
      child: FittedBox(
        fit: BoxFit.fitWidth,
        child: Container(width: 902, color: Colors.white, child: Column(children: const [Text('Primary')])),
      ),
    );
  }
}
""").screens.firstWhere((s) => s.className == 'Previa');
    final dump = s.form.descendants.map((c) => '${c.type} ${c.name} ${c.props}').join('\n');
    final escala = s.form.descendants.firstWhere((c) => c.props['ScaleContent'] != null);
    expect(escala.props['ScaleContent'], 'csFitWidth', reason: dump);
    // (o painel de fora enche a página, sem cor: o FittedBox escala nas duas medidas e põe o desenho ao
    // meio; MEDIUM 2 da Segurança no a84e1b39)
    expect(escala.props['Align'], 'alClient', reason: dump);
    expect(escala.props['Color'], isNull, reason: 'o painel de fora não tem cor\n$dump');
    expect(escala.props['Width'], 902, reason: dump);
    final caixa = escala.children.single;
    expect(caixa.props['Align'], isNot('alClient'), reason: 'a caixa com a cor fica na medida do desenho\n$dump');
    expect(caixa.props['Width'], 902, reason: dump);
  });

  test('numa moldura (numa coluna solta de outro ecrã) o FittedBox da raiz só reduz', () {
    // (MEDIUM 1 da Segurança no a84e1b39: o SchemePreview dentro do FormColorPalettes fica com os 902 no
    // Flutter, numa janela larga; com o fitWidth do original o painel ampliava até à largura da coluna)
    final r = importFlutterSource("""
import 'package:flutter/material.dart';

class Previa extends StatefulWidget {
  const Previa({super.key});
  @override
  State<Previa> createState() => _PreviaState();
}

class _PreviaState extends State<Previa> {
  int toques = 0;
  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.fitWidth,
        child: Container(width: 902, color: Colors.white, child: Column(children: [Text('Primary \$toques')])),
      );
}

class PaletasScreen extends StatelessWidget {
  const PaletasScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: SingleChildScrollView(child: Column(children: const [Previa(), Previa()])));
}
""");
    final paletas = r.screens.firstWhere((s) => s.className == 'PaletasScreen');
    expect(paletas.code, contains('class TFramePrevia'), reason: paletas.code);
    expect(paletas.code, isNot(contains('csFitWidth')), reason: paletas.code);
  });
}
