// A ferramenta de fidelidade (tool/fidelidade.dart): a comparação dos textos de um ecrã
// original com os do convertido, a leitura dos testes do portão e o relatório.
import 'dart:io';

import 'package:flutter/material.dart' hide TextBox;
import 'package:flutter_test/flutter_test.dart';

import '../tool/fidelidade.dart';

void main() {
  group('compareTexts', () {
    test('ecrãs iguais não têm defeitos e têm as quatro notas no máximo', () {
      const screen = [
        TextBox('Entrar', 20, 100, 80, 20, color: '#FF000000'),
        TextBox('Sair', 20, 140, 60, 20, color: '#FF000000'),
      ];
      final c = compareTexts(screen, screen);
      expect(c.total, 2);
      expect(c.same, 2);
      expect(c.missing, isEmpty);
      expect(c.extra, isEmpty);
      expect(c.moved, isEmpty);
      expect(c.resized, isEmpty);
      expect(c.textChanged, isEmpty);
      expect(c.recolored, isEmpty);
      expect(c.scores, (blocks: 1.0, text: 1.0, position: 1.0, color: 1.0));
    });

    test('um texto do original que o convertido não tem conta como em falta', () {
      final c = compareTexts(
        const [TextBox('Título', 16, 20, 200, 24), TextBox('Subtítulo', 16, 48, 100, 16)],
        const [TextBox('Título', 16, 20, 200, 24)],
      );
      expect(c.missing.map((t) => t.text), ['Subtítulo']);
      expect(c.extra, isEmpty);
      expect(c.same, 1);
      // Blocos: a área dos pares (2 × 4800) sobre a de todos (mais os 1600 do que falta).
      expect(c.scores.blocks, closeTo(9600 / 11200, 1e-9));
      expect(c.scores.text, 1);
      expect(c.scores.position, 1);
      expect(c.scores.color, isNull); // (não se sabe a cor)
    });

    test('um texto noutra posição conta como deslocado, e diz quanto', () {
      final c = compareTexts(
        const [TextBox('Guardar', 100, 300, 90, 20)],
        const [TextBox('Guardar', 100, 322, 90, 20)],
        width: 400,
        height: 1000,
      );
      expect(c.missing, isEmpty);
      expect(c.moved, hasLength(1));
      expect(c.moved.single.movedBy, 'y +22');
      expect(c.resized, isEmpty);
      expect(c.same, 0);
      // Posição: 1 − a maior distância entre os centros, em fração da janela (22 de 1000).
      expect(c.scores.position, closeTo(1 - 22 / 1000, 1e-9));
      expect(c.scores.blocks, 1);
    });

    test('um texto com outro tamanho conta como tamanho diferente, não como deslocado', () {
      // (o cartão dos Avisos reduzido a uma faixa de 22 px: o x e o y são os mesmos)
      final c = compareTexts(
        const [TextBox('Aviso da semana', 16, 100, 368, 96)],
        const [TextBox('Aviso da semana', 16, 100, 368, 22)],
      );
      expect(c.moved, isEmpty);
      expect(c.resized.single.resizedBy, 'altura −74');
      expect(c.same, 0);
    });

    test('a tolerância: até 5 px por omissão é o mesmo sítio e o mesmo tamanho', () {
      const original = [TextBox('A', 10, 10, 50, 20)];
      expect(compareTexts(original, const [TextBox('A', 15, 5, 50, 20)]).moved, isEmpty);
      expect(compareTexts(original, const [TextBox('A', 15.5, 10, 50, 20)]).moved, hasLength(1));
      expect(compareTexts(original, const [TextBox('A', 15.5, 10, 50, 20)], tolerance: 6).moved, isEmpty);
      expect(compareTexts(original, const [TextBox('A', 11, 10, 50, 20)], tolerance: 0).moved, hasLength(1));
      expect(compareTexts(original, const [TextBox('A', 10, 10, 55, 25)]).resized, isEmpty);
      expect(compareTexts(original, const [TextBox('A', 10, 10, 50, 26)]).resized, hasLength(1));
    });

    test('textos repetidos em igual número casam pela ordem de leitura', () {
      // (a lista toda desceu 150 px: pelo mais próximo, o 1.º casaria com o 2.º)
      final c = compareTexts(
        const [TextBox('Ver', 300, 100, 40, 20), TextBox('Ver', 300, 200, 40, 20), TextBox('Ver', 300, 300, 40, 20)],
        const [TextBox('Ver', 300, 450, 40, 20), TextBox('Ver', 300, 250, 40, 20), TextBox('Ver', 300, 350, 40, 20)],
      );
      expect(c.missing, isEmpty);
      expect(c.moved, hasLength(3));
      expect([for (final t in c.moved) t.dy], [150, 150, 150]);
    });

    test('textos repetidos em número diferente casam pelo mais próximo; o que sobra está em falta', () {
      final c = compareTexts(
        const [TextBox('Ver', 300, 100, 40, 20), TextBox('Ver', 300, 200, 40, 20), TextBox('Ver', 300, 300, 40, 20)],
        // (a ordem não interessa; o do meio desceu 30 px e o último desapareceu)
        const [TextBox('Ver', 300, 230, 40, 20), TextBox('Ver', 300, 100, 40, 20)],
      );
      expect(c.same, 1);
      expect(c.moved.single.original.y, 200);
      expect(c.moved.single.converted.y, 230);
      expect(c.missing.single.y, 300);
    });

    test('um texto parecido é o mesmo texto, com o defeito "texto diferente"', () {
      final c = compareTexts(
        const [TextBox('Palavra-passe', 16, 100, 120, 20), TextBox('Entrar', 16, 200, 60, 20)],
        const [TextBox('Palavra-passe *', 16, 100, 130, 20), TextBox('Cancelar', 16, 200, 80, 20)],
      );
      expect(c.textChanged, hasLength(1));
      expect(c.textChanged.single.converted.text, 'Palavra-passe *');
      expect(c.textChanged.single.similarity, closeTo(26 / 28, 1e-9));
      // "Entrar" e "Cancelar" não chegam a metade de parecidos: um em falta, outro a mais.
      expect(c.missing.single.text, 'Entrar');
      expect(c.extra.single.text, 'Cancelar');
      expect(c.scores.text, closeTo(26 / 28, 1e-9));
    });

    test('um texto com outra cor conta como cor diferente', () {
      final c = compareTexts(
        const [TextBox('Erro', 0, 0, 40, 20, color: '#FFB3261E'), TextBox('Nome', 0, 30, 40, 20, color: '#FF1D1B20')],
        const [TextBox('Erro', 0, 0, 40, 20, color: '#FF000000'), TextBox('Nome', 0, 30, 40, 20, color: '#FF1C1B1F')],
      );
      expect(c.recolored.single.original.text, 'Erro');
      expect(c.same, 1);
      expect(c.scores.color, lessThan(1));
      expect(c.scores.color, greaterThan(0.5));
    });

    test('deriva em cascata: aponta o primeiro deslocado e não os que ele arrasta', () {
      // O cabeçalho ficou 40 px mais alto: os três textos por baixo desceram todos 40 px.
      final c = compareTexts(
        const [
          TextBox('Avisos', 16, 20, 100, 28),
          TextBox('Primeiro', 16, 100, 90, 20),
          TextBox('Segundo', 16, 140, 90, 20),
          TextBox('Terceiro', 16, 180, 90, 20),
          TextBox('Sair', 300, 600, 40, 20),
        ],
        const [
          TextBox('Avisos', 16, 20, 100, 28),
          TextBox('Primeiro', 16, 140, 90, 20),
          TextBox('Segundo', 16, 180, 90, 20),
          TextBox('Terceiro', 16, 220, 90, 20),
          // (este tem outro desvio: é outro defeito, não foi arrastado)
          TextBox('Sair', 300, 700, 40, 20),
        ],
      );
      expect(c.moved, hasLength(4));
      expect(c.movedFirst.map((t) => t.original.text), ['Primeiro', 'Sair']);
      expect(c.dragged.map((t) => t.original.text), ['Segundo', 'Terceiro']);
    });

    test('deriva que cresce: linhas todas mais baixas são um passo repetido, não um defeito por linha', () {
      // Cada linha da lista ficou 16 px mais baixa (56 → 40): o desvio cresce (−16, −32, −48),
      // mas a distância de cada título ao de cima mudou sempre os mesmos −16.
      final c = compareTexts(
        const [
          TextBox('Lista', 16, 20, 100, 28),
          TextBox('Um', 16, 100, 90, 20),
          TextBox('Dois', 16, 156, 90, 20),
          TextBox('Dois, por baixo', 16, 178, 90, 16),
          TextBox('Três', 16, 212, 90, 20),
          TextBox('Quatro', 16, 268, 90, 20),
        ],
        const [
          TextBox('Lista', 16, 20, 100, 28),
          TextBox('Um', 16, 100, 90, 20),
          TextBox('Dois', 16, 140, 90, 20),
          TextBox('Dois, por baixo', 16, 162, 90, 16),
          TextBox('Três', 16, 180, 90, 20),
          TextBox('Quatro', 16, 220, 90, 20),
        ],
      );
      expect(c.moved, hasLength(4));
      expect(c.movedFirst.map((t) => t.original.text), ['Dois']);
      // (o subtítulo guardou a distância ao título: foi arrastado)
      expect(c.dragged.map((t) => t.original.text), ['Dois, por baixo']);
      expect(c.repeated.map((t) => t.original.text), ['Três', 'Quatro']);
      expect(c.stepOf(c.pairs.firstWhere((t) => t.original.text == 'Quatro')), (0.0, -16.0));
    });

    test('o vizinho de cima é o da mesma coluna, não o que está mais abaixo noutra', () {
      final c = compareTexts(
        const [
          TextBox('Esquerda', 16, 100, 90, 20),
          TextBox('Direita', 700, 300, 90, 20),
          TextBox('Por baixo da esquerda', 16, 400, 200, 20),
        ],
        const [
          TextBox('Esquerda', 16, 100, 90, 20),
          TextBox('Direita', 700, 350, 90, 20),
          TextBox('Por baixo da esquerda', 16, 430, 200, 20),
        ],
      );
      final below = c.pairs.last;
      expect(c.above(below)!.original.text, 'Esquerda');
      expect(c.stepOf(below), (0.0, 30.0));
      expect(c.above(c.pairs.first), isNull);
    });

    test('um texto que o convertido tem mas não se vê está fora da vista, não em falta', () {
      final c = compareTexts(
        const [TextBox('Título', 16, 20, 100, 24), TextBox('Descrição', 16, 60, 120, 20)],
        const [TextBox('Título', 16, 20, 100, 24)],
        // (está na árvore, mas uma caixa de 49 px de altura corta-o)
        hiddenConverted: const [TextBox('Descrição', 16, 120, 120, 20)],
      );
      expect(c.missing, isEmpty);
      expect(c.outOfView.single.original.text, 'Descrição');
      expect(c.scores.blocks, lessThan(1));
    });

    test('o que o convertido mostra a mais e o original tem abaixo da janela não conta como a mais', () {
      // (cartões esmagados deixam ver mais linhas da lista)
      final c = compareTexts(
        const [TextBox('Linha 1', 16, 900, 80, 20)],
        const [
          TextBox('Linha 1', 16, 900, 80, 20),
          TextBox('Linha 2', 16, 940, 80, 20),
          TextBox('Novo', 16, 970, 40, 20),
        ],
        hiddenOriginal: const [TextBox('Linha 2', 16, 1010, 80, 20)],
      );
      expect(c.extra.single.text, 'Novo');
      expect(c.beyondOriginal, 1);
    });

    test('o recuo dentro da caixa: o texto mudou de sítio em relação ao cartão que o contém', () {
      final c = compareTexts(
        const [TextBox('Aviso', 32, 116, 60, 20), TextBox('Solto', 16, 400, 60, 20)],
        // (o cartão desceu 50 px com o texto: o recuo é o mesmo; no segundo par não há caixa)
        const [TextBox('Aviso', 32, 166, 60, 20), TextBox('Solto', 16, 420, 60, 20)],
      );
      const cardO = [PaintedBox(16, 100, 368, 96, color: '#FFFFFFFF')];
      expect(insetChanges(c.pairs, cardO, const [PaintedBox(16, 150, 368, 96, color: '#FFFFFFFF')]), isEmpty);
      // O cartão ficou no sítio e o texto perdeu a margem de cima e da esquerda.
      final changed = insetChanges(
        compareTexts(const [TextBox('Aviso', 32, 116, 60, 20)], const [TextBox('Aviso', 16, 100, 60, 20)]).pairs,
        cardO,
        cardO,
      );
      expect(changed.single.$2, 'x −16, y −16');
    });

    test('um texto que só o convertido tem conta como a mais; os espaços não contam', () {
      final c = compareTexts(
        const [TextBox('Nome  completo', 0, 0, 100, 20)],
        const [TextBox(' Nome completo ', 0, 0, 100, 20), TextBox('Novo', 0, 30, 40, 20)],
      );
      expect(c.missing, isEmpty);
      expect(c.same, 1);
      expect(c.textChanged, isEmpty);
      expect(c.extra.single.text, 'Novo');
    });
  });

  test('a semelhança de dois textos é a razão de Ratcliff/Obershelp', () {
    expect(textSimilarity('abc', 'abc'), 1);
    expect(textSimilarity('abc', 'xyz'), 0);
    expect(textSimilarity('', 'abc'), 0);
    // (os exemplos da documentação do difflib do Python)
    expect(textSimilarity('abcd', 'bcde'), 0.75);
    expect(textSimilarity('tide', 'diet'), 0.25);
  });

  test('a distância entre duas cores', () {
    expect(colorDistance('#FFFFFFFF', '#FFFFFFFF'), 0);
    expect(colorDistance('#FF000000', '#FFFFFFFF'), closeTo(100, 0.1));
    // O fundo do tema e o cinzento do formulário são cores diferentes; dois quase-pretos não.
    expect(colorDistance('#FFFEF7FF', '#FFF0F0F0'), greaterThan(colorTolerance));
    expect(colorDistance('#FF1D1B20', '#FF1C1B1F'), lessThan(colorTolerance));
    expect(colorDistance('#FEF7FF', '#FFFEF7FF'), 0);
  });

  group('compareBoxes', () {
    test('um cartão mais baixo é o mesmo cartão, com outro tamanho', () {
      final c = compareBoxes(
        const [PaintedBox(16, 100, 368, 96, color: '#FFFFFFFF'), PaintedBox(16, 210, 368, 96, color: '#FFFFFFFF')],
        const [PaintedBox(16, 100, 368, 22, color: '#FFFFFFFF'), PaintedBox(16, 136, 368, 22, color: '#FFFFFFFF')],
      );
      expect(c.missing, isEmpty);
      expect(c.resized, hasLength(2));
      expect(c.moved, hasLength(1)); // (o segundo subiu atrás do primeiro)
      expect(c.recolored, isEmpty);
    });

    test('uma caixa sem par perto está em falta, e uma só do convertido está a mais', () {
      final c = compareBoxes(
        const [PaintedBox(16, 100, 100, 40, color: '#FF6750A4')],
        const [PaintedBox(16, 700, 100, 40, color: '#FF6750A4'), PaintedBox(200, 700, 100, 40, color: '#FF6750A4')],
      );
      expect(c.pairs, isEmpty);
      expect(c.missing, hasLength(1));
      expect(c.extra, hasLength(2));
    });

    test('uma caixa com outra cor', () {
      final c = compareBoxes(
        const [PaintedBox(16, 100, 100, 40, color: '#FF6750A4')],
        const [PaintedBox(16, 100, 100, 40, color: '#FFE0E0E0')],
      );
      expect(c.recolored, hasLength(1));
      expect(c.moved, isEmpty);
    });
  });

  test('um ícone aparece no relatório pelo código, e um texto comprido é cortado', () {
    expect(label('\u{E5CD}'), 'ícone U+E5CD');
    expect(label('Olá'), 'Olá');
    expect(label('x' * 200), hasLength(78));
  });

  group('GateTest', () {
    const header = '''
// Gerado pelo portão do DartRAD (tool/portao.dart): abre o formulário importado.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/forms/form_detail.dart';

class _Assets extends CachingAssetBundle {}

void main() {
''';
    String gateTest({String harness = '', String child = "MaterialApp(home: Material(child: form.widget()))"}) =>
        '''
$header  testWidgets('abre FormDetail', (tester) async {
    final form = TFormDetail();
    form.id = 7;
    form.title = 'Olá; mundo';
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // A primeira exceção com tudo o que o Flutter sabe dela.
$harness    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _Assets(),
        child: $child,
      ),
    );
  });
}
''';

    test('lê do teste do portão o formulário, os valores de exemplo e a app à volta', () {
      final t = GateTest.parse(gateTest())!;
      expect(t.values, {'id': '7', 'title': "'Olá; mundo'"});
      expect(t.app, 'MaterialApp(home: Material(child: form.widget()))');
      expect(t.mount, isNull);
      expect(t.settle, isFalse);
      expect(t.prelude, contains('final form = TFormDetail();'));
      // (a janela alta do portão sai: os tamanhos são os da medida)
      expect(t.prelude, isNot(contains('tester.view')));
    });

    test('app Cupertino: o original corre dentro de CupertinoApp(home: …); o convertido fica como está', () {
      // cupertino_gallery/FormContextMenu: um Text sem estilo dava 14 e #1D1B20 (Material) em vez de
      // 17, −0,41 e preto (o CupertinoApp do main.dart da app): dois defeitos falsos.
      expect(usesCupertinoApp("void main() => runApp(const CupertinoApp(home: Home()));"), isTrue);
      expect(usesCupertinoApp("void main() => runApp(const MaterialApp(home: Home()));"), isFalse);
      expect(usesCupertinoApp("// CupertinoApp num comentário\nvoid main() => runApp(MaterialApp());"), isFalse);
      final t = GateTest.parse(gateTest())!;
      const orig = (call: 'fid_orig.Ecra()', import: "import 'package:app/x.dart' as fid_orig;", why: null, expose: null);
      final cup = t.fidelityTest('form_detail', 'original', orig, cupertinoApp: true);
      expect(cup, contains('child: fid_cu.CupertinoApp(home: fid_orig.Ecra()),'));
      expect(cup, contains("import 'package:flutter/cupertino.dart' as fid_cu;"));
      expect(cup, isNot(contains('MaterialApp(home: Material(child: fid_orig.Ecra()))')));
      final conv = t.fidelityTest('form_detail', 'convertido', null, cupertinoApp: true);
      expect(conv, contains('child: MaterialApp(home: Material(child: form.widget())),'));
      final mat = t.fidelityTest('form_detail', 'original', orig);
      expect(mat, contains('child: MaterialApp(home: Material(child: fid_orig.Ecra())),'));
    });

    test('os dois testes gerados montam a mesma app, um com o formulário e outro com o original', () {
      final t = GateTest.parse(gateTest())!;
      final converted = t.fidelityTest('form_detail', 'convertido', null);
      expect(converted, contains('child: MaterialApp(home: Material(child: form.widget())),'));
      expect(converted, contains('form.id = 7;'));
      expect(converted, contains("fidWrite('_fidelidade/form_detail.convertido.400x1000.json'"));
      expect(converted, contains("fidWrite('_fidelidade/form_detail.convertido.1280x900.json'"));
      expect(converted, contains('const fid_m.Size(1280, 900)'));

      final original = t.fidelityTest('form_detail', 'original', (
        call: "fid_orig.DetailScreen(id: 7, title: 'Olá; mundo')",
        import: "import 'package:app/screens/detail.dart' as fid_orig;",
        why: null,
        expose: null,
      ));
      expect(
        original,
        contains("child: MaterialApp(home: Material(child: fid_orig.DetailScreen(id: 7, title: 'Olá; mundo'))),"),
      );
      expect(original, contains("import 'package:app/screens/detail.dart' as fid_orig;"));
      expect(original, isNot(contains('TFormDetail()')));
      expect(original, contains("fidWrite('_fidelidade/form_detail.original.400x1000.json'"));
      // Os imports de quem mede ficam antes dos do portão, e o cabeçalho continua lá.
      expect(original.indexOf("as fid_m;"), lessThan(original.indexOf("import 'package:flutter/material.dart';")));
      expect(original, contains('class _Assets extends CachingAssetBundle {}'));
      // As letras: os dois testes carregam as mesmas antes de abrir o ecrã.
      final withFonts = t.fidelityTest(
        'form_detail',
        'convertido',
        null,
        fonts: {
          'Roboto': ['C:/Windows/Fonts/segoeui.ttf'],
        },
      );
      expect(withFonts, contains('setUpAll(fidLoadFonts);'));
      expect(withFonts, contains('const fonts = <String, List<String>>{"Roboto":["C:/Windows/Fonts/segoeui.ttf"]};'));
    });

    test('com o arnês do projeto, o original entra na app que o arnês embrulha', () {
      final t = GateTest.parse(
        gateTest(
          harness:
              '    final withServices = await arnes.montar(tester, MaterialApp(home: Material(child: form.widget())));\n'
              '    await arnes.assentar(tester);\n',
          child: 'withServices',
        ),
      )!;
      expect(t.mount, 'MaterialApp(home: Material(child: form.widget()))');
      expect(t.settle, isTrue);
      final original = t.fidelityTest('form_detail', 'original', (
        call: 'fid_orig.DetailScreen()',
        import: "import 'package:app/screens/detail.dart' as fid_orig;",
        why: null,
        expose: null,
      ));
      expect(
        original,
        contains('await arnes.montar(tester, MaterialApp(home: Material(child: fid_orig.DetailScreen())));'),
      );
      expect(original, contains('child: withServices,'));
      expect(original, contains('await arnes.assentar(tester);'));
    });

    test('um teste que não é do portão não se lê', () {
      expect(GateTest.parse("void main() {\n  test('x', () {});\n}\n"), isNull);
    });
  });

  group('relatório', () {
    Map<String, Object?> measure(List<TextBox> texts, {String? background, List<PaintedBox> boxes = const []}) => {
      'largura': 400,
      'altura': 1000,
      'textos': [
        for (final t in texts) {'t': t.text, 'x': t.x, 'y': t.y, 'w': t.w, 'h': t.h, 'c': t.color},
      ],
      'caixas': [for (final b in boxes) b.toJson()],
      'fundo': background,
    };

    test('compara as medidas de um tamanho: textos, caixas e cor de fundo', () {
      final m = compareMeasures(
        measure(
          const [TextBox('Avisos', 16, 16, 100, 28), TextBox('Sem avisos', 16, 60, 120, 20)],
          background: '#FFFEF7FF',
          boxes: const [PaintedBox(16, 100, 368, 96, color: '#FFFFFFFF')],
        ),
        measure(
          const [TextBox('Avisos', 16, 40, 100, 28)],
          background: '#FFF0F0F0',
          boxes: const [PaintedBox(16, 100, 368, 22, color: '#FFFFFFFF')],
        ),
        5,
      );
      expect(m['textos'], 2);
      expect((m['emFalta']! as List).single, containsPair('t', 'Sem avisos'));
      expect((m['deslocados']! as List).single, containsPair('oQue', 'y +24'));
      expect(m['tamanho'], isEmpty);
      expect(m['caixas'], 1);
      expect((m['caixasTamanho']! as List).single, containsPair('oQue', 'altura −74'));
      expect(m['fundosDiferentes'], 1);
      expect(m['deslocadosPrimeiros'], 1);
      expect(m['foraDaVista'], isEmpty);
      expect((m['notas']! as Map)['posicao'], closeTo(1 - 24 / 1000, 0.001));
      // Sem se saber a cor de um dos lados, o fundo não conta.
      expect(compareMeasures(measure(const [], background: '#FFFFFFFF'), measure(const []), 5)['fundosDiferentes'], 0);
    });

    test('por causa: agrupa os defeitos pelo widget do original e pelo componente do convertido', () {
      // O que o coletor escreve: 'o' é o widget do projeto e 'k' o componente, com a altura.
      Map<String, Object?> side(String which, List<(String, double)> rows, String owner, double rowHeight) => {
        'largura': 400,
        'altura': 1000,
        'textos': [
          {'t': 'Opções', 'x': 16, 'y': 20, 'w': 100, 'h': 28, 'c': null, 'o': 'AppBar', 'oh': 56},
          for (final (text, y) in rows)
            {'t': text, 'x': 72, 'y': y, 'w': 90, 'h': 20, 'c': null, which: owner, '${which}h': rowHeight},
        ],
        'caixas': const <Object>[],
      };
      Map<String, Object?> size() => compareMeasures(
        side('o', const [('Som', 100), ('Vibrar', 156), ('Avisos', 212)], 'CheckboxListTile', 56),
        side('k', const [('Som', 100), ('Vibrar', 140), ('Avisos', 180)], 'TCheckBox', 40),
        5,
      );
      final m = size();
      final moved = (m['deslocados']! as List).cast<Map>();
      expect(moved.first, containsPair('de', 'CheckboxListTile'));
      expect(moved.first, containsPair('para', 'TCheckBox'));
      expect(moved.first, containsPair('deAltura', 56));
      expect(moved.first, containsPair('paraAltura', 40));
      // O segundo desvio é −32, mas o passo é o mesmo −16 do primeiro.
      expect(moved.last, containsPair('oQue', 'y −32'));
      expect(moved.last, containsPair('passo', 'y −16'));
      expect(moved.last, containsPair('repetido', true));
      expect(m['deslocadosPrimeiros'], 1);
      expect(m['deslocadosRepetidos'], 1);

      Map<String, Object?> screen(String form, Map<String, Object?> sizes) => {
        'projeto': 'a',
        'form': form,
        'estado': 'medido',
        'tamanhos': sizes,
      };
      final causes = causesOf([
        screen('FormUm', {'400x1000': size(), '1280x900': size()}),
        screen('FormDois', {
          '400x1000': compareMeasures(
            side('o', const [('Som', 100), ('Fim', 300)], 'ListTile', 56),
            side('k', const [('Som', 100)], 'TListItem', 40),
            5,
          ),
        }),
        {'projeto': 'a', 'form': 'FormTres', 'estado': 'sem original'},
      ]);
      expect(causes.first, {
        'de': 'CheckboxListTile',
        'para': 'TCheckBox',
        'defeito': 'deslocado',
        'ecras': 1,
        'vezes': 4,
        'desvioTipico': 'y −16',
        'desvioTipicoVezes': 4,
        'alturaTipica': '56 → 40',
        'exemplos': ['a/FormUm'],
        // (o que impede o FormUm de passar é a altura de linha, não o deslocado)
        'passariam': 0,
        'passariamComFundo': 0,
      });
      final rows = causes.firstWhere((g) => g['defeito'] == 'altura de linha');
      expect(rows, containsPair('de', 'CheckboxListTile'));
      expect(rows, containsPair('passariam', 1));
      // (o que só o original tem não tem componente)
      expect(causes.last, containsPair('de', 'ListTile'));
      expect(causes.last, containsPair('para', '—'));
      expect(causes.last, containsPair('defeito', 'texto em falta'));

      final md = renderReport(
        buildReport([
          {
            'projeto': 'a',
            'ecras': [
              {
                ...screen('FormUm', {'400x1000': size()}),
                'classe': 'Um',
                'ficheiro': 'lib/um.dart',
                'nota': 97,
                'notas': {'blocos': 1.0, 'texto': 1.0, 'posicao': 0.97, 'cor': null},
                'defeitos': 2,
                'textos': 4,
                'deslocados': 2,
              },
            ],
          },
        ], 5),
      );
      expect(md, contains('## Por causa'));
      expect(
        md,
        contains(
          '| 1 | `CheckboxListTile` → `TCheckBox` | deslocado | 1 | 2 | y −16 (2) | 56 → 40 | 0 | 0 | a/FormUm |',
        ),
      );
      expect(md, contains('[`CheckboxListTile` de 56 → `TCheckBox` de 40]'));
      expect(md, contains('… e mais 1 que repetem um passo de cima'));
    });

    test('soma por projeto e no total, e ordena os piores ecrãs pela nota', () {
      Map<String, Object?> screen(String form, int nota, {int missing = 0, int moved = 0, int backgrounds = 0}) => {
        'form': form,
        'classe': form.substring(4),
        'ficheiro': 'lib/x.dart',
        'estado': 'medido',
        'textos': 10,
        'emFalta': missing,
        'foraDaVista': 0,
        'aMais': 0,
        'deslocados': moved,
        'deslocadosPrimeiros': moved,
        'recuo': 0,
        'tamanho': 0,
        'textoDiferente': 0,
        'corDiferente': 0,
        'caixas': 4,
        'caixasEmFalta': 0,
        'caixasAMais': 0,
        'caixasDeslocadas': 0,
        'caixasTamanho': 0,
        'caixasCor': 0,
        'fundosDiferentes': backgrounds,
        'defeitos': missing + moved + backgrounds,
        'notas': {'blocos': nota / 100, 'texto': 1.0, 'posicao': nota / 100, 'cor': null},
        'nota': nota,
        'tamanhos': <String, Object?>{},
        'fasquia': barOf({'emFalta': missing, 'fundosDiferentes': backgrounds}),
      };
      final report = buildReport([
        {
          'projeto': 'a',
          'letra': 'letra de omissão: Segoe UI',
          'ecras': [
            screen('FormUm', 100),
            screen('FormDois', 80, missing: 1, moved: 2),
            {
              'form': 'FormTres',
              'classe': '_Tres',
              'ficheiro': 'lib/x.dart',
              'estado': 'sem original',
              'motivo': 'privada',
            },
          ],
        },
        {
          'projeto': 'b',
          'ecras': [screen('FormQuatro', 60, missing: 3, backgrounds: 2), screen('FormCinco', 90, moved: 4)],
        },
      ], 5);
      final total = report['total']! as Map;
      expect(total['formularios'], 5);
      expect(total['medidos'], 4);
      expect(total['semOriginal'], 1);
      expect(total['emFalta'], 4);
      expect(total['deslocados'], 6);
      expect(total['fundosDiferentes'], 2);
      expect(total['semDefeitos'], 1);
      expect(total['nota'], 83); // (100 + 80 + 60 + 90) / 4 = 82,5
      expect((total['notas'] as Map)['cor'], isNull);
      expect([for (final e in report['piores']! as List) (e as Map)['form']], ['FormQuatro', 'FormDois', 'FormCinco']);

      final md = renderReport(report);
      expect(md, contains('| a | 3 | 2 | 90 | 90 | 100 | 90 | — | 20 | 1 | 0 | 0 | 2 | 2 | 0 | 0 | 0 | 0 |'));
      expect(md, contains('| 1 | b | FormQuatro | `Quatro` | 60 | 60 | 100 | 60 | — | 3 | 0 | 0 | 2 |'));
      expect(md, contains('- FormTres (`_Tres`): privada'));
      expect(md, contains('Letra: letra de omissão: Segoe UI.'));
      expect(summaryTable(report), contains('TOTAL'));
      // A fasquia: FormUm e FormCinco passam (deslocados não contam); FormDois e FormQuatro não.
      expect(total['passam'], 2);
      expect(total['naoMedidos'], 1);
      expect((total['naoPassamPor'] as Map)['texto em falta'], 2);
      expect((total['naoPassamPor'] as Map)['fundo'], 1);
      expect(md, contains('**Ecrãs que passam a fasquia: 2 de 4 medidos** (1 não medidos, de 5 formulários).'));
      expect(md, contains('| a | 3 | 2 | 1 | 1 | 0 | 0 | 0 | 0 | 1 |'));
      expect(md, contains('Ecrãs que passam a fasquia da 1.0: 1 de 2 medidos.'));
      expect(md, contains('- FormQuatro: texto em falta (3), fundo'));
    });

    test('a fasquia da 1.0: texto em falta, cortado, fundo, altura de linha; deslocar não chega para falhar', () {
      expect(barOf({'deslocados': 12, 'tamanho': 3}), {'passa': true, 'motivos': <String>[], 'porque': ''});
      final f = barOf({
        'emFalta': 1,
        'foraDaVista': [1, 2],
        'fundosDiferentes': 1,
        'alturaDeLinha': 4,
        'motivo': 'o convertido não abre a 1280x900',
      });
      expect(f['passa'], isFalse);
      expect(f['motivos'], barReasons);
      expect(f['porque'], 'texto em falta (1), texto cortado (2), fundo, altura de linha (4), só abre num tamanho');
    });

    test('altura de linha: o topo do ecrã é o vizinho do primeiro texto (falta a barra: tudo sobe 80)', () {
      Map<String, Object?> side(List<(String, double)> rows) => {
        'largura': 400,
        'altura': 1000,
        'textos': [
          for (final (text, y) in rows) {'t': text, 'x': 16, 'y': y, 'w': 90, 'h': 20},
        ],
        'caixas': const <Object>[],
      };
      final m = compareMeasures(
        side(const [('General', 185), ('Reunião', 220), ('Evento', 283)]),
        side(const [('General', 105), ('Reunião', 140), ('Evento', 203)]),
        5,
      );
      // Só o primeiro conta (os outros guardaram a distância ao de cima).
      expect((m['alturaDeLinha']! as List).single, containsPair('oQue', 'distância ao topo do ecrã y −80'));
      expect(barOf({'alturaDeLinha': m['alturaDeLinha']})['passa'], isFalse);
      // Um cartão que o arnês centra (o primeiro texto a meio da janela): a posição é a do arnês e o
      // topo não conta.
      final fragment = compareMeasures(
        side(const [('General', 485), ('Reunião', 520)]),
        side(const [('General', 5), ('Reunião', 40)]),
        5,
      );
      expect(fragment['alturaDeLinha'], isEmpty);
    });

    test('altura de linha: a distância ao vizinho de cima mudou; descer junto só conta no primeiro', () {
      Map<String, Object?> side(List<(String, double)> rows) => {
        'largura': 400,
        'altura': 1000,
        'textos': [
          for (final (text, y) in rows) {'t': text, 'x': 16, 'y': y, 'w': 90, 'h': 20},
        ],
        'caixas': const <Object>[],
      };
      // Tudo desceu 40 px (um cabeçalho mais alto que não tem texto): conta o primeiro (ao topo do
      // ecrã); o segundo guardou a distância ao de cima.
      final same = compareMeasures(side(const [('A', 100), ('B', 156)]), side(const [('A', 140), ('B', 196)]), 5);
      expect([for (final t in (same['alturaDeLinha']! as List).cast<Map>()) t['t']], ['A']);
      // A segunda linha ficou 16 px mais baixa.
      final m = compareMeasures(
        side(const [('A', 100), ('B', 156), ('C', 212)]),
        side(const [('A', 100), ('B', 156), ('C', 196)]),
        5,
      );
      expect(
        (m['alturaDeLinha']! as List).single,
        containsPair('oQue', 'distância ao de cima y −16 (o de cima é "B")'),
      );
    });

    test('altura de linha na página inteira: abaixo da janela, o que está desenhado dos dois lados conta', () {
      // (y > 1000: fora da janela; 'f' é como o coletor marca o que está lá mas não se vê)
      Map<String, Object?> side(List<(String, double)> rows) => {
        'largura': 400,
        'altura': 1000,
        'textos': [
          for (final (text, y) in rows) {'t': text, 'x': 16, 'y': y, 'w': 90, 'h': 20, if (y >= 1000) 'f': true},
        ],
        'caixas': const <Object>[],
      };
      const top = [('A', 100.0), ('B', 156.0)];
      // Os itens 2 e 3 de uma lista, abaixo da janela: entre eles o convertido pôs mais 8 px.
      final m = compareMeasures(
        side(const [...top, ('Rui', 1100), ('Eva', 1156), ('Histórico', 1212)]),
        side(const [...top, ('Rui', 1100), ('Eva', 1164), ('Histórico', 1220)]),
        5,
      );
      final rows = (m['alturaDeLinha']! as List).cast<Map>();
      // Só a Eva: o Histórico guardou a distância a ela.
      expect([for (final t in rows) t['t']], ['Eva']);
      expect(rows.single, containsPair('oQue', 'distância ao de cima y +8 (o de cima é "Rui"), abaixo da janela'));
      expect(barOf({'alturaDeLinha': m['alturaDeLinha']})['passa'], isFalse);
      // Sem defeito abaixo da janela, nada conta; e o que fica fora da vista nos dois lados não é
      // "texto cortado" (isso é só um texto que o original mostra e o convertido não).
      final same = compareMeasures(
        side(const [...top, ('Rui', 1100), ('Eva', 1156)]),
        side(const [...top, ('Rui', 1101), ('Eva', 1157)]),
        5,
      );
      expect(same['alturaDeLinha'], isEmpty);
      expect(same['foraDaVista'], isEmpty);
      // Um texto abaixo da janela que só um dos lados tem não dá altura de linha (não tem par).
      final alone = compareMeasures(side(const [...top, ('Rui', 1100)]), side(top), 5);
      expect(alone['alturaDeLinha'], isEmpty);
    });

    test('o relatório diz o código medido: o HEAD efetivo e o que foi alterado à mão', () {
      expect(
        codeLine({'commit': '1384d62', 'alterados': <String>[]}),
        '**Código medido:** HEAD `1384d62`, sem alterações.',
      );
      expect(
        codeLine({
          'commit': '2c842da',
          'alterados': ['tool/fidelidade.dart'],
        }),
        '**Código medido:** HEAD `2c842da`, com alterações em `tool/fidelidade.dart`.',
      );
      expect(codeLine(null), contains('desconhecido'));
    });

    test('página inteira: os casos de canto (vizinho à vista, outra página, repetidos, sem contar a dobrar)', () {
      // (x, y, texto); escondido = fora da janela de 400×1000
      Map<String, Object?> side(List<(double, double, String)> rows) => {
        'largura': 400,
        'altura': 1000,
        'textos': [
          for (final (x, y, text) in rows)
            {'t': text, 'x': x, 'y': y, 'w': 90, 'h': 20, if (y >= 1000 || x >= 400) 'f': true},
        ],
        'caixas': const <Object>[],
      };
      List<Object?> lines(Map<String, Object?> m) => [
        for (final t in (m['alturaDeLinha']! as List).cast<Map>()) t['t'],
      ];
      // O primeiro de baixo da janela tem o vizinho de cima à vista, e o espaço entre os dois mudou.
      final first = compareMeasures(
        side(const [(16, 100, 'A'), (16, 960, 'B'), (16, 1020, 'C')]),
        side(const [(16, 100, 'A'), (16, 960, 'B'), (16, 1032, 'C')]),
        5,
      );
      expect(lines(first), ['C']);
      expect((first['alturaDeLinha']! as List).single, containsPair('abaixoDaJanela', true));
      // Outra página de um PageView (cortada de lado, x ≥ 400): não conta, mesmo com a primeira
      // página com uma altura errada (o vizinho de cima seria um texto de outra página).
      final page = compareMeasures(
        side(const [(16, 100, 'A'), (16, 300, 'B'), (416, 400, 'Página 2')]),
        side(const [(16, 100, 'A'), (16, 308, 'B'), (416, 400, 'Página 2')]),
        5,
      );
      expect(lines(page), ['B']);
      // Rótulos repetidos em número diferente: os de baixo não roubam o par dos de cima.
      final repeated = compareMeasures(
        side(const [(16, 100, 'Editar'), (16, 200, 'Editar'), (16, 1100, 'Editar'), (16, 1200, 'Editar')]),
        side(const [(16, 100, 'Editar'), (16, 200, 'Editar'), (16, 300, 'Editar')]),
        5,
      );
      // (o terceiro do convertido está à vista, a y 300, e casa com o de y 1100 do original: o
      // convertido ficou mais compacto, e o espaço até ao de cima mudou)
      expect(lines(repeated), ['Editar']);
      expect((repeated['alturaDeLinha']! as List).single, containsPair('oQue', contains('abaixo da janela')));
      // Um defeito à vista e o de baixo sem defeito próprio: o de cima conta uma vez e o de baixo,
      // que guardou a distância a ele, não herda o desvio.
      final once = compareMeasures(
        side(const [(16, 100, 'A'), (16, 900, 'B'), (16, 1100, 'C')]),
        side(const [(16, 100, 'A'), (16, 916, 'B'), (16, 1116, 'C')]),
        5,
      );
      expect(lines(once), ['B']);
      // Do lado do convertido, um escondido a meio da janela (um ExpansionTile fechado) não casa
      // com um texto de baixo da janela do original: não tem posição que se compare.
      Map<String, Object?> folded(List<(double, double, String, bool)> rows) => {
        'largura': 400,
        'altura': 1000,
        'textos': [
          for (final (x, y, text, hidden) in rows) {'t': text, 'x': x, 'y': y, 'w': 90, 'h': 20, if (hidden) 'f': true},
        ],
        'caixas': const <Object>[],
      };
      final tile = compareMeasures(
        folded(const [(16, 100, 'A', false), (16, 1100, 'Editar', true)]),
        folded(const [(16, 100, 'A', false), (16, 300, 'Editar', true)]),
        5,
      );
      expect(tile['alturaDeLinha'], isEmpty);
    });
  });

  test('as letras: as fontes do pubspec do projeto, ou a letra de teste se for pedida', () {
    final dir = Directory.systemTemp.createTempSync('fidelidade_letras');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/pubspec.yaml').writeAsStringSync('''
name: app
flutter:
  fonts:
    - family: Inter
      fonts:
        - asset: fonts/Inter-Regular.ttf
        - asset: fonts/Inter-Bold.ttf
          weight: 700
    - family: Falta
      fonts:
        - asset: fonts/nao_existe.ttf
''');
    Directory('${dir.path}/fonts').createSync();
    File('${dir.path}/fonts/Inter-Regular.ttf').writeAsStringSync('x');
    File('${dir.path}/fonts/Inter-Bold.ttf').writeAsStringSync('x');
    final letters = fontsFor(dir.path);
    expect(letters.fonts['Inter'], hasLength(2));
    expect(letters.fonts['Inter']!.first, endsWith('fonts/Inter-Regular.ttf'));
    expect(letters.fonts.containsKey('Falta'), isFalse);
    expect(letters.note, contains('fontes do projeto carregadas: Inter'));

    // A Roboto vem da cache do SDK quando lá está (é a do Android); sem ela, a Segoe UI.
    final sdk = Directory('${dir.path}/sdk/bin/cache/artifacts/material_fonts')..createSync(recursive: true);
    File('${sdk.path}/roboto-regular.ttf').writeAsStringSync('x');
    File('${sdk.path}/roboto-bold.ttf').writeAsStringSync('x');
    final withRoboto = fontsFor(dir.path, flutterRoot: '${dir.path}/sdk');
    expect(withRoboto.fonts['Roboto'], hasLength(2));
    expect(withRoboto.fonts['Roboto']!.first, endsWith('roboto-regular.ttf'));
    expect(withRoboto.note, contains('Roboto (da cache do SDK'));

    final test = fontsFor(dir.path, testFont: true);
    expect(test.fonts, isEmpty);
    expect(test.note, contains('letra de teste'));
  });

  group('m4-importador-1-1-6: os ecrãs que não se mediam', () {
    late Directory dir;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('fid_privado_');
      File('${dir.path}/lib/x.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync('''
import 'package:flutter/widgets.dart';

class _Ecra extends StatelessWidget {
  const _Ecra(this.id, {super.key, this.titulo = 'a'});
  final int id;
  final String titulo;
  @override
  Widget build(BuildContext context) => const SizedBox();
}
''');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('um original numa classe privada abre-se por uma função exposta só na cópia', () {
      final s = {'classe': '_Ecra', 'ficheiro': 'lib/x.dart'};
      final r = originalCall(dir.path, 'app', s, {'id': '7', 'titulo': "'b'"});
      expect(r.why, isNull);
      expect(r.call, "fid_orig.fidOriginalEcra(7, 'b')");
      expect(r.import, "import 'package:app/x.dart' as fid_orig;");
      expect(r.expose, contains('Widget fidOriginalEcra(dynamic a0, dynamic a1) => _Ecra(a0, titulo: a1);'));
      // Os parâmetros opcionais sem valor ficam com o valor por omissão do original.
      expect(originalCall(dir.path, 'app', s, {'id': '7'}).expose, contains('=> _Ecra(a0);'));
    });

    test('a função exposta junta-se ao ficheiro da cópia uma só vez', () {
      final s = {'classe': '_Ecra', 'ficheiro': 'lib/x.dart'};
      final r = originalCall(dir.path, 'app', s, {'id': '7'});
      exposeOriginal(dir.path, s, r.expose!);
      exposeOriginal(dir.path, s, r.expose!);
      final src = File('${dir.path}/lib/x.dart').readAsStringSync();
      expect('fidOriginalEcra('.allMatches(src), hasLength(1));
    });

    test('sem teste do portão: o motivo vem do portao.json (naoTestaveis do projeto)', () {
      File('${dir.path}/portao.json').writeAsStringSync(
        '{"detalhe": {"tenda": {"naoTestaveis": {"FormA": "não testável: parâmetro `x` do tipo `Foo` sem valor de exemplo"}}}}',
      );
      expect(gateReasons(dir.path, 'tenda'), {
        'FormA': 'não testável: parâmetro `x` do tipo `Foo` sem valor de exemplo',
      });
      expect(gateReasons(dir.path, 'outro'), isEmpty);
      expect(gateReasons('${dir.path}/nada', 'tenda'), isEmpty);
    });

    test('um original público não precisa de função exposta', () {
      File('${dir.path}/lib/y.dart').writeAsStringSync('''
import 'package:flutter/widgets.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox();
}
''');
      final r = originalCall(dir.path, 'app', {'classe': 'Ecra', 'ficheiro': 'lib/y.dart'}, const {});
      expect(r.call, 'fid_orig.Ecra()');
      expect(r.expose, isNull);
    });

    test('original com defeito: fica com a prova, fora da conta, e o relatório diz quantos foram medidos', () {
      final report = buildReport([
        {
          'projeto': 'a',
          'ecras': [
            {
              'form': 'FormUm',
              'classe': 'Um',
              'ficheiro': 'lib/x.dart',
              'estado': 'original com defeito',
              'motivo': 'o original não abre a 400x1000: RenderFlex overflowed',
            },
            {
              'form': 'FormDois',
              'classe': 'Dois',
              'ficheiro': 'lib/x.dart',
              'estado': 'sem teste',
              'motivo': 'falta um valor de exemplo',
            },
          ],
        },
      ], 5);
      final total = report['total']! as Map;
      expect(total['originalComDefeito'], 1);
      expect(total['naoMedidos'], 2);
      expect(total['foraDaConta'], 1);
      final md = renderReport(report);
      expect(
        md,
        contains(
          '0 de 2 medidos, passam a comparação visual com o original 0; 1 com original com defeito; 1 não medidos.',
        ),
      );
      expect(
        md,
        contains('- FormUm (`Um`): original com defeito: o original não abre a 400x1000: RenderFlex overflowed'),
      );
      expect(md, contains('- FormDois (`Dois`): falta um valor de exemplo'));
    });

    test('condição 1: só é "original com defeito" se também falhar sem o arnês, e não por dados ou Provider', () {
      const harness = 'o original não abre a 400x1000: RenderFlex overflowed by 12 pixels';
      final defect = originalFailure(harness, 'RenderFlex overflowed by 12 pixels', ranBare: true);
      expect(defect.estado, 'original com defeito');
      expect(defect.motivo, contains('sem o arnês falha com o mesmo erro: RenderFlex overflowed'));
      // Sem o arnês abre: era o arnês. Não medido.
      expect(originalFailure(harness, null, ranBare: true).estado, 'original não abre no arnês');
      // Falha sem o arnês, mas por falta de um Provider ou de rede: não medido.
      expect(
        originalFailure(
          'o original não abre: ProviderNotFoundException',
          'Could not find the correct Provider<Auth>',
          ranBare: true,
        ).estado,
        'original não abre no arnês',
      );
      expect(
        originalFailure(harness, 'SocketException: Failed host lookup', ranBare: true).estado,
        'original não abre no arnês',
      );
      // O teste sem arnês não compilou: não prova nada.
      expect(
        originalFailure(harness, 'Failed to load "x_semarnes_test.dart"', ranBare: true).estado,
        'original não abre no arnês',
      );
    });

    test('condição 1, revista: o mesmo erro nos dois; contexto da app e asserções do teste não são defeito', () {
      // Um erro genérico do teste sem arnês não prova que é o mesmo.
      expect(
        originalFailure(
          'o original não abre a 400x1000: RangeError (length): Invalid value',
          'Test failed. See '
              'exception logs above.',
          ranBare: true,
        ).estado,
        'original não abre no arnês',
      );
      // Outro erro sem o arnês: não é o mesmo defeito.
      expect(
        originalFailure(
          'o original não abre a 400x1000: Incorrect use of ParentDataWidget.',
          'RangeError (length): Invalid value',
          ranBare: true,
        ).estado,
        'original não abre no arnês',
      );
      // O mesmo erro: defeito do original.
      expect(
        originalFailure(
          'o original não abre a 400x1000: Incorrect use of ParentDataWidget.',
          'Incorrect use of ParentDataWidget.',
          ranBare: true,
        ).estado,
        'original com defeito',
      );
      // O contexto que só a app monta, e as asserções do flutter_test: não medido.
      for (final e in [
        'No Material widget found.',
        'No GoRouter found in context',
        'No TabController for TabBar.',
        "'package:tenda_bible/src/ui/scope.dart': Failed assertion: line 31 pos 12: 'scope != null': BibleScope em falta",
        "'package:flutter_test/src/binding.dart': Failed assertion: line 1912 pos 9: '_pendingExceptionDetails != null'",
      ]) {
        expect(
          originalFailure('o original não abre a 400x1000: $e', e, ranBare: true).estado,
          'original não abre no arnês',
          reason: e,
        );
      }
    });

    test('condição 1, revista: o teste sem o arnês cita a exceção', () {
      final t = GateTest.parse(_gateTestForBare)!;
      final bare = t.bareOriginalTest((
        call: 'fid_orig.Ecra()',
        import: "import 'package:app/x.dart' as fid_orig;",
        why: null,
        expose: null,
      ));
      expect(bare, contains('final e = tester.takeException();'));
      expect(bare, contains(r"if (e != null) fail('$e'.split('\n').first.trim());"));
    });

    test('a frase para fora: só os projetos de terceiros, ao lado da do banco inteiro', () {
      Map<String, Object?> one(String form) => {
        'form': form,
        'classe': form,
        'ficheiro': 'lib/x.dart',
        'estado': 'medido',
        'defeitos': 0,
        'nota': 100,
        'notas': <String, Object?>{},
        'tamanhos': <String, Object?>{},
        'fasquia': barOf(const {}),
      };
      final report = buildReport([
        {
          'projeto': 'tenda',
          'ecras': [one('FormA'), one('FormB')],
        },
        {
          'projeto': 'animations',
          'ecras': [one('FormC')],
        },
      ], 5);
      final md = renderReport(report);
      expect(
        md,
        contains(
          'Banco inteiro: 3 de 3 medidos, passam a comparação visual com o original 3; 0 com original com defeito; 0 não medidos.',
        ),
      );
      expect(
        md,
        contains(
          'Só projetos de terceiros (sem acessos_vieira, padroes, pvcraft_autos_app, studio_vieira, '
          'tenda, tenda_bible): 1 de 1 medidos, passam a comparação visual com o original 1; 0 com original com defeito; 0 não medidos.',
        ),
      );
    });

    test('condição 1: o teste sem o arnês abre o original numa MaterialApp simples', () {
      final t = GateTest.parse(_gateTestForBare)!;
      final bare = t.bareOriginalTest((
        call: 'fid_orig.Ecra()',
        import: "import 'package:app/x.dart' as fid_orig;",
        why: null,
        expose: null,
      ));
      expect(bare, startsWith("import 'package:app/x.dart' as fid_orig;\n"));
      expect(bare, contains('MaterialApp(home: Material(child: fid_orig.Ecra()))'));
      expect(bare, isNot(contains('arnes.montar')));
    });

    test('condição 2: a frase do total tem sempre todos os ecrãs', () {
      expect(
        totalSentence({'medidos': 380, 'formularios': 491, 'passam': 300, 'naoMedidos': 111, 'foraDaConta': 20}),
        '380 de 491 medidos, passam a comparação visual com o original 300; 20 com original com defeito; '
        '91 não medidos.',
      );
    });

    test('a frase aprovada pelo Líder leva a percentagem nativa e as duas percentagens', () {
      expect(
        publicSentence(
          {'medidos': 173, 'formularios': 219, 'passam': 162, 'naoMedidos': 46, 'foraDaConta': 0},
          12,
          0.447,
        ),
        'Em 12 projetos de terceiros (219 ecrãs), 173 foram medidos e 162 passam a comparação visual com o '
        'original (94 % dos medidos, 74 % do total); 46 não abrem fora da app. Nesses projetos, 45 % dos '
        'componentes ficam nativos; o resto mantém o código original num TWidgetHost.',
      );
    });

    test('Nativo %: convertidos sobre convertidos mais nós em TWidgetHost, por projeto e no total', () {
      final native = {
        'projetos': {
          'a': {'convertidos': 12, 'nosEmHosts': 282},
          'b': {'convertidos': 88, 'nosEmHosts': 18},
        },
      };
      expect(nativeShare(native, ['a'])!, closeTo(0.0408, 0.0001));
      expect(nativeShare(native, ['a', 'b'])!, closeTo(0.25, 0.0001));
      expect(nativeShare(native, ['c']), isNull);
      expect(nativeShare(null, ['a']), isNull);
      final report = buildReport([
        {'projeto': 'a', 'ecras': const <Object>[]},
      ], 5)..['nativo'] = native;
      final md = renderReport(report);
      expect(md, contains('Nativo %'));
      expect(md, contains('passa por construção'));
      expect(md, contains('| 4.1 |'));
    });

    test('os dois conjuntos lado a lado, cada um com a lista e o nativo, e o aviso sobre "terceiros"', () {
      final native = {
        'projetos': {
          'padroes': {'convertidos': 90, 'nosEmHosts': 10},
          'tenda': {'convertidos': 90, 'nosEmHosts': 10},
          'studio_vieira': {'convertidos': 50, 'nosEmHosts': 50},
          'x': {'convertidos': 10, 'nosEmHosts': 30},
        },
      };
      final t = setsTable(['padroes', 'tenda', 'studio_vieira', 'x'], native);
      expect(t, contains('| De fora do portão | 2 | 42.9 | studio_vieira, x |'));
      expect(t, contains('| De terceiros | 1 | 25 | x |'));
      expect(t, contains('Nenhum texto público diz "terceiros" junto do número dos de fora do portão'));
      expect(converterMark('2026-12-07T20:43:45.1'), '(conversor de 07/12; interna)');
    });

    test('o cabeçalho diz de que portão é o conversor medido e que commits vieram depois', () {
      expect(
        converterLine('2026-12-07T20:43:45.154768', ['2654b90', '25c935c']),
        '**Conversor medido:** o do portão gerado a 2026-12-07 20:43, anterior a 25c935c, 2654b90 '
        '(mudanças no conversor depois dele; não entram nesta medida).',
      );
      expect(converterLine('2026-12-07T20:43:45', const []), endsWith('20:43, o mesmo do HEAD.'));
      expect(converterLine(null, null), '');
    });

    test('condição 3: os medidos pela função pública ficam marcados como medidos com adaptação', () {
      Map<String, Object?> measured(String form, {String? adaptacao}) => {
        'form': form,
        'classe': form,
        'ficheiro': 'lib/x.dart',
        'estado': 'medido',
        'adaptacao': ?adaptacao,
        'defeitos': 0,
        'nota': 100,
        'notas': <String, Object?>{},
        'tamanhos': <String, Object?>{},
        'fasquia': barOf(const {}),
      };
      final report = buildReport([
        {
          'projeto': 'a',
          'ecras': [measured('FormUm', adaptacao: adaptationPrivate), measured('FormDois')],
        },
      ], 5);
      expect((report['total']! as Map)['comAdaptacao'], 1);
      expect(renderReport(report), contains('Dos medidos, 1 com adaptação'));
    });
  });

  // Condição 3: a função exposta só chama o construtor; o ecrã desenha o mesmo. A linha abaixo é a
  // que originalCall gera para `_Ecra(this.id, {this.titulo})` (confirmado no primeiro expect).
  testWidgets('condição 3: abrir pela função exposta desenha o mesmo que abrir a classe privada', (tester) async {
    final dir = Directory.systemTemp.createTempSync('fid_mesmo_');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/lib/x.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        'class _Ecra extends StatelessWidget {\n  const _Ecra(this.id, {super.key, this.titulo = \'a\'});\n}\n',
      );
    final r = originalCall(
      dir.path,
      'app',
      {'classe': '_Ecra', 'ficheiro': 'lib/x.dart'},
      {'id': '7', 'titulo': "'b'"},
    );
    expect(r.expose, contains('Widget fidOriginalEcra(dynamic a0, dynamic a1) => _Ecra(a0, titulo: a1);'));

    Future<List<String>> texts(Widget w) async {
      await tester.pumpWidget(MaterialApp(home: Material(child: w)));
      return [for (final e in find.byType(Text).evaluate()) (e.widget as Text).data ?? ''];
    }

    final direct = await texts(const _Ecra(7, titulo: 'b'));
    final exposed = await texts(fidOriginalEcra(7, 'b'));
    expect(exposed, direct);
    expect(direct, ['7', 'b']);
  });
}

class _Ecra extends StatelessWidget {
  const _Ecra(this.id, {this.titulo = 'a'});
  final int id;
  final String titulo;
  @override
  Widget build(BuildContext context) => Column(children: [Text('$id'), Text(titulo)]);
}

// A mesma linha que originalCall gera (ver o expect do teste acima).
Widget fidOriginalEcra(dynamic a0, dynamic a1) => _Ecra(a0, titulo: a1);

const _gateTestForBare = '''
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('abre FormEcra', (tester) async {
    final form = TFormEcra();
    // A primeira exceção
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _Assets(),
        child: MaterialApp(home: Material(child: form.widget())),
      ),
    );
  });
}
''';
