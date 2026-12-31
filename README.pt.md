# DartRAD IDE 1.4.1

English: [README.md](README.md)

IDE visual para Windows, feito em Flutter/Dart, ao estilo Delphi. Desenhas formulários com a
paleta, o inspetor de objetos e o designer. O código dos eventos é escrito
em Dart, e o resultado são apps Flutter para Windows, Android e Web.

## Estado do projeto

O código está aberto sob a [licença MIT](LICENSE) e o projeto está congelado: o desenvolvimento
ativo está parado; contribuições e forks são bem-vindos.

- Instaladores: <https://github.com/herbertalmeida64-coder/DartRAD-Studio>
- Site: <https://dartrad.vbcsoftsuite.com>

## Compilar

Precisas do Flutter para Windows (com as ferramentas C++ do Visual Studio):

```powershell
flutter pub get
flutter run -d windows
```

O instalador faz-se com o Inno Setup 6, a partir da pasta `installer/` (ver "Estrutura do código do IDE").
O setup completo junta também o LaLa e as bibliotecas dele, que não fazem parte deste repositório.

### Versão portátil

Um só `.exe` que abre o IDE sem o instalar (corre antes `flutter pub get` uma vez: a compilação não usa a rede):

```powershell
powershell -ExecutionPolicy Bypass -File installer\compilar_pasta_neutra.ps1 -Portatil -Destino C:\build\dartrad-portatil
powershell -ExecutionPolicy Bypass -File installer\compilar_portatil.ps1
```

- As definições ficam na pasta `DartRAD-Portatil-Dados`, ao lado do `.exe`. Não se atualiza sozinho.
- Para executar as apps (F9), esse computador continua a precisar do Flutter e das ferramentas C++.
- Guarda o `.exe` numa pasta só dele, e não uses uma cópia portátil (nem a pasta das definições) que venha de
  alguém em quem não confias.

## Abrir

Depois de `flutter build windows`:

```powershell
& ".\build\windows\x64\runner\Release\dartrad_studio.exe"
```

No ecrã inicial: **Projeto de exemplo** cria um formulário "Olá DartRAD" já
com eventos. Também se pode abrir diretamente: `dartrad_studio.exe caminho\Projeto.radproj`.

## Como se usa (igual ao Delphi)

| Delphi | DartRAD |
|---|---|
| Clicar na paleta e depois no formulário | igual (Shift mantém o componente na paleta; duplo clique na paleta põe-no logo) |
| Object Inspector (Properties / Events) | igual, com Anchors e Font expansíveis e o editor de listas (Items, Lines) |
| Duplo clique num botão → `Button1Click` | cria `void button1Click(TComponent sender)` e abre o código |
| F12 formulário/unidade | igual |
| F9 executar | `flutter run -d windows`. Com a app aberta, F9 aplica as alterações a quente |
| Ctrl+F9 compilar | `flutter build windows` (menu Executar também tem APK e Web) |
| Ctrl+F2 parar | igual |
| Align (alTop, alClient…) e Anchors | iguais, também no telemóvel |

No código, os componentes portam-se como na VCL:

```dart
void btnOkClick(TComponent sender) {
  label1.caption = 'Olá, ${edit1.text}!';   // redesenha sozinho
  listBox1.items.add(timeToStr(now()));
  if (checkBox1.checked) showMessage('Feito');
}
```

## Ficheiros de um projeto

```
Projeto1/
  Projeto1.radproj          projeto (formulários, título, formulário principal)
  lib/main.dart             gerado
  lib/rad/dartrad.dart      runtime (componentes TButton, TLabel… sobre Flutter)
  lib/forms/form1.rform     desenho do formulário (como o .dfm), JSON
  lib/forms/form1.g.dart    classe TForm1Base gerada (não editar)
  lib/forms/form1.dart      o teu código: class TForm1 extends TForm1Base
  windows/ android/ web/    criados pelo flutter create
```

Um projeto DartRAD é um projeto Flutter normal: abre-se no VS Code e compila
sem o DartRAD.

## Componentes

Standard: TMainMenu, TPopupMenu, TLabel, TButton, TIcon, TIconButton, TEdit, TMemo, TCheckBox, TComboBox, TListBox, TRadioGroup,
TPanel, TGroupBox.

- **Ícones Material** (Icon no TButton, TIcon, TIconButton): pelo nome do Flutter (church, menu_book,
  play_arrow, com variantes _outlined/_rounded/_sharp); no inspetor, … abre a lista com pesquisa. O código
  gerado escreve Icons.nome. No TIconButton, o Hint é a dica e o nome lido pelos leitores de ecrã.
  `tool/gerar_icones.dart` refaz a lista do IDE depois de atualizar o Flutter.
Additional: TSwitch, TProgressBar, TTrackBar, TImage, TPageControl (com TTabSheet), TStringGrid, TListView,
TBlocksView.

