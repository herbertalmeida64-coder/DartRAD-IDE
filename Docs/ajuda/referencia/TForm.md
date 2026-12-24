# TForm (o formulário)


Cada ecrã da aplicação é um formulário: `lib/forms/form1.rform` (o desenho, como o .dfm), `form1.g.dart` (gerado, não editar) e `form1.dart` (o teu código, `class TForm1 extends TForm1Base`).


Palavras-chave: TForm, Form, formulário, ecrã, página, janela, abrir, fechar, show, close, OnCreate, Scaffold.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Caption | `caption` | texto | '' | Título da janela e da barra de título da aplicação. |
| CaptionKey | `captionKey` | texto | '' | Chave de tradução do Caption (ex.: homeTitle). Com Application.translate definido (no arranque), mostra o texto da língua atual; o Caption fica como reserva e é o que o designer mostra. |
| Width | `width` | número inteiro | 480 | Largura da área do formulário, sem as margens da janela. |
| Height | `height` | número inteiro | 360 | Altura da área do formulário, sem a barra de título nem o menu. |
| Color | `color` | cor | clDefault | Cor de fundo do formulário. clDefault usa a cor do estilo do projeto. |
| TitleBar | `titleBar` | True/False | True | Mostra a barra com o Caption no topo da aplicação. |
| TitleBarHeight | `titleBarHeight` | número inteiro | 44 | Altura da barra de título, em píxeis. Sem valor explícito, a barra compacta Material mede 44 px ou, com as medidas do Flutter ativas no projeto, 56 px. O título grande e a barra do iOS mantêm as suas alturas. |
| LargeTitle | `largeTitle` | TLargeTitle | ltNone | Título grande do Material 3: a barra fica com 64 px e o Caption aparece em grande no topo do conteúdo; ao deslizar, o título grande sai do ecrã e o da barra aparece. ltMedium abre com 112 px, ltLarge com 152 (o SliverAppBar.medium e o .large do Flutter). Desliza com o TScrollBox que enche o formulário (Align = alClient), também dentro de um TPanel alClient (uma moldura à volta da lista), ou com o próprio formulário; sem conteúdo que deslize fica aberto. Com ele, o TitleBarHeight não conta. No designer não se vê. |
| PageStyle | `pageStyle` | TPageStyle | psMaterial | O estilo da página: psMaterial (a omissão), com a barra do Material, ou psCupertino, a página do iOS (o CupertinoPageScaffold com a CupertinoNavigationBar): o Caption ao meio da barra, o botão da esquerda (TitleBarSide = tsLeading) e as ações da barra (InTitleBar) nos lados, e o "voltar" do iOS quando o formulário foi aberto por cima de outro (um botão tsLeading fica no lugar dele). O corpo, o menu principal e os atalhos ficam iguais. A barra do iOS tem sempre 44 de altura (o TitleBarHeight não conta) e não há título grande (LargeTitle) nem tema clássico. Um TDrawer abre com open() (por ex. num botão tsLeading) ou pelo gesto da borda: a barra do iOS não põe o botão de menu. |
| IosLargeTitle | `iosLargeTitle` | True/False | False | Com PageStyle = psCupertino, a barra do iOS com título grande (a CupertinoNavigationBar.large do Flutter): 96 px de altura, os 44 da barra e os 52 do título, que não encolhe ao deslizar. Sem ela a barra tem 44 px. |
| AutoScroll | `autoScroll` | True/False | True | Se o ecrã for mais baixo do que o formulário (telemóveis), deixa deslizar. |
| DialogAutoHeight | `dialogAutoHeight` | True/False | False | Conta quando o formulário abre com showModal, e no widget() (numa app Flutter feita fora do DartRAD), que devolve a mesma janela, ao centro. Ligado, o diálogo fica com a altura do conteúdo (como um AlertDialog do Flutter) e o Caption aparece como título de diálogo. Os filhos alTop ficam em cima e os alBottom em baixo; o filho alClient (um TFlowPanel ou um TScrollBox) fica ao meio e desliza se o diálogo não couber no ecrã. Desligado, o showModal usa o Width e o Height do desenho. O designer mostra sempre o Height do desenho. |
| DialogContentWidth | `dialogContentWidth` | True/False | False | Só com DialogAutoHeight. Ligado, o diálogo fica com a largura do conteúdo (como um AlertDialog do Flutter), entre 280 e 560 px (o máximo do Material 3), em vez do Width do desenho: um texto comprido alarga-o até caber numa linha (e, com WordWrap, passa à linha seguinte a partir dos 560). A largura vem dos textos, dos botões e dos campos; os controlos que se adaptam à largura (TMemo, TCheckBox, TRadioGroup, listas) não a aumentam. Com filhos em posições fixas, o meio mede o Width. |

