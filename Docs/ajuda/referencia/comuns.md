# Propriedades comuns

Palavras-chave: Left, Top, Width, Height, Align, Anchors, Visible, Enabled, Hint, Opacity, Font, posição, tamanho, esconder, desativar, letra, tipo de letra.

Estas propriedades existem em quase todos os componentes visuais e funcionam sempre da mesma maneira. Nos contentores que fluem (TScrollBox, TFlowPanel, TGridPanel, TExpander), Left, Top e Anchors dos filhos não contam: conta a ordem.

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Left | `left` | número inteiro | 0 | Distância, em píxeis, à margem esquerda do contentor. |
| Top | `top` | número inteiro | 0 | Distância, em píxeis, ao topo do contentor. |
| Width | `width` | número inteiro | (do componente) | Largura em píxeis. |
| Height | `height` | número inteiro | (do componente) | Altura em píxeis. |
| Align | `align` | TAlign | alNone | Encosta o componente a um lado do contentor (alTop, alBottom, alLeft, alRight) ou ocupa o espaço que sobra (alClient). Com alinhamento, Left e Top deixam de contar. |
| Anchors | `anchors` | conjunto | [akLeft,akTop] | Lados presos ao contentor quando ele muda de tamanho. Com akLeft e akRight estica na largura; só com akRight acompanha a margem direita. |
| LayerLeft | `layerLeft` | número | -1 | Num filho de um TLayerPanel: a distância à esquerda do painel (o left do Positioned). -1 (a omissão) = sem valor. |
| LayerTop | `layerTop` | número | -1 | Num filho de um TLayerPanel: a distância ao cimo do painel (o top do Positioned). -1 = sem valor. |
| LayerRight | `layerRight` | número | -1 | Num filho de um TLayerPanel: a distância à direita do painel (o right do Positioned). Sem LayerLeft nem LayerWidth, a camada fica presa à direita com a largura dela. -1 = sem valor. |
| LayerBottom | `layerBottom` | número | -1 | Num filho de um TLayerPanel: a distância ao fundo do painel (o bottom do Positioned). -1 = sem valor. |
| LayerWidth | `layerWidth` | número | -1 | Num filho de um TLayerPanel: a largura da camada (o width do Positioned). -1 = a dela, ou a que LayerLeft e LayerRight dão. |
| LayerHeight | `layerHeight` | número | -1 | Num filho de um TLayerPanel: a altura da camada (o height do Positioned). -1 = a dela, ou a que LayerTop e LayerBottom dão. |
| LayerAlign | `layerAlign` | TLayerAlign | laInherit | Num filho de um TLayerPanel sem posição (as Layer* todas a -1): onde fica dentro do painel (o Align). laInherit = o Alignment do painel. |
| Visible | `visible` | True/False | True | Se aparece na aplicação. No designer continua à vista, mais claro. |
| Enabled | `enabled` | True/False | True | Se responde ao utilizador. Desligado fica esbatido e não aceita cliques nem texto. |
| Hint | `hint` | texto | '' | Dica que aparece ao parar o rato por cima. |
| SemanticLabel | `semanticLabel` | texto | '' | O que os leitores de ecrã dizem deste componente. Vazio = o que ele mostra. Põe-no em imagens, ícones e cartões que só têm desenho. |
| ExcludeSemantics | `excludeSemantics` | True/False | False | Esconde o componente dos leitores de ecrã. Liga-o no que é só decoração (fundos, ícones repetidos, separadores). |
| Opacity | `opacity` | número | 1 | Opacidade: 1 = normal, 0,7 esmaece (por ex. o que já passou), 0 = invisível mas ocupa o lugar. |
| PopupMenu | `popupMenu` | TPopupMenu | null | O menu de contexto (um TPopupMenu do formulário) que abre com o clique direito do rato ou com um toque longo neste componente. Vazio = nenhum. |
| Font.Size | `fontSize` | número | 14 | Tamanho da letra. |
| Font.Color | `fontColor` | cor | clDefault | Cor da letra. clDefault usa a cor do tema. |
| Font.Bold | `fontBold` | True/False | False | Letra a negrito. |
| Font.Italic | `fontItalic` | True/False | False | Letra em itálico. |
| Font.Name | `fontName` | texto | '' | Família da letra, por ex. Fraunces. Vazio = a fonte do tema. Tem de estar em assets/fonts (ou registada no pubspec). |

Valores de `TAlign`: `alNone`, `alTop`, `alBottom`, `alLeft`, `alRight`, `alClient` (em código: `label1.align = TAlign.alClient;`).

A propriedade **Color** (cor de fundo) também existe em quase todos; ver [Cores](cores.md).
