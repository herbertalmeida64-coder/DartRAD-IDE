# Lista de verificação do setup do DartRAD IDE

Para correr numa máquina limpa (sem Flutter, Git nem Visual Studio) ou no Windows Sandbox, antes de
o setup ir para o OneDrive. São 10 a 15 minutos de atenção; as descargas correm sozinhas e demoram o
que a ligação deixar (cerca de 4 GB com as ferramentas C++).

**4.ª corrida (sábado 12/12 de manhã, com o utilizador), com o setup 1.0.3+20. Pede uma máquina SEM
as ferramentas C++ do Visual Studio** (nem Build Tools, nem Visual Studio com C++; confirma em
Definições ▸ Aplicações). Na 3.ª corrida elas já existiam, por isso o pedido de autorização (UAC) e o
Visual Studio Installer dos passos 6 e 7 ficaram por verificar.

Setup a verificar: `C:\Projetos\DartRAD Studio\worktrees\setup\installer\Output\DartRAD_IDE_1.0.3_setup.exe`
(52,2 MB, 54 741 879 bytes; SHA-256 `65732e2b922c2945afe46ebe9498cd39a9f4a9c4e982dde1ac9e7b52b0eaaeaf`),
o candidato da 1.0.3 (build 1.0.3+20; nas propriedades do ficheiro, versão 1.0.3.20), compilado a
11/12 às 11:55 UTC (5 min) do `feat/setup-1-0-3` cf7cebc4 (8cc6af24 com a versão e o cherry-pick das
Novidades 1.0.3, 7baf51e9), sobre o master a3356ce5, com `installer\compilar_setup.ps1` sem `-Teste`,
que compila sempre numa pasta nova do TEMP e copia o setup para `Output` (hash conferido na cópia;
isto prova a cópia, não a origem, que se prova com o `verificar_candidata.ps1` abaixo). O portão do
texto escondido passou (2 785 ficheiros, 0 graves, 107 avisos bidi e de largura zero). Antes de
começar, confirma o SHA-256 numa consola: `certutil -hashfile DartRAD_IDE_1.0.3_setup.exe SHA256`.

Já verificado nesta máquina, a 11/12 às 11:56 UTC, com `installer\verificar_candidata.ps1` (VERDE em
3,6 min, sem tag; o IDE aberto com `DARTRAD_SEM_ATUALIZACOES=1`, sem pedido ao vbcsoftsuite.com):
instalação em modo de verificação sem descargas; as três DLL do Visual C++ ao lado do exe; as
importações do exe e dos plugins todas na pasta ou no Windows; o motor de guiões ausente do
`data\app.so`; projeto novo e de exemplo `Olá Mundo` com pub get, compilação para Windows e 15 s a
correr; o `flutter doctor`; o IDE aberto 10 s; o registo, o PATH, os atalhos e `%APPDATA%\DartRAD`
iguais antes e depois. Relatório: `%TEMP%\dartrad_candidata_20261211_115617.txt`. E, às 12:00 UTC,
`installer\testar_deteccao.ps1` com este setup: VERDE nos casos A a E (o SHA-256 ficou igual).

**REA da Segurança:** por fazer sobre este ficheiro. O LOW da 1.0.1 (caminhos de desenvolvimento na
build) continua até à história m3-lancamento-6.

O guião confere também que o motor de guiões do IDE não vai no setup: os textos `--dartrad-drive`,
`gitCommit` e a sentinela `DARTRAD_IDE_DRIVE_MOTOR` não podem estar no `data\app.so` instalado
(procurados em Latin-1 e em UTF-16); se algum aparecer, fica VERMELHO e diz qual.

### Duas instâncias do IDE (só se confirma à mão; nota da Interface de 09/12)

Abre o DartRAD IDE duas vezes (duas janelas, a "primeira" e a "segunda"). A 1.0 não tem confiança
no projeto nem depurador, por isso só ficam estes passos:

