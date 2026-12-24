// "Novo formulário a partir de descrição": o modelo (LaLa local ou Claude) devolve o
// desenho em JSON; aqui faz-se o pedido e lê-se a resposta com as mesmas regras do
// assistente (tipos, propriedades e valores validados), sem confiar no que vem.
import 'dart:convert';



import '../core/codegen.dart';
import '../core/meta.dart';
import '../core/model.dart';
import '../core/nome_componente.dart';
import '../l10n/ide_l10n.dart';
import 'assistant_tools.dart';
import 'providers.dart' show isLocalUrl;

/// O formulário pronto a criar, e o que foi preciso corrigir ou deitar fora.
class FormSpecResult {
  FormSpecResult(this.root, this.code, this.warnings, {this.errors = const []});
  final CompModel root;
  final String code;
  final List<String> warnings;

  /// Os avisos que são erros do modelo (tipo ou propriedade que não existe, valor que não serve, evento que o
  /// componente não tem), cada um com o componente e o tipo: vão no pedido da repetição. Também estão em [warnings].
  final List<String> errors;

  int get componentCount => root.descendants.length;
}

class FormSpecError implements Exception {
  FormSpecError(this.message);
  final String message;
  @override
  String toString() => message;
}

const _pages = {'Standard', 'Additional', 'Layout', 'Data'};
const _shared = {
  'Left',
  'Top',
  'Width',
  'Height',
  'Align',
  'Anchors',
  // Também de todos: dito uma vez no pedido, em vez de em cada componente (o modelo local tem pouco
  // contexto).
  'AlignSelf',
  // As frações e o Flex (1-1-16) também são de todos: no catálogo ocupavam uma linha por componente.
  'Flex',
  'FlexFit',
  'WidthFactor',
  'HeightFactor',
  'Slot',
  'Visible',
  'Enabled',
  'Hint',
  // (o menu de contexto: em todos os visuais, 47 linhas do catálogo)
  'PopupMenu',
  'SemanticLabel',
  'ExcludeSemantics',
  'Opacity',
  'Color',
  'AnimationDuration',
  'AnimationCurve',
  'Font.Size',
  'Font.Color',
  'Font.Bold',
  'Font.Italic',
  'Font.Name',
};

/// As propriedades do gradiente e dos arcos da caixa (o `_box` do meta): em vez de uma linha por
/// contentor, vão numa regra única no fim do catálogo, com a lista explícita das classes.
/// A primeira é a que identifica a caixa.
const _boxGradient = {
  'GradientKind',
  'GradientCenterX',
  'GradientCenterY',
  'GradientRadius',
  'CornerArcs',
  'CornerArcColor',
  'CornerArcsCorner',
  'CornerArcsRadius',
  'CornerArcsWidth',
  'CornerArcsCount',
};

const _boxGradientHint =
    'GradientKind(gkLinear|gkRadial), GradientCenterX, GradientCenterY, GradientRadius, CornerArcs, CornerArcColor, '
    'CornerArcsCorner(acTopRight|acTopLeft|acBottomLeft|acBottomRight), CornerArcsRadius, CornerArcsWidth, CornerArcsCount';

/// Um grupo de propriedades que muitos componentes repetem inteiro (m5-ide-1-3-66): em vez de o dizer em cada
/// linha, vai numa regra única no fim do catálogo, com a lista explícita dos tipos que o têm. Só conta para os
/// componentes que têm o grupo todo; quem só tem parte dele conserva essas propriedades na sua linha.
class _PropGroup {
  const _PropGroup(this.intro, this.keys);
  final String intro;
  final List<String> keys;
}

const _propGroups = [
  // A letra além do tamanho e da cor (42 componentes).
  _PropGroup('Os componentes com letra', ['Font.Weight', 'Font.LineHeight', 'Font.LetterSpacing']),
  // Os contentores de fluxo (TFlowContainer).
  _PropGroup('Os contentores de fluxo', [
    'Gap',
    'Padding',
    'PaddingVertical',
    'PaddingTop',
    'PaddingBottom',
    'AlignItems',
    'MaxContentWidth',
  ]),
];

bool _inGroup(CompMeta c, _PropGroup g) => g.keys.every((k) => c.props.any((p) => p.key == k && !p.designOnly));

/// A propriedade como se escreve no catálogo: os enumerados com os valores, as listas com `[]`.
String _propText(PropDesc p) => p.type == PType.enumeration
    ? '${p.key}(${radEnumNames[p.enumType]!.join('|')})'
    : p.type == PType.strings || p.type == PType.icons
    ? '${p.key}[]'
    : p.key;

/// A linha de catálogo de um componente: as propriedades próprias, com os valores possíveis dos enumerados, e
/// os eventos.
String _catalogLine(CompMeta c) {
  final grouped = {
    for (final g in _propGroups)
      if (_inGroup(c, g)) ...g.keys,
  };
  final props = [
    for (final p in c.props)
      // As Layer* só contam num filho de um TLayerPanel: fora da descrição de todos.
      if (!p.designOnly &&
          !_shared.contains(p.key) &&
          !_boxGradient.contains(p.key) &&
          !layerChildProps.contains(p.key) &&
          !grouped.contains(p.key))
        _propText(p),
  ];
  return '${c.type}${c.container ? ' [contentor]' : ''}${c.nonVisual ? ' [não visual]' : ''}: '
      '${props.join(', ')}${c.events.isEmpty ? '' : ' | ${c.events.join(', ')}'}';
}

