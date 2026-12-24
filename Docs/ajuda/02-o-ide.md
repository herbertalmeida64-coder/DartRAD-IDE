# O IDE

Palavras-chave: janela, interface, paleta, inspetor de objetos, Object Inspector, estrutura, árvore, mensagens, menus, tema escuro, painéis, definições, Code Insight, LSP, language server, diagnostics, atualizações, procurar atualizações.

## As janelas

O título da janela do IDE diz que projeto está aberto, com um `*` a seguir ao nome enquanto houver alterações
por gravar (`Loja* - DartRAD IDE`); vê-se também na barra de tarefas do Windows.

- **Paleta de componentes** (à esquerda): os componentes por páginas, como no Delphi: **Standard** (textos,
  botões, caixas de texto, listas, painéis), **Additional** (imagens, listas de dados, grelhas, separadores,
  datas), **Layout** (contentores que fluem e navegação) e **System** (não visuais: temporizador, som, ficheiros,
  gravação).
  À direita dos separadores há uma caixa de pesquisa (**Ctrl+Alt+P**, como no Delphi): escreve parte do nome
  ("but"), ou do que o componente é ("botão", "grelha", "separadores"), e a paleta mostra os componentes de
  todas as páginas que lhe respondem. **Enter** põe já o primeiro no formulário, um clique escolhe outro e
  **Esc** limpa a pesquisa.
- **Estrutura** (árvore): os componentes do formulário e quem está dentro de quem. Nos contentores que fluem,
  a ordem da árvore é a ordem no ecrã.
- **Inspetor de objetos**: separadores **Propriedades** e **Eventos** do que está selecionado. O rodapé explica a
  propriedade ativa (tipo, valor predefinido e para que serve).
- **Designer** (ao centro): o formulário como vai aparecer na app. Separadores **Design**, **Código** e, em Ver,
  **Código gerado** (só leitura).
- **Mensagens** (em baixo): o que o Flutter escreve ao executar e compilar, os erros, o resultado das importações.
- **Assistente** (à direita, Ctrl+Shift+A): o LaLa (local) e o Claude. Ver [Assistentes](13-assistentes.md).

## Ficheiros do projeto

Além dos formulários, o IDE abre qualquer ficheiro de texto do projeto: o `pubspec.yaml`, as classes em
`lib/app/`, o manifesto do Android, os `.arb` das traduções. No estilo Clássico, a árvore está no separador
**Ficheiros**, ao lado de **Estrutura**; no Moderno, carrega em **Ficheiros** na barra lateral.

- Duplo clique abre o ficheiro num separador, a seguir aos dos formulários; o × fecha-o (pergunta se houver
  alterações por gravar). **Ctrl+S** e **Gravar tudo** gravam também os ficheiros abertos.
- Com muitos separadores, a roda do rato desliza a faixa; ao mudares de separador, o ativo vem à vista. O botão ⌄
  no fim da faixa lista os formulários e ficheiros abertos: escolhe um com o rato, ou com as setas e Enter.
- O botão direito na árvore tem **Novo ficheiro Dart**, **Nova pasta**, **Mudar o nome**, **Eliminar** (vai
  para a Reciclagem do Windows) e **Mostrar no Explorador**.
- O que o IDE gera (`*.g.dart` e `lib/rad/`) abre só para leitura, com uma faixa a dizer porquê. A unidade
  de um formulário (`lib/forms/form1.dart`) abre o formulário, no separador Código; o `.rform` abre-o no Design.
- Se um ficheiro aberto mudar fora do IDE, volta a ler-se sozinho; se tiveres alterações por gravar, uma faixa
  pergunta se ficas com as tuas ou com as do disco.
- Depois de gravares o `pubspec.yaml`, as Mensagens oferecem **Obter pacotes**.
- **Procurar no projeto** (Ctrl+Shift+F, menu Projeto) procura um texto em todos os ficheiros e põe os
  resultados nas Mensagens: um clique abre o ficheiro nessa linha.

## Code Insight

Com o **Code Insight** ligado, o IDE corre o servidor de linguagem do Dart (`dart language-server`, do SDK
que vem com o Flutter) enquanto o projeto está aberto:

- os erros e avisos do Dart aparecem sublinhados a ondulado no editor (vermelho os erros, âmbar os avisos);
- por cima das **Mensagens**, a linha **Problemas** conta-os e diz quanta memória o servidor está a ocupar;
  um clique abre a lista, e um clique num problema abre o ficheiro nessa linha;
- **Mudar o nome** de um ficheiro Dart ou de uma pasta na árvore **Ficheiros** corrige os `import` dos outros
  ficheiros. Nos separadores abertos a correção fica por gravar, para a veres; nos outros grava-se logo. O
  servidor só mexe em ficheiros dentro da pasta do projeto.