| # | O que fazer | O que deves ver | Se falhar, anota |
|---|---|---|---|
| I1 | Na primeira abre o projeto A; na segunda abre o projeto B. Fecha as duas. Abre o DartRAD outra vez: Ficheiro ▸ Recentes. | A e B nos recentes (as definições das duas juntam-se, nenhuma apaga a outra). | Qual dos dois falta. |
| I2 | Com as duas abertas, muda o tema na primeira (Ferramentas ▸ Opções) e fecha a segunda depois. Abre o DartRAD outra vez. | Fica o tema escolhido na primeira. | O tema que ficou. |
| I3 | Com as duas no MESMO projeto, muda e grava o mesmo formulário nas duas. Abre o `.dart` desse formulário. | O ficheiro fica inteiro, com o da última gravação. A outra janela não avisa (nos formulários não há aviso; anota-o, não é falha). | Ficheiro cortado ou misturado. |
| I4 | Com uma app a correr (F9) na primeira e a segunda aberta, fecha a primeira. | A app da primeira fecha com ela; a segunda continua e corre a sua app (F9) normalmente. | A app que ficou aberta ou a segunda que deixou de responder. |
| I5 | Fecha a primeira enquanto a segunda está a abrir. Depois, Gestor de tarefas ▸ Detalhes. | A segunda abre normalmente, com os recentes todos. Ao fechar a última janela não fica nenhum `dartrad_studio.exe` no Gestor de tarefas. | Um `dartrad_studio.exe` que ficou, ou os recentes perdidos. |

### Atualizar por cima da 1.0.0+17, da 1.0.1+18 ou da 1.0.2+19 (máquina com uma delas instalada)

Faz estes passos antes da instalação limpa (ou noutra máquina), com a 1.0.0+17, a 1.0.1+18 ou a
1.0.2+19 instalada e usada (um projeto aberto, um tema escolhido, o atalho do IDE afixado na barra de tarefas).

| # | O que fazer | O que deves ver | Se falhar, anota |
|---|---|---|---|
| U1 | Corre o `DartRAD_IDE_1.0.3_setup.exe` por cima. | Não fala da versão antiga: atualiza. A pasta continua `C:\VBC SoftSuite\DartRAD Studio`. | A pasta proposta ou a pergunta que apareceu. |
| U2 | Definições ▸ Aplicações. | Uma só entrada, "DartRAD IDE (VBC SoftSuite)", versão 1.0.3 (a anterior desapareceu: o AppId é o mesmo). | Duas entradas, ou a versão errada. |
| U3 | Menu Iniciar ▸ VBC SoftSuite e o ambiente de trabalho. | "DartRAD IDE" e "Desinstalar o DartRAD IDE"; por cima da 1.0.0, os atalhos "DartRAD Studio" antigos desapareceram. O atalho afixado na barra de tarefas continua a abrir o IDE (aponta para o mesmo `dartrad_studio.exe`). | Atalhos repetidos, ou o afixado que deixou de abrir. |
| U4 | Abre o IDE. Ajuda ▸ Sobre o DartRAD IDE. | Abre sem perguntar o estilo, com o tema, a língua e os projetos recentes de antes. A versão é 1.0.3. | A definição perdida ou a versão mostrada. |

O que mudou desde a 1.0.2+19: ver as Novidades da 1.0.3. Desde a 1.0.1+18: a procura de atualizações
ao abrir o IDE e, no setup, o portão do texto escondido nas bibliotecas e a deteção das ferramentas que já existem (secção "Ferramentas que já existem", passos F1 a
F3 e V1, à mão). Do que a +14 a +17 trouxe, confirma-se pelo caminho: a secção "Apps para Windows com
plugins" da página "Informação" (passo 3); o tamanho real nas Definições (passo 15a); no designer, uma
imagem `https://…` mostra um espaço reservado com o endereço, sem pedido à rede (passo 12).

O `%APPDATA%\DartRAD\settings.json` continua a ficar depois de desinstalar, de propósito (decisão do
Líder; a FAQ explica-o).

Se algo falhar, anota sempre: o número do passo, o texto exato da mensagem (ou uma captura) e o
ficheiro de registo do setup (ver o passo 2).

## Antes de compilar o setup (frente Setup)

- **A. Para o manual:** passa as notas de `quadro\para-o-manual.md` à Ajuda (pt e en) e ao README, e
  esvazia a lista "Por passar ao manual". Só depois se monta a biblioteca "DartRAD Studio".