/// Os componentes do catálogo do assistente, pela ordem da paleta. Os menus (TMainMenu, TPopupMenu) ficam de
/// fora: o validador ([parseFormSpec]) recusa-os, por desenho (os menus fazem-se no editor de menus), e um tipo
/// que o catálogo oferece e o validador recusa fazia o modelo errar sem remédio. Os outros não visuais
/// (TSupabaseStorage, TTimer…) vão, e o validador aceita-os.
List<CompMeta> _catalogComponents() => [
  for (final c in radComponents)
    if (_pages.contains(c.page) && !isMenuType(c.type)) c,
];

/// Catálogo curto (o modelo local tem pouco contexto): por componente, só as propriedades
/// próprias, com os valores possíveis dos enumerados, e os eventos. Com [only], só os desses tipos (e só as
/// linhas de ajuda que os justificam); sem ele, todos.
String formSpecCatalog({Iterable<String>? only}) {
  final keep = only?.toSet();
  bool wanted(String type) => keep == null || keep.contains(type);
  final b = StringBuffer();
  for (final c in _catalogComponents()) {
    if (wanted(c.type)) b.writeln(_catalogLine(c));
  }
  if (wanted('TPageControl')) {
    b.writeln('TPageControl leva filhos TTabSheet (Caption, Icon), e os componentes vão dentro das páginas.');
  }
  final boxed = [
    for (final c in _catalogComponents())
      if (wanted(c.type) && c.props.any((p) => p.key == _boxGradient.first)) c.type,
  ];
  if (boxed.isNotEmpty) {
    b.writeln(
      'Todos os contentores com caixa (${boxed.join(', ')}) têm também: '
      '$_boxGradientHint.',
    );
  }
  for (final g in _propGroups) {
    final members = [
      for (final c in _catalogComponents())
        if (wanted(c.type) && _inGroup(c, g)) c,
    ];
    if (members.isEmpty) continue;
    final texts = [for (final k in g.keys) _propText(members.first.props.firstWhere((p) => p.key == k))];
    b.writeln('${g.intro} (${members.map((c) => c.type).join(', ')}) têm também: ${texts.join(', ')}.');
  }
  return b.toString();
}

/// O teto, em caracteres, do pedido ao modelo.
const formSpecBudget = 13500;

const _baseTypes = ['TScrollBox', 'TLabel', 'TButton', 'TEdit', 'TPanel'];

/// Os tipos mais comuns, que alargam a seleção quando a descrição é vaga.
const _commonTypes = [
  'TCheckBox',
  'TSwitch',
  'TComboBox',
  'TMemo',
  'TListView',
  'TImage',
  'TRadioGroup',
  'TDateEdit',
  'TListTile',
  'TGroupBox',
  'TChip',
  'TProgressBar',
  'TIconButton',
];

String _fold(String s) {
  const from = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyy';
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b.toString();
}

/// As palavras de ligação, que não dizem que componente é preciso (e que as palavras de pesquisa de um
/// componente também poderiam trazer por acaso).
const _linkWords = {
  'um', 'uma', 'uns', 'umas', 'o', 'a', 'os', 'as', 'de', 'do', 'da', 'dos', 'das', 'em', 'no', 'na', 'nos', 'nas', //
  'com', 'sem', 'para', 'por', 'que', 'e', 'ou', 'ao', 'aos', 'se', 'so', 'como', 'mais', 'cada', 'todo', 'todos',
};

/// As palavras de uma descrição (sem acentos, em minúsculas), com a forma do singular de cada plural
/// (imagens → imagem, botões → botão, listas → lista).
Set<String> _words(String description) {
  final out = <String>{};
  for (final w in _fold(description).split(RegExp('[^a-z0-9]+'))) {
    if (w.isEmpty || _linkWords.contains(w)) continue;
    out.add(w);
    if (w.length > 3) {
      if (w.endsWith('ns')) {
        out.add('${w.substring(0, w.length - 2)}m');
      } else if (w.endsWith('oes')) {
        out.add('${w.substring(0, w.length - 3)}ao');
      } else if (w.endsWith('s')) {
        out.add(w.substring(0, w.length - 1));
      }
    }
  }
  return out;
}

