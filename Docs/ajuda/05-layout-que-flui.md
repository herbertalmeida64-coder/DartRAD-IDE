# Layout que flui (ecrãs que se adaptam)

Palavras-chave: responsivo, adaptar, telemóvel, tablet, computador, letra grande, TScrollBox, TFlowPanel, TGridPanel, TExpander, Column, Row, Wrap, gap, padding, AutoSize, alClient, MaxContentWidth, ordem.

## Porquê

Nos contentores clássicos (formulário, TPanel, TGroupBox) cada componente tem `Left`/`Top` fixos, como no
Delphi. Isso funciona numa janela de tamanho conhecido, mas num telemóvel a largura muda, a letra pode estar
maior e o teclado tapa metade do ecrã. Os contentores da página **Layout** resolvem isto: os componentes ficam
**uns a seguir aos outros pela ordem da árvore Estrutura**, com `Gap` entre eles e `Padding` à volta, e nada se
sobrepõe.

## Os contentores

- **TScrollBox**: área que desliza na vertical, com os filhos em coluna. É o ecrã típico de telemóvel: põe um
  TScrollBox com `Align = alClient` no formulário e o resto dentro. `MaxContentWidth` (por ex. 720) centra o
  conteúdo em ecrãs largos, como numa página web. `OnRefresh` é o "puxar para atualizar".
- **TFlowPanel**: coluna (`Direction = fdColumn`) ou linha (`fdRow`); com `Wrap` os filhos continuam na linha
  seguinte quando não cabem. Numa linha, um filho com `Align = alClient` ocupa o espaço que sobra.
- **TGridPanel**: grelha cujo número de colunas muda com a largura: `ColumnsPhone` (menos de 600 px),
  `ColumnsTablet` (menos de 1000 px), `ColumnsDesktop`; ou `MinItemWidth` (cabem tantas colunas quantas
  couberem). `ItemHeight = 0` faz cada linha ter a altura do cartão mais alto.
- **TExpander**: painel recolhível com cabeçalho; os filhos ficam em coluna e abrem/fecham com animação.

## Regras de tamanho

- **Largura**: numa coluna, os filhos têm a largura do contentor (`AlignItems = faStretch`); com `faStart`,
  `faCenter` ou `faEnd` usam o `Width` e encostam.
- **Altura**: os componentes com **AutoSize** medem o conteúdo (TLabel, caixas de texto com mensagem de erro,
  TMemo com AutoSize, listas, contentores que fluem); os outros usam o `Height`.
- Numa **linha**, textos, botões com AutoSize e pílulas usam a largura do conteúdo, no máximo a que sobra
  (encurtam com … em vez de transbordar); o ícone fica ao meio do texto.
- `Left`, `Top` e `Anchors` dos filhos não contam.

## No designer

Arrastar um componente dentro de um contentor que flui **muda a ordem**.
Largar um componente da paleta entra na posição do rato. As setas sobem e descem um lugar.

## Aspeto de caixa

TPanel e os contentores que fluem têm `BorderRadius` (cantos), `BorderColor`/`BorderWidth` (contorno),
`Elevation` (sombra), `Color2`/`GradientAngle` (gradiente). Um TPanel ou TFlowPanel com `OnClick` reage como um
cartão (efeito de toque).

## Receita: ecrã de telemóvel

```
Form1
└─ ScrollMain      TScrollBox  Align=alClient, Padding=16, Gap=12, MaxContentWidth=720
   ├─ LabelTitulo  TLabel      Font.Size=22, Font.Bold=True
   ├─ EditNome     TEdit       TextHint='Nome'
   ├─ EditEmail    TEdit       KeyboardType=ktEmail
   ├─ RowBotoes    TFlowPanel  Direction=fdRow, Padding=0, AlignItems=faEnd
   │  ├─ BtnCancelar TButton   Style=bsText, AutoSize=True
   │  └─ BtnGuardar  TButton   Style=bsFilled, AutoSize=True
   └─ Expander1    TExpander   Caption='Campos opcionais', Expanded=False
      └─ MemoNotas TMemo       AutoSize=True, MaxLines=6
```

## Receita: grelha de cartões

Um TGridPanel com `MinItemWidth = 240` e, dentro, um TFlowPanel por cartão (`BorderRadius = 12`,
`Elevation = 2`, `Color = clSurfaceContainer`) com um TImage, um TLabel de título e outro de texto.