- **TListView**: lista ligada a dados (`Reorderable` + `OnReorder` para mudar a ordem arrastando). Em código: `listView1.items = [TListItem(title:, subtitle:, icon:, imageUrl:,
  trailing:, badge:, section:, data:)]`; `OnItemClick` com `itemIndex` e `selectedItem.data`. Itens fixos no inspetor
  (`Lines`: `Título;Subtítulo`). Num contentor que flui é uma coluna; com altura fixa, desliza.
- **TBlocksView**: conteúdo rico em blocos (`paragraph`, `heading`, `quote`, `list`, `image`), com as cores e a
  letra do tema. Em código: `blocksView1.blocks = <lista JSON da API>`; no inspetor, `Lines` com `#`, `>` e `-`.
- **TDateEdit** / **TTimeEdit**: data (`DateText` AAAA-MM-DD, `FirstDate`/`LastDate`; em código `date`) e hora
  (`TimeText` HH:MM; em código `time`), no formato da língua, com calendário/relógio e × para apagar.
- Campos com **ErrorText** e **HelperText** (TEdit, TMemo, TDateEdit, TTimeEdit); `MaxLength` também no TMemo.
  `confirmDlg(titulo, mensagem, confirm: 'Apagar', destructive: true)` para ações perigosas.
- **Opacity** em todos os componentes; **TImage.bytes** (imagem em memória, só em código) ganha à `Picture`.
- **TChip** (etiqueta `ckLabel`, ação `ckAction`, filtro `ckFilter`) e **TSegmentedButton** (`Items`, `ItemIndex`,
  `OnChange`; ícones em código com `icons`). `showSnackBar('Guardado', action: 'Desfazer', onAction: ...)` para
  confirmações curtas.
- Em linhas (TFlowPanel `fdRow`), os textos, botões com `AutoSize` e pílulas usam a largura do conteúdo, no máximo a
  que sobra; o ícone fica ao meio do texto.
- **TWidgetHost** (exceção): mostra um widget Flutter feito em código (`host.builder = (context) => ...`) para o que
  não existe como componente (leitor da Bíblia, PDF, vídeo). No designer é uma caixa com o nome.
- **TImage**: `Fit` (`ifCover`, `ifContain`…), `BorderRadius`; imagens da internet com espera e erro desenhados.
  Para imagens protegidas: `Application.resolveImageUrl = (url) async => urlAssinado` e
  `Application.imageHeaders = (url) => {...}` (no arranque; chaves nunca no `.rform`), ou `image1.headers`.
Layout: TFlowPanel, TGridPanel, TScrollBox, TNavigationBar, TFormHost. System: TTimer, TColorDialog (e os das
unidades opcionais: TOpenDialog, TAudioRecorder, TWindowTitle).

- **TColorDialog** (não visual): `if (await colorDialog1.execute()) panel1.color = colorDialog1.color;`. Amostras,
  deslizantes R/G/B e hexadecimal; abre na cor que estiver em `Color`. Sem pacotes.
- **TSegmentedButton** que não cabe na largura: cada segmento fica com a largura do seu texto e só os mais
  compridos encolhem, com o texto em duas linhas.

- **Concha da aplicação**: um formulário com **TNavigationBar** (`alBottom`; destinos TNavItem com `Caption`,
  `CaptionKey`, `Icon`, `SelectedIcon` e `Badge`; botão direito ▸ Novo destino) e **TFormHost** (`alClient`). No
  `OnChange` da barra: `hostMain.form = <o formulário do destino>`. Os formulários já mostrados ficam vivos (o
  OnCreate corre uma vez; ao voltar corre o OnShow). Em ecrãs largos (`WideBreakpoint`) a barra passa para cima com
  texto.
- **SemanticLabel** (todos os componentes): o que os leitores de ecrã dizem (imagens, ícones, cartões).

- **TPageControl**: nasce com duas páginas; botão direito ▸ Nova página. No designer, clicar num
  separador muda de página. Em código: `pageControl1.activePageIndex = 1` ou `tabSheet2.activate()`.
  `TabsFill` reparte a largura da barra pelas abas e `TabBarMaxWidth` limita-a e centra-a.
- **TStringGrid**: `stringGrid1.cell(c, r)` / `setCell(c, r, 'x')` (como `Cells[c, r]`). No inspetor,
  `Rows` tem uma linha por fila com as células separadas por `;`. `Editing = True` deixa escrever.
- **TRadioGroup**: `Items`, `ItemIndex`, `Columns`; `radioGroup1.text` dá a opção escolhida.

## Layout que flui (página Layout)

Para ecrãs que se adaptam a telemóvel, tablet, computador e letra grande. Nestes contentores os
componentes ficam uns a seguir aos outros pela ordem da árvore Estrutura, com `Gap` entre eles e
`Padding` à volta; `Left`/`Top` não contam. No designer, **arrastar muda a ordem** (e as setas
sobem/descem um lugar); largar um componente de fora entra na posição do rato.

- **TScrollBox**: área que desliza na vertical, filhos em coluna. `MaxContentWidth` centra o
  conteúdo em ecrãs largos; `OnRefresh` é o "puxar para atualizar" (se o procedimento for `async`,
  o círculo de espera fica até acabar).