/// Os tipos do catálogo que a [description] pede, para o pedido aos modelos locais (decisão do Líder, 10/12):
/// os cinco de base, mais os que a descrição nomeia (100 pontos), cujas palavras de pesquisa usa (5 cada) ou
/// cujas propriedades nomeia (1 cada), até [limit] (por pontos e, em empate, por nome). Com menos de 3 além dos
/// de base, a descrição é vaga: alarga-se até [vagueLimit] com os tipos mais comuns. Se o pedido passar do
/// [budget], tira-se o último escolhido até caber. Sem chamada ao modelo. A ordem é a do catálogo.
List<String> relevantTypes(
  String description, {
  int limit = 14,
  int vagueLimit = 18,
  int budget = formSpecBudget,
}) {
  final words = _words(description);
  final comps = _catalogComponents();
  final byType = {for (final c in comps) c.type: c};
  int score(CompMeta c) {
    final t = _fold(c.type);
    var s = words.contains(t) || words.contains(t.substring(1)) ? 100 : 0;
    s += 5 * _fold(c.hints).split(' ').toSet().where((h) => h.isNotEmpty && words.contains(h)).length;
    s += {
      for (final p in c.props)
        if (!p.designOnly && !_shared.contains(p.key)) _fold(p.key),
    }.where(words.contains).length;
    return s;
  }

  final ranked = [
    for (final c in comps)
      if (!_baseTypes.contains(c.type) && score(c) > 0) (c.type, score(c)),
  ]..sort((a, b) => b.$2 != a.$2 ? b.$2.compareTo(a.$2) : a.$1.compareTo(b.$1));
  // «Vaga»: menos de 3 tipos com uma palavra de pesquisa ou o nome (5 pontos ou mais); só coincidir com o nome
  // de uma propriedade (1 ponto) não conta.
  final vague = ranked.where((e) => e.$2 >= 5).length < 3;
  final max = vague ? vagueLimit : limit;
  final chosen = <String>[
    for (final t in _baseTypes)
      if (byType.containsKey(t)) t,
  ];
  for (final (t, _) in ranked) {
    if (chosen.length >= max) break;
    chosen.add(t);
  }
  if (vague) {
    for (final t in _commonTypes) {
      if (chosen.length >= max) break;
      if (byType.containsKey(t) && !chosen.contains(t)) chosen.add(t);
    }
  }
  bool fits() =>
      formSpecSystemPrompt(types: chosen).length <= budget && formSpecSystemPrompt(pares: true, types: chosen).length <= budget;
  // Os de base nunca saem (sem eles o enum do esquema ficava vazio): tira-se o último dos outros até caber.
  final baseCount = chosen.where(_baseTypes.contains).length;
  while (chosen.length > baseCount && !fits()) {
    chosen.removeLast();
  }
  return [
    for (final c in comps)
      if (chosen.contains(c.type)) c.type,
  ];
}

/// Como se pede o formulário a um modelo: com o esquema JSON estrito (as propriedades como lista de
/// pares), só com `json_object`, ou em texto livre (o pedido de sempre).
enum FormSpecOutput { schema, json, text }

/// O teto do catálogo INTEIRO (o que o Claude e a nuvem levam), decisão do Líder de 10/12: não se sobe. Passado o
/// gatilho ([formCatalogTooBigForCloud]), a nuvem passa a levar também a seleção por relevância, com mais folga
/// que os modelos locais ([formSpecCloudBudget]), em vez de um teto novo. Os testes medem o gatilho passando outro
/// teto às funções (o parâmetro `ceiling`), sem mudar este.
const formSpecCloudCeiling = 20000;

/// A folga antes do teto: a nuvem passa à seleção quando o catálogo inteiro passa `teto - folga`.
const formSpecCloudMargin = 1500;

/// O orçamento do pedido com a seleção, para a nuvem (os locais levam [formSpecBudget]).
const formSpecCloudBudget = 18000;

/// Se o catálogo inteiro (nos dois pedidos) já está a menos de [formSpecCloudMargin] do teto da nuvem.
bool formCatalogTooBigForCloud({int ceiling = formSpecCloudCeiling}) {
  final a = formSpecSystemPrompt().length;
  final b = formSpecSystemPrompt(pares: true).length;
  return (a > b ? a : b) > ceiling - formSpecCloudMargin;
}

/// Os tipos que vão no pedido com a seleção: os locais levam até 14 (18 se a descrição for vaga) abaixo de
/// [formSpecBudget]; a nuvem, até 24 (28) abaixo de [formSpecCloudBudget].
List<String> formSpecTypesFor(String description, {required bool local}) => relevantTypes(
  description,
  limit: local ? 14 : 24,
  vagueLimit: local ? 18 : 28,
  budget: local ? formSpecBudget : formSpecCloudBudget,
);

/// Se o fornecedor com este URL base leva a seleção do catálogo: os modelos locais (Ollama, LM Studio) sempre; o
/// Claude e a nuvem levam o catálogo inteiro (o contexto deles chega) até ele se aproximar do teto.
bool formCatalogIsSelectedFor(String baseUrl, {int ceiling = formSpecCloudCeiling}) =>
    isLocalUrl(baseUrl) || formCatalogTooBigForCloud(ceiling: ceiling);

/// O pedido do sistema para um fornecedor: o do formulário vai com a seleção do catálogo se for [local] ou se o
/// catálogo inteiro já passou o gatilho da nuvem (os tipos que a descrição, dentro de [user], pede); senão fica o
/// [system] inteiro. Outro prompt fica como está.
String formSpecSystemFor(
  String system,
  String user, {
  required bool local,
  bool pares = false,
  int ceiling = formSpecCloudCeiling,
}) {
  if (!isFormSpecRequest(system)) return system;
  if (!local && !formCatalogTooBigForCloud(ceiling: ceiling)) return pares ? formSpecSystemPrompt(pares: true) : system;
  return formSpecSystemPrompt(pares: pares, types: formSpecTypesFor(formSpecDescription(user), local: local));
}

/// O esquema para um fornecedor, com o enum dos tipos escolhidos se for [local].
Map<String, Object?> formSpecSchemaFor(String user, {required bool local}) =>
    formSpecSchema(types: local ? formSpecTypesFor(formSpecDescription(user), local: true) : null);