- **B. Biblioteca "Flutter e Dart":** se a versão do Flutter do setup subiu, ou se a fonte mais antiga
  em `installer\FONTES_DA_BIBLIOTECA.json` tem mais de 60 dias, atualiza o acervo, as datas e os
  commits nesse ficheiro e refaz os índices. O `test\biblioteca_atualizavel_test.dart` falha enquanto
  isto estiver por fazer.
- **C.** `installer\preparar_biblioteca.ps1` (ou o `compilar_setup.ps1`, que o corre) monta o pacote
  `installer\biblioteca\pacote` com o `BIBLIOTECA.json` de cada acervo, com a versão de hoje.
- **D. Deteção das ferramentas (da 1.0.2):** com o setup compilado, `installer\testar_deteccao.ps1
  -Setup <setup.exe>` corre-o em modo de verificação com SDKs do Flutter falsos (FLUTTER_ROOT com a
  3.47.8, FLUTTER_ROOT com uma 3.10.0, só no PATH, e um "shim" no PATH que não conta) e tem de dar VERDE.

### Ferramentas que já existem (da 1.0.2; numa máquina com elas)

| # | O que fazer | O que deves ver | Se falhar, anota |
|---|---|---|---|
| F1 | Numa máquina com um Flutter 3.47.8 fora da pasta do DartRAD (com `FLUTTER_ROOT` ou no PATH), corre o setup até aos Componentes. | Flutter SDK desmarcado e, por baixo da lista, "Flutter encontrado em <pasta> (versão 3.47.8): não se descarrega." Com um Flutter mais antigo: marcado, com "…mais antigo do que o 3.47.8…". | A pasta e a versão que o setup mostra. |
| F2 | Avança até "Pronto para instalar". | No fim do resumo: "Encontrado neste computador" com a pasta e a versão de cada ferramenta, "A descarregar antes de instalar" com o que falta e "Total a descarregar pelo setup: … MB" (ou "Nada a descarregar."). Nada se descarregou antes desta página. | O resumo (uma captura). |
| F3 | Instala e abre o IDE. Ferramentas ▸ Flutter doctor. | Usa o Flutter da tua pasta. Na pasta do DartRAD há `flutter_encontrado.txt` com o caminho do `flutter.bat`; o setup não criou o `%APPDATA%\DartRAD\settings.json` (o IDE pergunta o estilo). | O Flutter que o doctor mostra. |
| V1 | Numa máquina com o Visual Studio com C++ mas SEM Windows SDK (Visual Studio Installer ▸ Modificar ▸ Componentes individuais, tira os "Windows 1x SDK"), corre o setup com "Tudo". | O resumo não põe as ferramentas C++ a descarregar e diz, em "Por fazer à mão", que se acrescente um Windows 11 SDK (ou 10) no Visual Studio Installer. Com um Visual Studio sem a carga de C++: diz que se marque "Desenvolvimento para desktop com C++". | O texto do resumo. |

## Preparar

**No Windows Sandbox** (Windows 11 Pro; liga-se em "Ativar ou desativar funcionalidades do Windows"):

1. Abre `installer\DartRAD_Sandbox.wsb` no Bloco de Notas e confirma que `<HostFolder>` é a pasta
   onde está o setup.
2. Faz duplo clique no `.wsb`. Abre uma janela com um Windows vazio e a pasta `setup` no ambiente
   de trabalho.

**Numa máquina limpa:** copia o setup para lá (pen ou rede). Confirma que tem 8 GB de RAM e 15 GB
livres no disco.

## Passos

