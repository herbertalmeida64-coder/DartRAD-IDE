# Limitações da 1.1

Palavras-chave: limitações, não suportado, falta, problemas conhecidos, bugs, depurador, breakpoints, telemóvel, moldura, cartão, gaveta, fidelidade, TSwitch, tema, OnCreate, SnackBar.

O que a 1.1 ainda não faz, ou faz com um desvio que vale a pena saber.

- **Depuração**: nesta versão só no Windows (o Android e a Web correm com o F9, sem depurador); sem pontos
  de paragem com condição, sem avaliar expressões e sem ver o valor ao passar o rato.
- **Componentes com plugins no Windows** (TOpenDialog, TAudioPlayer, TAudioRecorder, TMapView): só compilam
  com o Modo de programador do Windows ligado, que vem desligado. O IDE avisa e abre as definições, mas não o
  liga sozinho. Ver "Executar, compilar e publicar".
- O **Code Insight** conhece os componentes e as rotinas do DartRAD, não toda a biblioteca do Flutter.
- O **assistente** (LaLa ou Claude) só vê o projeto aberto: não lê outros ficheiros do disco nem a internet.
- **Não visto num telemóvel**: a 1.0 foi verificada no Windows. O F9 corre nos dispositivos que o Flutter vê
  (Windows, Chrome, telemóveis ligados e emuladores já abertos) e o menu Executar compila APK e Web, mas
  nenhuma app foi vista a correr num telemóvel verdadeiro. Um emulador que não está a correr não aparece:
  abre-o e carrega em "Procurar dispositivos". Na web, o "recarregar a quente" pode reiniciar a app.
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
- **Ficheiros do projeto**: o editor realça só o Dart (YAML, XML, JSON e Gradle abrem em texto simples);
  "Procurar no projeto" não substitui; ficheiros com mais de 1 MB ou fora do UTF-8 abrem só para leitura;
  eliminar um ficheiro Dart não corrige os `import` dos outros, e mudar-lhe o nome só os corrige com o
  Code Insight ligado.
- **TSegmentedButton**: sem FlutterMetrics, os textos que não cabem passam para duas linhas e a terceira já
  corta com reticências (com FlutterMetrics transbordam, como no Flutter).
- O **TPopupMenu** não substitui o menu do sistema das caixas de texto (TEdit, TMemo), e os subitens abrem
  no mesmo sítio do menu, não ao lado.
- O **título da janela** de uma app Windows só muda enquanto ela corre se o formulário tiver um **TWindowTitle**
  (página System); sem ele fica o Caption que o formulário principal tinha quando o projeto foi gravado.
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
- **Pré-visualizar com dados de desenho** (Executar): a app de pré-visualização fecha-se com o IDE, mesmo
  que ele caia. Os programas curtos que o `flutter.bat` lança logo no primeiro instante (por ex. o `where` e
  o `git`) podem não fechar com ele; o código da app arranca depois e fecha sempre. Se o Windows não deixar
  prender a pré-visualização ao IDE, o registo avisa: aí só o Parar (ou os 30 minutos do limite) a fecha.
- **Código dos hosts no inspetor**: o inspetor só edita os literais do código dos TWidgetHost (textos,
  números, `true`/`false`, enums do Flutter conhecidos, cores); as expressões ficam só para ler. Nos hosts
  importados, um builder atribuído em mais de um sítio, dentro de um `if` ou com corpo `{ … }` também.
- **Widgets da app como componentes**: só entram os widgets que estendem diretamente StatelessWidget ou
  StatefulWidget e têm um construtor público sem nome; um widget que estende outro widget da app, ou que só
  tem construtores com nome, ainda não entra. No designer aparecem como um marcador com o nome da classe: a
  imagem real só se vê ao executar.
- **Imagens da internet no designer**: o designer não vai buscar imagens `http…` (TImage, avatar do
  TListTile, carrossel, miniaturas): no lugar delas fica um espaço reservado com o endereço. Aparecem ao
  executar. Assim, abrir um projeto de outra pessoa não lhe diz que o abriste.
- Ajuda e IDE em português e em inglês; outras línguas ficam para depois.

- **Tema do projeto**: a letra dos títulos e as barras calculam-se no arranque da app; se o código mudar depois a cor
  principal, chama `aplicarTema()`. Uma letra dos títulos que o projeto não tenha registada fica com a do texto.
- **Versão da Microsoft Store**: abre e edita sem o Flutter SDK, mas criar, executar e compilar precisam dele. Não tem o
  LaLa completo (sem os scripts, a voz, o e-mail, o controlo do PC…); o assistente usa os fornecedores.
- **Pré-visualização do esquema de cores**: no Tema, o fundo e a altura das linhas da pré-visualização ainda estão por
  acertar.
- **Fidelidade de `material_ui_example`**: os ecrãs importados deste exemplo ainda não têm a fidelidade medida.