/// Os modos por que se tenta, por ordem, com este URL base: no próprio PC (Ollama, LM Studio) o
/// esquema primeiro e o recuo só se o servidor o recusar; o Claude e a nuvem ficam em texto.
List<FormSpecOutput> formSpecModesFor(String baseUrl) => isLocalUrl(baseUrl)
    ? const [FormSpecOutput.schema, FormSpecOutput.json, FormSpecOutput.text]
    : const [FormSpecOutput.text];

/// Se [system] é o pedido do formulário a partir de descrição (o que o diálogo manda).
bool isFormSpecRequest(String system) => system == formSpecSystemPrompt();

/// Os tipos que o esquema aceita: os do catálogo e os dois filhos fixos (TTabSheet, TNavItem).
/// Sem [types], todos; com eles, só esses (e os filhos fixos dos pares: TTabSheet com o TPageControl, TNavItem
/// com a TNavigationBar ou a TNavigationRail).
List<String> _schemaTypes([List<String>? types]) => types == null
    ? [
        for (final c in _catalogComponents()) c.type,
        'TTabSheet',
        'TNavItem',
      ]
    : [
        ...types,
        if (types.contains('TPageControl')) 'TTabSheet',
        if (types.any(isNavigationContainer)) 'TNavItem',
      ];

Map<String, Object?> _object(Map<String, Object?> fields) => {
  'type': 'object',
  'properties': fields,
  'required': fields.keys.toList(),
  'additionalProperties': false,
};

/// O esquema JSON estrito da resposta (`response_format` json_schema): as propriedades de cada
/// componente vão como lista de pares {nome, valor} (valor escalar) e os filhos como lista, ambas
/// sempre presentes (`[]` quando vazias).
Map<String, Object?> formSpecSchema({List<String>? types}) {
  const text = {'type': 'string'};
  const node = {r'$ref': r'#/$defs/componente'};
  Map<String, Object?> par(List<String> names) => _object({
    'nome': {'type': 'string', 'enum': names},
    'valor': {
      'anyOf': [
        text,
        {'type': 'number'},
        {'type': 'boolean'},
        {'type': 'null'},
      ],
    },
  });
  return {
    ..._object({
      'caption': text,
      'componentes': {'type': 'array', 'items': node},
      'eventos': {
        'type': 'array',
        // Só o esqueleto (lala-1-1-7): o corpo do procedimento escreve-o o utilizador.
        'items': _object({'componente': text, 'evento': text}),
      },
    }),
    r'$defs': {
      // Um ramo por tipo, cada um só com os nomes das propriedades desse tipo (parecer C2: o 9B pôs Label num TEdit).
      'componente': {
        'oneOf': [
          for (final t in _schemaTypes(types))
            _object({
              'tipo': {
                'type': 'string',
                'enum': [t],
              },
              'nome': text,
              'propriedades': {'type': 'array', 'items': par(formSpecPropNames(t))},
              'filhos': {'type': 'array', 'items': node},
            }),
        ],
      },
    },
  };
}

/// As propriedades que o modelo pode dar a um componente do tipo [type] (as que o [parseFormSpec] aceita).
List<String> formSpecPropNames(String type) => [
  for (final p in metaOf(type).props)
    if (!p.designOnly || p.key == 'Left' || p.key == 'Top') p.key,
];

const _exemploObjeto = '''
{
  "caption": "Título do formulário",
  "componentes": [
    {"tipo": "TScrollBox", "nome": "ScrollCorpo", "propriedades": {"Align": "alClient"}, "filhos": [
      {"tipo": "TLabel", "nome": "LabelTitulo", "propriedades": {"Caption": "Novo contacto", "Font.Size": 20, "Font.Bold": true}},
      {"tipo": "TEdit", "nome": "EditNome", "propriedades": {"TextHint": "Nome"}},
      {"tipo": "TButton", "nome": "BtnGravar", "propriedades": {"Caption": "Gravar"}}
    ]}
  ],
  "eventos": [
    {"componente": "BtnGravar", "evento": "OnClick"}
  ]
}''';

const _exemploPares = '''
{
  "caption": "Título",
  "componentes": [
    {"tipo": "TScrollBox", "nome": "ScrollCorpo", "propriedades": [{"nome": "Align", "valor": "alClient"}], "filhos": [
      {"tipo": "TButton", "nome": "BtnGravar", "propriedades": [{"nome": "Caption", "valor": "Gravar"}], "filhos": []}
    ]}
  ],
  "eventos": [{"componente": "BtnGravar", "evento": "OnClick"}]
}''';

const _regraPares =
    '- propriedades: lista de pares {"nome": "Caption", "valor": "Gravar"} (valores simples); sem propriedades ou filhos, [].';

const _listasObjeto = r'''Listas de textos (Items, Lines, Values, Markers) são listas JSON: ["A", "B"].''';

const _listasPares =
    r'''Listas de textos (Items, Lines, Values, Markers) vão num só texto, um item por linha: "A\nB".''';