| # | O que fazer | O que deves ver | Se falhar, anota |
|---|---|---|---|
| 1 | Na pasta `setup`, olha para o ficheiro do setup. | Ícone novo do DartRAD (blocos azuis), não o do Flutter. Tamanho perto de 50 MB. | O ícone que aparece e o tamanho. |
| 1a | Só se o setup veio da internet (OneDrive, navegador): faz duplo clique nele. | O SmartScreen: "O Windows protegeu o seu PC" (o setup não é assinado). Clica "Mais informações", confirma que o ficheiro é `DartRAD_IDE_1.0.3_setup.exe`, e depois "Executar mesmo assim". Em inglês: "Windows protected your PC" ▸ "More info" ▸ "Run anyway". Fecha o setup e segue para o passo 2. | Se não aparecer "Executar mesmo assim", ou se o antivírus apagar o ficheiro. |
| 2 | Abre uma consola (`cmd`) nessa pasta e corre: `DartRAD_IDE_1.0.3_setup.exe /LOG="%USERPROFILE%\Desktop\setup.log"` | Pergunta a língua. Não pede administrador. | A mensagem do Windows, se bloquear o ficheiro. |
| 3 | Escolhe Português e avança até "Informação". | A página dos requisitos mínimos: sistema, processador, 8 GB de RAM, ecrã, internet e a tabela de espaço em disco, e a secção "Apps para Windows com plugins" (compilar com TOpenDialog, TAudioPlayer, TAudioRecorder ou TMapView pede o Modo de programador; o setup não o liga). Acentos certos. | Texto em falta ou com letras trocadas. |
| 4 | Pasta de destino: deixa a proposta. | `C:\VBC SoftSuite\DartRAD Studio`. | A pasta proposta. |
| 5 | Componentes: escolhe "Personalizada" e marca DartRAD IDE, Flutter SDK, Git portátil e Ferramentas C++ do Visual Studio. Deixa o LaLa por marcar. | Os quatro tipos, com estes nomes: "DartRAD IDE com o Flutter SDK (recomendado; descarrega cerca de 2 GB)", "Tudo: também o assistente LaLa e as ferramentas C++ para apps Windows", "Só o DartRAD IDE (já tenho o Flutter e o Git)" e "Personalizada". Em inglês: "DartRAD IDE with the Flutter SDK (recommended; downloads about 2 GB)", "Everything: also the LaLa assistant and the C++ tools for Windows apps", "DartRAD IDE only (I already have Flutter and Git)" e "Custom". Os componentes: "DartRAD IDE 1.0.3", "Flutter SDK 3.47.8…", "Git portátil…", "Ferramentas C++ do Visual Studio…", "Assistente LaLa…" e "Ferramentas do LaLa…", com o tamanho da descarga em cada um. | Componentes em falta. |
| 6 | Tarefas: deixa as duas marcadas (ícone no ambiente de trabalho e abrir os `.radproj`). Instalar. | Uma página de descargas com barra de progresso, um ficheiro de cada vez: Flutter (1,85 GB), Git (50 MB), ferramentas C++ (4 MB). Nenhuma mensagem de erro. | Se aparecer "Não consegui descarregar tudo": o nome da ferramenta e o motivo que a mensagem dá. Responde "Sim" e continua: o DartRAD tem de ficar instalado. |
| 7 | Espera pela instalação. A meio, o Windows pede autorização para o instalador do Visual Studio: aceita. | "A instalar Git", "A instalar Flutter SDK" (uns minutos) e depois a janela do Visual Studio Installer com o progresso dele (10 a 20 minutos). | Em que ferramenta parou e a mensagem. |
| 8 | Última página: olha para o fundo do ecrã antes de concluir. | Por baixo das opções, a frase "O DartRAD IDE é grátis. Se te for útil, podes apoiá-lo:" e a ligação `buymeacoffee.com/vbcsoftsuite`, em texto simples, sem caixa para marcar. Um clique na ligação abre a página no navegador. Em inglês (setup corrido com English): "DartRAD IDE is free. If it helps you, you can support it:". | Texto cortado, por cima das opções, ou a ligação que não abre. |
| 8a | Deixa marcado "Executar DartRAD IDE" e conclui. | Nenhuma mensagem "falta ainda…". Como é uma instalação nova, o DartRAD pergunta primeiro o estilo: Clássico ou Moderno. Escolhe Moderno. Depois abre no ecrã de boas-vindas com o ícone novo na janela e na barra de tarefas. | A mensagem "falta ainda" completa; se a escolha do estilo não aparecer, diz se já havia `%APPDATA%\DartRAD\settings.json`. |
| 8b | Ferramentas ▸ Opções… ▸ Estilo do IDE: muda para Clássico, confirma; volta a Moderno. | O IDE muda de aspeto de cada vez, sem reiniciar (ou diz que é preciso reiniciar), e fecha e reabre no último estilo escolhido. | O que não mudou ou a mensagem. |
| 8c | Menu Ajuda. | Uma entrada "Apoiar o DartRAD IDE" que abre a página de apoios no navegador. Em Ajuda ▸ Sobre o DartRAD IDE aparece a lista de apoiantes. | A entrada em falta ou o que abriu. |
| 8d | Numa máquina (ou Windows Sandbox) **sem** o redistribuível do Visual C++: em Definições ▸ Aplicações não aparece "Microsoft Visual C++ 2015-2022 Redistributable (x64)" (nem 2015-2026), e `C:\Windows\System32\vcruntime140.dll` não existe. Instala o tipo "Só o DartRAD IDE (já tenho o Flutter e o Git)" e abre o DartRAD IDE pelo menu Iniciar. | O IDE abre, maximizado, sem nenhuma mensagem de DLL em falta. Na pasta `C:\VBC SoftSuite\DartRAD Studio` estão `msvcp140.dll`, `vcruntime140.dll` e `vcruntime140_1.dll` (14.51.36247.0, como no `THIRD-PARTY.txt`). | A mensagem exata ("O sistema não consegue encontrar…", "vcruntime140_1.dll não foi encontrado") e se a máquina tinha o redistribuível. |
| 9 | No DartRAD: Ajuda ▸ Sobre o DartRAD IDE. | A versão 1.0.3, igual à do nome do setup. | A versão mostrada. |
| 9a | Ajuda ▸ Manual (F1). Depois, em Ferramentas ▸ Opções…, muda "Língua do IDE" para inglês e abre a ajuda outra vez (Help ▸ Manual). | Em português: "Começar" e os 15 capítulos. Em inglês: "Getting started", o índice todo em inglês ("The IDE", "Designing forms", …) e o texto das páginas em inglês, sem páginas em branco. Procura "TPopupMenu": abre a página do componente. | A página que ficou em português, em branco ou com erro. Volta a pôr o IDE em português. |
| 9b | Na consola: `icacls "C:\VBC SoftSuite"` e `icacls "C:\VBC SoftSuite\DartRAD Studio\dartrad_studio.exe"`. | Na pasta, só três linhas, sem `(I)`: `BUILTIN\Administradores:(OI)(CI)(F)` (em inglês `Administrators`), `NT AUTHORITY\SYSTEM:(OI)(CI)(F)` e a tua conta `<PC>\<utilizador>:(OI)(CI)(F)`. No exe, as mesmas três com `(I)(F)`. Nenhuma linha "Utilizadores Autenticados"/"Authenticated Users" nem "Utilizadores"/"Users". No `setup.log`, a linha "Proteção da pasta … (código 0)". Depois, com uma segunda conta (no Sandbox: `net user teste2 <senha> /add` e iniciar sessão com ela, ou outro PC): apaga a instalação, cria `C:\VBC SoftSuite` com essa segunda conta e corre o setup com a primeira: tem de recusar, com a mensagem "A pasta … já existe e pertence a outra conta do Windows", sem instalar nada. | A saída dos dois `icacls`; a mensagem (ou a falta dela) com a pasta de outra conta. |
| 10 | Ferramentas ▸ Flutter doctor. | Flutter 3.47.8 encontrado em `C:\VBC SoftSuite\DartRAD Studio\flutter`; Windows e "Visual Studio" com visto. Android por configurar é normal. | O texto todo do doctor. |
| 10a | Ajuda ▸ Manual (F1) ▸ "Limitações da 1.0" (em inglês: "1.0 limitations"). | A página abre com a lista do que a 1.0 ainda não faz (depurador, moldura de telemóvel, fidelidade de alguns componentes, …), em português e, com o IDE em inglês, em inglês. | A página em falta, em branco ou na língua errada. |
| 11 | Ficheiro ▸ Novo projeto… Dá um nome, aceita a pasta. Arrasta um TButton e um TEdit para o formulário. Ctrl+S. | O projeto cria-se sem erros; os componentes aparecem no formulário e no inspetor. | A mensagem do painel Mensagens. |
| 11a | Na paleta, página Standard: põe um TPopupMenu no formulário (o segundo ícone). Na página System: põe um TColorDialog (a paleta de cores) e um TWindowTitle (a janela). Ctrl+S. | Os três aparecem como ícones no formulário e na Estrutura (`PopupMenu1: TPopupMenu`, `ColorDialog1: TColorDialog`, `WindowTitle1: TWindowTitle`). No inspetor do TButton há a propriedade PopupMenu. | O componente que falta na paleta ou a mensagem ao pô-lo. |
| 12 | F9 (Executar), destino Windows. | Compila (a primeira vez demora 2 a 5 minutos) e abre a app numa janela com o botão e a caixa de texto. Este passo prova também que a app compila com o TWindowTitle (a unidade nova que fala com o Windows). Depois desta primeira compilação aparece uma linha "A tua app compilou. O DartRAD IDE é grátis e é pago por quem o usa." com "Ver como apoiar"; o × ("Não mostrar outra vez") esconde-a e ela não volta no F9 seguinte. Põe depois um TImage com uma imagem `https://…`: no designer aparece um espaço reservado com o endereço escrito, sem pedido à rede. | As últimas 20 linhas do painel Mensagens; se a linha não aparecer ou voltar depois do ×. |
| 12a | Só se já tinhas o DartRAD instalado (0.5.x ou um teste anterior): corre este setup por cima. Não pergunta nada sobre a versão antiga: atualiza-a. | Abre sem perguntar o estilo e fica no Clássico; as tuas opções (tema, língua, projetos recentes) continuam lá. | A opção que se perdeu. |
| 13 | Fecha a app e o DartRAD. No Explorador, faz duplo clique no `.radproj` do projeto. | Abre no DartRAD com o projeto carregado; o ficheiro tem o ícone do DartRAD. | O que abriu em vez do DartRAD. |
| 13a | Na pasta `C:\VBC SoftSuite\DartRAD Studio`, abre `THIRD-PARTY.txt`. | A lista dos componentes de terceiros, com a origem e a licença de cada um: Flutter, Git, Python, uv, Ollama, ferramentas C++, OpenJarvis, as vozes "Faber" e "LJ Speech" e a transcrição Whisper. Acentos certos. | O que falta ou está trocado. |
| 14 | Menu Iniciar ▸ VBC SoftSuite, e o ambiente de trabalho. | Atalhos "DartRAD IDE" e "Desinstalar o DartRAD IDE" no menu; "DartRAD IDE" no ambiente de trabalho. | Os atalhos em falta. |
| 15a | Antes de desinstalar: Definições ▸ Aplicações ▸ "DartRAD IDE (VBC SoftSuite)", olha para o tamanho. No `setup.log` do passo 2, procura "Tamanho nas Definições". | O tamanho perto de 3,6 GB (com o Flutter e o Git), não 10,1 GB. No log: "Tamanho nas Definições: EstimatedSize = … KB (o real de C:\VBC SoftSuite\DartRAD IDE)". | O tamanho mostrado e a linha do log (ou que ela falta). |
| 15 | Definições ▸ Aplicações ▸ "DartRAD IDE (VBC SoftSuite)" ▸ Desinstalar. | Desinstala sem perguntas a mais. A pasta `C:\VBC SoftSuite` desaparece (com o Flutter e o Git lá dentro), os atalhos também, e o `.radproj` deixa de ter o ícone. As ferramentas C++ ficam (têm desinstalador próprio). | O que ficou para trás em `C:\VBC SoftSuite`. |

