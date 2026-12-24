# Projetos Flutter feitos fora do DartRAD

Palavras-chave: importar, converter, projeto existente, adotar, modo adotado, Flutter, widgets, StatelessWidget, StatefulWidget, migrar, TWidgetHost, relatório de importação, conversor, importar_flutter, re-importar, substituir, reimportacao, FutureBuilder, Provider, código morto, nomes dos componentes.

Há três formas de trabalhar com código Flutter que já existe, da mais leve para a mais completa.

## 1. Adotar o projeto (sem converter nada)

**Ficheiro ▸ Abrir projeto Flutter existente…** (escolhe a pasta com o `pubspec.yaml`): o DartRAD cria o seu
`.radproj` em **modo adotado** e um `Form1`. Não toca no `lib/main.dart`, no runner do Windows nem nas fontes do
`pubspec`; só gere `lib/forms/` e `lib/rad/` (e acrescenta os pacotes das unidades opcionais que usares).

- **Formulários DartRAD na tua app**:
  `Navigator.push(context, MaterialPageRoute(builder: (_) => TForm1().widget()))`. No `MaterialApp` da app
  põe `navigatorKey: radNavigatorKey` (de `rad/dartrad.dart`) para o `showMessage`, o `show()` e o `close()`
  funcionarem.
- **Testar com um guião** (`--dartrad-drive`, ver [Executar, compilar e publicar](12-executar-e-compilar.md)):
  como o `main.dart` é teu, passa-lhe os argumentos: `void main(List<String> args) { radDrive(args); runApp(…); }`.
  Sem o `RadApp` do DartRAD, as capturas só saem numa build de depuração.
- **Widgets da tua app num formulário DartRAD**: um **TWidgetHost** com `WidgetCode` (por ex.
  `HomeScreen()`) e os `Imports` de que precisa (um por linha: `package:minha_app/screens/home.dart`).
- **Componentes DartRAD dentro de um widget teu**: larga-os dentro do TWidgetHost e usa `child` (todos, em
  coluna) ou `children` (a lista) no `WidgetCode`, por ex. `MeuCartao(child: child)`. O designer mostra os
  filhos por baixo de uma faixa com o nome e o código; o teu widget à volta só se vê com a app a correr. Se
  o código não usar `child` nem `children`, os filhos não aparecem (a faixa avisa). Em código, é
  `host.buildChild(context)` e `host.buildChildren(context)`.
- **O código do host no inspetor**: num TWidgetHost posto no designer, Enter na linha `WidgetCode` abre o
  código em várias linhas, com cores, e só grava se o analisador o aceitar. Por baixo, o inspetor lista os
  argumentos do código: textos, números, `true`/`false`, enums do Flutter (`MainAxisAlignment.center`) e
  cores (`Color(0xFF…)`, `Colors.red`) mudam-se ali, e só esse pedaço do código muda (com Ctrl+Z). O resto
  (expressões, funções, nomes de variáveis) aparece só para ler. Nos hosts que o importador cria, o código
  está na unidade (`host1.builder = (context) => …` no formCreate): os literais editam-se na mesma no
  inspetor, só esse pedaço da unidade muda, e Enter abre o código no builder. Um builder atribuído em mais
  de um sítio, dentro de um `if` ou com corpo `{ … }` fica só para ler.

## 2. Importar ecrãs (converter para formulários)

**Ficheiro ▸ Importar ecrãs Flutter…** lê os ficheiros `.dart` que escolheres (com o `package:analyzer`, sem os
compilar) e cria **um formulário por ecrã público** (`StatelessWidget` ou `State<...>`). Também pela linha de
comandos:

```
dart run tool/importar_flutter.dart [--substituir] <pasta do projeto> lib/screens/home.dart lib/screens/settings.dart
```

O que é convertido:

- **Widgets → componentes**: Scaffold/AppBar (Caption, TitleBar), Column/Row/Wrap (TFlowPanel), ListView e
  SingleChildScrollView (TScrollBox), Padding/Center/SizedBox/Container/Card (painéis com Padding, cor, cantos,
  sombra), Expanded (alClient), Text (TLabel, com o estilo), botões (TButton, com ícone), IconButton, Icon,
  TextField/TextFormField (TEdit com KeyboardType, Password, ErrorText e OnSubmit; com várias linhas, um TMemo
  que cresce), Checkbox/Switch/…ListTile, Slider, Image.asset/network, ListTile, Divider, ExpansionTile
  (TExpander), SelectableText (TLabel selecionável), indicadores de progresso (sem valor: barra a correr). Os
  `SizedBox` espaçadores iguais viram `Gap`.
- **Embrulhos** atravessados e traduzidos: SafeArea, Material, Tooltip (Hint), Opacity, Visibility (visible),
  InkWell/GestureDetector (OnClick), ClipRRect (cantos), RefreshIndicator (OnRefresh). Um widget próprio da app
  com `children: [...]` vira contentor; um widget sem estado do mesmo ficheiro chamado sem argumentos é posto no
  lugar. Fornecedores de estado (Provider, Consumer…) nunca se atravessam.
- **Código**: campos e métodos do State vão para a unidade; `initState` → `formCreate`, `dispose` →
  `formClose`; o código do `build()` antes do `return` vai para `_prepareBuild()` (as variáveis locais passam a
  campos); os textos que dependem do estado vão para `_updateTexts()`, chamado ao abrir e onde havia
  `setState`; os parâmetros do widget passam a campos `late`; os controllers dos TextField passam a
  `editX.text`; `ScaffoldMessenger…showSnackBar(SnackBar(content: Text(x)))` passa a `showSnackBar(x)` e
  `Navigator.pop(context, v)` a `close(v)`. Os `validator` juntam-se num `_validate()` que preenche o
  `errorText` de cada campo.
