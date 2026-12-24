# Perguntas frequentes

Palavras-chave: FAQ, perguntas, dúvidas, problemas, erro, ajuda, porque, como, não funciona, computador, requisitos, RAM.

## Geral

**Que computador preciso?**
No mínimo, Windows 10 de 64 bits (versão 1809 ou posterior), um processador x64 de 2 núcleos, 8 GB de RAM e um ecrã de 1366 x 768. Para correr o assistente local com os modelos no próprio PC, 16 GB de RAM e uma placa gráfica com 8 GB de memória de vídeo. Para fazer apps para Windows precisas também do Visual Studio (ou das Build Tools do Visual Studio) com «Desenvolvimento para desktop com C++». Para a Web basta o Chrome ou, se o Chrome não estiver instalado, o Edge. Para Android, o Android Studio.

**O DartRAD é grátis? Precisa de internet?**
O IDE e o LaLa funcionam sem internet (o LaLa corre no teu PC). A internet só é precisa para
descarregar pacotes do pub.dev, para o assistente Claude (usa os teus créditos da API) e para as tuas apps que
vão buscar dados.

**Um projeto DartRAD prende-me ao DartRAD?**
Não. É um projeto Flutter normal: compila e abre-se no VS Code ou no Android Studio sem o DartRAD. O código
gerado (`*.g.dart`, `main.dart`) e o runtime (`lib/rad/`) ficam no projeto.

**Para que plataformas compila?**
Windows (.exe), Android (.apk e App Bundle) e Web, a partir do Windows. iOS e macOS precisam de um Mac (o projeto
Flutter é o mesmo).

**Que versão do Flutter usa?**
A do componente Flutter SDK do setup (ou a que encontrar no PATH, ou a de Ferramentas ▸ Opções). Ferramentas ▸
Flutter doctor mostra-a.

**Depois de desinstalar, as minhas definições ficaram. É normal?**
Sim, de propósito: o settings.json fica em `%APPDATA%\DartRAD`, para uma reinstalação voltar como estava. Se não
o queres, apaga essa pasta à mão.

**Desinstalar o DartRAD IDE apaga o meu LaLa?**
A pasta em causa é a `LaLa` ao lado da do IDE, por omissão `C:\VBC SoftSuite\LaLa`.

- **Até à 1.3.0, inclusive, sim:** desinstalar apaga a pasta inteira, mesmo que não tenhas escolhido o LaLa no setup, e mesmo
  que tenha ficheiros teus ou um LaLa que já lá estava. Antes de desinstalar uma destas versões, copia-a para outro
  sítio. A versão da Microsoft Store não faz isto.
- **Na 1.4, só o que é nosso:** saem os ficheiros do LaLa que o DartRAD IDE instala, e os outros ficam. Se a pasta já
  tinha um LaLa que não foi instalado pelo DartRAD IDE, o setup não copia, não altera nem apaga ficheiros lá dentro: só
  limita o acesso à pasta à tua conta, ao SYSTEM e aos Administradores, mesmo que não escolhas o LaLa. Outras contas deste
  Windows podem deixar de o conseguir abrir. O setup só te avisa antes se escolheres o componente LaLa; sem ele, ou numa
  instalação silenciosa, não aparece aviso. O LaLa que veio com a 1.0.0 ou a 1.0.1 conta como se não fosse nosso: para
  receberes o novo, muda o nome dessa pasta e corre o setup outra vez.
- **As bibliotecas que o DartRAD IDE instala** (`acervo\dartrad` e `acervo\flutter-dart`) são substituídas e removidas por
  inteiro, ao atualizar e ao desinstalar. Não guardes ficheiros teus lá dentro: põe-nos noutra pasta, ao lado.
- **Um caso que a 1.4 não distingue:** se uma versão da 1.0.2 à 1.3.0 instalou o LaLa por cima de um que já lá estava,
  substituiu logo os ficheiros com os nomes dos nossos, e a 1.4 toma a pasta por nossa. Ao desinstalar, tira-os pelo nome,
  incluindo os da janela e da ponte do LaLa completo; os outros ficam. Se é o teu caso, copia a pasta antes
  de atualizar ou de desinstalar.

## Desenhar

**Pus um componente dentro de um TScrollBox e ele ignora o Left/Top. Porquê?**
Nos contentores que fluem, a posição é a ordem na árvore Estrutura (para os ecrãs se adaptarem). Arrastar muda a
ordem. Ver [Layout que flui](05-layout-que-flui.md).

**Como faço o ecrã adaptar-se ao telemóvel e ao computador?**
Um TScrollBox com Align = alClient e MaxContentWidth, os campos dentro, linhas com TFlowPanel fdRow e cartões
num TGridPanel com MinItemWidth.

**O texto do TLabel é cortado.**
Liga `WordWrap` (muda de linha) e deixa `AutoSize` ligado dentro de um contentor que flui.