/// As instruções (fixas) para o modelo. Com [pares], as propriedades pedem-se como lista de pares
/// {nome, valor} (o modo do esquema estrito) em vez de um objeto.
String formSpecSystemPrompt({bool pares = false, List<String>? types}) =>
    '''
És o desenhador de formulários do DartRAD IDE (IDE ao estilo Delphi que gera apps Flutter).
Recebes a descrição de um ecrã e respondes SÓ com um objeto JSON, sem texto à volta, assim:
${pares ? _exemploPares : _exemploObjeto}
Regras:
- Usa só os tipos, propriedades e eventos da lista abaixo, com os nomes exatos (Caption, TextHint, Items…).${pares ? '\n$_regraPares' : ''}
- Ecrãs que se adaptam: um TScrollBox com Align alClient e os componentes como filhos, pela ordem em que aparecem (em coluna; Left e Top não contam). Para pôr coisas lado a lado, um TFlowPanel com Direction fdRow.
- Todos os componentes visuais têm também: Width, Height, Align(alNone|alTop|alBottom|alLeft|alRight|alClient), AlignSelf(asAuto|asStart|asCenter|asEnd|asStretch), Visible, Enabled, Hint, PopupMenu, Color, Font.Size, Font.Color, Font.Bold, Font.Italic.
- Num TLayerPanel (camadas, uma por cima da outra) cada filho pode ter LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight (números) e LayerAlign(laCenter|laBottomRight|…).
- ${pares ? _listasPares : _listasObjeto} Cores: clRed, clPrimary, clErrorContainer ou "#RRGGBB". Ícones: nomes Material (home, search, church).
- Nomes com significado em PascalCase (EditEmail, BtnEntrar, LabelTotal). No código, o componente EditEmail é o campo editEmail; as propriedades em lowerCamelCase (caption, text, itemIndex, errorText, fontSize).
- Eventos: só o componente e o evento que precisa de procedimento (OnClick de um botão, OnChange de um campo…); o corpo escreve-o o programador.
- Eventos do próprio formulário (OnCreate, OnShow): "componente": "Form".
- A classe base gerada (TForm1Base, no form1.g.dart) não se edita: o código do utilizador vai sempre na classe TForm1 da unidade do formulário (form1.dart), nunca dentro da classe base.
- O rótulo por cima de um campo: TEdit e TMemo usam LabelText; TComboBox usa Label. Uma propriedade que não esteja na linha do tipo não existe nesse tipo.
- Não inventes dados reais (pessoas, moradas, telefones): usa exemplos óbvios.

Componentes (propriedades próprias | eventos):
${formSpecCatalog(only: types)}''';

/// A descrição que vai dentro do pedido do utilizador ([formSpecUserPrompt]); sem o molde, o texto todo.
String formSpecDescription(String user) {
  final m = RegExp(r'Descrição:\n([\s\S]*?)\n\nResponde só com o JSON\.').firstMatch(user);
  return (m?[1] ?? user).trim();
}

/// O pedido do utilizador, com o nome do formulário a criar.
String formSpecUserPrompt(String description, String formName) =>
    'Formulário $formName. Descrição:\n${description.trim()}\n\nResponde só com o JSON.';

/// O pedido da repetição (uma, no máximo): o pedido de antes, a resposta que veio e os erros, cada um com o
/// componente e o tipo. A descrição continua a ler-se com o [formSpecDescription].
String formSpecRetryPrompt(String user, String previous, List<String> errors) {
  final shown = previous.length > 6000 ? '${previous.substring(0, 6000)}…' : previous;
  return '$user\n\nA tua resposta anterior:\n$shown\n\nTinha estes erros:\n'
      '${errors.map((e) => '- $e').join('\n')}\n\n'
      'Corrige-os e responde de novo só com o JSON completo.';
}

/// O texto depois do ÚLTIMO `</think>` (o raciocínio dos modelos que pensam vem antes dele, e pode citar o esquema
/// com chavetas e até um `</think>` dentro de um exemplo). Sem `</think>` fica como veio.
String stripThinking(String text) {
  const close = '</think>';
  final i = text.lastIndexOf(close);
  return i < 0 ? text : text.substring(i + close.length).trim();
}

/// A resposta só traz raciocínio: abre com `<think>` e nunca o fecha (a geração parou no limite da ponte).
bool onlyThinking(String text) => text.trimLeft().startsWith('<think>') && !text.contains('</think>');

/// A resposta do LaLa ao pedido do formulário, sem o raciocínio. Uma resposta que ficou pelo raciocínio, ou que não
/// traz nenhum objeto, dá uma mensagem clara em vez de «sem JSON» (lala-1-3-7).
String lalaFormAnswer(String raw) {
  final answer = stripThinking(raw);
  if (onlyThinking(raw) || !answer.contains('{')) {
    throw FormSpecError(tr(
        'A resposta do LaLa não traz o formulário: pode ter ficado só pelo raciocínio, cortada no limite da ponte. '
        'Tenta de novo ou escolhe outro modelo.'));
  }
  return raw.contains('</think>') ? answer : raw;
}