Se tudo passou, copia o `setup.log` do ambiente de trabalho do Sandbox para o teu computador
(copiar e colar funciona entre os dois) e guarda-o junto do setup: é a prova da verificação.

## LaLa (opcional; numa máquina verdadeira, não no Sandbox)

| # | O que fazer | O que deves ver | Se falhar, anota |
|---|---|---|---|
| L1 | Corre o setup de novo e escolhe "Tudo". | Descarrega só o que falta: Python (26 MB), uv (15 MB), Ollama (1,93 GB). | A ferramenta e o motivo. |
| L1a | Num Windows Sandbox, instala antes só o Python 3.11 do python.org (com o lançador `py`). Depois corre o setup e escolhe "Tudo". | Na página das descargas aparece "Python 3.12.10": um 3.11, mesmo com o `py` no PATH, não conta. No fim existe `%LOCALAPPDATA%\Programs\Python\Python312\python.exe`. | Se não descarregou o 3.12. |
| L2 | No fim, deixa marcado "Configurar o LaLa agora". | Uma consola, na língua do Windows, com o perfil do DartRAD. Pergunta só três coisas: qual dos três modelos de conversa (Enter aceita o sugerido), se instala o ambiente Python (cerca de 250 MB) e se descarrega os modelos (2,6 a 7,2 GB, conforme o modelo). Não pergunta pela voz nem pelo atalho: diz "sem voz (nada a instalar)" e "sem atalho". No fim diz que o LaLa se usa dentro do DartRAD. | O passo e o erro da consola; se perguntar pela voz, em português ou em inglês. |
| L3 | Menu Iniciar ▸ VBC SoftSuite. Depois abre o DartRAD IDE e carrega em Ctrl+Shift+A. | Numa instalação nova, o menu tem "Configurar o LaLa" e não tem "LaLa"; no ambiente de trabalho não há atalho "LaLa" (a janela é do LaLa completo, que se instala à parte). Quem atualiza e já tinha o "Abrir LaLa.cmd" continua com o atalho "LaLa" no menu. No painel do IDE, o separador do LaLa mostra o Ollama ligado e responde a "o que é um TEdit?" com base na biblioteca DartRAD IDE, sem nenhuma janela do LaLa aberta. | A resposta ou o erro; o atalho a mais ou a menos. |
| L4 | Antes de desinstalar, cria a pasta `C:\VBC SoftSuite\LaLa\acervo\minha` com um ficheiro de texto teu lá dentro. Desinstala o DartRAD IDE. | Da pasta `C:\VBC SoftSuite\LaLa` sai só o que é nosso: o programa, as bibliotecas `acervo\dartrad` e `acervo\flutter-dart` e o ambiente Python que o passo L2 criou. Fica `acervo\minha`, com o teu ficheiro igual. Como sobrou algo teu, fica também o `.dartrad-lala-resto`: instala de novo com o LaLa e confirma que o setup não avisa de um LaLa que não reconhece. Sem ficheiros teus, a pasta LaLa desaparece (o `perfil.txt` do "Configurar o LaLa" sai). Fora dela ficam o índice do LaLa do IDE (`%LOCALAPPDATA%\DartRAD\lala`), o `%USERPROFILE%\.openjarvis` de quem tiver o LaLa completo, o Python, o uv, o Ollama e os modelos. | O que ficou nosso ou desapareceu teu. |