- **TFlowPanel**: coluna (`fdColumn`) ou linha (`fdRow`), com `Wrap` para continuar na linha
  seguinte. Numa linha, um filho com `Align = alClient` ocupa o espaço que sobra.
- **TGridPanel**: grelha com `ColumnsPhone/Tablet/Desktop` (menos de 600 px, menos de 1000 px, a
  partir de 1000 px da largura da própria grelha) ou `MinItemWidth`; `ItemHeight` e `CenterItems`.
- Altura dos filhos: um `TLabel` (com `AutoSize`, o padrão) e um contentor que flui medem o
  conteúdo; os outros usam o `Height`. Numa coluna, a largura é a do contentor (`AlignItems`).
- Aspeto de caixa (TPanel e estes três): `BorderRadius`, `BorderColor`/`BorderWidth`, `Elevation`
  (sombra) e `Color2`/`GradientAngle` (gradiente). Um TPanel com `OnClick` reage como um cartão.

## Tema, línguas e arranque da aplicação

Em Projeto ▸ Opções do projeto (guardado no `.radproj`, aplicado no `main.dart` gerado):
- **Cor principal / secundária**, **fonte** (as famílias de `assets/fonts`, registadas sozinhas no
  `pubspec.yaml` numa secção marcada; se o pubspec já tiver `fonts:` à mão, o DartRAD não mexe) e
  **modo** do sistema / claro / escuro. O designer desenha com a cor principal e a fonte.
- **Cores do tema** no inspetor: `clPrimary`, `clOnPrimary`, `clPrimaryContainer`, `clSurface`,
  `clSurfaceContainer`, `clOnSurface`, `clOutline`… Seguem a cor principal e o modo escuro; as cores
  fixas (`#RRGGBB`) não mudam.
- **Arranque**: `app/arranque.dart#arrancar` = função `Future<void> arrancar()` em
  `lib/app/arranque.dart`, corrida (com `await`) antes do primeiro formulário. É lá que se abre a
  base de dados, se preparam serviços e se definem as línguas.

Em código (`Application`, normalmente no arranque ou no ecrã de definições; mudar volta a desenhar
a aplicação):
- `Application.themeMode = TThemeMode.tmDark`, `Application.textScale = 1.3` (multiplica a escala
  do sistema), `Application.seedColor`, `Application.fontFamily`, ou `Application.lightTheme` /
  `darkTheme` com um `ThemeData` feito à mão.
- `Application.localizationsDelegates`, `supportedLocales`, `locale`; e `Application.translate =
  (chave) => ...` para a **CaptionKey** dos componentes (o Caption escrito fica como reserva e é o
  que o designer mostra).
- `Application.builder` (embrulhar a app, por ex. com providers) e `Application.onRoute` /
  `openRoute('/avisos/3')` para ligações diretas (na web, o endereço inicial vai para `onRoute`).

## Projetos Flutter feitos fora do DartRAD

- **Ficheiro ▸ Abrir projeto Flutter existente…** (escolhe a pasta com o `pubspec.yaml`): o DartRAD cria o seu
  `.radproj` em **modo adotado** e um `Form1`. Não toca no `lib/main.dart`, no runner do Windows nem nas fontes
  do `pubspec`; só gere `lib/forms/` e `lib/rad/` (e acrescenta os pacotes das unidades opcionais que usares).
- **Formulários DartRAD na tua app**: `Navigator.push(context, MaterialPageRoute(builder: (_) => TForm1().widget()))`;
  no `MaterialApp` da app põe `navigatorKey: radNavigatorKey` (de `rad/dartrad.dart`) para o `showMessage`, o
  `show()` e o `close()` funcionarem.
- **Widgets da tua app num formulário DartRAD**: um **TWidgetHost** com `WidgetCode` (por ex. `HomeScreen()`) e os
  `Imports` de que precisa (um por linha: `package:minha_app/screens/home.dart`). O DartRAD gera o `builder`.
### Converter ecrãs Flutter para formulários DartRAD

**Ficheiro ▸ Importar ecrãs Flutter…** (ou `dart run tool/importar_flutter.dart <pasta do projeto> <ecra.dart> ...`)
lê os ficheiros `.dart` (com o `package:analyzer`, sem os compilar) e cria um formulário por ecrã público
(`StatelessWidget` ou `State<...>`):

- **Widgets → componentes**: Scaffold/AppBar (Caption, TitleBar), Column/Row/Wrap (TFlowPanel), ListView e
  SingleChildScrollView (TScrollBox), Padding/Center/SizedBox/Container/Card (painéis com Padding, cor, cantos,
  sombra), Expanded (alClient), Text (TLabel, com o estilo), botões (TButton, com ícone), IconButton, Icon,
  TextField (TEdit/TMemo), Checkbox/Switch/…ListTile, Slider, Image.asset/network, ListTile, Divider, indicadores
  de progresso. `SizedBox` espaçadores iguais viram `Gap`.