/// Os objetos `{…}` completos de [text] que não estão dentro de outro completo (início e fim exclusivo), por ordem, e
/// onde abre o primeiro que nunca fecha (ou null). Uma só passagem com uma pilha, linear no texto (uma resposta em
/// ciclo, com centenas de milhares de «{», não pode bloquear a interface).
({List<(int, int)> found, int? cutAt}) _scanObjects(String text) {
  final open = <int>[];
  final found = <(int, int)>[];
  var inStr = false;
  var esc = false;
  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    if (inStr) {
      if (esc) {
        esc = false;
      } else if (ch == r'\') {
        esc = true;
      } else if (ch == '"') {
        inStr = false;
      }
      continue;
    }
    if (open.isEmpty) {
      if (ch == '{') open.add(i);
      continue;
    }
    if (ch == '"') {
      inStr = true;
    } else if (ch == '{') {
      open.add(i);
    } else if (ch == '}') {
      final start = open.removeLast();
      while (found.isNotEmpty && found.last.$1 > start) {
        found.removeLast(); // os de dentro deste
      }
      found.add((start, i + 1));
    }
  }
  return (found: found, cutAt: open.isEmpty ? null : open.first);
}

/// O que se lê do fim da resposta ao procurar o JSON.
const _maxScan = 256 * 1024;

const _formKeys = ['componentes', 'components', 'controls', 'propriedades', 'props', 'properties'];

/// O objeto JSON do texto (com ou sem ```json à volta): o ÚLTIMO completo que é um formulário (o raciocínio de um
/// modelo que pensa cita chavetas e até o esquema antes da resposta), e se a resposta foi cortada depois dele, o erro
/// de «incompleto». Com um só objeto é o de sempre.
String extractJsonObject(String text) {
  // (só os últimos 256 KB: um raciocínio sem fim não deve custar mais do que isso)
  final base = text.length > _maxScan ? text.length - _maxScan : 0;
  final scan = _scanObjects(base == 0 ? text : text.substring(base));
  final found = [for (final (s, e) in scan.found) (s + base, e + base)];
  final int? cutAt = scan.cutAt == null ? null : scan.cutAt! + base;
  Object? decode(String s) {
    try {
      return jsonDecode(s);
    } on FormatException {
      return null;
    }
  }

  // Do fim para o princípio: o último que é um formulário (só se descodifica até o achar).
  for (final (s, e) in found.reversed) {
    if (decode(text.substring(s, e)) case final Map m when _formKeys.any(m.containsKey)) {
      if (cutAt != null && cutAt > s) throw FormSpecError(_incomplete);
      return text.substring(s, e);
    }
  }
  if (cutAt != null) throw FormSpecError(_incomplete);
  if (found.isEmpty) throw FormSpecError('A resposta não traz nenhum objeto JSON.');
  for (final (s, e) in found.reversed) {
    if (decode(text.substring(s, e)) is Map) return text.substring(s, e);
  }
  final (s, e) = found.last;
  return text.substring(s, e);
}

const _incomplete = 'O JSON da resposta está incompleto (a resposta foi cortada?).';

Object? _pick(Map m, List<String> keys) {
  for (final k in keys) {
    if (m.containsKey(k)) return m[k];
  }
  return null;
}

