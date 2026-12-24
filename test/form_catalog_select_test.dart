// O catálogo do assistente só com os componentes relevantes (reports/desenho-catalogo-relevante.md, com a
// decisão do Líder de 10/12): a seleção lexical (5 de base, até 14 tipos, 18 se a descrição for vaga, o
// teto de 13500) aplica-se aos fornecedores locais; o Claude e a nuvem levam o catálogo inteiro.
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:flutter_test/flutter_test.dart';

const _base = ['TScrollBox', 'TLabel', 'TButton', 'TEdit', 'TPanel'];

/// Descrição → os tipos que o formulário pede (o que a seleção tem de conter).
const _casos = <(String, List<String>)>[
  ('um ecrã de login com email, senha e botão entrar', ['TEdit', 'TButton']),
  ('formulário de registo com nome, data de nascimento e aceitar os termos', ['TEdit', 'TDateEdit', 'TCheckBox']),
  ('um ecrã com um mapa e a localização da loja', ['TMapView']),
  ('painel com um gráfico de barras das vendas e uma tabela', ['TChart', 'TStringGrid']),
  ('definições com interruptor do modo escuro e volume', ['TSwitch', 'TTrackBar']),
  ('perfil com avatar, fotografia e notas em várias linhas', ['TImage', 'TMemo']),
  ('um leitor de música com podcast para ouvir', ['TAudioPlayer']),
  ('abas com separadores para dados e histórico', ['TPageControl']),
  ('navegação inferior com destinos', ['TNavigationBar']),
  ('escolher a categoria e o idioma numa lista suspensa', ['TComboBox']),
  ('opção exclusiva entre pagamento e levantamento', ['TRadioGroup']),
  ('lista de tarefas com histórico', ['TListView']),
  ('uma galeria de imagens em carrossel', ['TCarousel']),
  ('barra de progresso do carregamento', ['TProgressBar']),
  ('menu lateral com gaveta', ['TDrawer']),
  ('ecrã que lista registos da tabela supabase', ['TSupabaseTable']),
  ('chamar uma api rest e mostrar o resultado', ['TRESTRequest']),
  ('grelha de dados com navegador de registos', ['TDBGrid', 'TDBNavigator']),
  ('etiquetas de filtro e botões segmentados', ['TChip', 'TSegmentedButton']),
  ('secção que expande e recolhe', ['TExpander']),
];

