# TTreeView

Árvore de nós em texto com recuo ou em código (unidade opcional, sem pacotes).

- Na paleta: página **Additional**.
- Vive na unidade opcional **tree** (`lib/rad/dartrad_tree.dart`): ao gravar, o DartRAD copia-a para o projeto só nos projetos que a usam; não precisa de nenhum pacote.
- No código, o componente `TreeView1` chama-se `treeView1`.

Palavras-chave: TTreeView, TreeView.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| AlignSelf | `alignSelf` | TAlignSelf | asAuto | Dentro de uma linha ou coluna (TFlowPanel, TScrollBox), o alinhamento deste componente no outro sentido, à parte do AlignItems do contentor: numa coluna, asStart à esquerda, asCenter ao meio, asEnd à direita e asStretch à largura toda; numa linha, em cima, ao meio, em baixo ou à altura da linha (com AutoSize, a do filho mais alto). asAuto (a omissão) segue o AlignItems. Não conta numa Wrap, num painel com ContentWidth nem fora de um contentor que flui. |
| Flex | `flex` | número inteiro | 0 | Dentro de uma linha, ou de uma coluna com altura (TFlowPanel sem AutoSize), a parte do espaço que sobra que este componente leva, como o flex do Flexible e do Expanded do Flutter: dois filhos com 1 e 2 dividem o resto em terços. Ganha ao alClient. 0 (a omissão) = nenhuma parte. Numa coluna que cresce com o conteúdo (dentro de algo que rola) e com Wrap não conta. |
| FlexFit | `flexFit` | TFlexFit | ffTight | Com Flex: ffTight (a omissão) enche a parte toda, como o Expanded; ffLoose fica com o tamanho dele (Width ou Height), no máximo a parte, como o Flexible com fit solto. |
| WidthFactor | `widthFactor` | número | 0 | Dentro de uma linha ou coluna (TFlowPanel, TScrollBox), a largura como parte da que o contentor lhe dá, como o widthFactor do FractionallySizedBox do Flutter: 0.5 = metade, encostado ao início. 0 (a omissão) = a Width. Numa linha só conta com Flex (a parte que leva tem limite). |
| HeightFactor | `heightFactor` | número | 0 | Como o WidthFactor, para a altura (o heightFactor do FractionallySizedBox): numa coluna só conta com Flex; numa linha, é parte da altura da linha. 0 (a omissão) = a Height. |
| Slot | `slot` | texto | '' | Dentro de um TWidgetHost estruturado: o ramo que este componente preenche, um dos Slots do host (o argumento do widget de fora: 'title', 'leading'…; acabado em [] é uma lista, 'actions[]'). Vários filhos no mesmo ramo ficam em coluna, pela ordem. Vazio (a omissão): vai no child/children do host. |
| Color | `color` | cor | clDefault | Cor de fundo. clDefault usa a cor do tema. As cores do tema (clPrimary, clSurface, clSurfaceContainer…) seguem a cor principal do projeto e o modo claro/escuro. |
| AnimationDuration | `animationDuration` | número inteiro | 0 | Duração, em milissegundos, das mudanças que se animam, como o duration dos widgets Animated… do Flutter: a Opacity (o AnimatedOpacity) e, nos painéis, a cor, os cantos, o contorno, a sombra e a Margin (o AnimatedContainer). 0 = mudam de uma vez. No designer não se anima. O Visible e o Enabled não se animam. Dá-se no desenho: ligada ou desligada com a aplicação a correr, o controlo é refeito (um campo lá dentro perde o foco). Cada controlo com ela ganha uma camada de desenho: usa-a nos que mudam, não em todos. |
| AnimationCurve | `animationCurve` | TAnimationCurve | acLinear | A curva das animações do AnimationDuration (o curve dos widgets Animated…): acLinear (a omissão), acEase, acEaseIn, acEaseOut, acEaseInOut, acFastOutSlowIn, acDecelerate, acBounceOut, acElasticOut. |
| Font.Weight | `fontWeight` | número inteiro | 0 | Peso da letra, de 100 a 900: 400 normal, 500 médio (os titleMedium, titleSmall e label* do Material 3, e o texto dos botões), 600 semi-negrito, 700 negrito. 0 = manda o Font.Bold. Ganha ao Font.Bold. |
| Font.LineHeight | `fontLineHeight` | número | 0 | Altura de cada linha de texto, em píxeis, com o espaço a mais repartido por cima e por baixo (o height dos estilos do Flutter: o titleMedium tem 24 px numa letra de 16). 0 = a altura natural da letra. |
| Font.LetterSpacing | `fontLetterSpacing` | número | 0 | Espaço a mais entre as letras, em píxeis (o letterSpacing dos estilos do Flutter: o bodyLarge do Material 3 tem 0,5, o labelLarge 0,1). Pode ser negativo. 0 = o da letra. |
| Items | `items` | TStrings | (vazio) | Os nós em texto: uma linha por nó e dois espaços (ou um tab) de recuo por nível. Até 2000 nós e 20 níveis. Em código usa-se nodes e addNode. |
| Indent | `indent` | número | 20 | Os píxeis de recuo por nível (de 8 a 64). |
| RowHeight | `rowHeight` | número | 40 | A altura de cada linha, em píxeis (de 24 a 96). |
| ShowLines | `showLines` | True/False | True | Mostra as linhas verticais que ligam os nós ao pai. |
| ShowCheckBoxes | `showCheckBoxes` | True/False | False | Mostra uma caixa antes de cada nó: marcar um pai marca os filhos, e os filhos todos marcados marcam o pai. |
| ExpandLevel | `expandLevel` | número inteiro | 0 | Os níveis abertos ao criar a árvore: -1 = todos, 0 = nenhum, n = até ao nível n. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (tamanho ao criar: 220 × 240).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void treeView1Change(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnChange | `onChange` | Acontece quando muda o nó selecionado (selectedNode, selectedPath). |
| OnExpanded | `onExpanded` | Acontece quando um nó se abre (node é o nó). |
| OnCollapsed | `onCollapsed` | Acontece quando um nó se fecha (node é o nó). |
| OnNodeClick | `onNodeClick` | Acontece quando se toca num nó ou se carrega em Enter nele (node é o nó). |
| OnCheck | `onCheck` | Acontece quando se marca ou desmarca um nó (node e node.checked). |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `addNode(texto, {data})`: método, `TTreeNode`. Acrescenta um nó de topo e devolve-o. Os filhos acrescentam-se com node.addChild(texto). Mudar o Items refaz a árvore e perde os nós acrescentados em código.
- `checkedNodes`: propriedade, `List<TTreeNode>`. Os nós com a caixa marcada.
- `className`: propriedade, `String`. O nome da classe (TButton…).
- `click()`: método, `void`. Faz o mesmo que tocar no componente (corre o OnClick).
- `collapseAll()`: método, `void`. Fecha todos os nós.
- `expandAll()`: método, `void`. Abre todos os nós.
- `findNode(texto)`: método, `TTreeNode?`. Procura o primeiro nó com este texto (sem diferença de maiúsculas); null se não há.
- `hide()`: método, `void`. Esconde o componente (visible = false).
- `itemsProblems`: propriedade, `List<String>`. Os avisos do último texto lido do Items (nós ou níveis a mais).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `node`: propriedade, `TTreeNode?`. O nó do último evento (dentro do OnExpanded, OnCollapsed, OnNodeClick e OnCheck).
- `nodes`: propriedade, `List<TTreeNode>`. Os nós de topo (só de leitura). Cada TTreeNode tem text, data, expanded, checked, parent, children (só de leitura), level, addChild(texto), add(nó), remove(nó).
- `nodesChanged()`: método, `void`. Avisa a árvore de que os nós mudaram em código (depois de mexer nos filhos de um nó).
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `removeNode(no)`: método, `void`. Tira um nó de topo (e a seleção, se estava nele).
- `select(no)`: método, `void`. Seleciona o nó (abre os pais para ele se ver) e corre o OnChange; null limpa a seleção.
- `selectedNode`: propriedade, `TTreeNode?`. O nó selecionado (null = nenhum).
- `selectedPath`: propriedade, `String`. A cadeia de textos até ao nó selecionado, como «Frutas/Maçãs» (vazio sem seleção).
- `setBounds(left, top, width, height)`: método, `void`. Muda posição e tamanho de uma vez.
- `setChecked(no, valor)`: método, `void`. Marca ou desmarca o nó e os filhos todos; os pais ficam marcados só se os filhos estão todos.
- `show()`: método, `void`. Mostra o componente (visible = true). Num TForm: abre o formulário por cima do atual.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).
- `toggle(no)`: método, `void`. Abre o nó se está fechado e fecha-o se está aberto (um nó sem filhos não muda).
- `visibleNodes`: propriedade, `List<TTreeNode>`. Os nós que se veem, pela ordem do ecrã (os filhos de um nó fechado não entram).

