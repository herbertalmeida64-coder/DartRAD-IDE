# Executar, compilar e publicar

Palavras-chave: executar, F9, correr, recarregar a quente, hot reload, compilar, build, exe, Windows, APK, Android, Web, publicar, instalar, Play Store, Google Play, publicar para Android, assinar, assinatura, keystore, chave de upload, keytool, key.properties, App Bundle, aab, versão, número de compilação, iOS, iPhone, App Store, flutter doctor, erros de compilação, telemóvel, emulador, automação, testar, teste automático, guião, script, dartrad-drive, radDrive, clicar por nome, captura, screenshot, código de saída, resize, tamanho da janela, caminho comprido, caminhos longos, FTK1011, sem rede, offline, pdfium, printing, Firebase, NuGet.

## Executar (F9)

**F9** grava tudo e corre `flutter run -d <alvo>`: por omissão o Windows. O que o Flutter escreve aparece nas
**Mensagens**.

**Onde corre (o alvo).** No estilo Clássico, a lista ao lado do Executar (e **Executar › Alvo** no menu); no
Moderno, o grupo **Windows | Web | Telemóvel** da barra de topo. A lista traz sempre o Windows e o Chrome, e
os telemóveis ligados e os emuladores abertos que o Flutter encontrar (**Procurar dispositivos** volta a
perguntar). O alvo fica guardado no projeto. Um telemóvel Android precisa da depuração USB ligada; um
emulador tem de estar aberto antes de procurar.

**Executar › Correr os testes (flutter test)** corre os testes da pasta `test/` do projeto e mostra o
resultado nas Mensagens.

Com a app aberta:

- **F9** outra vez ou **Ctrl+R**: recarregar a quente (as mudanças no código e no designer aparecem sem fechar a
  app; o estado mantém-se).
- **Ctrl+F2**: parar.

Mudanças que obrigam a reiniciar (novos pacotes, mudanças no arranque): para e volta a executar.

## Depurar (Shift+F9)

**Shift+F9** corre a app com o depurador do Flutter (o F9 continua a executar como sempre, sem depurador).
Nesta versão a depuração é só no Windows.

- **Pontos de paragem**: um clique na margem do editor, ao lado do número da linha, põe ou tira um ponto
  vermelho. Só se põem nas unidades do formulário e no resto do teu código em `lib/`; no código gerado
  (`*.g.dart`, `lib/rad`) a margem recusa e diz porquê. Ficam guardados com o projeto, em
  `.dartrad/pontos.json`, e não mexem no `.rform`.
- Quando a app para, o IDE abre o ficheiro na linha, com uma seta na margem, e o painel **Depuração** (por
  cima das Mensagens) mostra a pilha de chamadas e as variáveis locais. Um clique numa variável com `▸`
  mostra o que tem dentro. Os valores mostram-se como texto, cortados nos primeiros 1000 caracteres.
- **Shift+F9** continua, **F8** passa por cima, **F7** entra na função, **Shift+F8** sai dela e **Ctrl+F2**
  para. Parar fecha a app, o depurador e tudo o que eles lançaram.
- Memória: depurar ocupa cerca de 1,5 GB (medido numa app pequena), além do cerca de 1 GB do Code Insight.
  Com menos de 3 GB livres, o IDE avisa ao arrancar (e deixa continuar); com 8 GB de RAM ou menos, sugere
  desligar o Code Insight durante a depuração.

## Compilar