- ao escrever, as sugestões do DartRAD (componentes, eventos, cores) vêm primeiro; as do servidor juntam-se
  depois, com nomes de qualquer pacote. Escolher uma que precise de um `import` acrescenta-o na zona dos
  `import` da unidade (nunca no código gerado). Se o servidor demorar, ficam só as do DartRAD;
- ao escrever `(` ou `,` numa chamada, a assinatura aparece por baixo do cursor (Esc ou `)` fecham-na);
- **Ctrl+F12** (ou **Ctrl+clique** numa palavra) vai para a definição (o **F12** sozinho continua a alternar
  o formulário e o código): abre o ficheiro com o cursor no nome. O
  código do SDK ou de um pacote abre só para leitura, num separador que não é do projeto e não se grava;
- **Shift+F12** encontra as referências: uma linha por sítio nas Mensagens, e um clique abre-o;
- com o rato parado meio segundo sobre um nome, uma caixa mostra o que ele é (a assinatura e a
  documentação). Mexer o rato ou escrever fecha-a.

Liga-se e desliga-se em **Ferramentas ▸ Opções ▸ Code Insight**. Vem ligado, exceto em computadores com menos
de 8 GB de RAM, porque o servidor ocupa **cerca de 1 GB de memória** com um projeto aberto. Desligado, o IDE
fica como sem ele: não há processo nem sublinhados. Ao trocar de projeto, o servidor do anterior para antes de
o novo arrancar, e ao fechar o IDE também para. Se o servidor cair, o IDE avisa e arranca-o outra vez; se cair
uma segunda vez, o Code Insight fica desligado até o voltares a ligar nas opções.

### Projetos de fora: a confiança

Um projeto que não foi criado neste IDE (aberto de uma pasta, de um zip, de um repositório de outra pessoa)
abre com o **Git**, o **Code Insight** e o **depurador** desligados. A configuração de um projeto pode pedir
para correr programas: os do repositório git e os plugins do analisador do Dart. A barra de estado diz
"projeto de fora" e o menu **Git ▸ Confio neste projeto…** liga tudo de uma vez. A escolha fica nas tuas
definições, nunca dentro do projeto. Os projetos que crias aqui são de confiança desde o início.

**Executar (F9), Compilar e Obter pacotes (pub get) correm o código do projeto sem pedir confiança, de
propósito**: és tu que carregas no botão, e correr a app é o que pedes. Só abres um projeto de fora para o
executar se confiares em quem to deu.

## Menus

| Menu | O que tem |
|---|---|
| Ficheiro | Novo projeto, **Novo projeto a partir de modelo**, Projeto de exemplo, Galeria de componentes, Abrir projeto, **Abrir projeto Flutter existente**, **Importar ecrãs Flutter**, Reabrir, Novo formulário, **Novo formulário a partir de descrição**, Gravar tudo, Fechar projeto |
| Editar | Desfazer, Refazer, Cortar, Copiar, Colar, Eliminar, Selecionar tudo, Alinhar, Trazer para a frente, Enviar para trás |
| Ver | Alternar formulário/código, Código gerado, Limpar mensagens, Mostrar o assistente, Tema (Claro, Escuro, Seguir o Windows) |
| Projeto | Opções do projeto (título, tema, fonte, arranque, estilo), Tornar formulário principal, Obter pacotes (pub get), Abrir pasta do projeto |
| Executar | Executar (F9), Recarregar a quente (Ctrl+R), Parar (Ctrl+F2), Compilar para Windows (Ctrl+F9), Android (.apk) e Web |
| Ferramentas | Preparar o ambiente, Opções, Assistente (LaLa, Claude, bibliotecas, agentes, API local), Flutter doctor |
| Ajuda | Manual (F1), Referência dos componentes, Perguntas frequentes, Atalhos de teclado, Novidades, Perguntar ao assistente, Licenças, Sobre |

## Inspetor de objetos pelo teclado

Como no Delphi: **F11** leva o foco ao inspetor. **↑ ↓** mudam de propriedade (também a meio de uma edição,
gravando), PgUp/PgDn/Home/End saltam, **→ ←** abrem e fecham grupos (Font, Anchors). **Enter** alterna
True/False, percorre os valores de Align/Style…, abre o editor de listas ou de cores e, nos eventos, cria o
procedimento. **Começar a escrever** substitui o valor; **Esc** repõe-o. A linha ativa fica lembrada ao mudar de
componente.

Editores especiais: listas (`Items`, `Lines`) abrem um editor de texto com uma linha por item; cores abrem a
paleta com as cores do tema e `#RRGGBB`; ícones (`Icon`) abrem a lista dos ícones Material com pesquisa; listas de
ícones (`Icons`) abrem um editor com um ícone por item, escolhido nessa mesma lista; as propriedades que apontam
para outro componente (`DataSource`, `DataSet`, `Client`…) mostram só os que servem, com o tipo; imagens
(`Picture`) copiam o ficheiro para `assets/` do projeto.