/// Lê a resposta do modelo e monta o formulário [formName]. Tudo o que não se pode usar
/// (tipos ou propriedades que não existem, valores errados, código que não compila) fica
/// de fora, com um aviso em [FormSpecResult.warnings].
FormSpecResult parseFormSpec(String text, {required String formName, Set<String>? sentTypes}) {
  final Object? j;
  try {
    j = jsonDecode(extractJsonObject(text));
  } on FormatException catch (e) {
    throw FormSpecError('A resposta não é JSON válido: ${e.message}');
  }
  if (j is! Map) throw FormSpecError('A resposta tem de ser um objeto JSON.');
  final warnings = <String>[];
  final errors = <String>[];
  void error(String e) {
    errors.add(e);
    warnings.add(e);
  }

  final root = newFormModel(formName);
  final caption = _pick(j, ['caption', 'titulo', 'title']);
  if (caption is String && caption.trim().isNotEmpty) root.props['Caption'] = caption.trim();
  final formProps = _pick(j, ['propriedades', 'props', 'properties']);
  if (formProps is Map || formProps is List) _applyProps(root, formProps!, warnings, error);

  final used = <String>{root.name.toLowerCase()};
  final notSent = <String>{}; // os tipos fora da lista enviada que já deram aviso (um por tipo)
  String unique(String wanted, String base) {
    final r = uniqueComponentName(wanted, base, used);
    if (r.replaced) warnings.add(trf('Nome "{0}" inválido ou repetido: trocado.', [wanted.trim()]));
    used.add(r.name.toLowerCase());
    return r.name;
  }

  void build(Object? list, CompModel parent, {bool inMenu = false}) {
    if (list is! List) return;
    for (final raw in list) {
      if (raw is! Map) continue;
      final type = '${_pick(raw, ['tipo', 'type']) ?? ''}'.trim();
      final kids = _pick(raw, ['filhos', 'children', 'componentes']);
      // Um menu não se faz por aqui (o editor de menus é que o faz), mas não desaparece em silêncio: uma dica,
      // uma só vez, que não é erro (não pede a repetição). Os itens dentro do menu não dão mais avisos.
      if (isMenuType(type)) {
        final hint = tr('O menu acrescenta-se no editor: largue um TMainMenu e faça duplo clique nele.');
        if (!warnings.contains(hint)) warnings.add(hint);
        build(kids, parent, inMenu: true);
        continue;
      }
      if (inMenu && type == 'TMenuItem') {
        build(kids, parent, inMenu: true);
        continue;
      }
      if (!radMeta.containsKey(type) || type == 'TMenuItem') {
        error(kids is List
            ? trf('Tipo "{0}" não existe no DartRAD: ficou de fora (os filhos ficaram).', [type])
            : trf('Tipo "{0}" não existe no DartRAD: ficou de fora.', [type]));
        build(kids, parent);
        continue;
      }
      final meta = metaOf(type);
      // Com a seleção do catálogo (modelos locais): um tipo que existe mas não foi enviado ao modelo aceita-se
      // na mesma, com um aviso (os filhos fixos TTabSheet e TNavItem vão com o seu par).
      if (sentTypes != null &&
          !sentTypes.contains(type) &&
          !(type == 'TTabSheet' && sentTypes.contains('TPageControl')) &&
          !(type == 'TNavItem' && sentTypes.any(isNavigationContainer))) {
        if (notSent.add(type)) warnings.add(trf('O tipo {0} não estava na lista enviada ao modelo: aceite na mesma.', [type]));
      }
      var into = parent;
      if (type == 'TTabSheet' && parent.type != 'TPageControl') {
        warnings.add(tr('TTabSheet fora de um TPageControl: os filhos ficaram no contentor de cima.'));
        build(kids, parent);
        continue;
      }
      if (type == 'TNavItem' && !isNavigationContainer(parent.type)) {
        warnings.add(tr('TNavItem fora de uma TNavigationBar ou TNavigationRail: ficou de fora.'));
        continue;
      }
      if (meta.nonVisual) into = root;
      if (into.type == 'TPageControl' && type != 'TTabSheet') {
        final sheet =
            into.children.lastOrNull ?? (CompModel(type: 'TTabSheet', name: unique('', 'TabSheet'))..parent = into);
        if (!into.children.contains(sheet)) {
          sheet.props['Caption'] = sheet.name;
          into.children.add(sheet);
        }
        into = sheet;
      }
      final c = CompModel(type: type, name: unique('${_pick(raw, ['nome', 'name']) ?? ''}', meta.baseName));
      if (!meta.nonVisual && !meta.fixed) {
        c.props['Width'] = meta.width.toInt();
        c.props['Height'] = meta.height.toInt();
      }
      if (meta.nameProp != null) {
        c.props[meta.nameProp!] = meta.prop(meta.nameProp!)!.type == PType.strings ? [c.name] : c.name;
      }
      final props = _pick(raw, ['propriedades', 'props', 'properties']);
      if (props is Map || props is List) _applyProps(c, props!, warnings, error);
      c.parent = into;
      into.children.add(c);
      // (o esquema obriga a "filhos": [] em cada nó: uma lista vazia não é filho nenhum)
      if (kids is List && kids.isNotEmpty) {
        if (meta.container) {
          build(kids, c);
        } else {
          warnings.add(trf('{0} ({1}) não é contentor: os filhos ficaram ao lado.', [c.name, c.type]));
          build(kids, into);
        }
      }
    }
  }

  build(_pick(j, ['componentes', 'components', 'controls']), root);
  _layout(root, warnings, unique);

  // Ligações a outros componentes que não existem (DataSource…): fora.
  final names = {for (final c in root.descendants) c.name.toLowerCase()};
  for (final c in root.descendants) {
    for (final p in c.meta.props.where((p) => p.type == PType.component)) {
      final v = c.props[p.key];
      if (v is! String || v.isEmpty) continue;
      final target = root.find(v);
      if (!names.contains(v.toLowerCase()) || target == null || !compIsA(target.type, p.enumType!)) {
        warnings.add(trf('{0}.{1} = "{2}": não há um {3} com esse nome.', [c.name, p.key, v, p.enumType]));
        c.props.remove(p.key);
      } else {
        c.props[p.key] = target.name;
      }
    }
  }

  var code = initialUserUnit(formName);
  final cls = formClassName(formName);
  final events = _pick(j, ['eventos', 'events']);
  if (events is List) {
    for (final e in events) {
      if (e is! Map) continue;
      final compName = '${_pick(e, ['componente', 'component']) ?? ''}'.trim();
      var ev = '${_pick(e, ['evento', 'event']) ?? ''}'.trim();
      if (ev.isNotEmpty && !ev.startsWith('On')) ev = 'On${ev[0].toUpperCase()}${ev.substring(1)}';
      final isForm =
          compName.isEmpty ||
          compName.toLowerCase() == 'form' ||
          compName.toLowerCase() == formName.toLowerCase() ||
          compName == 'this';
      final c = isForm ? root : root.find(compName);
      if (c == null) {
        warnings.add(trf('Evento {0} de "{1}": esse componente não existe.', [ev, compName]));
        continue;
      }
      if (!c.meta.events.contains(ev)) {
        error(trf('{0} não tem o evento "{1}".', [c.isRoot ? formName : '${c.name} (${c.type})', ev]));
        continue;
      }
      final handler = '${c.isRoot ? 'form' : fieldName(c.name)}${ev.substring(2)}';
      if (c.events.containsKey(ev)) {
        warnings.add(trf('Evento {0}.{1} repetido: ficou o primeiro.', [c.name, ev]));
        continue;
      }
      c.events[ev] = handler;
      // Só o esqueleto (lala-1-1-7): um corpo que o modelo mande fica de fora.
      code = ensureHandler(code, cls, handler).code;
    }
  }
  return FormSpecResult(root, code, warnings, errors: errors);
}