- **Estados**: ternários, `if`/`else` nos filhos, `Widget body; if (…) body = …` e os `return` antecipados viram
  um painel de estados; o ramo à vista calcula-se uma vez (`final estadoDados = … ? 0 : … ? 1 : 2;`) e cada
  ramo tem `Visible` em código. Os FutureBuilder e os "loaders" da app (`load:` + `builder:`) viram
  `_fbLoad()` com `_fbData`, `_fbError` e `_fbLoading`; o carregamento só arranca quando o ramo dele fica à
  vista.
- **Listas e cartões**: `for (final x in itens) Cartao(x)` e `...itens.map(...)` viram um painel "Lista"
  enchido em código; os widgets privados do ficheiro e os métodos que devolvem um Widget viram funções
  `_cardX(...)` que criam os componentes. As listas só se refazem quando os dados mudam.
- **Provider**: `context.watch<T>()` passa a um campo ouvido (`addListener`); as extensões do `context` da app
  (por ex. `context.contentLang`) são reescritas. O relatório diz que serviços a app tem de fornecer.
- **Tipos**: os itens das listas, os dados dos loaders e as variáveis do `build` ficam com o tipo do original
  (também os que vêm de classes do pacote, como `c.sections` → `List<LeaderSection>`), e esses tipos são
  importados. Uma variável que pode ser `null` fica `dynamic` (num campo, o `if (x == null)` já não a
  promove).
- **Nomes**: os componentes chamam-se pelo que mostram: o texto (`BtnGuardar`), a chave da tradução
  (`l10n.studiesTitle` → `LabelStudiesTitle`), o controller (`EditEmail`), o ícone (`IconLockOutline`); as
  listas pelos dados (`ListaSections`), os cartões pelo widget (`CartaoSeriesHeader`), a página pelo papel
  (`ScrollPagina`). Só levam número quando há dois iguais, por isso acrescentar um componente não muda o nome
  dos outros.
- **O que não converte** (LayoutBuilder, slivers, widgets com estado próprio) fica num **TWidgetHost** com o
  código original. Das declarações privadas do ficheiro só passam para a unidade as que o formulário usa; o
  relatório lista o que ficou de fora (continua no ficheiro original).

No fim fica o **relatório** `importacao_AAAAMMDD_HHMM.md` na pasta do projeto, com a percentagem convertida e a
lista do que rever. Ficheiros de fora de `lib/` são copiados para `lib/importado/`; um ficheiro de um pacote de
que o projeto depende (por ex. a app original por `path:`) é importado como `package:`, sem cópias.

### Importar outra vez o mesmo ecrã

Se o ecrã já tinha sido importado (a unidade diz "convertido de *Classe*"), o DartRAD pergunta:

- **Manter e comparar** (o padrão na linha de comandos): o formulário fica como está, com o código que lhe
  escreveste; a versão nova vai para `reimportacao/` (`.dart.txt` e `.rform`) e o relatório diz que
  componentes são novos, quais saíram, quais mudaram de nome e se a unidade mudou.
- **Substituir** (`--substituir`): o formulário passa a ser o novo; o anterior fica em `importacao_anterior/`.
  Os componentes que já existiam ficam com o nome que tinham.

## 3. Depois de importar

1. Abre o relatório e revê os pontos marcados.
2. Executa (F9) e compara com a app original, ecrã a ecrã.
3. Substitui aos poucos os TWidgetHost por componentes, quando valer a pena.
4. Corre `flutter analyze` (Mensagens) e os testes que já tinhas.

Dica: importa primeiro numa **cópia** do projeto e compara; só depois no projeto verdadeiro.

## Mapa de rotas

Um projeto Flutter com **go_router** tem uma tabela de rotas (`GoRoute`, `ShellRoute`): que ecrã abre cada
caminho. O DartRAD não converte o router, que continua a mandar na app; guarda a tabela num **mapa de rotas**,
o `rotas.json`, ao lado do `.radproj`, com o caminho, o formulário e os parâmetros de cada rota. O importador
escreve-o a partir das GoRoute; também se pode escrever à mão.

- Um `rotas.json` que já existe **não se pisa**: ao importar outra vez, o mapa novo fica em
  `reimportacao/rotas.json`, para comparar.
- No **modo adotado** o `lib/main.dart` não é tocado, por isso o mapa não fica ligado ao main (não se gera o
  `lib/rad/rotas.g.dart`); a janela mostra-o na mesma.

**Projeto ▸ Mapa de rotas…** mostra-o: cada caminho (`/livros/:id`), o formulário que abre, os parâmetros e o
nome. Um clique numa rota abre o formulário dela no designer. Os problemas do mapa (um formulário que já não
existe, um caminho repetido) aparecem por cima da lista. Na app, o mapa fica no `Application.routes` (ver a
referência do Application).

## Limites

- Ecrãs muito dinâmicos (listas construídas com builders, animações, slivers) ficam em TWidgetHost: funcionam,
  mas não se editam no designer.
- Gestão de estado (Provider, Riverpod, Bloc) mantém-se no teu código; o formulário chama-a nos eventos.