| Menu Executar | Comando | Onde fica |
|---|---|---|
| Compilar para Windows (.exe), **Ctrl+F9** | `flutter build windows` | `build\windows\x64\runner\Release\` (copia a pasta toda, não só o .exe) |
| Compilar para Android (.apk) | `flutter build apk` | `build\app\outputs\flutter-apk\app-release.apk` |
| Compilar para a Web | `flutter build web` | `build\web\` (põe numa hospedagem estática) |

## Testar a app com um guião (`--dartrad-drive`)

Uma app feita no DartRAD aceita um guião que clica nos componentes pelo nome, escreve, verifica valores e
tira capturas. Serve para um agente (ou um script) testar a app verdadeira sem ninguém ao rato:

```
build\windows\x64\runner\Debug\MinhaApp.exe --dartrad-drive C:\testes\guiao.json
```

**Só existe fora das builds de release.** O F9 compila em depuração e deixa o .exe em
`build\windows\x64\runner\Debug\`: é esse que se usa (ou `flutter build windows --debug`, ou `--profile`). O
"Compilar para Windows" do menu é uma build de release: essa não tem a automação e ignora o argumento, para
a app que entregas ao cliente não se deixar comandar por um ficheiro. Só no Windows (e Linux e macOS); não
há no Android nem na web.

O guião é uma lista de passos em JSON:

```json
[
  {"waitFor": "EditNome"},
  {"type": {"EditNome": "Ana"}},
  {"click": "BtnGuardar"},
  {"dialog": "OK"},
  {"expect": {"LabelEstado.caption": "Guardado", "BtnGuardar.enabled": false}},
  {"screenshot": "capturas/depois.png"},
  {"close": true}
]
```

| Passo | O que faz |
|---|---|
| `{"click": "Button1"}` | Um toque verdadeiro no centro do componente. Falha se estiver escondido, desligado ou tapado (por uma caixa aberta, por exemplo), como falharia uma pessoa. Dentro de uma área que desliza, traz primeiro o componente para a vista. Também clica num destino de um TNavigationBar (`{"click": "NavDevocional"}`, o nome do TNavItem) e num separador de um TPageControl (`{"click": "TabSheet2"}`, o nome da página). Com um menu aberto (de contexto ou de um botão com `DropDownMenu`), clica num item dele pelo nome do TMenuItem (`{"click": "miApagar"}`); com o menu fechado, falha. Os itens do menu principal (TMainMenu) escolhem-se com o `menu`. |
| `{"type": {"Edit1": "texto"}}` | Toca na caixa de texto e põe-lhe o texto, pelo caminho do teclado (corre o OnChange). |
| `{"wait": 500}` | Espera 500 milissegundos. |
| `{"waitFor": "Label1"}` | Espera que o componente exista e esteja no ecrã. Limite: 5 segundos, ou `"timeout"` em milissegundos no mesmo passo. |
| `{"expect": {"Label1.caption": "Olá"}}` | Verifica propriedades. Lê `caption`, `text`, `checked`, `visible`, `enabled`, `itemIndex`, `position`, `hint`, `count`, `activePageIndex`, `dateText`, `timeText` e `name`, e qualquer outra que já tenha sido mudada (no inspetor ou em código). Se o componente não tiver a propriedade, o passo falha e diz isso. `count` é o número de itens de uma lista (TListView, TDBListView, TListBox, TComboBox, TRadioGroup…) ou de linhas de um TMemo. Uma cor compara-se como `"#AARRGGBB"`. Verifica todas as propriedades do passo e, se alguma falhar, diz todas as que falharam, uma por linha. Com `"timeout"`, volta a tentar até esse tempo. |
| `{"screenshot": "ecra.png"}` | Grava uma captura (PNG) num caminho relativo à pasta do guião. Caminhos absolutos e `..` são recusados. |
| `{"dialog": "OK"}` | Clica no botão com esse texto na caixa aberta (showMessage, confirmDlg, messageDlg, inputBox, TColorDialog): as caixas não têm nomes de componente. Espera pela caixa até 5 segundos (ou `"timeout"`). |
| `{"resize": [360, 800]}` | Muda o tamanho da área onde a app desenha (largura e altura, nos mesmos píxeis do designer), para ver o mesmo ecrã estreito e largo num só guião. Só no Windows. Espera até a app ter esse tamanho (5 segundos, ou `"timeout"`); se o Windows não deixar (há uma largura mínima de janela), o passo falha e diz com que tamanho ficou. Cada `resize` demora um ou dois segundos. |
| `{"select": {"ListaClientes": "Ana Ribeiro"}}` | Escolhe uma opção pelo texto (sem diferença de maiúsculas, se só uma servir) ou pela posição, a contar de 0 (`{"select": {"Combo1": 2}}`), num TListView (o título do item; corre o OnItemClick), TListBox e TRadioGroup (correm o OnClick), TComboBox e TSegmentedButton (correm o OnChange; com MultiSelect, liga ou desliga a opção). Com os mesmos eventos de um toque, mas sem abrir a lista do TComboBox. Falha se o componente não estiver no ecrã, estiver desligado ou tapado (por uma caixa aberta), se não tiver a opção (diz as que tem), ou, num TListView, se não tiver OnItemClick. |
| `{"menu": "MenuAbrir"}` | Escolhe um item do menu principal (TMainMenu) ou de um TPopupMenu pelo nome do TMenuItem e corre o OnClick dele, sem abrir o menu (num TPopupMenu corre antes o OnPopup). Falha se ele, ou um item acima dele, estiver escondido ou desligado, se uma caixa ou outro formulário tapar o menu, e num item com subitens ou num separador. |
| `{"scroll": {"ScrollBox1": 300}}` | Roda a roda do rato com o cursor no meio do componente: positivo desce, negativo sobe, em píxeis. Desliza a área que estiver por baixo do cursor, como com o rato verdadeiro. |
| `{"close": true}` | Acaba o guião aqui. |

**Nomes.** `Button1` procura primeiro no formulário que está por cima e depois nos outros formulários abertos:
o que o hospeda num TFormHost (a concha com a barra de navegação), os que ficaram por baixo. Se o nome existir
em mais de um desses outros, o passo falha e a mensagem diz como escrever cada um (`FormShell.Button1 ou
FormA.Button1`). `Form2.Button1` escolhe o formulário. O nome do formulário sozinho (`Form1.caption` num
`expect`) é o próprio formulário. Maiúsculas e minúsculas não contam. Se o nome não existir, o passo falha e a
mensagem diz o nome procurado e os formulários abertos.

**Resultado.** Cada passo escreve uma linha (`ok 3 click BtnGuardar`, ou `FALHOU 5 expect …: LabelEstado.caption
devia ser "Guardado", está "A guardar"`), e a última é `FIM ok` ou `FIM falhou`. As linhas vão para a saída
padrão e para um ficheiro ao lado do guião com o mesmo nome e extensão `.log` (`guiao.log`): usa o ficheiro,
porque a saída de uma app de janela nem sempre chega a quem a lançou. No fim do guião a app fecha com o
código de saída:

- **0**: todos os passos passaram.
- **1**: um passo falhou. O guião para aí e fica uma captura do momento em `guiao.falha.png`.
- **2**: o guião não se consegue ler ou não é válido (linha `INVALIDO …`). Nenhum passo corre.

O guião inteiro tem um limite de 2 minutos, para a app nunca ficar pendurada; para outro valor, escreve
`{"timeout": 300000, "steps": [ … ]}` em vez da lista.

**O que não faz.** As capturas são do que a app desenha: não apanham a moldura da janela, as caixas do sistema
(TOpenDialog, TSaveDialog) nem os menus nativos, e o guião não consegue clicar nessas caixas. O `resize` chama o
Windows através do PowerShell (não há plugin nativo na app): num computador onde o PowerShell esteja bloqueado,
lança a app duas vezes com janelas de tamanhos diferentes. Num projeto
Flutter que já existia (com `main.dart` próprio), o guião só corre se o `main` chamar `radDrive(args)` antes do
`runApp` (ver [Projetos Flutter existentes](11-projetos-flutter-existentes.md)).

## Android

- Precisas do Android Studio (SDK do Android). Ferramentas ▸ **Flutter doctor** diz o que falta.
- Para correr num telemóvel: liga a depuração USB e executa na linha de comandos `flutter run -d <dispositivo>`
  na pasta do projeto (o F9 do DartRAD corre no Windows).
- Para a Play Store precisas de assinar a app (chave de upload) e de um App Bundle: usa **Projeto ▸ Publicar
  para Android…** (a secção seguinte), que faz os passos do guia oficial "Build and release an Android app".
- **Acesso à rede no APK release**: ao gravar o projeto, o IDE põe a permissão `INTERNET` no
  `android/app/src/main/AndroidManifest.xml`, por isso o APK release também chega à rede (antes só o de depuração
  chegava). Se a tinhas comentada, ela volta. Se a app não deve usar a rede, escreve no `AndroidManifest.xml`
  `<uses-permission android:name="android.permission.INTERNET" tools:node="remove"/>`
  (o elemento `<manifest>` tem de declarar `xmlns:tools="http://schemas.android.com/tools"`).
- **Cópia de segurança do Android desligada nos projetos novos**: ao criar um projeto, o IDE escreve
  `android:allowBackup="false"` na `<application>` do `AndroidManifest.xml`, e o Android deixa de guardar uma cópia dos
  dados da app. O Gravar não o acrescenta a um projeto que já existe, e um valor que tenhas escrito nunca se toca. Para
  ligar a cópia de segurança, escreve `android:allowBackup="true"` na `<application>`.

## Publicar para Android (Google Play)

**Projeto ▸ Publicar para Android…** faz numa só vez a compilação assinada que o Google Play pede. O diálogo
tem três partes:

1. **Chave de assinatura (keystore)**
   - **Criar nova**: o ficheiro `.jks` (por omissão `keystores\<app>-upload-keystore.jks` na tua pasta
     pessoal, fora do projeto), o alias (`upload`), o teu nome e a organização (ficam no certificado), o país
     (duas letras), a validade (30 anos; o Google Play pede pelo menos 25) e a palavra-passe, duas vezes.
     O DartRAD corre o `keytool -genkeypair` (do JAVA_HOME, do Android Studio ou do PATH) e nunca
     substitui um ficheiro que já exista.
   - **Usar existente**: o ficheiro, o alias e as palavras-passe da keystore e da chave (vazio = a mesma).
     O DartRAD confirma com o `keytool -list` que a keystore abre antes de compilar.
2. **Versão**: o nome (1.2.3) e o número de compilação, lidos do `version: 1.2.3+4` do `pubspec.yaml` e
   gravados lá. Cada envio para o Google Play tem de ter um número de compilação maior do que o anterior.
3. **Saída**: **App Bundle (.aab)**, o formato do Google Play (por omissão), ou **APK** assinado, para
   instalar diretamente num telemóvel.

Depois, nas Mensagens, vês cada passo:

- `android/key.properties` com `storePassword`, `keyPassword`, `keyAlias` e `storeFile`, como na
  documentação do Flutter. **Tem as palavras-passe**: o DartRAD acrescenta-o ao `.gitignore` do projeto (e
  também a keystore, se a puseres dentro do projeto). Não o partilhes nem o envies para o Git.
- `android/app/build.gradle.kts` (ou `build.gradle`, nos projetos Groovy mais antigos) passa a ler o
  `key.properties` e a assinar a compilação `release` com a tua chave. A primeira vez guarda uma cópia do
  original (`build.gradle.kts.dartrad-original`); voltar a publicar não repete nada. Sem o `key.properties`
  (noutro computador, por exemplo) continua a assinar com a chave de depuração, como no modelo do Flutter.
  Se o ficheiro já tiver uma assinatura `release` feita à mão, ou não tiver a estrutura esperada, o DartRAD
  não lhe toca e diz porquê.
- `flutter build appbundle --release` (ou `flutter build apk --release`). No fim mostra o ficheiro
  (`build\app\outputs\bundle\release\app-release.aab` ou `build\app\outputs\flutter-apk\app-release.apk`) e
  um botão para abrir a pasta.

O DartRAD **não envia nada** para o Google Play nem para a internet: o `.aab` carrega-se na Google Play
Console. As palavras-passe só se escrevem no diálogo; não aparecem nas Mensagens (o keytool recebe-as pelo
ambiente do processo, não pela linha de comando).

**Faz uma cópia de segurança da keystore e da palavra-passe** (fora deste computador). Se as perderes, não
podes publicar atualizações da app no Google Play (com a assinatura de apps do Google Play pode pedir-se na
Play Console a reposição da chave de upload, mas demora).

Se faltar o Android SDK, o DartRAD diz isso e não começa: instala o Android Studio e vê o que falta em
Ferramentas ▸ **Flutter doctor**.

## iOS (iPhone e iPad)

Compilar e publicar para iOS exige um Mac com o **Xcode** (e uma conta Apple Developer para a App Store):
a Apple não permite compilar apps iOS no Windows. O DartRAD não tem por isso um "Publicar para iOS". O
projeto gerado é um projeto Flutter normal: copia a pasta para um Mac, corre `flutter create --platforms=ios .`
(se ainda não tiver a pasta `ios`) e segue o guia oficial "Build and release an iOS app"
(`flutter build ipa`).

## Componentes com plugins no Windows (Modo de programador)

Alguns componentes usam plugins do Flutter: o TOpenDialog, o TAudioPlayer, o TAudioRecorder e o TMapView.
Para compilar uma app com plugins no Windows, o Flutter precisa do **Modo de programador** do Windows, que vem
desligado. Sem ele, o Flutter para com "Building with plugins requires symlink support".

Quando o projeto tem plugins e o modo está desligado, o DartRAD IDE avisa antes de executar (F9) ou de
compilar, e explica numa janela com o botão **Abrir as definições de programador**. O DartRAD IDE não liga
nada sozinho: liga-o tu em Definições ▸ Sistema ▸ Para programadores ▸ Modo de programador e carrega outra vez
em Executar. É uma definição do Windows, e fica ligada para os outros programas também.

## Caminhos compridos (erro FTK1011)

A compilação para Windows pode falhar com **FTK1011** ("could not create the new file tracking log file") quando
o projeto está numa pasta de caminho comprido. A causa: o Windows limita cada caminho a 260 caracteres e a
compilação cria, dentro de `build\windows\x64\`, pastas fundas com o nome de cada plugin; somado ao caminho do
projeto, passa do limite. Reconhece-se pelo código FTK1011 nas Mensagens e por acontecer só nos projetos com
plugins de nome comprido ou em pastas fundas (uma pasta sincronizada dentro de Documentos, por exemplo).

- **Solução**: passa o projeto para uma pasta curta, como `C:\p\minhaapp`, apaga a pasta `build` e compila de
  novo.
- **Alternativa sem mudar o projeto de sítio**: dar à pasta uma letra de unidade com o `subst` do Windows
  (`subst P: "C:\Users\...\pasta comprida\minhaapp"`), abrir o projeto por `P:\` e compilar a partir daí; o
  caminho que a compilação vê passa a ser curto. `subst P: /D` desfaz, e a letra desaparece ao terminar a sessão
  do Windows. Sugerida por quem usa o DartRAD numa app real; **não foi experimentada por nós**.
- Ligar os caminhos longos do Windows (`LongPathsEnabled` no registo) deixa outros programas usar caminhos
  compridos; **não está confirmado** que resolva este erro, porque quem falha é uma ferramenta do Visual Studio.
- O DartRAD avisa nas Mensagens quando crias ou abres um projeto numa pasta com 100 caracteres ou mais. É uma
  margem de segurança, não o limite exato: depende dos plugins do projeto.

## Compilar para Windows sem rede

A compilação de uma app com plugins pode ir à internet sem ninguém pedir, porque alguns plugins descarregam
binários quando o CMake os configura. Confirmado nos ficheiros `windows\CMakeLists.txt` destes plugins:

| Plugin | O que descarrega | De onde |
|---|---|---|
| `printing` (5.14, 5.15) | o pdfium (`pdfium-win-x64.tgz`) | `github.com/bblanchon/pdfium-binaries` |
| `firebase_core` (5.1) | o SDK C++ do Firebase (`firebase_cpp_sdk_windows_<versão>.zip`) | `dl.google.com` |
| `local_auth_windows` (2.0) | o `nuget.exe`, se não houver um no PATH, e com ele dois pacotes NuGet (WIL e CppWinRT) | `dist.nuget.org` e o feed do NuGet |

**Como saber antes de compilar.** Depois do `flutter pub get`, procura nos plugins do projeto os comandos que
descarregam:

```powershell
Select-String -Path windows\flutter\ephemeral\.plugin_symlinks\*\windows\CMakeLists.txt -Pattern 'file\(DOWNLOAD|FetchContent|DownloadProject|nuget'
```

Um plugin que só aparece por causa do `googletest` descarrega-o para os testes do próprio plugin, não para a
tua app.

**O que se pode preparar.**

- Os pacotes Dart: `flutter pub get --offline` usa o que já está na cache do pub.
- Firebase: se a variável de ambiente `FIREBASE_CPP_SDK_DIR` apontar para um SDK já descompactado da versão que
  o plugin pede, ele não descarrega (está no `CMakeLists.txt` do `firebase_core`).
- NuGet: com um `nuget.exe` no PATH, o `local_auth_windows` não descarrega o executável. Os pacotes continuam a
  vir do feed; **não está confirmado** que a cache local do NuGet chegue sem rede.
- Compilar uma vez com rede e não apagar a pasta `build`: o SDK do Firebase fica lá e não volta a ser
  descarregado.
- pdfium do `printing`: ver a seguir.
- `--no-pub`: com `flutter build windows --no-pub` o ficheiro `.flutter-plugins-dependencies` pode não ser
  refeito, e nesse caso um plugin local preparado à mão é ignorado e compila-se o da cache. **Visto uma vez, a
  5 de dezembro de 2026, por quem usa o DartRAD numa app real; não reproduzido por nós.** Para o evitar, corre
  primeiro `flutter pub get --offline` (que refaz o ficheiro) e só depois compila com `--no-pub`.

**O pdfium do `printing`.** O `windows\CMakeLists.txt` do plugin (versões 5.14.3 e 5.15.1) **não tem nenhuma
variável para apontar para um ficheiro local**. O endereço é montado dentro do próprio ficheiro e não se muda de
fora. As duas únicas variáveis que aceita, `PDFIUM_VERSION` (por omissão `5200`; `latest` pede a última) e
`PDFIUM_ARCH`, só escolhem que ficheiro vai buscar ao GitHub. O que o ficheiro deixa fazer:

- **Não apagar a pasta `build`.** O pdfium é descarregado para `build\windows\x64\pdfium-download` e
  descompactado em `build\windows\x64\pdfium-src`, e o código do plugin diz que os passos já feitos não se
  repetem. Depois de uma compilação com rede, e sem `flutter clean`, não devia voltar a descarregar; **não o
  experimentámos sem rede**.
- **Com a pasta `build` limpa e sem rede**, só com uma cópia local do plugin: copia a pasta do `printing` da
  cache do pub para o projeto, troca no `windows\CMakeLists.txt` da cópia o endereço (`PDFIUM_URL`) pelo
  caminho de um `pdfium-win-x64.tgz` que já tenhas no disco, e aponta o `pubspec.yaml` para a cópia:

  ```yaml
  dependency_overrides:
    printing:
      path: plugins/printing
  ```

  O CMake aceita um ficheiro local onde aceita um endereço. Quem usa o DartRAD numa app real compilou assim;
  **nós não o experimentámos**. A cópia tem de ser refeita quando mudares de versão do `printing`, e é aqui
  que o cuidado com o `--no-pub`, acima, conta.

## Problemas frequentes

- **"Flutter não encontrado"**: Ferramentas ▸ Opções ▸ **Caminho do flutter.bat**, ou instala o componente Flutter SDK
  do setup.
- **Falta o Visual Studio** (Windows): instala "Desenvolvimento para desktop com C++".
- **Erros de compilação**: aparecem nas Mensagens com o ficheiro e a linha. O assistente Claude corre o
  `flutter analyze` e corrige; o LaLa explica o erro se o colares no painel.
- **Pacote em falta**: Projeto ▸ Obter pacotes (pub get).
- Depois de atualizar o DartRAD, grava o projeto (Ctrl+S) para copiar o runtime novo para `lib/rad/`.

## Flutter em falta

Ao abrir, o IDE avisa quando não encontra o Flutter (ou o `dart.exe`, que um antivírus pode ter apagado). Sem ele, os
projetos abrem-se e editam-se, mas não se criam, não se executam nem se compilam. Indica o `flutter.bat` nas Opções do IDE: o
IDE só o grava se for um caminho absoluto com letra de unidade (por exemplo `C:\flutter\bin\flutter.bat`), que
exista e se chame mesmo `flutter.bat`; um caminho de rede (`\\servidor\partilha\…`) não é aceite.

Na caixa **Falta o Flutter SDK**, clica em `https://docs.flutter.dev/install` para abrir o guia oficial no navegador.
A caixa fica aberta. Se já tens o Flutter, clica em **Escolher o flutter.bat…** e seleciona o ficheiro na pasta
`bin` do Flutter. O IDE grava o caminho com as mesmas regras das Opções. Se o caminho for recusado, fica um
aviso nas Mensagens e o caminho anterior mantém-se.

## A versão da Microsoft Store

A versão da Microsoft Store traz só o IDE e não traz o Flutter SDK:

- **Sem o Flutter, abre e edita**: o desenhador, o código e os ficheiros do projeto funcionam. Criar um projeto,
  executar (F9) e compilar precisam do Flutter instalado, e o aviso acima diz o que falta.
- **As atualizações vêm da Store**, por isso o IDE da Store não procura versões novas por si.
- **O assistente na Store** funciona com os fornecedores e com as ferramentas do IDE, mas a Store não inclui o LaLa
  nem os scripts dele.