**Como ponho um ícone num botão?**
Propriedade `Icon` do TButton (nome do ícone Material, por ex. `save`); `IconPosition` escolhe o lado. Também há
TIcon e TIconButton.

**Como mudo a cor de tudo de uma vez?**
Projeto ▸ Opções do projeto ▸ cor principal; e usa cores do tema (`clPrimary`, `clSurface`…) nos componentes.

## Código

**Onde escrevo o código?**
Em `lib/forms/<formulário>.dart` (separador Código, F12). Nunca no `.g.dart`, que é refeito ao gravar.

**Mudei o Name de um componente e o código deixou de compilar.**
O nome em código muda com o Name (`Button1` → `button1`). Atualiza as referências a esse componente no teu
código; as Mensagens mostram as linhas com erro.

**Como passo dados entre formulários?**
Com um construtor ou campos no formulário de destino: `TFormDetalhes(produto).show();` Ver
[Formulários e navegação](06-formularios-e-navegacao.md).

**Como espero que um formulário feche e recebo um valor?**
`final r = await TForm2().showModal();` e, no TForm2, `close(valor);`.

**Como pergunto "Sair sem guardar?" ao fechar, também com o Voltar do telemóvel?**
Evento OnCloseQuery: `canClose = await confirmDlg(...)`.

**Posso usar pacotes do pub.dev?**
Sim, qualquer um: acrescenta ao `pubspec.yaml`, Projeto ▸ Obter pacotes, e importa na unidade. Widgets de
pacotes mostram-se com um TWidgetHost.

**Como acedo a uma base de dados / à internet?**
Com pacotes (http, sqflite, drift, supabase_flutter…) num serviço em `lib/app/`, chamado nos eventos com
`await`. Ver [Listas, dados e imagens](08-listas-e-dados.md).

**Depois de um `await` dá erro "o formulário já não está montado".**
O utilizador fechou o ecrã entretanto. Verifica `if (!mounted) return;` depois de cada `await` antes de mexer
nos componentes.

## Executar e compilar

**O antivírus bloqueou ou apagou o dart.exe.**
Alguns antivírus de empresa (por exemplo o Kaspersky) tomam por suspeito o `dart.exe` do Flutter quando ele
descarrega pacotes, e bloqueiam-no ou apagam-no. Sem ele nada compila: o IDE avisa ao abrir que falta o
`dart.exe`, e o `flutter` diz "is not recognized". Pede a quem gere o antivírus uma exceção para a pasta
`C:\VBC SoftSuite` (onde estão o DartRAD IDE, o Flutter e o Git). Depois apaga a pasta
`C:\VBC SoftSuite\DartRAD Studio\flutter\bin\cache` e corre Ferramentas ▸ Flutter doctor: o Flutter volta a
descarregar o que lá estava, com o `dart.exe` (é o da Google, que vem com o Flutter).

**Carrego em F9 e nada acontece.**
Vê as Mensagens. Causas habituais: Flutter não encontrado (Ferramentas ▸ Opções), falta o Visual Studio com C++
(Ferramentas ▸ Flutter doctor), erro de compilação no código (o ficheiro e a linha aparecem nas Mensagens).

**A alteração não aparece na app aberta.**
F9 ou Ctrl+R recarregam a quente. Mudanças no arranque, nos pacotes ou no `main.dart` precisam de parar
(Ctrl+F2) e voltar a executar.

**Onde fica o .exe / o .apk?**
`build\windows\x64\runner\Release\` (distribui a pasta toda) e `build\app\outputs\flutter-apk\app-release.apk`.

## Importar projetos Flutter

**Importei um ecrã e parte dele ficou numa caixa cinzenta no designer.**
É um TWidgetHost: o que o conversor não traduz para componentes (builders, slivers, animações) fica com o código
original e funciona na app. Vê o relatório `importacao_*.md`.

**O importador mexe no meu projeto original?**
No modo adotado não toca no `main.dart`, no runner nem nas fontes; cria `lib/forms/` e `lib/rad/`. Mesmo assim,
experimenta primeiro numa cópia.

## Assistentes

**O painel do LaLa diz «O Ollama não responde».**
O LaLa do IDE fala direto com o Ollama deste PC. Abre o Ollama e carrega em "Tentar de novo". Se o
Ollama estiver aberto mas sem modelos, corre "Configurar o LaLa" no menu Iniciar. Se o LaLa não estiver instalado,
corre o setup do DartRAD com o componente LaLa e depois "Configurar o LaLa".

**O LaLa responde devagar.**
O modelo local corre na placa gráfica (ou no processador, se não houver placa). Fecha outros programas pesados,
ou escolhe um modelo mais pequeno no painel.

**O LaLa inventa propriedades que não existem.**
Seleciona o componente antes de perguntar e confirma na [Referência](referencia/indice.md) (F1). Atualiza os
índices da biblioteca depois de atualizar o DartRAD.

**O Claude gasta dinheiro?**
Sim, usa os teus créditos da API da Anthropic; o painel mostra o custo estimado. O LaLa é grátis.