## Tema e disposição

Ver ▸ Tema ▸ Claro, Escuro ou **Seguir o Windows** (o botão lua/sol no canto superior direito alterna). O tema,
os tamanhos dos painéis e se o assistente está à vista ficam guardados em `%APPDATA%\DartRAD\settings.json`.

## Atualizações

Ferramentas ▸ **Opções** ▸ **Atualizações**: a caixa **Procurar atualizações automaticamente ao abrir o IDE** vem
marcada, e aparece também no primeiro uso, por baixo da escolha do estilo. Marcada, o IDE pergunta ao site da
VBC SoftSuite, ao abrir (no máximo uma vez por dia), se há uma versão nova. **Procurar agora** faz a mesma pergunta na hora (é o mesmo que
Ajuda ▸ Procurar atualizações…). Procurar só diz se há uma versão nova: nada se descarrega nem se instala sem
aceitares o aviso, e o setup é conferido com o manifesto assinado antes de correr.

## Língua do IDE

Ferramentas ▸ **Opções** ▸ **Língua do IDE**: a do Windows (o padrão), Português ou English. O IDE refaz-se logo
na língua escolhida: menus, painéis, diálogos, mensagens, o rodapé do inspetor e as dicas da paleta. A Ajuda (o
manual e a referência dos componentes) abre na mesma língua.

Para quem contribui: o texto do IDE escreve-se em português dentro de `tr('...')` (com valores,
`trf('{0} componentes', [n])`), e cada língua é um mapa português → tradução em `lib/l10n/` (`ide_en.dart`). O
teste `test/l10n_test.dart` falha se faltar alguma tradução.

## Projetos que não foram criados neste PC

Executar, Compilar, Correr os testes, Depurar e Pré-visualizar com dados de desenho correm código que veio
dentro do projeto. Num projeto criado pelo IDE, o IDE confia logo. Num projeto de fora (um zip, um clone, um
projeto importado que recusaste), o IDE mostra primeiro um aviso com o Dart livre dos formulários (as ações
«Código Dart», as expressões, os widgets escritos à mão) e só corre depois de carregares em «Executar mesmo
assim». A confiança fica guardada fora do projeto e vale enquanto não mudar nenhum dos ficheiros que ela
cobre: os formulários, o `.radproj`, o `dartrad_design`, os `pubspec`, a pasta `hook` e tudo o que corre em
windows e android (menos o gerado e os dados, como imagens e fontes), e o mesmo nas pastas das dependências
`path:`. Se algum mudar fora do IDE (um `git pull`, outro editor), o aviso volta. O que o IDE grava, o pub get
que ele faz e o que editas nos separadores não voltam a perguntar.

**Limites conhecidos.** Mesmo com a confiança dada, em cada Executar, Compilar e Testes o IDE confere que o `.dart_tool/package_config.json` só aponta para a cache do pub, o SDK do Flutter, o projeto e as dependências `path:`, e que o `build` é o que o IDE deixou no fim do último build; se não, volta a perguntar. Ao importar, o código da app de origem fica nos ficheiros `.dart` das unidades, que a marca não verifica (o aviso di-lo). A confiança não cobre os ficheiros `.dart` de `lib` e `test` (o aviso diz quantos
são) nem o conteúdo de uma dependência do pub.dev (`hosted:`). Uma dependência `git:` sem commit fixo no
`pubspec.lock` não fica guardada: pergunta-se de cada vez. O aviso lista as dependências de fora. Se o projeto
trouxer um `.dart_tool`, um `build` ou pastas de compilação do windows e do android de fora, o botão passa a «Apagar .dart_tool e build e executar» (na importação, «Sim,
apagar .dart_tool e build»): o IDE apaga-os e faz um pub get antes. Se o aviso não consegue mostrar tudo (mais de 500 coisas, um texto cortado,
um formulário que não se lê), não pede confiança. O «Confio neste projeto» do menu Git é outra coisa (liga o
Git, o Code Insight e o depurador; o analisador pode carregar os plugins do `analysis_options.yaml`).

## Linha de comandos


`dartrad_studio.exe caminho\Projeto.radproj` abre um projeto. Opções úteis: `--open X.radproj`,
`--select Button1`, `--view code`, `--theme dark|light|system`, `--lang pt|en`, `--help [página]`, `--screenshot f.png` (grava uma captura e sai,
útil para documentação; sem caminhos do disco à vista), `--message "texto"` (com `--screenshot`, a única linha
das Mensagens), `--style classic|modern`, `--first-run` (mostra a escolha do estilo) e `--ask "texto"` (envia uma pergunta ao assistente ao arrancar).