/// As propriedades como o modelo as manda: um objeto {"Caption": "x"} (o pedido de sempre) ou, no modo
/// do esquema, uma lista de pares [{"nome": "Caption", "valor": "x"}]. Um par sem nome, sem valor ou
/// repetido avisa e fica de fora (o primeiro vale).
Map<Object?, Object?> _propsAsMap(CompModel c, Object props, List<String> warnings) {
  if (props is Map) return props;
  final owner = c.isRoot ? tr('O formulário') : '${c.name} (${c.type})';
  final out = <Object?, Object?>{};
  for (final pair in props as List) {
    final name = pair is Map ? pair['nome'] : null;
    if (pair is! Map || name is! String || name.isEmpty || !pair.containsKey('valor')) {
      final shown = '$pair'.length > 80 ? '${'$pair'.substring(0, 80)}…' : '$pair';
      warnings.add(trf('{0}: par de propriedade inválido ({1}): ficou de fora.', [owner, shown]));
    } else if (out.containsKey(name)) {
      warnings.add(trf('{0}: propriedade "{1}" repetida: ficou a primeira.', [owner, name]));
    } else {
      out[name] = pair['valor'];
    }
  }
  return out;
}

void _applyProps(CompModel c, Object rawProps, List<String> warnings, void Function(String) error) {
  final props = _propsAsMap(c, rawProps, warnings);
  for (final e in props.entries) {
    final key = '${e.key}';
    if (key == 'Name' || key == 'Nome') continue;
    final pd = c.meta.prop(key) ?? c.meta.props.where((p) => p.key.toLowerCase() == key.toLowerCase()).firstOrNull;
    if (pd == null || pd.designOnly && key != 'Left' && key != 'Top') {
      error(trf('{0} não tem a propriedade "{1}" (tem: {2}).', [
        c.isRoot ? tr('O formulário') : '${c.name} (${c.type})',
        key,
        _ownProps(c.meta),
      ]));
      continue;
    }
    try {
      final v = AssistantTools.convert(pd, e.value);
      c.props[pd.key] = v;
    } catch (err) {
      error(trf('{0}.{1} ({2}): valor "{3}" não serve ({4}).', [c.name, pd.key, c.type, e.value, err]));
    }
  }
}

/// As propriedades próprias do tipo (sem as de todos), para dizer no erro o que há em vez da que não existe.
String _ownProps(CompMeta m) {
  final own = [
    for (final p in m.props)
      if (!p.designOnly && !_shared.contains(p.key) && !_boxGradient.contains(p.key) && !layerChildProps.contains(p.key))
        p.key,
  ];
  return own.isEmpty ? tr('só as de todos') : own.join(', ');
}

/// Sem um contentor que encha o ecrã, os componentes soltos vão para um TScrollBox (em
/// coluna, adapta-se ao telemóvel). Com Align, respeita-se o que o modelo pediu e os que
/// ficaram sem posição põem-se uns por baixo dos outros. Um único contentor de topo sem
/// Align (o ScrollCorpo sem Align copiado do exemplo) passa a encher o ecrã em vez de ir
/// para dentro de outro TScrollBox (lala-1-3-6).
void _layout(CompModel root, List<String> warnings, String Function(String, String) unique) {
  final visual = [
    for (final c in root.children)
      if (!c.meta.nonVisual) c,
  ];
  if (visual.isEmpty) return;
  final aligned = visual.any((c) => (c.props['Align'] ?? 'alNone') != 'alNone');
  if (!aligned && visual.length == 1 && visual.single.meta.container) {
    visual.single.props['Align'] = 'alClient';
    return;
  }
  if (!aligned) {
    final box = CompModel(
      type: 'TScrollBox',
      name: unique('ScrollCorpo', 'ScrollBox'),
      props: {'Align': 'alClient', 'Width': 400, 'Height': 600},
    )..parent = root;
    for (final c in visual) {
      root.children.remove(c);
      c.parent = box;
      box.children.add(c);
    }
    root.children.insert(0, box);
    return;
  }
  var y = 16;
  for (final c in visual) {
    if ((c.props['Align'] ?? 'alNone') != 'alNone' || c.props.containsKey('Top')) continue;
    c.props['Left'] = 16;
    c.props['Top'] = y;
    y += ((c.props['Height'] as num?) ?? 25).toInt() + 8;
  }
}

/// Um resumo do formulário para mostrar antes de o criar (uma linha por componente).
String formSpecOutline(CompModel root) {
  final b = StringBuffer();
  void walk(CompModel c, int depth) {
    for (final k in c.children) {
      final cap = k.props['Caption'] ?? k.props['TextHint'] ?? k.props['Text'];
      final ev = k.events.keys.join(', ');
      b.writeln(
        '${'  ' * depth}${k.name}: ${k.type}'
        '${cap is String && cap.isNotEmpty && cap != k.name ? ' "$cap"' : ''}${ev.isEmpty ? '' : ' [$ev]'}',
      );
      walk(k, depth + 1);
    }
  }

  walk(root, 0);
  return b.toString();
}