- **Embrulhos** atravessados e traduzidos: SafeArea, Material, Tooltip (Hint), Opacity, Visibility (visible),
  InkWell/GestureDetector (OnClick), ClipRRect (cantos), RefreshIndicator (OnRefresh); um widget próprio da app
  com `children: [...]` vira contentor; um widget sem estado do mesmo ficheiro chamado sem argumentos é posto no
  lugar. Fornecedores de estado (Provider, Consumer…) nunca se atravessam.
- **Código**: campos e métodos do State vão para a unidade; `initState` → `formCreate`, `dispose` → `formClose`;
  o código do `build()` antes do `return` vai para `_prepareBuild()` (as variáveis locais passam a campos); os
  textos que dependem do estado vão para `_updateTexts()`, chamado ao abrir e onde havia `setState`; os
  parâmetros do widget passam a campos `late`; os controllers dos TextField passam a `editX.text`.
- **O que não converte** (LayoutBuilder, builders, slivers, listas geradas) fica num **TWidgetHost** com o
  código original; as declarações privadas do ficheiro são copiadas para a unidade e os imports relativos
  reescritos, para compilar.
- **Relatório** `importacao_AAAAMMDD_HHMM.md` com a percentagem convertida e a lista do que rever. Ficheiros de
  fora de `lib/` são copiados para `lib/importado/`.

Medido em ecrãs de uma app real: Configurações 85 %, A nossa igreja 63 %, Privacidade e Sobre 100 %, e o
código gerado compila sem erros dentro do projeto.
## Unidades opcionais (componentes com pacotes próprios)

Alguns componentes precisam de um pacote do pub.dev. Para não pesarem em todos os projetos, vivem numa
**unidade opcional** (`lib/runtime/dartrad_<unidade>.dart`): ao gravar, o DartRAD copia-a para `lib/rad/` e
acrescenta o pacote às `dependencies` do `pubspec.yaml` **só** nos projetos que usam o componente; o código
gerado importa-a só nos formulários que o usam. Tabela em `radUnits` (`lib/core/meta.dart`).

- `audio`: **TAudioPlayer** (`just_audio`): tocar/pausa, ↺/↻ `SkipSeconds`, barra de posição, velocidade;
  `Url`, `Title`, `AutoPlay`; em código `play()`, `pause()`, `seek()`, `resolveUrl` (URLs assinados),
  `headers`; evento `OnStateChange` (`state`, `position`, `duration`).

- `files`: **TOpenDialog** (`file_picker`, não visual): `Filter` (`jpg;png;pdf`), `Title`, `Multiple`;
  `if (await openDialog1.execute()) { final bytes = await openDialog1.files.first.readBytes(); }`.
- `recorder`: **TAudioRecorder** (`record`, não visual): grava AAC/.m4a; `start()` (false sem microfone),
  `pause()`, `resume()`, `stop()` → caminho, `cancel()`; `elapsed`, `level`; `MaxSeconds`, `BitRate`, `Mono`;
  eventos `OnTick` e `OnStateChange`.
- `window`: **TWindowTitle** (`ffi`, Dart puro, sem plugin nativo; não visual): no formulário principal, mantém o
  título da janela do Windows igual ao `Caption` (muda com o código e com a língua); `Title` fixa outro texto.
  Na web muda o título do separador. É a primeira unidade com dois ficheiros (`RadUnit.extra`): o
  `dartrad_window_win.dart` tem o `dart:ffi` e só é importado onde ele existe, para a web continuar a compilar.

Ferramentas de linha de comandos que gravam projetos: `ProjectIO(tool, runtime, unitSources:
ProjectIO.unitSourcesFrom(<pasta do DartRAD>))`.

## Menus

Põe um **TMainMenu** no formulário e faz duplo clique nele (ou botão direito ▸ Editor de menus):
novo item, subitem, separador, subir/descer, mudar de nível. Cada item tem Caption (`&` marca a
letra de Alt, `-` é separador), Name, ShortCut (`Ctrl+S`, `Ctrl+Shift+N`, `F5`…), Checked e
Enabled. Como no Delphi, **clicar num item do menu no designer cria o seu OnClick** e abre o código.
Na app, a barra de menus aparece por baixo do título e os atalhos funcionam. Para fechar a app:
`Application.terminate()`.

**TPopupMenu** (menu de contexto): os itens fazem-se no mesmo editor. Depois escolhe-se o menu na propriedade
`PopupMenu` de cada controlo que o deve abrir (clique direito do rato, toque longo no telemóvel). `OnPopup` corre
antes de abrir (`popupMenu1.popupComponent` diz em que controlo foi); em código, `popupMenu1.popup(x, y)`.

## Code Insight

No editor de código, ao escrever `button1.` aparece a lista de propriedades, métodos e eventos;
continua a escrever para filtrar, setas para escolher, Enter ou Tab para inserir, Esc para fechar.
Funciona em cadeia (`listBox1.items.`), com `sender.` e `Application.`. **Ctrl+Espaço** lista os
componentes do formulário, as rotinas (`showMessage`, `intToStr`…) e as cores.

## Mudar de contentor e `uses` automático

