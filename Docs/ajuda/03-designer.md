# Desenhar formulários

Palavras-chave: designer, colocar componente, arrastar, mover, redimensionar, selecionar, seleção múltipla, alinhar, grelha, contentor, painel, menu, TMainMenu, TPageControl, separadores, copiar, colar, desfazer.

## Colocar componentes

- Clica num componente da paleta e depois no formulário (ou dentro de um painel). Fica com o tamanho padrão.
- Clica e arrasta no formulário para o pôr já com o tamanho que queres.
- **Shift** ao clicar na paleta mantém o componente escolhido para pores vários seguidos.
- **Duplo clique** na paleta põe o componente logo no formulário (ou no contentor selecionado).
- Os nomes são dados sozinhos (`Button1`, `Button2`…); muda-os no `Name` do inspetor. Dá nomes que digam o que
  é (`btnGuardar`, `editEmail`): é por esse nome que o usas no código.

## Mover e redimensionar

- Arrasta para mover; as pegas nos cantos e lados redimensionam. A grelha ajuda a alinhar; **Alt** ao arrastar
  ignora-a.
- **Setas** movem o selecionado (Ctrl+setas: 1 píxel; Shift+setas: redimensionam).
- Numa camada de um TLayerPanel, **Ctrl+PageUp** sobe-a e **Ctrl+PageDown** desce-a um lugar.
- Nos contentores que fluem (TScrollBox, TFlowPanel, TGridPanel, TExpander), arrastar **muda a ordem** em vez
  da posição; as setas sobem e descem um lugar.

## Selecionar

- Clica para selecionar. **Shift+clique** ou **Ctrl+clique** junta à seleção (só componentes do mesmo
  contentor, como no Delphi).
- Arrasta no fundo do formulário para selecionar por retângulo. Dentro de um painel ou de outro contentor,
  **Ctrl+arrastar** faz o retângulo lá dentro (como no Delphi); se o contentor não se move (Align diferente de
  alNone, uma página de um TPageControl), basta arrastar no fundo dele. **Ctrl+A** seleciona todos os irmãos.
- Com vários selecionados: arrastar move todos, Del apaga todos, Ctrl+C/Ctrl+V copia todos, e o inspetor mostra
  as propriedades comuns (mudar uma muda em todos).
- Clicar na árvore **Estrutura** também seleciona (útil para componentes escondidos ou dentro de outros).

## Alinhar

Barra de alinhamento (por cima do designer) e Editar ▸ Alinhar: esquerda, direita, centros, cima, baixo, espaçar
igualmente, mesma largura/altura, centrar no contentor. O primeiro selecionado é a referência.

## Contentores

- TPanel, TGroupBox, TTabSheet e os contentores de Layout aceitam outros componentes dentro.
- **Arrastar um componente e largá-lo dentro de um contentor** muda-lhe o contentor (Ctrl+Z desfaz). Largá-lo no
  fundo do formulário tira-o do contentor.
- Align (`alTop`, `alBottom`, `alLeft`, `alRight`, `alClient`) e Anchors funcionam como no Delphi, também no
  telemóvel. Para ecrãs que mudam muito de tamanho, prefere o [layout que flui](05-layout-que-flui.md).

## Camadas (TLayerPanel)

O **TLayerPanel** (página Layout) põe os filhos uns por cima dos outros, como o Stack do Flutter: uma imagem
de fundo e o texto por cima, um selo num canto. Cada filho é uma **camada**.

- Na **Estrutura**, as camadas aparecem de cima para baixo, com o rótulo "camada N (em cima)" … "(em baixo)".
  Com uma camada selecionada, as setas ao lado do nome sobem-na ou descem-na um lugar.
- Numa camada, o inspetor mostra as **LayerLeft**, **LayerTop**, **LayerRight**, **LayerBottom**,
  **LayerWidth**, **LayerHeight** e **LayerAlign** em vez do Left, Top, Width, Height, Align e Anchors (que
  ficam gravados, para o componente voltar ao sítio se sair do painel). -1 = sem valor.
- **Arrastar** uma camada muda só as arestas a que ela está presa: uma camada presa à direita (LayerRight)
  continua presa à direita, sem saltar. Uma camada sem posição (tudo a -1) fica onde a largas, com o tamanho
  que tinha. Redimensionar pela pega muda a aresta puxada, ou a largura e a altura se ela não estiver presa.
- **Largar** um componente dentro do painel (da paleta ou de outro contentor) põe-no como camada no sítio
  onde se largou; tirá-lo do painel devolve-lhe o Left, Top, Width e Height.
- Uma camada sem posição fica no **Alignment** do painel, ou no seu LayerAlign.

## Menus (TMainMenu)

Põe um **TMainMenu** no formulário e faz duplo clique nele (ou botão direito ▸ Editor de menus): novo item,
subitem, separador, subir/descer, mudar de nível. Cada item tem `Caption` (`&` marca a letra do Alt, `-` é
separador), `Name`, `ShortCut` (`Ctrl+S`, `Ctrl+Shift+N`, `F5`…), `Checked` e `Enabled`. Como no Delphi,
**clicar num item do menu no designer cria o OnClick** e abre o código.

Um **TPopupMenu** (menu de contexto) edita-se no mesmo editor. Depois escolhe-se na propriedade `PopupMenu` de
cada controlo que o deve abrir: clique direito do rato no computador, toque longo no telemóvel.

**Menu no clique de um botão.** Um TButton e um TIconButton têm a propriedade `DropDownMenu`: escolhe-se nela
um TPopupMenu, e o toque normal no botão abre o menu por baixo dele, alinhado à esquerda, ou à direita se o botão estiver na metade direita do ecrã (o botão "⋮" ou
"Mais" de uma barra). O OnClick do botão corre antes de o menu abrir. Em código, `PopupMenu1.popupAt(Button1)`
abre o menu por baixo de qualquer controlo. Cada item pode ter um ícone (`Icon`), que aparece à esquerda do
texto, no menu de contexto e no menu principal. Os subitens continuam a abrir no mesmo sítio do menu, um nível
de cada vez, e não em cascata ao lado.

## Separadores (TPageControl)

Nasce com duas páginas (TTabSheet); botão direito ▸ **Nova página**. No designer, clicar num separador muda de
página. Em código: `pageControl1.activePageIndex = 1` ou `tabSheet2.activate()`.

As abas nascem encostadas à esquerda, cada uma com a largura do seu texto. Com `TabsFill` ligado repartem a
largura da barra por igual, como a TabBar do Flutter. `TabBarMaxWidth` (por ex. 552) limita a largura da barra e
põe-na ao centro num ecrã largo; as páginas continuam à largura toda.

## Barra de navegação (TNavigationBar)

Botão direito ▸ **Novo destino** acrescenta um TNavItem (`Caption`, `Icon`, `SelectedIcon`, `Badge`). Ver
[Formulários e navegação](06-formularios-e-navegacao.md).

## Desfazer e copiar

Ctrl+Z / Ctrl+Y desfazem e refazem tudo o que fizeste no designer (e o que o assistente Claude fez). Ctrl+C /
Ctrl+V copiam componentes (com o que têm dentro) para outro sítio do formulário ou para outro formulário.

## Estilo visual

Projeto ▸ Opções do projeto ▸ **Material** (moderno, o padrão) ou **Windows clássico** (relevos 3D como o
Delphi 7: botões, caixas afundadas, grelhas, separadores, barra de progresso aos blocos). Aplica-se ao designer e
à aplicação compilada.
