# Novidades

Palavras-chave: novidades, versões, changelog, o que mudou, histórico, release notes.

## 1.4.1 (dezembro de 2026)

- **Margem de cima do TItemList:** se definires o `PaddingTop` num TItemList, a lista passa a mostrar esse espaço acima do primeiro item, mesmo com as Medidas fiéis ao Flutter desligadas.
- **Componentes da paleta com a altura do Flutter:** num projeto novo, o TEdit, o TComboBox, o TCheckBox, o TRadioButton, o TSwitch, o TTrackBar e o TNavigationBar largados da paleta ficam com a altura do Flutter. Vale nos projetos com o estilo Material e as **Medidas fiéis ao Flutter**; os projetos novos já trazem os dois. Um componente com a altura gravada fica como estava.
- **Barra de título com a altura do Flutter:** com o estilo Material, as Medidas fiéis ao Flutter ligadas e sem `TitleBarHeight`, a barra compacta do Material passa de 44 para 56 px. Sem a opção, continua com 44.
- **Converter projetos Flutter: temas da app mantêm-se:** quando o ecrã inicial passa a componentes, o tema da app (claro e escuro), o título e as ações da MaterialApp ficam como estavam.
- **Converter projetos Flutter: ecrãs com Redux:** os ecrãs com StoreConnector, incluindo os que criam o modelo com `fromStore`, passam a componentes nos casos simples, e o StoreProvider que lhes falta é indicado por projeto.
- **Converter projetos Flutter: espaços editáveis:** os espaços fixos entre peças de uma Row, de uma Column e de um LayoutBuilder passam a componentes que podes mudar no designer; o Align do corpo e as larguras fracionárias mantêm-se.
- **Converter projetos Flutter: ícone que muda nas listas:** o ícone que depende de uma condição numa lista passa a componente editável, sem perder o toque nem o tema.
- **Converter projetos Flutter: correção:** um método da app chamado `SizedBox` já não é confundido com o widget.
- **Flutter doctor em resumo:** Ferramentas ▸ Flutter doctor mostra um resumo traduzido do que está bem e do que falta, e a saída completa continua lá. Só diz que está tudo bem quando o doctor termina sem problemas.
- **Muitos formulários abertos:** com muitos separadores, a faixa desliza com a roda do rato e mantém à vista o separador ativo.
- **Janela estreita no modo moderno:** com pouco espaço ao meio, a barra de vistas mostra só os ícones e a dica encurta em vez de sair da janela.
- **Diálogos automáticos à medida:** o diálogo que o IDE cria para editar um registo já conta com a altura real dos campos e com a ajuda de cada um.
- **Procurar atualizações sem erro:** Ajuda ▸ Procurar atualizações diz que tens a versão mais recente quando o site ainda não tem uma nova, em vez de mostrar um erro.
- **LaLa mais simples de configurar:** ao configurar o LaLa para o DartRAD IDE, já não se instala a biblioteca de geometria 3D (manifold3d), que o IDE não usa.

## 1.4.0 (dezembro de 2026)