- Arrastar um componente e largá-lo dentro de um painel, GroupBox ou página muda-lhe o contentor
  (Ctrl+Z desfaz). Largá-lo no fundo do formulário tira-o do painel.
- Como o `uses` do Delphi: ao gravar, se o código de um formulário usa `TForm2`, o DartRAD
  acrescenta `import 'form2.dart';` sozinho.

## Assistente

Painel à direita (Ver ▸ Mostrar o assistente, ou **Ctrl+Shift+A**), com dois motores em
separadores: **LaLa** (o padrão, local e grátis) e **Claude** (API, com os teus créditos).
Opções em Ferramentas ▸ Assistente…

### LaLa (padrão)

O LaLa do IDE (OpenJarvis modificado) fala direto com o Ollama deste PC (`127.0.0.1:11434`). Nada sai do PC. No IDE é só a
conversa no painel, as bibliotecas e os formulários; o LaLa completo, com voz, instala-se à parte:
[página do LaLa](https://lala.vbcsoftsuite.com/pt/).

- **Ollama**: o painel mostra o estado e os modelos. Se o Ollama não responder, abre-o e carrega em
  "Tentar de novo".
- **Como responde**: antes de cada pergunta pesquisa na biblioteca (com o tipo do componente
  selecionado) e manda ao modelo local as instruções do DartRAD, o resumo do projeto, o código do
  formulário aberto e os trechos encontrados. A resposta traz código para "copiar" ou "inserir no
  código"; o LaLa **não altera o projeto sozinho** (isso é com o Claude).
- **Modelo**: `qwen3:4b` por omissão; a lista do painel vem do Ollama.
- **Biblioteca (RAG)**: os índices do LaLa (`gui\rag.py`: SQLite, palavras BM25 + vetores do
  `qwen3-embedding:0.6b`) ficam no perfil do IDE, `%LOCALAPPDATA%\DartRAD\lala`. Ativas por omissão:
  - *Flutter e Dart*, em `C:\VBC SoftSuite\LaLa\acervo`: a documentação oficial do Flutter
    (`flutter/website`, com os exemplos do cookbook), a do Dart (`dart-lang/site-www`), os exemplos
    oficiais (`flutter/samples`) e os READMEs dos pacotes oficiais (`flutter/packages`);
  - *DartRAD IDE*: o manual, a referência dos componentes e o runtime comentado.
  **Atualizar os índices…** reindexa só o que mudou, com o progresso nas Mensagens.
  A pesquisa por palavras funciona logo; os vetores (pesquisa por significado) demoram, sobretudo
  se a placa estiver ocupada com outro modelo.
- O Claude também ganha a ferramenta `pesquisar_biblioteca`, para confirmar uma API antes de a usar.

### Claude

O Claude vê o projeto aberto e pode desenhar formulários, escrever procedimentos de evento,
corrigir erros de compilação (corre o `flutter analyze` sozinho) e explicar código. Usa os **teus
créditos de API**.

- **Chave**: Ferramentas ▸ Assistente… ▸ Claude ▸ cola a chave de console.anthropic.com. Fica
  encriptada com a proteção de dados do Windows (só a tua conta a lê) em
  `%APPDATA%\DartRAD\assistente.json`. Se existir a variável `ANTHROPIC_API_KEY`, usa essa.
- **Modelo**: Claude Opus 5.5 por omissão (US$ 4 / 20 por milhão de tokens de entrada/saída);
  Sonnet 5.5 e Haiku 5.5 são mais baratos, Fable 5.2 é o mais capaz. O painel mostra o custo
  estimado da última resposta e da sessão. As instruções e o histórico vão em cache, o que torna as
  conversas longas bem mais baratas.
- **Esforço**: `high` por omissão (bom para desenhar e programar); `low` para perguntas simples.
- **Desfazer**: cada alteração do assistente desfaz-se com Ctrl+Z, ou de uma vez com
  "Reverter as alterações desta resposta". Nas opções podes deixá-lo só a ler e sugerir.
- **Recusas**: nos modelos que o suportam está ligado o recurso automático (`fallbacks: "default"`):
  se o modelo recusar um pedido por engano, a API tenta outro modelo na mesma chamada.
- Blocos de código na resposta têm "copiar" e "inserir no código" (no cursor do editor).

### Ligar outros agentes

**Para fora (o assistente consulta outros agentes):** Ferramentas ▸ Assistente… ▸ Agentes
externos. Dois tipos: *API do Claude* (outro Claude com outra chave, modelo ou instruções) e
*Webhook JSON* (qualquer serviço que receba `POST {"pergunta": "..."}` e responda
`{"resposta": "..."}`). O Claude passa a ter a ferramenta `consultar_agente`.

**Para dentro (outros agentes usam o DartRAD):** separador *API local*. Liga um servidor só em
`127.0.0.1`, protegido por token, com:
- **MCP** em `/mcp` (Claude Code, Claude Desktop e outros clientes MCP). Para o Claude Code:
  `claude mcp add --transport http dartrad http://127.0.0.1:47800/mcp --header "Authorization: Bearer <token>"`
  (o diálogo copia o comando com o token).
- **REST**: `GET /api`, `GET /api/estado`, `POST /api/assistente {"mensagem": "..."}`,
  `POST /api/ferramentas/<nome>`.
O agente ligado tem as mesmas ferramentas do assistente (ver o projeto, pôr componentes, escrever
eventos, verificar) e `perguntar_assistente` para falar com o Claude do IDE.

### Testar sem gastar créditos

`dart run tool/api_falsa.dart 47911` arranca uma API falsa com uma conversa fixa; depois
`$env:DARTRAD_API_URL="http://127.0.0.1:47911"; $env:ANTHROPIC_API_KEY="falsa"` e abrir o IDE.
`--ask "texto"` envia uma mensagem ao arrancar (útil com `--screenshot`).

## Seleção múltipla e alinhamento

- Shift+clique (ou Ctrl+clique) junta componentes à seleção (só do mesmo contentor, como no Delphi).
- Arrastar no fundo do formulário seleciona por retângulo. Dentro de um contentor (painel, grupo, TScrollBox…):
  Ctrl+arrastar, ou só arrastar se o contentor não se move (Align diferente de alNone, uma TTabSheet). Ctrl+A
  seleciona todos os irmãos.
- Com vários selecionados: arrastar move todos, Del apaga todos, Ctrl+C/Ctrl+V copia todos, e o
  inspetor mostra as propriedades comuns (mudar uma muda em todos).
- Barra de alinhamento (por cima do designer) e Editar ▸ Alinhar: esquerda, direita, centros, cima,
  baixo, espaçar igualmente, mesma largura/altura, centrar no contentor. O primeiro selecionado é a referência.

## Estilo visual

Projeto ▸ Opções do projeto ▸ **Material** (moderno) ou **Windows clássico** (relevos 3D como o
Delphi 7: botões, caixas afundadas, grelhas, separadores, barra de progresso aos blocos). Aplica-se
ao designer e à aplicação compilada (`Application.run(style: TRadStyle.rsClassic)`).

## Estrutura do código do IDE

- `lib/runtime/dartrad.dart`: componentes, layout Align/Anchors, `Application`, `showMessage`.
  O mesmo ficheiro desenha o designer e corre nas apps, por isso o que se vê no designer é o que se obtém na app.
- `lib/core/`: Dart puro. Metadados, modelo, gerador de código, criar/abrir/gravar, chamadas ao `flutter`.
- `lib/ide/`: estado do IDE (`StudioController`), ligação aos componentes.
- `lib/ui/`: designer, inspetor, paleta, editor de código, janela principal.
- `tool/criar_exemplo.dart`: cria o projeto de exemplo pela linha de comandos (`--galeria`, `--classico`).
- `tool/teste_execucao.dart`: testa executar → reinício a quente → parar.
- `lib/assistant/`: o assistente (Claude por HTTP, LaLa em `jarvis.dart`, ferramentas, API local).
- `tool/jarvis_biblioteca.py` e `tool/jarvis_indexar.py`: pesquisam e indexam as bibliotecas com o
  `rag.py` do LaLa (correm com o Python do ambiente do LaLa; vão dentro do executável).

Instalador: `powershell -ExecutionPolicy Bypass -File installer\compilar_setup.ps1` (precisa do Flutter e do
Inno Setup 6). Um só comando compila o IDE, prepara as bibliotecas do LaLa, corre o `ISCC` e confere o
resultado. Sai `installer\Output\DartRAD_IDE_<versão>_setup.exe`: instala por utilizador, sem pedir
administrador, em `C:\VBC SoftSuite\DartRAD IDE` (uma atualização fica na pasta onde o IDE já estava), com
atalho opcional e associação dos `.radproj`.

O setup traz o IDE e, se for escolhido, o LaLa. As ferramentas descarregam-se durante a instalação, só as que
faltam, e conferem-se por SHA-256 (o instalador da Microsoft, pela assinatura):
- **Flutter SDK** (por omissão): em `<app>\flutter`. O IDE usa primeiro o Flutter escolhido nas Opções, depois
  este, o que o setup encontrou no computador e o do PATH.
- **Git portátil** (por omissão): em `<app>\git`. O Flutter precisa dele.
- **Ferramentas C++ do Visual Studio**: para compilar apps Windows. O instalador é o da Microsoft e pede
  administrador.
- **LaLa**: em `C:\VBC SoftSuite\LaLa`, ao lado do IDE, com as bibliotecas e os índices já feitos, sem modelos
  nem dados pessoais, e com o Python, o uv e o Ollama, se faltarem. No fim, o "Configurar o LaLa" cria o
  ambiente Python e descarrega os modelos, perguntando antes.

No fim, avisa se faltar o Flutter, o Git ou as ferramentas de C++. O pacote do LaLa que vai no setup muda-se com
`-Definir LaLaSrc=<pasta>`; as outras definições só valem num setup de teste (`-Teste`). O setup que se publica
faz-se com `installer\compilar_pasta_neutra.ps1`, que copia o commit para uma pasta neutra, compila lá e recusa um
build com caminhos de desenvolvimento.

**Desinstalar e a pasta do LaLa:** até à 1.3.0, inclusive, desinstalar apaga a pasta inteira do LaLa
(`C:\VBC SoftSuite\LaLa`), mesmo com ficheiros da pessoa; copia-a antes. A versão da
Microsoft Store não faz isto. A 1.4 tira só os ficheiros que
instala. Num LaLa que não seja nosso, o setup não altera nem apaga ficheiros: só limita o acesso à pasta à conta de
quem instala, ao SYSTEM e aos Administradores, mesmo que não escolhas o LaLa. Outras contas deste Windows podem deixar de
o conseguir abrir. O setup só te avisa antes se escolheres o componente LaLa; sem ele, ou numa instalação silenciosa, não
aparece aviso. As bibliotecas que o DartRAD IDE instala (`acervo\dartrad` e
`acervo\flutter-dart`) são substituídas e removidas por inteiro, ao atualizar e ao desinstalar. Não guardes ficheiros teus
lá dentro: põe-nos noutra pasta, ao lado. Limite: se uma versão da 1.0.2 à 1.3.0 instalou o LaLa por cima de um que
já lá estava, a 1.4 não os distingue e tira os nossos ficheiros pelo nome; os outros ficam.
Nesse caso, copia a pasta antes de atualizar ou de desinstalar.

Ao mudar de versão, atualizar `pubspec.yaml`, `kIdeVersion` (`lib/ui/dialogs.dart`) e `AppVersion` no `.iss`.

Testes: `flutter test` (núcleo, layout, designer: colocar, arrastar, duplo clique, undo, seleção múltipla, alinhamento, PageControl, estilo clássico, assistente com API falsa, LaLa com um Ollama falso e, se o LaLa
estiver instalado, a pesquisa verdadeira no `rag.py`).

## Tema e disposição

Ver ▸ Tema ▸ Claro, Escuro ou **Seguir o Windows** (o botão lua/sol no canto superior direito
alterna entre claro e escuro). O tema, os tamanhos dos painéis e se o assistente está à vista ficam
guardados em `%APPDATA%\DartRAD\settings.json`. `--theme dark|light|system` muda só nessa sessão.

## Inspetor de objetos pelo teclado

Como no Delphi: **F11** leva o foco ao inspetor. **↑ ↓** mudam de propriedade (também a meio de
uma edição, gravando), PgUp/PgDn/Home/End saltam, **→ ←** abrem e fecham grupos (Font, Anchors).
**Enter** alterna True/False, percorre os valores de Align/Style/..., abre o editor de listas ou de
cores e, nos eventos, cria o procedimento. **Começar a escrever** substitui o valor; **Esc** repõe-o.
A linha ativa fica lembrada ao mudar de componente e o rodapé explica-a: tipo, valor predefinido e
para que serve.

## Testar a app com um guião (`--dartrad-drive`)

Uma app feita no DartRAD, compilada em depuração (o .exe que o F9 deixa em
`build\windows\x64\runner\Debug\`) ou em profile, aceita `--dartrad-drive guiao.json`: um guião JSON que
clica nos componentes pelo nome com toques verdadeiros, escreve nas caixas de texto, espera, verifica
propriedades (`expect`), escolhe itens de menus, listas e seletores (`menu`, `select`), responde às caixas
do runtime (`dialog`) e tira capturas. Escreve uma linha por
passo na saída e em `guiao.log`, e fecha a app com o código 0 (passou), 1 (um passo falhou, com captura) ou
2 (guião inválido). A build de release não leva este código. Passos, nomes e limites:
`Docs/ajuda/12-executar-e-compilar.md`.

## Limitações da 1.1

O que a 1.1 ainda não faz, ou faz com um desvio que vale a pena saber. A mesma lista está na Ajuda do IDE
(Ajuda ▸ Limitações da 1.1), em `Docs/ajuda/limitacoes.md`.

- **Depuração**: nesta versão só no Windows (o Android e a Web correm com o F9, sem depurador); sem pontos
  de paragem com condição, sem avaliar expressões e sem ver o valor ao passar o rato.
- **Componentes com plugins no Windows** (TOpenDialog, TAudioPlayer, TAudioRecorder, TMapView): só compilam
  com o Modo de programador do Windows ligado, que vem desligado. O IDE avisa e abre as definições, mas não o
  liga sozinho. Ver "Executar, compilar e publicar".
- O **Code Insight** conhece os componentes e as rotinas do DartRAD, não toda a biblioteca do Flutter.
- O **assistente** (LaLa ou Claude) só vê o projeto aberto: não lê outros ficheiros do disco nem a internet.
- **Não visto num telemóvel**: a 1.0 foi verificada no Windows. O F9 corre nos dispositivos que o Flutter vê
  e o menu Executar compila APK e Web, mas nenhuma app foi vista a correr num telemóvel verdadeiro.
- **Moldura dos campos**: o TEdit com FlutterMetrics tem o sublinhado do TextField do Flutter; a moldura à
  volta dos campos (`OutlineInputBorder`) ainda não se escolhe.
- **Campos de texto ainda sem as medidas do Material 3**: o TEdit e o TMemo ainda não têm a margem
  interior, a moldura e a letra de 14 do Material 3; o avatar com ícone do TListTile também ainda não.
  Um ecrã convertido com estes campos pode ficar com tamanhos um pouco diferentes do original.
- **Botão de menu na barra sem gaveta, nas molduras da app**: a gaveta do Scaffold (`Drawer`,
  `NavigationDrawer`) converte-se num TDrawer, que o botão de menu da barra abre. Numa moldura da app com
  gaveta (um widget da app que embrulha o Scaffold, como um AdminScaffold) o importador põe o botão de menu
  na barra, mas a gaveta não se converte: o botão não abre nada (o relatório da conversão avisa).
- **Cor do ícone no TListTile**: o ícone da linha tem a cor do tema; ainda não se muda no componente.
- **Cartões numa coluna centrada**: cartões dentro de uma coluna centrada ficam 8 px mais estreitos do que
  no original (por ex. 360 em vez de 368).
- **Exceções de fidelidade**: alguns ecrãs convertidos pelo importador não ficam iguais ao original (por ex.
  listas com builders, slivers e animações, que ficam em TWidgetHost: funcionam, mas não se editam no
  designer). O relatório da conversão lista, em cada ecrã, o que ficou a rever.
  Fidelidade medida em 173 de 219 ecrãs de projetos de terceiros do banco de testes (passam 152 dos 173); nos
  outros não foi medida.
- **`--dartrad-drive`**: só no Windows (e Linux e macOS) e só fora de release; não clica nas caixas do sistema
  (TOpenDialog) nem nos menus nativos, e as capturas não apanham a moldura da janela.
- **Seleção por retângulo dentro de um contentor**: é com Ctrl+arrastar. Sem Ctrl, arrastar um contentor solto
  move-o (num contentor que não se move, como um painel alClient, basta arrastar).
- **TPopupMenu**: as caixas de texto (TEdit, TMemo) ficam com o menu do sistema (copiar, colar); os subitens
  abrem no mesmo sítio do menu, não ao lado; o TForm não tem `PopupMenu` (põe-se num painel alClient).
- **Título da janela** de uma app Windows: só muda enquanto ela corre se o formulário tiver um **TWindowTitle**;
  no macOS e no Linux o componente não faz nada, e num projeto adotado com um runner próprio pode não
  encontrar a janela.
- **TColorDialog**: sem deslizante de transparência (aceita `#AARRGGBB` escrito) e sem cores personalizadas
  guardadas.
- **TSegmentedButton**: sem FlutterMetrics, os textos que não cabem passam para duas linhas e a terceira já
  corta com reticências (com FlutterMetrics transbordam, como no Flutter).
- **Ficheiros do projeto**: o editor realça só o Dart; "Procurar no projeto" não substitui; eliminar um
  ficheiro Dart não corrige os `import` dos outros, e mudar-lhe o nome só os corrige com o Code Insight ligado.
- **TSwitch com texto** (1.0.0; corrigido na 1.0.1): só o interruptor liga e desliga, e tocar no texto do
  Caption não faz nada. Por isso, o `click` do `--dartrad-drive`, que toca no centro do componente, também não
  o liga. Na 1.0.0, põe o TSwitch sem Caption e uma TLabel ao lado.
- **Tema no OnCreate** (1.0.0; corrigido na 1.0.1): `Application.themeMode` (ou `Application.locale`) mudado no
  OnCreate de um formulário (o principal incluído) só se vê depois da mudança seguinte; no principal, a app
  abre com o tema do sistema.
  Na 1.0.0, põe o tema do arranque em Projeto ▸ Opções do projeto ou numa rotina de arranque (Startup). Na
  1.0.1, a mudança vale logo a seguir ao primeiro desenho.
- **SnackBar**: a mensagem do `showSnackBar` continua por cima quando se abre ou se fecha um formulário, até
  acabarem os segundos dela (4 por omissão). É assim no Flutter: as mensagens ficam na app, não no ecrã.
- **Imagens da internet no designer**: o designer não vai buscar imagens `http…` (TImage, avatar do
  TListTile, carrossel, miniaturas): no lugar delas fica um espaço reservado com o endereço. Aparecem ao
  executar. Assim, abrir um projeto de outra pessoa não lhe diz que o abriste.
- Ajuda e IDE em português e em inglês; outras línguas ficam para depois.

Abrir outro formulário em código: `import 'form2.dart';` e `TForm2().show();` (ou `await TForm2().showModal()`).

## Licença

[MIT](LICENSE), Copyright (c) 2026 VBC SoftSuite. O Flutter, o Dart, os pacotes e os exemplos de terceiros têm as
suas próprias licenças: ver [NOTICE](NOTICE). Flutter e o logótipo relacionado são marcas da Google LLC;
o DartRAD IDE não é aprovado pela Google nem tem ligação a ela.