void main() {
  test('a seleção traz sempre os cinco de base, e os que a descrição pede', () {
    for (final (desc, esperados) in _casos) {
      final t = relevantTypes(desc);
      expect(t, containsAll(_base), reason: desc);
      expect(t, containsAll(esperados), reason: desc);
      expect(t.length, lessThanOrEqualTo(18), reason: desc);
    }
  });

  test('até 14 tipos quando a descrição é concreta; o resto fica de fora', () {
    final t = relevantTypes('um ecrã com mapa, gráfico, tabela, imagem, áudio, lista, abas, data, hora, switch, '
        'slider, progresso, memo, combo, rádio, chip, carrossel');
    expect(t.length, lessThanOrEqualTo(14));
    expect(t, containsAll(_base));
  });

  test('uma descrição vaga alarga até 18 com os tipos mais comuns', () {
    final t = relevantTypes('um ecrã de definições');
    expect(t.length, greaterThan(8));
    expect(t.length, lessThanOrEqualTo(18));
    expect(t, containsAll(_base));
    expect(t, contains('TSwitch'), reason: 'definições');
  });

  test('palavras que só coincidem com nomes de propriedades não tiram a descrição de «vaga»', () {
    final t = relevantTypes('items');
    expect(t.length, 18, reason: 'continua vaga: alarga com os mais comuns');
    expect(t, containsAll(['TSwitch', 'TCheckBox']));
  });

  test('as palavras de ligação (uma, com, para…) não pontuam: a tabela ganha ao «uma» dos botões de opção', () {
    final t = relevantTypes('painel com um gráfico de barras das vendas e uma tabela');
    expect(t, containsAll(['TChart', 'TStringGrid']));
    expect(relevantTypes('uma com para sem'), isNot(contains('TRadioButton')));
  });

  test('um painel só pede TAnimatedPanel quando há uma indicação de animação', () {
    final sales = relevantTypes('painel com um gráfico de barras das vendas e uma tabela');
    expect(sales, containsAll(['TPanel', 'TChart', 'TStringGrid']));
    expect(sales, isNot(contains('TAnimatedPanel')));
    expect(sales.length, lessThanOrEqualTo(14));
    expect(relevantTypes('painel'), isNot(contains('TAnimatedPanel')));
    for (final query in ['painel animado', 'animação', 'transicao', 'AnimatedSwitcher', 'TAnimatedPanel']) {
      expect(relevantTypes(query), contains('TAnimatedPanel'), reason: query);
    }
  });

  test('o orçamento nunca tira os cinco de base (senão o enum do esquema ficava vazio)', () {
    final t = relevantTypes('mapa gráfico', budget: 100);
    expect(t, containsAll(_base));
    expect(relevantTypes('', budget: 1), containsAll(_base));
  });

  test('sem acentos nem maiúsculas, e o nome do tipo conta', () {
    expect(relevantTypes('UM MAPA'), contains('TMapView'));
    expect(relevantTypes('quero um TChart'), contains('TChart'));
    expect(relevantTypes('quero um tchart'), contains('TChart'));
  });

  test('a ordem é a do catálogo (estável), sem repetidos', () {
    final t = relevantTypes('mapa e gráfico com imagem');
    final ordem = [for (final c in radComponents) c.type];
    final idx = [for (final x in t) ordem.indexOf(x)];
    expect(idx, everyElement(greaterThanOrEqualTo(0)));
    expect(idx, [...idx]..sort());
    expect(t.toSet().length, t.length);
  });

  test('o orçamento: o pior caso e o caso sem pontos cabem em 13500, nos dois modos', () {
    final todos = [for (final c in radComponents) if (c.page != 'System') c.type];
    for (final desc in ['', 'zzz qqq', 'mapa gráfico tabela imagem áudio lista abas data hora switch slider progresso']) {
      final t = relevantTypes(desc);
      expect(formSpecSystemPrompt(types: t).length, lessThan(formSpecBudget), reason: desc);
      expect(formSpecSystemPrompt(pares: true, types: t).length, lessThan(formSpecBudget), reason: desc);
    }
    // o orçamento tira o último tipo quando não cabe
    final largo = relevantTypes('mapa gráfico tabela imagem áudio');
    final apertado = relevantTypes('mapa gráfico tabela imagem áudio', budget: 5500);
    expect(formSpecSystemPrompt(types: apertado).length, lessThan(5500));
    expect(apertado.length, lessThan(largo.length));
    expect(apertado, containsAll(_base));
    expect(todos.length, greaterThan(14));
  });

  test('o pedido com a seleção é bem mais curto que o catálogo inteiro', () {
    final inteiro = formSpecSystemPrompt().length;
    final t = relevantTypes('um ecrã de login com email e senha');
    expect(formSpecSystemPrompt(types: t).length, lessThan(inteiro * 0.7));
  });

  test('o esquema acompanha: um ramo por tipo da seleção (mais os filhos fixos dos pares)', () {
    List<Object?> tipos(List<String>? t) => [
      for (final b in ((formSpecSchema(types: t)[r'$defs'] as Map)['componente'] as Map)['oneOf'] as List)
        ((((b as Map)['properties'] as Map)['tipo'] as Map)['enum'] as List).single,
    ];
    final t = relevantTypes('login com email');
    expect(tipos(t), containsAll(t));
    expect(tipos(t).toSet().difference({...t, 'TTabSheet', 'TNavItem'}), isEmpty);
    expect(tipos(['TLabel']), ['TLabel']);
    expect(tipos(['TLabel', 'TPageControl']), containsAll(['TLabel', 'TPageControl', 'TTabSheet']));
    expect(tipos(['TNavigationBar']), containsAll(['TNavigationBar', 'TNavItem']));
    expect(tipos(null), containsAll(['TLabel', 'TTabSheet', 'TNavItem']), reason: 'sem seleção, tudo como hoje');
  });

  test('sem seleção, o catálogo e o pedido são os de hoje', () {
    expect(formSpecSystemPrompt(), contains('TPageControl'));
    expect(formSpecCatalog(), contains('TSupabaseTable'));
    expect(formSpecCatalog(only: ['TLabel']), isNot(contains('TButton')));
    expect(formSpecCatalog(only: ['TLabel']), contains('TLabel'));
  });

  test('as linhas de ajuda do catálogo só aparecem com os componentes que as justificam', () {
    final s = formSpecSystemPrompt(types: ['TLabel', 'TButton']);
    expect(s, isNot(contains('TPageControl leva filhos')));
    expect(s, isNot(contains('Todos os contentores com caixa')));
    expect(formSpecSystemPrompt(types: ['TPageControl']), contains('TPageControl leva filhos TTabSheet'));
  });

  test('todo o componente do catálogo tem palavras de pesquisa', () {
    for (final c in radComponents) {
      if (c.page == 'System' || !{'Standard', 'Additional', 'Layout', 'Data'}.contains(c.page)) continue;
      expect(c.hints.trim(), isNotEmpty, reason: '${c.type} sem hints');
    }
  });

  test('a descrição tira-se do pedido do utilizador', () {
    expect(formSpecDescription(formSpecUserPrompt('  um ecrã de login ', 'FormA')), 'um ecrã de login');
    expect(formSpecDescription('outra coisa'), 'outra coisa');
  });

  group('o leitor', () {
    const spec = '{"componentes": [{"tipo": "TMapView", "nome": "Mapa1", "propriedades": [], "filhos": []},'
        '{"tipo": "TLabel", "nome": "L1", "propriedades": [], "filhos": []}]}';

    test('sem a lista enviada, aceita tudo sem avisos de tipo (como hoje)', () {
      final r = parseFormSpec(spec, formName: 'F1');
      expect(r.warnings.where((w) => w.contains('lista enviada')), isEmpty);
      expect(r.root.find('Mapa1'), isNotNull);
    });

    test('um tipo que existe e não foi enviado entra, com um aviso', () {
      final r = parseFormSpec(spec, formName: 'F1', sentTypes: {'TLabel', 'TButton'});
      expect(r.root.find('Mapa1'), isNotNull, reason: 'aceita-se');
      expect(r.warnings.where((w) => w.contains('TMapView') && w.contains('lista enviada')), hasLength(1));
      expect(r.warnings.where((w) => w.contains('TLabel') && w.contains('lista enviada')), isEmpty);
    });

    test('o aviso de um tipo não enviado sai uma só vez por tipo', () {
      const muitos = '{"componentes": ['
          '{"tipo": "TMapView", "nome": "M1", "propriedades": [], "filhos": []},'
          '{"tipo": "TMapView", "nome": "M2", "propriedades": [], "filhos": []},'
          '{"tipo": "TMapView", "nome": "M3", "propriedades": [], "filhos": []}]}';
      final r = parseFormSpec(muitos, formName: 'F1', sentTypes: {'TLabel'});
      expect(r.warnings.where((w) => w.contains('lista enviada')), hasLength(1));
    });

    test('um tipo que não existe continua a ficar de fora', () {
      final r = parseFormSpec(
        '{"componentes": [{"tipo": "TInventado", "nome": "X", "propriedades": [], "filhos": []}]}',
        formName: 'F1',
        sentTypes: {'TLabel'},
      );
      expect(r.root.find('X'), isNull);
    });
  });
}
