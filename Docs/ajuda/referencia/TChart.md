# TChart

Gráfico de barras agrupadas ou empilhadas, linhas, área ou circular, com lacunas opcionais em Values e dicas personalizáveis (sem pacotes).

**Stacked** — Empilha as séries ckBar pela ordem indicada, a partir de zero e por sinal. As linhas (ckLine) e as áreas (ckArea) conservam os seus valores. ShowTooltips mostra a soma com sinal e o valor de cada série de barras.

Com **EmptyAsGap** ativo, `Mar=` deixa uma lacuna em março. Em `Mar=12;`, a primeira série vale 12 e a segunda tem uma lacuna. A legenda omite as fatias em falta e as séries sem valores.

Com **ShowTooltips** ativo e **TooltipFormat** definido como `{x}\n{valor} atendimentos`, o ponto `Jan=42` mostra `Jan` na primeira linha e `42 atendimentos` na segunda.

- Na paleta: página **Additional**.
- No código, o componente `Chart1` chama-se `chart1`.

Palavras-chave: TChart, Chart, barras empilhadas, barras agrupadas, séries, lacunas, valores em falta, dicas, TooltipFormat, TooltipValueFormat.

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
| Kind | `kind` | TChartKind | ckBar | O tipo de gráfico: barras (ckBar, ckHorizontalBar), linha (ckLine), área (ckArea) ou circular (ckPie, ckDonut). |
| Values | `values` | TStrings | (vazio) | Um valor por linha, rótulo=valor (por ex. Janeiro=12). Com DataSource usa-se o LabelField e o ValueField. |
| Title | `title` | texto | '' | Título por cima do gráfico (vazio = sem título). |
| DataSource | `dataSource` | TDataSource | null | O TDataSource que liga este controlo aos dados. |
| LabelField | `labelField` | texto | '' | Com DataSource: o campo com o rótulo de cada valor. |
| ValueField | `valueField` | texto | '' | Com DataSource: o campo com o número de cada barra, ponto ou fatia. |
| ShowValues | `showValues` | True/False | True | Escreve o valor junto de cada barra ou ponto (na circular, a percentagem). |
| MinValueLabelPercent | `minValueLabelPercent` | número | 4.7746482927568605 | Com ShowValues ativo, define a percentagem mínima para escrever o rótulo numa fatia de tarte ou donut. Com 8, uma fatia de 7% fica sem rótulo e uma de 8% mostra 8%. Aceita valores de 0 a 100. Por omissão, mantém o critério original de mais de 0,3 radianos (cerca de 4,8%). |
| ShowLegend | `showLegend` | True/False | True | Na circular, mostra ao lado a cor e o rótulo de cada fatia. |
| SeriesColor | `seriesColor` | cor | clDefault | Cor das barras e da linha (clDefault = a cor principal do tema). A circular usa tons à volta dela. |
| Series | `series` | TStrings | (vazio) | Uma série por linha: Título;field=campo;kind=ckLine;dash;color=clGray. kind: ckBar, ckLine ou ckArea (vazio = o Kind do gráfico); dash = a tracejado; field = o campo do DataSource (com Values, cada linha leva rótulo=v1;v2 e a 1.ª série lê o v1, a 2.ª o v2). Vazio = uma série só. Exemplo: Planeado;field=planeado;kind=ckLine;dash;color=clGray |
| XAxisKind | `xAxisKind` | TChartAxisKind | akCategory | Como se leem os rótulos do eixo X: akCategory (pela ordem), akNumber ou akDate (o espaço fica proporcional ao valor). |
| XAxisFormat | `xAxisFormat` | texto | '' | O formato dos rótulos do X: dd/MM ou MMM yyyy nas datas; 0 ou 0.0 nos números. Vazio = automático. |
| YAxisMin | `yAxisMin` | texto | '' | O mínimo do eixo Y (um número). Vazio = automático. |
| YAxisMax | `yAxisMax` | texto | '' | O máximo do eixo Y (um número). Vazio = automático. |
| YAxisFormat | `yAxisFormat` | texto | '' | O formato dos valores no Y e por cima dos pontos: 0, 0.0, 0k (milhares), 0.0M (milhões), R$ 0. Vazio = automático. |
| YAxisWidth | `yAxisWidth` | número | 0 | Largura do eixo Y em píxeis lógicos nos gráficos de barras verticais, linhas e áreas. Com 0, o gráfico mede os rótulos. Use o mesmo valor, por exemplo 44, para alinhar as grelhas de dois painéis com rótulos diferentes. Um rótulo demasiado comprido fica abreviado. |
| ReferenceLines | `referenceLines` | TStrings | (vazio) | Uma linha de referência por linha: h=valor;Rótulo;color=clRed;dash (horizontal, no valor do Y) ou v=valor;Rótulo (vertical, no X). No eixo de datas o v= aceita 2026-12-09 ou now (hoje); nas categorias, o rótulo da categoria. Exemplo: h=1250000;Contrato;dash |
| LegendPosition | `legendPosition` | TLegendPosition | lpAuto | Onde fica a legenda: lpAuto (à direita na circular, em baixo com várias séries), lpTop, lpBottom ou lpRight. |
| PointColors | `pointColors` | TStrings | (vazio) | Uma cor por barra ou fatia, uma por linha: a cor (pela ordem dos pontos) ou rótulo=cor, por exemplo Contrato A=clRed ou #2e7d32. Só com uma série. |
| EmptyAsGap | `emptyAsGap` | True/False | False | Trata um campo vazio de Values como uma lacuna. As linhas e áreas interrompem-se nesse ponto. Uma barra em falta fica sem segmento nem dica e soma zero ao empilhamento. Um 0 escrito continua a poder ser selecionado. |
| Stacked | `stacked` | True/False | False | Empilha as séries ckBar pela ordem indicada, a partir de zero e por sinal. As linhas (ckLine) e as áreas (ckArea) conservam os seus valores. ShowTooltips mostra a soma com sinal e o valor de cada série de barras. |
| ShowTooltips | `showTooltips` | True/False | False | Ao tocar numa barra, num ponto ou numa fatia, mostra o rótulo e o valor. |
| TooltipFormat | `tooltipFormat` | texto | '' | O formato vazio conserva a dica de ShowTooltips. Use {serie} para o nome da série, {x} para o rótulo, {valor} para o valor formatado da dica e \n para mudar de linha. Numa barra empilhada, {total} mostra a soma com sinal no mesmo formato. Nos outros pontos fica vazio. O inspetor assinala os marcadores desconhecidos, que aparecem como texto. |
| TooltipValueFormat | `tooltipValueFormat` | texto | '' | Moeda dos valores e totais da dica. Escreva locale\|símbolo, por exemplo pt_PT\|€, pt_BR\|R$ ou en\|$. Aceita pt_PT, pt_BR e en. Use um sinal monetário, uma ou duas letras maiúsculas antes de $ ou três letras maiúsculas como EUR. Se o formato estiver vazio ou for inválido, a dica usa YAxisFormat. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (tamanho ao criar: 320 × 200).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).
Valores de `TChartKind`: `ckBar`, `ckHorizontalBar`, `ckLine`, `ckArea`, `ckPie`, `ckDonut` (em código: `TChartKind.ckBar`).
Valores de `TChartAxisKind`: `akCategory`, `akNumber`, `akDate` (em código: `TChartAxisKind.akCategory`).
Valores de `TLegendPosition`: `lpAuto`, `lpTop`, `lpBottom`, `lpRight` (em código: `TLegendPosition.lpAuto`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void chart1Click(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnClick | `onClick` | Acontece quando se toca no gráfico. |
| OnPointClick | `onPointClick` | Acontece quando se toca numa barra, num ponto ou numa fatia: pointSeries e pointIndex dizem qual. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `click()`: método, `void`. Faz o mesmo que tocar no componente (corre o OnClick).
- `hide()`: método, `void`. Esconde o componente (visible = false).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `pointIndex`: propriedade, `int`.
- `points`: propriedade, `List<(String, double)>`.
- `pointSeries`: propriedade, `int`.
- `seriesData`: propriedade, `List<RadChartSeries>`.
- `setBounds(left, top, width, height)`: método, `void`. Muda posição e tamanho de uma vez.
- `show()`: método, `void`. Mostra o componente (visible = true). Num TForm: abre o formulário por cima do atual.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