Valores de `TLargeTitle`: `ltNone`, `ltMedium`, `ltLarge` (em código: `TLargeTitle.ltNone`).
Valores de `TPageStyle`: `psMaterial`, `psCupertino` (em código: `TPageStyle.psMaterial`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void form1Create(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnCreate | `onCreate` | Acontece uma vez, quando o formulário é criado: bom sítio para valores iniciais. |
| OnShow | `onShow` | Acontece sempre que o formulário aparece. |
| OnClose | `onClose` | Acontece quando o formulário fecha. |
| OnCloseQuery | `onCloseQuery` | Acontece antes de o formulário fechar (Close ou o botão Voltar do telemóvel). Põe canClose = false para o impedir (por ex. depois de perguntar "Sair sem guardar?" com confirmDlg). Pode ser async. |
| OnLocaleChange | `onLocaleChange` | Acontece quando a língua da aplicação muda com o formulário aberto: refaz aqui os textos montados em código (os que têm CaptionKey já mudam sozinhos). |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `canClose`: propriedade, `bool`. No OnCloseQuery, põe false para impedir o fecho.
- `className`: propriedade, `String`. O nome da classe (TButton…).
- `close([resultado])`: método, `void`. Fecha o formulário (passa pelo OnCloseQuery, se existir). Num TFormHost não faz nada.
- `context`: propriedade, `BuildContext?`. O BuildContext do Flutter, para chamar APIs do Flutter (Navigator, Theme…).
- `findComponent(nome)`: método, `TComponent?`. Procura um componente pelo nome.
- `mainMenu`: propriedade, `TMainMenu?`.
- `modalResult`: propriedade, `Object?`. O valor passado ao close().
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `replaceWith(outroForm)`: método, `Future<void>`. Troca este formulário por outro (o Voltar não regressa a este). Bom depois de um login.
- `routeParams`: propriedade, `Map<String, String>`. Os parâmetros da rota que abriu o formulário (os :nome do caminho e os da query, como routeParams['id']). Vazio se não abriu por uma rota.
- `show()`: método, `Future<void>`. Abre o formulário por cima do atual (o Voltar do telemóvel fecha-o).
- `showModal()`: método, `Future<Object?>`. Abre e espera que feche; devolve o valor passado ao close(valor).
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

## Exemplo

```dart
// Abrir outro formulário (import 'form2.dart'; é acrescentado sozinho ao gravar):
void btnAbrirClick(TComponent sender) {
  TForm2().show();
}

// Abrir e esperar pela resposta:
Future<void> btnEscolherClick(TComponent sender) async {
  final r = await TFormEscolha().showModal();   // no outro: close('azul');
  if (r != null) label1.caption = 'Escolheu $r';
}

// Perguntar antes de fechar (também no Voltar do telemóvel):
Future<void> formCloseQuery(TComponent sender) async {
  if (alterado) canClose = await confirmDlg('Sair sem guardar?', 'As alterações perdem-se.');
}
```

Ver também: [Application](Application.md), [Rotinas globais](rotinas.md).