## O que o Windows Sandbox não consegue provar

- **Placa gráfica para o LaLa.** O Sandbox não dá uma placa com memória de vídeo aos modelos, e
  vários GB de modelos não cabem numa sessão que se apaga ao fechar. O LaLa prova-se numa máquina
  verdadeira (passos L1 a L4).
- **O aviso do Windows a um ficheiro vindo da internet.** A pasta mapeada não marca o setup como
  descarregado, por isso o SmartScreen não aparece. O setup não é assinado: quem o descarregar do
  OneDrive vai ver "O Windows protegeu o seu PC" e tem de escolher "Mais informações ▸ Executar
  mesmo assim". Para ver isso, descarrega o setup do OneDrive numa máquina verdadeira.
- **Uma conta sem direitos de administrador.** O utilizador do Sandbox é administrador: o pedido
  de autorização das ferramentas C++ é aceite com um clique. Numa conta normal pede a
  palavra-passe de um administrador.
- **O que só vale depois de reiniciar ou de voltar a entrar.** O Sandbox apaga-se ao fechar. Ficam
  por ver o PATH do utilizador com o Git numa consola nova depois de sair e entrar, e o pedido de
  reinício que o Visual Studio às vezes faz.
- **Windows 10.** O Sandbox corre a mesma versão do Windows do teu computador (Windows 11).
- **Atualizar por cima de uma versão antiga** (0.4 em `%LOCALAPPDATA%\Programs\DartRAD`, 0.5.4 com o
  Flutter embutido): o Sandbox começa vazio.
- **Menos de 8 GB de RAM** (o aviso ao abrir o setup) e um antivírus que não seja o do Windows.
- **Android**: precisa do Android Studio, que o setup não instala.