- **LaLa direto ao Ollama:** o painel do assistente e o Novo formulário a partir de descrição falam diretamente com o Ollama deste PC (`127.0.0.1:11434`), sem a ponte do LaLa nem o botão «Ligar o LaLa». O painel mostra o estado e os modelos do Ollama.
- **LaLa completo à parte:** o LaLa do IDE fica com a conversa no painel, as bibliotecas e os formulários, e o setup já não instala a janela nem a ponte do LaLa. Uma atualização não apaga as que já tenhas. O LaLa completo, com voz, instala-se à parte: vê a [página do LaLa](https://lala.vbcsoftsuite.com/pt/), também em Ferramentas ▸ Assistente… ▸ LaLa. Um endereço da ponte que tenhas guardado deixa de contar.
- **Pedir um formulário ao LaLa no painel:** aparece «Criar formulário a partir desta descrição», que abre o Novo formulário a partir de descrição com o texto já escrito. As sugestões do painel com o LaLa já não pedem formulários.
- **TSegmentedButton com o estilo do iOS:** `Style` = `ssCupertino` (o controlo segmentado do iOS) ou `ssCupertinoSliding` (com o seletor deslizante).
- **TScrollHeader com fundo flexível:** uma imagem (`BackgroundPicture`) ou uma ou duas cores (`FlexibleColor`, `FlexibleColor2`), e o `CollapseMode` diz como o fundo se move ao recolher.
- **Converter projetos Flutter: mais ecrãs abrem:** tabelas, árvores e grelhas que enchem a página, páginas que escolhem entre vários ecrãs e abas sem páginas próprias já abrem depois de convertidas.
- **Converter projetos Flutter: parte de baixo da barra de título:** o que a app tem por baixo do título, além das abas, já passa para o formulário quando tem uma altura fixa. Antes perdia-se sem aviso.
- **Converter projetos Flutter: cores que mudam:** a cor de um texto ou de um ícone que depende de uma condição (por exemplo, o separador escolhido) continua a mudar na app convertida.
- **Converter projetos Flutter: interruptores e caixas:** o designer mostra-os ligados ou desligados como a app arranca, e um interruptor simples do iOS passa a TSwitch com o estilo do iOS.
- **Converter projetos Flutter: cabeçalhos que recolhem:** o fundo com uma imagem que o cobre ou com uma cor lisa passa ao TScrollHeader, com a forma como se move ao recolher.
- **Converter projetos Flutter: mais ecrãs com estado em componentes:** os ecrãs com BlocBuilder, Consumer, Selector ou StoreConnector que calculam valores depois de um «if … return» também passam a componentes, nos casos simples.
- **Converter projetos Flutter: listas que carregam dados:** quando cada linha de uma lista carrega os seus dados, cada uma mostra os dela.
- **Converter projetos Flutter: BlocConsumer:** os ecrãs com BlocConsumer passam a componentes, nos casos simples, e a ação que corre quando o estado muda vai também. Se essa ação abre páginas, caixas de diálogo ou avisos, essa parte do ecrã mantém o código original.
- **Converter projetos Flutter: chip sozinho numa página:** fica em cima, com o tamanho dele, como no Flutter.
- **Converter projetos Flutter: correção:** o código de um interruptor ou de uma caixa que guarda o valor no `.value` de um campo já compila.
- **Copiar sem nomes:** ao copiar as Mensagens, o texto sai sem o nome da conta nem caminhos completos. Vem ligado e desliga-se no botão do painel.
- **Mais mensagens em inglês:** com o IDE em inglês, também os erros dos projetos, do Git, do depurador, das atualizações, das rotas e do ícone da app aparecem em inglês.
- **Caixa «Falta o Flutter SDK»:** a ligação para a página de instalação abre-se com um clique e o botão **Escolher o flutter.bat…** grava o caminho do Flutter que já tens.
- **Web com o Chrome ou o Edge:** a FAQ e o Começar dizem que, para a Web, basta o Chrome ou, se o Chrome não estiver instalado, o Edge.
- **Ferramentas de C++:** o setup já não fica à espera do instalador da Microsoft: lança-o na janela dele (onde aceitas os termos da Microsoft) e termina. Para ver se já estão instaladas, corre Ferramentas ▸ Flutter doctor.
- **Desinstalar e a pasta do LaLa:** desinstalar o DartRAD IDE deixa de apagar a pasta do LaLa que não foi instalada por ele. Até à 1.3.0, inclusive, apagava sempre a pasta inteira: se ainda tens uma dessas versões, copia a pasta antes de desinstalar. As bibliotecas que o DartRAD IDE instala (`acervo\dartrad` e `acervo\flutter-dart`) são substituídas e removidas por inteiro, ao atualizar e ao desinstalar: não guardes ficheiros teus lá dentro. Os pormenores estão nas Perguntas frequentes.
- **Cópia antiga da versão 0.4:** o setup já não a desinstala; diz no fim em que pasta ficou, para a apagares à mão.

## 1.3.0 (dezembro de 2026)

- **12 componentes novos na paleta:** **TPaintBox** (área de desenho livre com `OnPaint`), **TRating** (classificação por estrelas), **TCheckGroup** (grupo de caixas de seleção), **TStepper** (assistente por passos), **TSplitter** (divisor ajustável entre painéis), **TToolBar** (barra de ferramentas com deslocamento), **TStatusBar** (barra de estado com texto ou painéis), **TActionList** (lista de ações e atalhos do formulário), **TMaskEdit** (campo de texto com máscara de entrada), **TCalendar** (calendário mensal), **THeaderControl** (cabeçalho com secções redimensionáveis) e **TPageScroller** (faixa de controlos com setas de deslocamento).
- **TNavigationRail:** faixa lateral de navegação com ícones, rótulos e indicador de seleção (destinos com `TNavItem`).
- **TListSection e TListTile com o visual do iOS:** com `Style` = `lsCupertino`, a secção e as linhas ficam com o aspeto de uma lista do iOS (as linhas com caixa, interruptor ou rádio mantêm o do Material).
- **Medidas fiéis ao Flutter (Material 3 e iOS):** em Projeto ▸ **Opções do projeto**, a caixa **Medidas fiéis ao Flutter (Material 3 e iOS)** faz as dimensões automáticas seguirem o Flutter: no Material, as abas, as listas pendentes, os botões flutuantes, as barras e círculos de progresso e os separadores; no iOS, o estilo de texto das páginas. Os projetos novos e os convertidos começam com a caixa marcada. Os projetos anteriores mantêm o aspeto original até ativar a opção. As dimensões explícitas mantêm-se.
- **Ollama local (fornecedor «Outro»):** o IDE avisa, antes de gerar, quando o pedido mais a resposta não cabem no contexto do servidor (a dica é aumentar o `num_ctx`).
- **Pedidos de formulário mais curtos:** o catálogo de componentes enviado ao modelo local é mais pequeno, sem perder informação.
- **O assistente pede o «sim» antes de escrever código**, com qualquer fornecedor, e mostra o código todo.
- **TSwitch com o estilo do iOS** (`Style` = `swCupertino`) e **barra de navegação do iOS com título grande** (`IosLargeTitle`, 96 px).
- **O TButton nos estilos iOS** parte o texto em várias linhas, com as Medidas fiéis ao Flutter ligadas.
- **Bibliotecas do LaLa no perfil do IDE:** as duas bibliotecas (DartRAD e Flutter/Dart) ficam em `%LOCALAPPDATA%\DartRAD\lala`, separadas do `~\.openjarvis` do LaLa completo. O setup regista-as e deixa um registo em `%LOCALAPPDATA%\DartRAD\setup-biblioteca.log`.
- **Converter projetos Flutter: mais fiel e com mais componentes nativos:** texto com altura de linha, botões flutuantes, indicador de progresso circular, SwitchListTile, menus pop-up, gaveta de navegação, NavigationRail, separador inicial das abas, SegmentedButton centrado, botões do rodapé, listas, secções de formulário, botões e fundo das páginas do iOS; os projetos convertidos já levam a opção «Medidas fiéis ao Flutter». Um formulário com um único contentor de topo sem Align enche o ecrã.

## 1.2.3 (dezembro de 2026)

- **Pasta de instalação:** as instalações novas vão para `C:\VBC SoftSuite\DartRAD IDE`. Quem já tem o IDE continua na pasta de sempre (`C:\VBC SoftSuite\DartRAD Studio`), com o Flutter, o Git e o LaLa que lá estão.
- **Licença do setup:** o titular aparece como VBC SoftSuite (revisão editorial, sem mudar direitos nem obrigações).
- **Imagem do setup:** a imagem lateral do assistente de instalação diz «DartRAD IDE».
- **Ligar o LaLa:** o botão do painel do assistente abre a ponte do LaLa também quando a pasta tem espaços no nome (como `C:\VBC SoftSuite\LaLa`).
- **LaLa com raciocínio:** quando o modelo escreve o raciocínio antes da resposta, o IDE fica só com a resposta e usa o último formulário completo que ela trouxer.
- **Erros do assistente:** a linha «Erro: …» do assistente já não mostra a chave da API (fica mascarada).
- **Primeiro uso em inglês:** o projeto de exemplo, a galeria, os modelos de Ficheiro ▸ Novo e as mensagens do IDE sobre o LaLa e os fornecedores aparecem na língua do IDE.
- **Desinstalar:** o atalho do LaLa no ambiente de trabalho sai junto com o LaLa, quando aponta para a pasta dele.

## 1.2.2 (dezembro de 2026)

- **Executar na Web:** o IDE pergunta ao Flutter que navegadores pode usar: o Chrome, ou o Microsoft Edge quando não há Chrome. Sem nenhum pronto (por exemplo, o Edge nunca aberto), o IDE serve a app e abre o endereço no navegador que houver.
- **Quando a app termina com erro**, as Mensagens dizem o motivo, em vez de só o código de saída.

## 1.2.1 (dezembro de 2026)

- **LaLa com o Ollama local:** o pedido de formulário desliga o "pensamento" dos modelos que o têm, por isso a resposta chega mais depressa e sem texto de raciocínio pelo meio. Se o servidor Ollama não aceitar essa opção, o LaLa repete o pedido sem ela.

Em Ferramentas ▸ **Preparar o ambiente…**, o DartRAD IDE mostra o que o computador já tem para compilar apps (Flutter, Git, Visual Studio com C++, Android SDK, JDK e navegador) e o que falta, em português ou inglês. Só consulta o sistema: não instala nem altera nada.

Ao arrancar (e ao voltar à janela), o DartRAD IDE avisa numa linha, por baixo do menu, quando faltam ou estão incompletas as ferramentas de C++ do Visual Studio, com a ligação a Ferramentas ▸ **Preparar o ambiente…**, e diz uma vez quando ficam prontas. Só consulta o computador: não instala nada.

## 1.2.0 (dezembro de 2026)

- **Projeto ▸ Adicionar ficheiro à app**: copia um ficheiro (áudio, dados ou documento) para a pasta do projeto e
  junta-o à lista da app; o IDE mostra o nome final antes de copiar e nunca escreve por cima de outro ficheiro. Ao
  gravar, a lista vai para uma secção própria do `pubspec.yaml`, sem tocar nas imagens nem no que escreveste à mão.
  Na app, `TAssets.text(...)` e `TAssets.bytes(...)` leem esses ficheiros.
- **TChart: dicas à medida** (`TooltipFormat`): escreve o texto da dica com `{serie}`, `{x}`, `{valor}` e, nas barras
  empilhadas, `{total}`. O inspetor assinala um marcador que não existe.
- **TChart: moeda e números da região**: a dica pode mostrar o valor como moeda, com o formato da língua da app.
- **TChart: largura fixa do eixo Y** (`YAxisWidth`): vários gráficos lado a lado ficam com as grelhas alinhadas.
- **Distintivo nos ícones**: o `TIcon` e o `TIconButton` ganham um distintivo (`Badge`) com um número ou um ponto,
  como no Material 3; acima de 999 aparece `999+`.
- **TDrawer do lado do fim**: a gaveta pode abrir à direita, e um formulário pode ter as duas.
- **TScrollHeader: título no espaço flexível**: o `Caption` encolhe com o cabeçalho ao deslizar, como no
  `FlexibleSpaceBar`.
- **TFlowPanel: espaço nas pontas** (`fjSpaceAround` e `fjSpaceEvenly`).
- **Cores do tema**: todos os papéis do esquema de cores do Material 3 estão disponíveis, e uma cor do tema pode ter
  transparência.
- **Importador: mais gráficos e ícones convertidos**: as dicas, a moeda e a largura do eixo Y dos gráficos do
  `fl_chart` passam ao `TChart` (o CountAndTicket converte-se), e o `Badge` à volta de um ícone, num botão de ícone
  ou num destino da barra de navegação passa ao distintivo do componente.
- **Importador: barras e gavetas**: o `endDrawer`, o título do `FlexibleSpaceBar`, a `SliverAppBar` com ações, o
  botão da gaveta dentro de um `Builder` e a `BottomAppBar` com o recorte do botão flutuante abrem-se com os
  componentes do DartRAD IDE.
- **Importador: abas sem nomes inventados**: as abas de um `DefaultTabController` levam o ícone e o texto do
  original e já não aparecem como «Aba 1», «Aba 2».
- **Importador: código do Dart 3.10**: os atalhos do ponto (`.center`, `.all(8)`, `.only(...)`) leem-se como a forma
  por extenso.
- **Importador: mais fiel ao desenho**: a margem e o tamanho de um `Container`, o `spaceAround` e o `spaceEvenly`
  das linhas e colunas, as cores fixas (`Colors.transparent`, as do Cupertino e as constantes de cor da app), o tema
  com cor semente e o tema da `CupertinoApp` passam ao formulário. Um estilo de texto que só se sabe ao correr e o
  ícone de um botão que muda com o estado vão para o código do formulário.
- **Importador: o estado de um filho fica**: quando o ecrã pai lhe passa argumentos novos, o filho atualiza-se sem
  perder o que tinha.
- **Importador: código copiado mais seguro**: o texto do original que vai para o código gerado passa por uma
  verificação; um trecho que não se pode copiar com segurança fica de fora, com uma nota.
- **Exemplos oficiais do Flutter**: a fidelidade dos ecrãs importados do exemplo `material_ui` passou de 75 % para
  81,5 % (339 de 416 ecrãs medidos).
- **LaLa**: no novo formulário a partir de descrição, um nome de componente reservado ou repetido é corrigido antes de
  criar o formulário; o guião da biblioteca do LaLa corre numa pasta temporária própria.

### Limites conhecidos

- No exemplo `cupertino_ui`, 22 de 100 ecrãs ficam iguais ao original, como na 1.1; a cor de fundo da página
  Cupertino ainda falha em 70 ecrãs.
- No `material_ui`, 154 ecrãs ainda não se medem, e a meta de 85 % fica para depois.
- O exemplo `vector_graphics` usa `package:http` e não se executa na medição.
- A altura do `SegmentedButton` convertido ainda não foi medida no ecrã, só no desenho.

## 1.1.0 (dezembro de 2026)

- **Projeto ▸ Tema: letra própria para os títulos e cor das barras**: o tema do projeto ganha uma família de letra só
  para os títulos (por exemplo Fraunces nos títulos e Geist no texto) e a cor da barra de topo e da barra de navegação,
  escolhida entre os papéis do esquema. Uma letra que o projeto não tenha registada fica com a do texto, com um aviso.
  Um projeto sem estes campos fica igual. Ver [Tema, línguas e arranque](09-tema-linguas-arranque.md).
- **Abas com ícone e texto**: numa aba com as duas coisas, o ícone de 24 px fica por cima do texto, como no Material 3
  (`TabIconPosition = tipTop`). As abas só com texto ou só com ícone não mudam.
- **Textos vivos**: quando um formulário muda por dentro um objeto ou uma lista que passa a outro e chama `setState`,
  o outro atualiza os textos sem ser recriado; o que se escreveu num campo fica.
- **TChart: barras empilhadas** (`Stacked`): as séries de barras empilham-se pelo sinal (as positivas para cima, as
  negativas para baixo) e a legenda mostra de que é feita cada barra.
- **TChart: lacunas** (`EmptyAsGap`): com a propriedade ligada, um campo vazio em `Values` é uma lacuna e não um zero.
  As linhas e as áreas interrompem-se aí e uma barra em falta não tem segmento nem dica. Um `0` escrito continua a ser
  um valor.
- **Importador: gráficos do fl_chart passam a TChart**: um gráfico de barras ou de linhas do `fl_chart` com os dados
  escritos no código abre-se como `TChart`, com os títulos e as dicas. Os gráficos Profit, RevenueByArea e
  YearComparison convertem-se para `TChart`.
- **Importador: ecrãs que se ajustam à janela**: um `FittedBox` na raiz do ecrã abre-se com o mesmo ajuste do
  original, e o esquema de cores que o formulário recebe dá o fundo do ecrã. A pré-visualização do esquema de cores
  do `material_3_demo` (FormSchemePreview) passa a importar-se (58 de 60).
- **Importador: a `MaterialApp` com `home: Scaffold(...)`** abre-se como formulário e o tema dela fica.
- **Exemplos oficiais do Flutter**: os testes de quatro dos sete exemplos oficiais correm com segurança, numa cópia à parte e com as
  versões e as somas SHA-256 fixas (163 verdes: cupertino_ui 132, go_router 17, two_dimensional_scrollables 12,
  google_fonts 2). Nenhum outro projeto entra nessa lista.
- **Página de licenças**: `showLicenses()` abre a página de licenças do Flutter com o nome da app, e a licença do
  runtime do DartRAD aparece lá uma só vez. Serve para o «Sobre» da tua app.
- **Cópia de segurança do Android desligada nos projetos novos**: ao criar um projeto, o IDE escreve
  `android:allowBackup="false"` no `AndroidManifest.xml`. Um projeto que já existe não muda, e um valor que tenhas
  escrito nunca se toca. Ver [Executar e compilar](12-executar-e-compilar.md#android).
- **LaLa com o qwen3:4b por omissão**: num IDE novo, ou num em que nunca escolheste o modelo, a LaLa usa o `qwen3:4b`.
  Um modelo que tenhas escolhido fica. O IDE não descarrega modelos; se o modelo não estiver instalado, diz-to numa
  frase e sugere instalá-lo ou escolher outro nas Opções.
- **Novo formulário a partir de descrição: eventos só em esqueleto**: o modelo diz que eventos o formulário precisa
  (o `OnClick` de um botão, por exemplo) e o IDE cria os procedimentos vazios; o corpo escreves tu.
- **Aviso de Flutter em falta**: ao abrir, se o IDE não encontrar o Flutter, mostra uma caixa com
  **Abrir flutter.dev** e **Escolher flutter.bat…**. Sem o Flutter, os projetos abrem-se e editam-se. Ver
  [Executar e compilar](12-executar-e-compilar.md).
- **O caminho do flutter.bat é verificado**: o IDE só grava um `flutter.bat` com letra de unidade, que
  exista; um caminho relativo, de rede (`\\servidor\…`) ou de outro ficheiro é recusado com um aviso nas Mensagens.
- **Corrigido: a Estrutura mostrava cada componente duas vezes, lado a lado.**

### Limites conhecidos

- A fidelidade dos ecrãs importados do exemplo `material_ui_example` ainda não está medida (a cobertura do
  importador passou de 42,2 % a 50,0 % nesse exemplo).
- Dois ecrãs dos exemplos ainda não passam no importador: `FormSegmentedButtons` e `FormButtonAnchorExample` (a
  altura das linhas e o fundo).
- O `CountAndTicket` importa-se como widget da app (host), não como componentes do DartRAD; o mesmo para os
  gráficos `ServiceMix` e `NewVsReturning`.

## 1.0.4 (dezembro de 2026)

- **O APK release tem acesso à rede**: ao gravar, o IDE põe a permissão `INTERNET` no `AndroidManifest.xml` dos
  projetos; se a tinhas comentada, ela volta. Para a tirar, escreve
  `<uses-permission android:name="android.permission.INTERNET" tools:node="remove"/>`. Ver
  [Executar e compilar](12-executar-e-compilar.md#android).
- **As chaves do assistente são cifradas sem PowerShell**: o próprio IDE cifra e lê as chaves que guardas para o
  assistente, sem nenhum processo auxiliar.
- **Chave de reserva nas atualizações**: o IDE aceita um aviso de atualização assinado com uma segunda chave, para os
  avisos continuarem a funcionar se a primeira tiver de ser trocada.
- **Chaves dos fornecedores mais seguras**: o IDE recusa uma chave com quebras de linha e esconde-a melhor nos registos.
- **O programa já não traz os caminhos do computador de desenvolvimento**: deixou de levar as pastas de trabalho de desenvolvimento e
  o nome da conta da máquina onde foi compilado; só fica o nome de uma pasta de compilação neutra (`C:\build\dartrad`).
- **O assistente responde na língua do IDE**, o LaLa e o Claude, a não ser que lhe peças outra.
- **Tema do projeto**: em **Projeto ▸ Tema** escolhes as cores de cada papel para Claro e para Escuro, os raios dos
  cantos e a densidade, com pré-visualização. O IDE avisa quando o texto e o fundo não têm contraste suficiente. O
  designer desenha sempre em claro.
- **Listas e grelhas ligadas a campos**: com o `TItemList` e o `TItemGrid` desenhas um item, e ele repete-se por cada
  registo da tabela (em memória ou do Supabase). Escreves `{nome}` num texto e o campo entra lá.
- **Ficheiros para o Supabase**: o componente novo `TSupabaseStorage` envia ficheiros para um bucket de armazenamento
  do Supabase.
- **Um editor de Markdown**: o `TRichEdit` edita texto em Markdown, com barra de marcas e pré-visualização.
- **Um editor de blocos**: o `TBlocksEditor` edita conteúdo em blocos (parágrafo, título, citação, lista, imagem),
  cada um com um ID que não muda.
- **Linhas editáveis**: o `TEditableRows` mostra as linhas de um conjunto de dados para editar, deixa-te validar cada
  linha antes de gravar (no `OnValidateRow`) e grava só os campos que mudaram.
- **Um campo para segredos**: o `TSecretEdit` recebe um segredo só para escrever: mostra se está configurado, nunca o
  valor.
- **Tabelas do Supabase por páginas**: o `TSupabaseTable` vai buscar os registos página a página (`nextPage`,
  `prevPage`, `firstPage`), em vez da tabela inteira de uma vez.
- **Novo formulário a partir de descrição**: o pedido ao modelo diz que propriedades cada tipo de componente tem, e o
  IDE avisa de uma propriedade que o componente não tem. Se a resposta trouxer erros, o IDE pede uma correção, uma
  vez; se ainda vier errada, mostra-a como rascunho para reveres antes de criar.
- **Painel do LaLa**: o formulário aberto e o seu código só vão no pedido quando a pergunta fala dele ou há um
  componente selecionado. Uma pergunta geral recebe uma resposta geral.
- **Janela Sobre**: mostra a versão e a data das fontes das bibliotecas do LaLa que o setup instalou. Sem essas
  bibliotecas, essa linha não aparece.
- **Corrigido no importador**: quando um ecrã e um widget importado trazem duas coisas com o mesmo nome, a unidade
  gerada já não deixa de compilar. Os rótulos importados sem altura ficam com a altura do texto, e um ListTile
  importado com `dense` fica com o texto mais pequeno, como no Flutter.

## 1.0.3 (dezembro de 2026)

- **Gráficos com dicas e cores por barra**: no TChart, `ShowTooltips` mostra o rótulo e o valor ao tocar,
  `OnPointClick` diz em que série e ponto se tocou, e `PointColors` dá uma cor a cada barra ou fatia. O `OnClick` do TChart
  passa também a correr: antes estava no inspetor mas nunca era chamado.
- **Um agente externo só escreve código com o teu «sim»**: quando um agente pela API local ou pelo MCP quer mudar
  o código do projeto, o IDE mostra o código todo, com o número de linhas e quem o pediu, e só altera se carregares
  em **Alterar**.
- **A biblioteca do LaLa é tratada como dados**: os trechos da documentação que vão para o modelo vão marcados como
  texto de terceiros, sem os caracteres invisíveis que podiam esconder instruções.
- **O caminho do projeto vai sem o nome da conta**: o que o IDE manda ao Claude e aos fornecedores compatíveis (o
  resumo do projeto e as Mensagens) leva a pasta do perfil como `C:\Users\utilizador`.
- **Mais textos em inglês**: os tipos da lista do Code Insight (class, method, property…) e os avisos de
  «Novo formulário a partir de descrição» seguem a língua do IDE.
- **O LaLa não manda mexer na classe base gerada**: o assistente sabe que a `TForm1Base` (no `.g.dart`) não se edita
  e que o código vai na classe do formulário, e conhece as propriedades reais dos componentes do formulário aberto.

## 1.0.2 (dezembro de 2026)

- **Procurar atualizações ao abrir o IDE** (no máximo uma vez por dia): vem ligado e escolhe-se no primeiro uso e em Ferramentas ▸ Opções ▸
  Atualizações, onde está também o botão **Procurar agora**. Nada se descarrega nem se instala sem aceitares o
  aviso.

## 1.0.1 (dezembro de 2026)

- **Novo nome: DartRAD IDE** (antes DartRAD Studio), o IDE visual para apps Flutter. A pasta de instalação,
  os projetos, as definições e os atalhos de quem atualiza ficam onde estavam.
- **TSwitch com texto**: tocar no texto também liga e desliga o interruptor.
- **Tema no OnCreate**: `Application.themeMode` (ou `Application.locale`) mudado no OnCreate vale logo a
  seguir ao primeiro desenho.
- **Gravação segura**: o IDE grava cada ficheiro num temporário ao lado e só depois o troca pelo original;
  uma falha a meio (disco cheio, ficheiro aberto por outro programa) deixa o ficheiro como estava e diz
  porquê. Um ficheiro com uma ligação simbólica grava-se no alvo. Um ficheiro com várias **ligações
  físicas** (hard links) deixa de partilhar o conteúdo com os outros nomes depois de gravado.

- **Code Insight pelo servidor de linguagem do Dart** (Ferramentas ▸ Opções ▸ Code Insight; ver O IDE):
  - erros e avisos sublinhados no editor e a linha **Problemas** por cima das Mensagens, com a memória do
    servidor;
  - mudar o nome de um ficheiro ou de uma pasta na árvore corrige os `import` dos outros ficheiros;
  - completar com nomes de qualquer pacote (as sugestões do DartRAD vêm sempre primeiro) e o `import`
    acrescentado na zona dos import;
  - a assinatura da chamada ao escrever `(` ou `,`;
  - **Ctrl+F12** ou Ctrl+clique vai para a definição; o código do SDK e dos pacotes abre só para leitura;
  - **Shift+F12** encontra as referências;
  - o rato parado sobre um nome mostra o que ele é.

  Vem ligado, exceto com menos de 8 GB de RAM; o servidor ocupa cerca de 1 GB com um projeto aberto.

- **Camadas (TLayerPanel)**, na página Layout: os filhos uns por cima dos outros, como o Stack do Flutter,
  com as LayerLeft…LayerAlign em cada camada; a ordem vê-se e muda-se na Estrutura (ver O designer).
- **Imagem de fundo dos painéis**: BackgroundPicture e BackgroundFit no TPanel, no TFlowPanel e no
  TLayerPanel, por baixo dos filhos e dentro dos cantos.
- **Modo de programador do Windows**: um projeto com plugins (TOpenDialog, TAudioPlayer, TAudioRecorder,
  TMapView) só compila com ele ligado; o IDE avisa antes de executar, de depurar ou de compilar, e abre as
  definições (ver Executar, compilar e publicar). Também na 1.0.0+15.

## 1.0.0 (dezembro de 2026)

- **Fundo dos formulários no tema Material** (muda o aspeto dos projetos existentes): um formulário com a
  cor por omissão (`Color = clDefault`) pinta com a cor de fundo do tema, a mesma do Scaffold do Flutter, e
  não com o cinzento do Windows (`clBtnFace`); assim a barra de título e o corpo deixam de fazer uma emenda
  de cor. No tema clássico fica o cinzento de sempre. Quem quiser o cinzento num formulário põe
  `Color = clBtnFace`. Os painéis sem cor própria acompanham o formulário, como antes.
- **TWidgetHost com componentes lá dentro**: larga componentes dentro de um TWidgetHost e o teu widget
  recebe-os em `child` (em coluna) e `children` (a lista), por ex. `MeuCartao(child: child)`. Ver
  [Projetos Flutter existentes](11-projetos-flutter-existentes.md).
- **Ações na barra de título**: um TIconButton com `InTitleBar` vai para a barra de título, à direita (as
  actions da AppBar do Flutter), e o designer desenha-o lá.
- **Margin** nos contentores com caixa (TPanel, TFlowPanel, TGridPanel, TScrollBox, TExpander): espaço à volta
  da caixa, como os 4 px do Card do Flutter.
- **Ícones no TEdit**: `PrefixIcon`, `SuffixIcon` (com `OnSuffixClick` passa a botão) e `PasswordToggle`, o
  olho que mostra e esconde a palavra-passe.
- **TListTile.OnTrailingClick**: o ícone à direita passa a botão, com o seu próprio evento.
- **Peso da letra**: `Font.Weight` (100 a 900; 0 = manda o `Font.Bold`) dá os pesos intermédios do
  Material 3, como o 500 dos títulos pequenos e dos botões e o 600 do semi-negrito.
- **TListTile** (página Standard): a linha de lista do Material 3, com título, subtítulo e ícones, e as
  variantes com caixa, interruptor ou rádio (`Control`), com as alturas do `ListTile` do Flutter.
- **Medidas do Flutter**: com `FlutterMetrics`, o TButton e o TEdit ficam com as medidas do botão e do
  campo do Flutter (Material 3), com a densidade da plataforma; o TEdit ganha `LabelText`, o rótulo que
  sobe para a borda quando se escreve.
- **Testar a app com um guião**: `MinhaApp.exe --dartrad-drive guiao.json` clica nos componentes pelo
  nome, escreve, verifica valores e tira capturas, e sai com um código que diz se passou. Só fora das
  builds de release. Ver [Executar, compilar e publicar](12-executar-e-compilar.md).
- **TPageControl**: `TabsFill` reparte a largura da barra pelas abas por igual e `TabBarMaxWidth`
  limita a barra e põe-na ao centro, como a TabBar do Flutter num ecrã largo.
- **TPageControl**: `TabBarMargin` dá uma margem à esquerda e à direita da barra das abas;
  `TabBarMarginTop` e `TabBarMarginBottom` dão-na por cima e por baixo, e `TabBarHeight` muda a altura
  das abas (28 por omissão).
- **TImage**: com `HideWhenEmpty`, uma imagem sem `Picture` ou que não carregou não ocupa espaço; com
  `AutoSize`, num contentor que flui, a altura é a que as proporções da imagem pedem para a largura.
- **Colunas que fluem**: numa coluna com `AlignItems` ao centro (ou ao início, ou ao fim), um filho com
  `Align = alTop` enche a largura e os outros ficam ao centro: um campo a toda a largura com um botão
  ao meio por baixo.
- **TForm**: `LargeTitle` dá o título grande do Material 3 (`ltMedium` ou `ltLarge`): o Caption aparece
  em grande no topo do conteúdo e, ao deslizar, passa para a barra de 64 px.
- **TForm**: `TitleBarHeight` muda a altura da barra de título (44 por omissão; a AppBar do Flutter
  tem 56).
- **TFlowPanel**: com `ContentWidth`, um painel em coluna dentro de uma linha ou de uma Wrap fica com
  a largura do filho mais largo em vez do `Width` (botões de ícone e texto lado a lado).
- **Formulário como diálogo**: com `DialogAutoHeight`, o `showModal` mostra o formulário com a altura
  do conteúdo e o Caption como título, como um AlertDialog; o conteúdo desliza se não couber no ecrã.
- **TFlowPanel**: `Justify` diz onde ficam os filhos quando sobra espaço no sentido em que fluem
  (início, centro, fim, espaço entre). Uma linha com `Justify = fjEnd` encosta os botões à direita.
- **Menu no clique de um botão**: `DropDownMenu` no TButton e no TIconButton abre um TPopupMenu por
  baixo do botão; `popupAt(controlo)` faz o mesmo em código. Os itens de menu ganham `Icon`. No guião
  de automação, `click` chega aos itens de um menu aberto.
- **TPopupMenu** (menu de contexto, na propriedade `PopupMenu` dos controlos), **TColorDialog** (caixa
  de escolha de cor) e **TWindowTitle** (o título da janela do Windows acompanha o Caption e a língua;
  unidade opcional window).
- **Designer**: Ctrl+arrastar seleciona por retângulo dentro de um painel ou de outro contentor. O
  TSegmentedButton encolhe os segmentos e passa o texto para duas linhas quando não cabe.
- **Título da janela do IDE**: mostra o projeto aberto e um `*` quando há alterações por gravar.
- **Designer**: com `TitleBar = False` a barra de título do formulário aparece esbatida, com a nota
  "(sem barra de título)", porque a aplicação não a mostra.
- **Designer com dados**: o TDBListView e o TCarousel ligados a um DataSource mostram no designer os
  campos que vão mostrar (`{nome}`) e o nome do DataSource, em vez do texto genérico.
- **Paleta pesquisável**: uma caixa de pesquisa na paleta (Ctrl+Alt+P) encontra um componente pelo
  nome ou pelo que ele é, em todas as páginas; Enter põe-no no formulário.
- **Recentes**: um projeto que foi apagado ou mudado de pasta aparece esbatido, com a nota "Já não
  existe nesta pasta" e um botão para o tirar da lista.
- **Editores do IDE**: no editor de fluxogramas, ↑/↓ escolhem a ação, Alt+↑/↓ movem-na, Ctrl+D
  duplica e Del apaga (ver [Código e eventos](04-codigo-e-eventos.md)); as listas de ícones (`Icons`)
  têm um editor com um ícone por item (ver [O IDE](02-o-ide.md)); os diálogos de novo projeto e de
  publicar para Android mostram cada erro por baixo do campo a que diz respeito.
- **IDE e Ajuda em inglês**: em Ferramentas ▸ Opções ▸ Língua do IDE; o manual, a referência dos
  componentes, o rodapé do inspetor e as dicas da paleta acompanham a língua escolhida.
- **Componentes de dados** (página Data), como no Delphi: TMemTable, TDataSource, TDBText, TDBEdit,
  TDBListView e TDBNavigator; ecrãs de lista e detalhe sem código. No inspetor, as propriedades
  DataSource e DataSet escolhem outro componente do formulário.
- **REST e Supabase**: TRESTClient e TRESTRequest fazem pedidos a APIs e enchem um TMemTable; a
  TSupabaseTable lê, grava e apaga numa tabela do Supabase (unidade opcional rest, pacote http).
- **Componentes visuais novos**: TCarousel (carrossel de imagens), TChart (barras, linhas, área,
  circular, sem pacotes) e TMapView (mapa com marcadores, unidade opcional map); os três aceitam dados
  de um TDataSource. A TComboBox ganha rótulo e pesquisa, o TSegmentedButton ícones e escolha
  múltipla, e as abas do TPageControl ícone.
- **Importador**: os tipos passam a vir do analisador do Dart (os `dynamic` caem de 180 para 54 no
  banco de 17 projetos); abas que enchem a página, pílulas e chaves das listas corrigidas.
- **Lógica em fluxograma**: qualquer evento pode ser desenhado como ações (mensagens, perguntas Sim/Não,
  condições, mudar propriedades, validar campos, abrir formulários, dados, pedidos REST com OK/Erro,
  esperar, procedimentos e código Dart), com o código gerado à vista. Ver
  [Código e eventos](04-codigo-e-eventos.md).
- **Novo formulário a partir de descrição** (Ficheiro): escreves o que o ecrã deve ter e o LaLa (ou
  o Claude) desenha-o; o DartRAD valida o resultado, mostra-o antes de o criar e liga os eventos ao
  código. Ver [Assistentes](13-assistentes.md).
- **Projeto ▸ Publicar para Android…**: a compilação assinada para o Google Play num só passo. Cria a
  keystore (keytool) ou usa uma que já tenhas, grava a versão no `pubspec.yaml`, escreve o
  `android/key.properties` (e põe-no no `.gitignore`), configura a assinatura `release` no
  `build.gradle.kts` ou `build.gradle` (com cópia do original) e corre `flutter build appbundle` ou
  `flutter build apk`. Nada é enviado para a internet. Ver
  [Executar, compilar e publicar](12-executar-e-compilar.md).
- **Importar tema (design tokens)** (Ferramentas): lê os tokens do designer em JSON (W3C Design Tokens,
  Tokens Studio para Figma ou Figma Variables), resolve os aliases e os modos claro/escuro, propõe a cor
  principal, secundária, terciária, de erro e a fonte pelo nome de cada token (cada linha pode mudar-se ou
  ignorar-se; o que o tema não tem fica listado como não usado) e mostra as amostras antes de aplicar.
  As Opções do projeto ganham a cor terciária e a de erro. Ver
  [Tema, línguas e arranque](09-tema-linguas-arranque.md).
- **Novo projeto a partir de modelo** (menu Ficheiro e ecrã de boas-vindas): quatro apps pequenas e completas,
  prontas a executar e sem precisar de internet: **Lista com detalhe**, **Login e área reservada**, **Loja** (catálogo,
  produto e carrinho) e **Painel de administração** (barra de navegação, cartões, tabela, clientes e definições).
  Ver [Começar](01-comecar.md), secção "Começar a partir de um modelo".
- Os procedimentos de evento `async` escritos como `Future<void> btn1Click(TComponent sender) async` são reconhecidos
  pelo inspetor e pelo duplo clique no designer (já não se cria um segundo procedimento com o mesmo nome).

## 0.5.5 (dezembro de 2026)

- **Setup leve**: o instalador traz o DartRAD Studio e, se quiser, o LaLa com as bibliotecas; o
  Flutter SDK, o Git, as ferramentas C++ do Visual Studio e as ferramentas do LaLa (Python, uv,
  Ollama) são descarregados durante a instalação, só os que escolher e faltarem, e verificados
  por SHA-256. Antes de instalar, o setup mostra os requisitos mínimos (também em
  `REQUISITOS.txt`, na pasta do programa).
- **TFrame** (moldura, como no Delphi): um bloco de componentes com código e estado próprios,
  dentro de um formulário.
- **Importador**: os widgets privados com estado (formulários de convite, cartões de membro)
  passam a molduras; funções locais que devolvem widgets e widgets guardados em variáveis viram
  componentes; listas de slivers escolhidas por `if`s, o Provider criado pelo próprio ecrã, as abas
  (`DefaultTabController` → TPageControl) e as confirmações "tem a certeza?" (→ `confirmDlg`)
  também se convertem. Medido em 17 projetos: 1259 componentes convertidos (eram 1074).

## 0.5.4 (dezembro de 2026)

- **Importador**, afinado em 9 rondas com os 13 ecrãs reais da app da Tenda (de 1018 erros de compilação a
  zero: os 13 compilam tal como saem):
  - só passa para a unidade o código do original que o formulário usa (o resto fica no ficheiro original);
  - listas, cartões e métodos que devolvem widgets viram componentes criados em código, refeitos só quando
    os dados mudam;
  - tipos em vez de `dynamic` (também os de classes do pacote) e os imports desses tipos;
  - nomes dos componentes pelo que mostram e estáveis entre importações;
  - os estados num só sítio (`final estadoDados = …`), sem condições repetidas;
  - puxar para atualizar dos contentores da app → `OnRefresh`;
  - **importar outra vez** o mesmo ecrã: manter (a versão nova fica ao lado para comparar) ou substituir
    (a anterior fica guardada).
- Medido em 16 projetos: erros de compilação no código gerado de 314 para 40.

## 0.5.3 (dezembro de 2026)

- **Importador** com ecrãs que mudam de estado (a carregar, erro, dados):
  - ternários, `if`/`else` e `if (c) ...[ ]` nos filhos viram componentes com Visible em código;
  - `Widget body; if (…) body = …` e os `return` antecipados do `build` viram um painel de estados;
  - os FutureBuilder viram um `_fbLoad()` com `_fbLoading`, `_fbError` e `_fbData`;
  - `Image.memory` vira um TImage com `bytes`.
- **Provider**: `context.watch<T>()` fora do build passa a um campo ouvido com `addListener`; o relatório diz
  que serviços a app tem de fornecer.
- Medido em 16 projetos: a parte do ecrã que vira componentes subiu de 29% para 33% (num pacote de leitura da
  Bíblia, de 27% para 47%), com o mínimo de erros de compilação até agora.

## 0.5.2 (dezembro de 2026)

- **OnCreate** corre logo depois de o formulário entrar no ecrã (antes do primeiro desenho): já pode usar
  `Theme.of(context)`, as traduções e `context.read/watch`. Antes, os ecrãs importados que o faziam abriam com
  erro.
- **Importador**, com o teste da Tenda em 13 ecrãs reais:
  - um ficheiro de um pacote de que o projeto já depende é importado como `package:` (sem cópias com imports
    partidos);
  - qualquer `obscureText` esconde a senha;
  - os `validator` passam a um `_validate()` que preenche o `errorText` de cada campo;
  - `_controller.clear()` passa a `editX.clear()`;
  - `if (mounted) setState(...)` fica correto;
  - `onPressed: ocupado ? null : f` desativa o botão;
  - a navegação copiada fica assinalada no relatório;
  - a percentagem conta os widgets que ficam dentro dos TWidgetHost;
  - o relatório diz o que foi gravado.

## 0.5.1 (dezembro de 2026)

- **Importador muito mais fiável**: medido em 302 ecrãs de 16 projetos (os teus e os exemplos oficiais do
  Flutter), os erros de compilação no código gerado caíram de 852 para 318 (de 507 para 30 sem o exemplo
  `material_3_demo`, que usa uma funcionalidade experimental do Dart). Campos `final` passam a `late`, os widgets
  privados do ficheiro vêm sempre, `setState` dentro de setas, `vsync: this`, nomes que chocam com o TForm
  (`color` → `colorValue`).
- **TForm.vsync** para animações feitas em código; o runtime compila também em projetos com Dart < 3.7.
- TImage.ErrorText com o tamanho de letra do componente; TCheckBox com área de toque de 48 px.

## 0.5 (dezembro de 2026)

- **Ajuda completa**: manual com pesquisa, F1 sensível ao contexto (componente e propriedade), referência de
  todos os componentes gerada a partir do inspetor, perguntas frequentes, receitas, guia "Do Delphi para o
  DartRAD", atalhos, novidades e licenças.
- **LaLa mais sabido**: a biblioteca "DartRAD Studio" (manual, referência e runtime) vai no setup, com
  os índices já feitos; instruções do assistente revistas para escrever código DartRAD correto.
- **IDE multilíngue**: português e inglês (Ferramentas ▸ Opções ▸ Língua do IDE); pronto para mais línguas.
- **Instalação no ecossistema VBC SoftSuite**: `C:\VBC SoftSuite\DartRAD Studio` e o LaLa ao lado.
- **Importador de projetos Flutter** melhorado com o que a conversão da Tenda ensinou: teclado, OnSubmit,
  ErrorText e TMemo que cresce nos campos de texto; ExpansionTile → TExpander; SelectableText; barra de progresso
  indeterminada; SnackBar → `showSnackBar` e `Navigator.pop` → `close` no código.
- **TForm.OnCloseQuery** (`canClose`, também no Voltar do telemóvel), **TEdit.KeyboardType**, **TMemo.AutoSize**
  (`MinLines`/`MaxLines`), **TExpander** (painel recolhível), **TProgressBar.Style = pbMarquee** e as cores do
  tema `clTertiary…`, `clErrorContainer`, `clOnErrorContainer`.
- **TEdit.OnSubmit** (Enter / botão "ir" do teclado), **TCheckBox** que muda de linha e é anunciada como
  marcada/desmarcada (e o TRadioGroup como rádio), **TLabel.Selectable**, **ExcludeSemantics** em todos os
  componentes, cores `clSurfaceContainerHighest/Low/Lowest`.
- **Imagens**: `Application.imageLoader` (carregar por bytes, por código teu), **TImage.OnError** e
  **ErrorText**.
- **Layout**: numa linha, um filho alClient ao lado de um texto fica com o resto (antes dividia ao meio); mostrar
  um filho escondido já não troca o estado dos vizinhos.

## 0.4 (dezembro de 2026)

Construída durante a conversão da app da Igreja Anglicana Tenda:

- **Layout que flui**: TScrollBox, TFlowPanel, TGridPanel; aspeto de caixa (cantos, contorno, sombra,
  gradiente).
- **Tema da aplicação**: cor principal, fonte, modo escuro, cores do tema, `Application` (textScale, línguas,
  rotas, builder), CaptionKey e função de arranque.
- **Ícones Material**: TIcon, TIconButton e Icon no TButton.
- **Dados**: TListView (secções, reordenar), TBlocksView, imagens da internet com URLs assinados.
- **Navegação**: TNavigationBar + TNavItem + TFormHost (concha da aplicação), `close()`, `replaceWith()`,
  `showModal()`.
- **Campos**: TDateEdit, TTimeEdit, ErrorText/HelperText, `confirmDlg`, TChip, TSegmentedButton,
  `showSnackBar`, Opacity, SemanticLabel.
- **Unidades opcionais**: TAudioPlayer (just_audio), TOpenDialog (file_picker), TAudioRecorder (record).
- **TWidgetHost** para widgets Flutter feitos em código.
- **Projetos Flutter de fora**: modo adotado e importador de ecrãs.
- **Assistentes**: LaLa local (padrão) com biblioteca, Claude integrado, agentes externos, API local MCP/REST.
- Instalador com Flutter SDK e LaLa.

## 0.3

Menus (TMainMenu + editor), Code Insight, arrastar para mudar de contentor, `import` automático entre
formulários.

## 0.2

Seleção múltipla e alinhamento, TRadioGroup, TPageControl/TTabSheet, TStringGrid, estilo Windows clássico.

## 0.1

Primeira versão: paleta, inspetor, designer, código Dart, F9/F12, componentes Standard.
