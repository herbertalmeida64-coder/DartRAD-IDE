; Instalador do DartRAD Studio (Inno Setup 6), parte do ecossistema VBC SoftSuite.
; Compilar (um só comando; faz o flutter build, as bibliotecas do LaLa e o ISCC, e confere o resultado):
;   powershell -ExecutionPolicy Bypass -File installer\compilar_setup.ps1
; O setup fica em installer\Output\. Antes de publicar: installer\verificar_descargas.ps1 e
; installer\LISTA_VERIFICACAO.md.
;
; Setup LEVE (pedido do utilizador, até à versão final): o instalador traz o DartRAD Studio e o
; LaLa (opcional) com as bibliotecas; as ferramentas que as opções escolhidas precisam são
; DESCARREGADAS durante a instalação, só as que faltam, e verificadas por SHA-256:
;   Flutter SDK (zip oficial)            → {app}\flutter
;   Git portátil (MinGit, git-for-windows) → {app}\git (o Flutter precisa do git)
;   Ferramentas C++ do Visual Studio      → instalador da Microsoft (pede administrador); não tem
;                                           SHA-256 fixo, por isso só é executado se a assinatura
;                                           Authenticode for válida e da Microsoft
;                                           (verificar_assinatura.ps1)
; Se uma descarga falhar, ou um SHA-256 ou a assinatura não baterem certo, o setup diz qual foi a
; ferramenta, não a instala e deixa o DartRAD Studio instalado.
;   Ferramentas do LaLa: Python 3.12 (python.org), uv (astral-sh), Ollama (ollama.com)
; Os requisitos mínimos estão em requisitos.<língua>.txt (página antes da instalação).
;
; Pastas (por omissão):
;   C:\VBC SoftSuite\DartRAD IDE      o IDE (e o Flutter SDK em ...\flutter, o Git em ...\git);
;                                     quem já o tinha continua em C:\VBC SoftSuite\DartRAD Studio
;   C:\VBC SoftSuite\LaLa             o assistente local (OpenJarvis modificado), com as bibliotecas
;                                     em LaLa\acervo\ (flutter-dart e dartrad)
; A pasta da suite é a pasta-mãe da que se escolher para o DartRAD.
;
; Para mudar uma versão descarregada: o endereço e o SHA-256 vêm das páginas oficiais (o Flutter
; publica o sha256 em releases_windows.json; o git-for-windows, o uv e o Ollama nos releases do
; GitHub; o do Python foi calculado do ficheiro oficial).

; AppName e AppGuid só mudam nos setups de teste (compilar_setup.ps1 -Teste -Definir ...), para a
; instalação de teste não tocar na verdadeira (atalhos, registo de desinstalação).
; O nome visível é «DartRAD IDE» (10/12); o AppId e o identificador da janela ficam com o de sempre.
; Pasta (m3-lancamento-8, 1.3): uma instalação NOVA vai para ...\DartRAD IDE; uma atualização fica
; na pasta que já existe (UsePreviousAppDir=yes, lida do registo de desinstalação do mesmo AppId).
; m3-lancamento-13 (1.4, decisão (a) do Coordenador, 19/12): o setup não corre o desinstalador de nenhuma
; cópia anterior, nem o da 0.4 (sem assinatura nem hash conhecido). Encontrada a 0.4, regista-a e avisa no fim.
; Num setup de teste com -Definir AppName=..., a pasta segue esse nome (como antes).
#ifndef AppName
  #define AppName "DartRAD IDE"
  ; Só o setup verdadeiro tira os atalhos antigos: um de teste nunca toca nos da instalação verdadeira.
  #define SetupVerdadeiro
#endif
#define AppNameAntigo "DartRAD Studio"
#ifndef AppGuid
  #define AppGuid "0111CF2D-0D9E-4368-908D-2CF332DD2A80"
#endif
#define AppVersion "1.4.1"
; A build do pubspec (1.4.1+29): vai só na VersionInfo do setup (1.4.1.29); o compilar_setup.ps1 passa-a com /D.
#ifndef AppBuild
  #define AppBuild "0"
#endif
; Tamanhos das descargas em MB, para a página-resumo (a do Visual Studio é só o instalador; ele
; próprio descarrega cerca de 2 GB depois).
#define FlutterMB "1900"
#define GitMB "50"
#define VSMB "4"
#define PythonMB "26"
#define UvMB "15"
#define OllamaMB "1930"
; Página de apoios: vem de kSupportUrl em lib\ide\supporters.dart (o compilar_setup.ps1 passa-a com /D).
#ifndef SupportUrl
  #error Falta SupportUrl: compila com installer\compilar_setup.ps1 (lê kSupportUrl de lib\ide\supporters.dart).
#endif
#define AppExe "dartrad_studio.exe"
#define Suite "VBC SoftSuite"
#define Release "..\build\windows\x64\runner\Release"
#ifndef LaLaSrc
  #define LaLaSrc "C:\Projetos\DartRAD Studio\LaLa\dist\LaLa-Setup"
#endif
#ifndef Acervo
  #define Acervo GetEnv("USERPROFILE") + "\.openjarvis\acervo\flutter-dart"
#endif
; Feitos pelo preparar_biblioteca.ps1.
#define BibPacote "biblioteca\pacote"

; ---- O que se descarrega (versões fixas e verificadas)
#define FlutterVersion "3.47.8"
#define FlutterUrl "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.47.8-stable.zip"
#define FlutterSha "11e19ea3409808fe3b3765ea8149640c299e58cce6eda7c9f38fc1b4a193eb6e"
; O IDE não tem uma versão mínima do Flutter em código (Produto, 10/12): foi feito e testado com a
; FlutterVersion. Um SDK encontrado com essa versão ou mais nova não se descarrega (a mais nova com um
; aviso); um mais antigo, ou de versão que não se lê, fica com a componente marcada (recomendado) e o
; utilizador escolhe.
#ifndef FlutterMinVersion
  #define FlutterMinVersion FlutterVersion
#endif
#define GitVersion "2.56.1.2"
#define GitUrl "https://github.com/git-for-windows/git/releases/download/v2.56.1.windows.2/MinGit-2.56.1.2-64-bit.zip"
#define GitSha "e9a9cad9be796c049d2bf709aadb728d85615011675b8e0c67548bda66f30d28"
#define PythonVersion "3.12.10"
#define PythonUrl "https://www.python.org/ftp/python/3.12.10/python-3.12.10-amd64.exe"
#define PythonSha "67b5635e80ea51072b87941312d00ec8927c4db9ba18938f7ad2d27b328b95fb"
#define UvVersion "0.13.12"
#define UvUrl "https://github.com/astral-sh/uv/releases/download/0.13.12/uv-x86_64-pc-windows-msvc.zip"
#define UvSha "12c4aa5774d2924cbc8b9b7a6b351951f9dfc5d7f11995742ed558434114bd1d"
#define OllamaVersion "0.40.21"
#define OllamaUrl "https://github.com/ollama/ollama/releases/download/v0.40.21/OllamaSetup.exe"
#define OllamaSha "613c3d713a2b2e40a24782a96a36748260e147c847d7be2d38a1666752db5cd2"
; O instalador das ferramentas de compilação da Microsoft muda sem aviso (é assinado por ela):
; sem SHA-256 fixo. Em vez dele, o setup confirma a assinatura (verificar_assinatura.ps1).
#define VSUrl "https://aka.ms/vs/17/release/vs_BuildTools.exe"

; Só para testar o que o setup faz quando as descargas falham, sem descarregar nada de terceiros:
;   compilar_setup.ps1 -Teste -Definir TesteUrl=http://127.0.0.1:8765,...
; Todas as descargas passam a vir desse endereço (um servidor local com ficheiros falsos) e são
; pedidas mesmo que a ferramenta já exista neste computador.
#ifdef TesteUrl
  #define FlutterUrl TesteUrl + "/flutter.zip"
  #define GitUrl TesteUrl + "/mingit.zip"
  #define PythonUrl TesteUrl + "/python-setup.exe"
  #define UvUrl TesteUrl + "/uv.zip"
  #define OllamaUrl TesteUrl + "/OllamaSetup.exe"
  #define VSUrl TesteUrl + "/vs_BuildTools.exe"
#endif

[Setup]
AppId={{{#AppGuid}}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#Suite}
VersionInfoVersion={#AppVersion}.{#AppBuild}
VersionInfoCompany={#Suite}
; O nome vai sempre com a frase (decisão do produto, 10/12); o boas-vindas tem-na em pt e en no [Messages].
VersionInfoDescription={#AppName}: IDE visual para apps Flutter / visual IDE for Flutter apps
VersionInfoProductName={#AppName}
AppComments={#AppName}: IDE visual para apps Flutter / visual IDE for Flutter apps
; C:\VBC SoftSuite\DartRAD Studio. Testado: o Flutter 3.47 compila com espaços no caminho do SDK.
; Sempre por utilizador (sem pedir administrador): o Flutter escreve na própria pasta e o Git
; recusa repositórios de outro dono.
#ifdef SetupVerdadeiro
DefaultDirName={sd}\{#Suite}\DartRAD IDE
#else
DefaultDirName={sd}\{#Suite}\{#AppName}
#endif
; Atualização: fica na pasta anterior (...\DartRAD Studio de quem já tinha o IDE). Exceção: a 0.4,
; em %LOCALAPPDATA%\Programs\DartRAD, passa para a pasta nova (ver UsarPastaAnterior e PrepareToInstall).
UsePreviousAppDir=yes
; m3-lancamento-9 (a'): o registo de desinstalação é refeito a cada instalação. Com o append (por omissão)
; ficavam as entradas da 1.2.x e um LaLa completo instalado pela 1.2.x sairia ao desinstalar a 1.3.
; NÃO TIRAR: da 1.0.0 à 1.3.0 a secção UninstallDelete apagava a pasta LaLa inteira, sem condição. Com o append essa
; linha passava para o desinstalador de quem atualiza, e a 1.4 continuava a apagar um LaLa alheio.
UninstallLogMode=overwrite
DefaultGroupName={#Suite}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; Windows 10 1809 ou mais recente (o tar.exe do Windows extrai os .zip descarregados).
MinVersion=10.0.17763
SetupIconFile=..\windows\runner\resources\app_icon.ico
; No modo de verificação (/VERIFICACAO) não há desinstalador nem registo de desinstalação.
Uninstallable=not VerificationMode
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName} ({#Suite})
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes
LZMAUseSeparateProcess=yes
LZMANumBlockThreads=6
OutputDir=Output
OutputBaseFilename=DartRAD_IDE_{#AppVersion}_setup
ChangesAssociations=yes
; O PATH do utilizador ganha o Git portátil e o uv.
ChangesEnvironment=yes
CloseApplications=yes
; Reinstalar por cima é normal: sem a pergunta "A pasta já existe".
DirExistsWarning=no
; As imagens do DartRAD (installer\gerar_imagens_assistente.ps1), a 100% e a 200%.
WizardImageFile=imagens\assistente_grande_100.bmp,imagens\assistente_grande_200.bmp
WizardSmallImageFile=imagens\assistente_pequena_100.bmp,imagens\assistente_pequena_200.bmp

[Languages]
Name: "pt"; MessagesFile: "compiler:Languages\Portuguese.isl"; LicenseFile: "LICENCA.pt.txt"; InfoBeforeFile: "requisitos.pt.txt"
Name: "en"; MessagesFile: "compiler:Default.isl"; LicenseFile: "LICENSE.en.txt"; InfoBeforeFile: "requisitos.en.txt"

[Messages]
pt.WelcomeLabel2=Vai instalar o [name/ver], IDE visual para apps Flutter, neste computador.%n%nRecomenda-se que feche as outras aplicações antes de continuar.
en.WelcomeLabel2=This will install [name/ver], visual IDE for Flutter apps, on your computer.%n%nIt is recommended that you close all other applications before continuing.

[CustomMessages]
pt.TypeDefault=DartRAD IDE com o Flutter SDK (recomendado; descarrega cerca de 2 GB)
en.TypeDefault=DartRAD IDE with the Flutter SDK (recommended; downloads about 2 GB)
pt.TypeAll=Tudo: também o assistente LaLa e as ferramentas C++ para apps Windows
en.TypeAll=Everything: also the LaLa assistant and the C++ tools for Windows apps
pt.TypeMin=Só o DartRAD IDE (já tenho o Flutter e o Git)
en.TypeMin=DartRAD IDE only (I already have Flutter and Git)
pt.TypeCustom=Personalizada
en.TypeCustom=Custom
pt.CompMain=DartRAD IDE {#AppVersion}
en.CompMain=DartRAD IDE {#AppVersion}
pt.CompFlutter=Flutter SDK {#FlutterVersion}, para compilar e executar as apps (descarrega 1,9 GB)
en.CompFlutter=Flutter SDK {#FlutterVersion}, to build and run apps (downloads 1.9 GB)
pt.CompGit=Git portátil (MinGit {#GitVersion}): o Flutter precisa dele; só se descarrega se não houver Git (50 MB)
en.CompGit=Portable Git (MinGit {#GitVersion}): Flutter needs it; downloaded only if Git is missing (50 MB)
pt.CompVS=Ferramentas C++ do Visual Studio, para compilar apps Windows (cerca de 2 GB; pede administrador; só se não houver um Visual Studio)
en.CompVS=Visual Studio C++ tools, to build Windows apps (about 2 GB; asks for administrator; only if there is no Visual Studio)
pt.CompLaLa=Assistente LaLa (local, em {#Suite}\LaLa) com as bibliotecas DartRAD IDE e Flutter e Dart, já indexadas
en.CompLaLa=LaLa assistant (local, in {#Suite}\LaLa) with the DartRAD IDE and Flutter and Dart libraries, already indexed
pt.LaLaAlheia=Já existe nesta pasta um LaLa que este setup não reconhece como seu (por exemplo, um que instalaste à parte, ou o que veio com a versão 1.0.0 ou 1.0.1):%n%n%1%n%nO setup não copia, não altera nem apaga ficheiros lá dentro. Só limita o acesso à pasta à tua conta, ao SYSTEM e aos Administradores. Outras contas deste Windows podem deixar de o conseguir abrir. O painel e os formulários do LaLa no DartRAD IDE funcionam com o Ollama. A pesquisa nas bibliotecas não fica instalada.%n%nPara teres também a pesquisa nas bibliotecas: fecha o LaLa, muda o nome dessa pasta (por exemplo, para LaLa completo) e corre este setup outra vez. Se quiseres continuar a usar o LaLa que lá está, corre o Instalar.cmd dentro da pasta com o nome novo.
en.LaLaAlheia=This folder already has a LaLa that this setup does not recognize as its own (for example, one you installed separately, or the one that came with version 1.0.0 or 1.0.1):%n%n%1%n%nSetup does not copy, change or delete files in there. It only limits access to the folder to your account, SYSTEM and Administrators. Other accounts on this Windows PC may no longer be able to open it. The LaLa panel and forms in DartRAD IDE work with Ollama. Library search is not installed.%n%nTo get library search as well: close LaLa, rename that folder (for example, to LaLa full) and run this setup once more. If you want to keep using the LaLa that is there, run Instalar.cmd inside the renamed folder.
pt.LaLaAlheiaSeguir=%n%nOK continua a instalação. Cancelar volta à página dos componentes.
en.LaLaAlheiaSeguir=%n%nOK continues the installation. Cancel goes back to the components page.
pt.LaLaFullLink=O LaLa completo, com voz, instala-se à parte. Ver a página do LaLa
en.LaLaFullLink=The full LaLa, with voice, installs separately. See the LaLa page
pt.LaLaFullUrl=https://lala.vbcsoftsuite.com/pt/
en.LaLaFullUrl=https://lala.vbcsoftsuite.com/
pt.CompLaLaTools=Ferramentas do LaLa: Python {#PythonVersion}, uv {#UvVersion} e Ollama {#OllamaVersion} (só as que faltarem; até 2 GB)
en.CompLaLaTools=LaLa tools: Python {#PythonVersion}, uv {#UvVersion} and Ollama {#OllamaVersion} (only the missing ones; up to 2 GB)
pt.AssocRadproj=Abrir os projetos .radproj com o DartRAD IDE
en.AssocRadproj=Open .radproj projects with DartRAD IDE
pt.RunLaLa=Configurar o LaLa agora (abre uma consola: cria o ambiente Python e descarrega os modelos, perguntando antes de cada passo)
pt.SupportText=O DartRAD IDE é grátis. Se te for útil, podes apoiá-lo:
en.SupportText=DartRAD IDE is free. If it helps you, you can support it:
en.RunLaLa=Set up LaLa now (opens a console: creates the Python environment and downloads the models, asking before each step)
pt.LowRam=Este computador tem %1 GB de memória (RAM). O mínimo para o DartRAD IDE e o Flutter é 8 GB: vai funcionar, mas devagar.%n%nContinuar a instalação?
en.LowRam=This computer has %1 GB of memory (RAM). The minimum for DartRAD IDE and Flutter is 8 GB: it will work, but slowly.%n%nContinue the installation?
pt.DownloadFailed=Não consegui descarregar tudo:%n%n%1%nO DartRAD IDE instala-se na mesma. Continuar sem o que falhou?%n%n(Sim: instala o resto; pode correr este instalador de novo mais tarde para ir buscar o que faltou. Não: volta atrás para tentar outra vez.)
en.DownloadFailed=Some downloads failed:%n%n%1%nDartRAD IDE is installed anyway. Continue without what failed?%n%n(Yes: installs the rest; you can run this installer again later to get what is missing. No: goes back so you can try again.)
pt.BadSignature=o ficheiro descarregado não tem uma assinatura digital válida da Microsoft (%1); não foi executado
en.BadSignature=the downloaded file does not carry a valid Microsoft digital signature (%1); it was not run
pt.ExtractFailed=não consegui extrair o ficheiro descarregado
en.ExtractFailed=the downloaded file could not be extracted
pt.ToolSetupFailed=o instalador dela terminou com o código %1
en.ToolSetupFailed=its installer ended with code %1
pt.ToolSetupNotRun=o instalador dela não chegou a correr (%1)
en.ToolSetupNotRun=its installer did not run (%1)
pt.Problems=O DartRAD IDE está instalado e pode ser usado. Estas ferramentas não ficaram instaladas:%n%n%1%nPode correr este instalador de novo para tentar outra vez.
en.Problems=DartRAD IDE is installed and can be used. These tools were not installed:%n%n%1%nYou can run this installer again to retry.
pt.Copia04Mantida=Ficou no computador uma cópia antiga do DartRAD (versão 0.4) em:%n%n%1%n%nO setup não a apaga sozinho e ela já não aparece na lista de aplicações do Windows. Se já não precisar dela, feche-a e apague a pasta acima no Explorador de Ficheiros.
en.Copia04Mantida=An old copy of DartRAD (version 0.4) is still on this computer, in:%n%n%1%n%nSetup does not delete it by itself, and it no longer shows in the Windows list of installed apps. If you no longer need it, close it and delete the folder above in File Explorer.
pt.NameGit=Git portátil (MinGit {#GitVersion})
en.NameGit=Portable Git (MinGit {#GitVersion})
pt.NameVS=Ferramentas C++ do Visual Studio
en.NameVS=Visual Studio C++ tools
pt.VSStillInstalling=As ferramentas de C++ ainda se estão a instalar na janela da Microsoft. O DartRAD IDE já está instalado. Para veres se já estão prontas, corre Ferramentas ▸ Flutter doctor no DartRAD IDE.
en.VSStillInstalling=The C++ tools are still being installed in the Microsoft window. DartRAD IDE is already installed. To see whether they are ready, run Tools ▸ Flutter doctor in DartRAD IDE.
pt.FlutterOk=Flutter encontrado em %1 (versão %2): não se descarrega.
en.FlutterOk=Flutter found in %1 (version %2): it will not be downloaded.
pt.FlutterOld=Flutter encontrado em %1 (versão %2), mais antigo do que o {#FlutterVersion} com que o IDE foi testado: recomenda-se descarregar o {#FlutterVersion}. Para usar o teu, desmarca o Flutter SDK.
pt.FlutterNewer=Flutter encontrado em %1 (versão %2): não se descarrega. Aviso: o IDE foi testado com o {#FlutterVersion}.
en.FlutterOld=Flutter found in %1 (version %2), older than the {#FlutterVersion} the IDE was tested with: downloading {#FlutterVersion} is recommended. To use yours, untick Flutter SDK.
en.FlutterNewer=Flutter found in %1 (version %2): it will not be downloaded. Note: the IDE was tested with {#FlutterVersion}.
pt.VSNoSdk=o Visual Studio tem as ferramentas de C++ mas não tem um Windows SDK. Não se descarregam as ferramentas (2 GB): no Visual Studio Installer, em Modificar, acrescenta um "Windows 11 SDK" (ou "Windows 10 SDK").
en.VSNoSdk=Visual Studio has the C++ tools but no Windows SDK. The tools (2 GB) are not downloaded: in the Visual Studio Installer, under Modify, add a "Windows 11 SDK" (or "Windows 10 SDK").
pt.VSNoCpp=há um Visual Studio sem a carga de C++. Não se descarregam as ferramentas (2 GB): no Visual Studio Installer, em Modificar, marca "Desenvolvimento para desktop com C++" (com um Windows SDK).
en.VSNoCpp=there is a Visual Studio without the C++ workload. The tools (2 GB) are not downloaded: in the Visual Studio Installer, under Modify, tick "Desktop development with C++" (with a Windows SDK).
pt.MemoFound=Encontrado neste computador (não se descarrega):
en.MemoFound=Found on this computer (not downloaded):
pt.MemoDownload=A descarregar antes de instalar:
en.MemoDownload=To download before installing:
pt.MemoTotal=Total a descarregar pelo setup: %1 MB
en.MemoTotal=Total for setup to download: %1 MB
pt.MemoNothing=Nada a descarregar.
en.MemoNothing=Nothing to download.
pt.MemoNotes=Por fazer à mão:
en.MemoNotes=To do by hand:
pt.Extracting=A instalar %1 (pode demorar uns minutos)…
en.Extracting=Installing %1 (this can take a few minutes)…
pt.NeedFlutter=O DartRAD IDE precisa do Flutter SDK para compilar e executar as apps (F9).%nNão encontrei o Flutter neste computador: corre este instalador de novo com o componente Flutter SDK (ou instala-o de flutter.dev) e indica o caminho do flutter.bat em Ferramentas ▸ Opções.
en.NeedFlutter=DartRAD IDE needs the Flutter SDK to build and run apps (F9).%nFlutter was not found on this computer: run this setup again with the Flutter SDK component (or install it from flutter.dev) and set the path of flutter.bat in Tools ▸ Options.
pt.NeedGit=• Git: o Flutter precisa dele e não o encontrei. Corre este instalador de novo com o componente Git portátil, ou instala-o com:%n    winget install --id Git.Git -e
en.NeedGit=• Git: Flutter needs it and it was not found. Run this setup again with the Portable Git component, or install it with:%n    winget install --id Git.Git -e
pt.NeedVS=• Ferramentas C++ do Visual Studio: precisas para compilar apps Windows. Corre este instalador de novo com esse componente (ou instala o Visual Studio Community com "Desenvolvimento para desktop com C++"). Para Android ou web não são precisas.
pt.NeedVSNoCpp=• Ferramentas C++ do Visual Studio: precisas delas para compilar apps Windows. Já tens um Visual Studio, mas sem a carga de C++: no Visual Studio Installer, em Modificar, marca "Desenvolvimento para desktop com C++" (com um Windows SDK). Para Android ou web não são precisas.
pt.NeedVSNoSdk=• Windows SDK: precisas dele para compilar apps Windows. O teu Visual Studio já tem as ferramentas de C++: no Visual Studio Installer, em Modificar, acrescenta um "Windows 11 SDK" (ou "Windows 10 SDK"). Para Android ou web não é preciso.
en.NeedVS=• Visual Studio C++ tools: needed to build Windows apps. Run this setup again with that component (or install Visual Studio Community with "Desktop development with C++"). Not needed for Android or web.
en.NeedVSNoCpp=• Visual Studio C++ tools: needed to build Windows apps. You already have a Visual Studio, but without the C++ workload: in the Visual Studio Installer, under Modify, tick "Desktop development with C++" (with a Windows SDK). Not needed for Android or web.
en.NeedVSNoSdk=• Windows SDK: needed to build Windows apps. Your Visual Studio already has the C++ tools: in the Visual Studio Installer, under Modify, add a "Windows 11 SDK" (or "Windows 10 SDK"). Not needed for Android or web.
pt.Missing=O DartRAD IDE está instalado. Para compilar as apps falta ainda:%n%n
en.Missing=DartRAD IDE is installed. To build apps you still need:%n%n
pt.MissingEnd=%n%nDepois, Ferramentas ▸ Flutter doctor no DartRAD IDE confirma se está tudo.
en.MissingEnd=%n%nThen Tools ▸ Flutter doctor in DartRAD IDE checks everything.

[Types]
Name: "default"; Description: "{cm:TypeDefault}"
Name: "all"; Description: "{cm:TypeAll}"
Name: "min"; Description: "{cm:TypeMin}"
Name: "custom"; Description: "{cm:TypeCustom}"; Flags: iscustom

[Components]
; m3-lancamento-22: o LaLa do IDE é um só componente. Quem tinha a escolha completa numa versão anterior fica com "lala"
; escolhido (o Inno guarda os dois nomes); do que já lá está não se apaga nada. O LaLa completo instala-se à parte.
Name: "main"; Description: "{cm:CompMain}"; Types: default all min custom; Flags: fixed
Name: "flutter"; Description: "{cm:CompFlutter}"; Types: default all; ExtraDiskSpaceRequired: 3500000000
Name: "git"; Description: "{cm:CompGit}"; Types: default all; ExtraDiskSpaceRequired: 300000000
Name: "vsbuild"; Description: "{cm:CompVS}"; Types: all; ExtraDiskSpaceRequired: 7000000000
Name: "lala"; Description: "{cm:CompLaLa}"; Types: all
Name: "lala\tools"; Description: "{cm:CompLaLaTools}"; Types: all; ExtraDiskSpaceRequired: 5200000000

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "assoc"; Description: "{cm:AssocRadproj}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#Release}\*"; DestDir: "{app}"; Components: main; Flags: ignoreversion recursesubdirs createallsubdirs
; LaLa, ao lado do DartRAD, e as bibliotecas (sem os .git das descargas).
; P4 (épico LaLa só para o IDE, 18/12): a 1.3 já não instala a interface, a ponte nem os .cmd do LaLa;
; numa atualização ficam no disco (o log refeito já não os conhece).
; m3-lancamento-23 (escolha do Líder, 20/12): numa pasta LaLa que não é nossa não se copia nem se escreve nada, e o
; setup avisa antes de copiar e no fim. Numa nossa, os ficheiros saem pelo log, como sempre.
Source: "{#LaLaSrc}\*"; DestDir: "{code:SuiteDir}\LaLa"; Components: lala; Excludes: "\gui\jarvis_gui.pyw,\ponte,\Abrir LaLa.cmd,\LaLa remoto.cmd"; Check: not LaLaEraAlheia; Flags: ignoreversion recursesubdirs createallsubdirs
; lala-1-1-3: as bibliotecas (acervos com BIBLIOTECA.json e índices já feitos) vêm num pacote à
; parte, feito pelo preparar_biblioteca.ps1. O atualizar_biblioteca.ps1 ([Run]) instala-o: substitui só
; as do setup e só se forem mais novas, com o índice antigo ao lado (.anterior); as do utilizador ficam.
Source: "{#BibPacote}\*"; DestDir: "{tmp}\biblioteca"; Components: lala; Check: not LaLaEraAlheia; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "atualizar_biblioteca.ps1"; DestDir: "{code:SuiteDir}\LaLa"; Components: lala; Check: not LaLaEraAlheia; Flags: ignoreversion
Source: "registar_biblioteca.ps1"; DestDir: "{code:SuiteDir}\LaLa"; Components: lala; Check: not LaLaEraAlheia; Flags: ignoreversion
Source: "FONTES_DA_BIBLIOTECA.txt"; DestDir: "{code:SuiteDir}\LaLa\acervo"; Components: lala; Check: not LaLaEraAlheia; Flags: ignoreversion
; Os requisitos ficam também na pasta do programa.
Source: "requisitos.pt.txt"; DestDir: "{app}"; DestName: "REQUISITOS.txt"; Languages: pt; Flags: ignoreversion
Source: "requisitos.en.txt"; DestDir: "{app}"; DestName: "REQUIREMENTS.txt"; Languages: en; Flags: ignoreversion
Source: "LICENCAS_TERCEIROS.txt"; DestDir: "{app}"; DestName: "THIRD-PARTY.txt"; Flags: ignoreversion
; Só para o setup (não é instalado): confirma a assinatura do instalador da Microsoft.
Source: "verificar_assinatura.ps1"; Flags: dontcopy

#ifdef SetupVerdadeiro
[InstallDelete]
; Renomear para «DartRAD IDE»: a atualização tira os atalhos com o nome antigo (só os nossos).
Type: files; Name: "{group}\{#AppNameAntigo}.lnk"; Check: not VerificationMode
Type: files; Name: "{group}\{cm:UninstallProgram,{#AppNameAntigo}}.lnk"; Check: not VerificationMode
Type: files; Name: "{autodesktop}\{#AppNameAntigo}.lnk"; Check: not VerificationMode
#endif

[Icons]
; Nenhum atalho, associação nem registo no modo de verificação (Check: not VerificationMode).
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"; Check: not VerificationMode
; P4: a 1.3 já não instala o «Abrir LaLa.cmd»; o atalho só se cria se o ficheiro já lá estiver (atualização de
; quem o tinha), para uma instalação nova não ficar com um atalho partido (achado da Segurança, 18/12).
Name: "{group}\LaLa"; Filename: "{code:SuiteDir}\LaLa\Abrir LaLa.cmd"; WorkingDir: "{code:SuiteDir}\LaLa"; IconFilename: "{code:SuiteDir}\LaLa\gui\jarvis.ico"; Components: lala; Check: not VerificationMode and not LaLaEraAlheia and AbrirLaLaExiste
Name: "{group}\Configurar o LaLa"; Filename: "{code:SuiteDir}\LaLa\Configurar LaLa.cmd"; WorkingDir: "{code:SuiteDir}\LaLa"; Components: lala; Check: not VerificationMode and not LaLaEraAlheia
Name: "{group}\{cm:UninstallProgram,{#AppName}}"; Filename: "{uninstallexe}"; Check: not VerificationMode
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon; Check: not VerificationMode

[Registry]
Root: HKA; Subkey: "Software\Classes\.radproj"; ValueType: string; ValueName: ""; ValueData: "DartRAD.Project"; Flags: uninsdeletevalue uninsdeletekeyifempty; Tasks: assoc; Check: not VerificationMode
Root: HKA; Subkey: "Software\Classes\DartRAD.Project"; ValueType: string; ValueName: ""; ValueData: "Projeto DartRAD"; Flags: uninsdeletekey; Tasks: assoc; Check: not VerificationMode
Root: HKA; Subkey: "Software\Classes\DartRAD.Project\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\{#AppExe},0"; Tasks: assoc; Check: not VerificationMode
Root: HKA; Subkey: "Software\Classes\DartRAD.Project\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\{#AppExe}"" ""%1"""; Tasks: assoc; Check: not VerificationMode

[Run]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{code:SuiteDir}\LaLa\atualizar_biblioteca.ps1"" -Pacote ""{tmp}\biblioteca"" -Acervo ""{code:SuiteDir}\LaLa\acervo"" -Rag ""{localappdata}\DartRAD\lala\rag"""; Components: lala; Flags: runhidden waituntilterminated; Check: not VerificationMode and not LaLaEraAlheia
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{code:SuiteDir}\LaLa\registar_biblioteca.ps1"" -Acervo ""{code:SuiteDir}\LaLa\acervo"" -Perfil ""{localappdata}\DartRAD\lala"" -Registo ""{localappdata}\DartRAD\setup-biblioteca.log"""; Components: lala; Flags: runhidden waituntilterminated; Check: not VerificationMode and not LaLaEraAlheia
Filename: "{code:SuiteDir}\LaLa\Configurar LaLa.cmd"; WorkingDir: "{code:SuiteDir}\LaLa"; Description: "{cm:RunLaLa}"; Components: lala; Check: not LaLaEraAlheia; Flags: postinstall shellexec skipifsilent
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; O que o Flutter e o LaLa criam depois de instalados (caches, ambiente Python). Os dados do LaLa
; (conversas, memória, índices) ficam em %USERPROFILE%\.openjarvis e não são apagados. O Python,
; o uv, o Ollama e as ferramentas C++ ficam (são programas próprios, com desinstalador deles).
Type: filesandordirs; Name: "{app}\flutter"
; Criado pelo [Code] (WriteFoundFlutter), por isso não está no registo da desinstalação.
Type: files; Name: "{app}\flutter_encontrado.txt"
Type: filesandordirs; Name: "{app}\git"
; O {pasta-mãe}\LaLa NUNCA sai inteira (m3-lancamento-9, Segurança §7/§7.1): o Inno remove ficheiro a
; ficheiro o que instalou; os __pycache__ e a venv nossa saem por código (CurUninstallStepChanged), só com
; o marcador .dartrad-lala. Aqui só as pastas que ficarem vazias.
; Escrito pelo registar_biblioteca.ps1 (não instalado pelo Inno): sai por nome exato (lala-ide-1-3-3).
Type: files; Name: "{localappdata}\DartRAD\setup-biblioteca.log"
Type: dirifempty; Name: "{code:SuiteDir}\LaLa\acervo"
Type: dirifempty; Name: "{code:SuiteDir}\LaLa"
Type: dirifempty; Name: "{code:SuiteDir}"

; A pasta de instalação só para quem instala (achado H3 da revisão de segurança 1.0).
#include "proteger_pasta.iss"

[Code]
type
  TMemoryStatusEx = record
    dwLength: DWORD;
    dwMemoryLoad: DWORD;
    ullTotalPhys: Int64;
    ullAvailPhys: Int64;
    ullTotalPageFile: Int64;
    ullAvailPageFile: Int64;
    ullTotalVirtual: Int64;
    ullAvailVirtual: Int64;
    ullAvailExtendedVirtual: Int64;
  end;

function GlobalMemoryStatusEx(var lpBuffer: TMemoryStatusEx): BOOL;
  external 'GlobalMemoryStatusEx@kernel32.dll stdcall';

var
  DownloadPage: TDownloadWizardPage;
  { O que se pede nesta instalação: nome para as mensagens, endereço, ficheiro na pasta temporária, SHA-256. }
  WantName, WantUrl, WantFile, WantSha: TArrayOfString;
  Problems: String;   { o que falhou nesta instalação, uma linha por ferramenta }
  NowName: String;    { o nome da ferramenta que se está a descarregar, para a página (em vez do URL) }
  VerificationRefused: String; { no modo de verificação: o que o setup ia descarregar (e por isso pára) }
  WantMB: Integer;    { o total das descargas pedidas, em MB }
  FoundText: String;  { o que já existe e não se descarrega, uma linha por ferramenta (com a pasta) }
  NotesText: String;  { o que o utilizador tem de fazer à mão (Visual Studio sem C++ ou sem SDK) }
  Copia04: String;    { m3-lancamento-13: a pasta da cópia da 0.4 que ficou (avisa-se no fim) }
  ComponentsSeen: Boolean; { a página dos componentes já apareceu (numa instalação silenciosa não aparece) }
  FlutterLabel: TNewStaticText; { na página dos componentes: o Flutter que se encontrou }

{ O modo de verificação da candidata (installer\verificar_candidata.ps1): só pelo parâmetro
  /VERIFICACAO, nunca por uma página. Instala os ficheiros e mais nada: sem atalhos, associação,
  registo de desinstalação, PATH, LaLa nem descargas, e sem desinstalar outra cópia. }
function VerificationMode: Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 1 to ParamCount do
    if CompareText(ParamStr(I), '/VERIFICACAO') = 0 then Result := True;
end;

{ True nos setups de teste das descargas (ver TesteUrl no topo): pede-as mesmo que a ferramenta
  já exista. }
function ForceDownloads: Boolean;
begin
#ifdef TesteUrl
  Result := True;
#else
  Result := False;
#endif
end;

procedure Problem(const Name, Reason: String);
begin
  Log('PROBLEMA: ' + Name + ': ' + Reason);
  Problems := Problems + '  • ' + Name + ': ' + Reason + #13#10;
end;

{ A pasta da suite: a pasta-mãe da do DartRAD (C:\VBC SoftSuite). }
function SuiteDir(Param: String): String;
begin
  Result := ExtractFileDir(ExpandConstant('{app}'));
end;

function InPath(const Exe: String): Boolean;
begin
  Result := FileSearch(Exe, GetEnv('PATH')) <> '';
end;

{ ---- Deteção das ferramentas que já existem. Só se leem ficheiros e o registo: nada do PATH se
  executa (o flutter.bat encontrado nunca corre; a versão vem dos ficheiros do SDK). ---- }

{ O número N (0, 1, 2) de uma versão "3.47.8", sem o que vier depois de "-" ou "+"; -1 se não for
  um número. }
function VersionPart(V: String; N: Integer): Integer;
var
  P, I: Integer;
begin
  P := Pos('-', V);
  if P > 0 then V := Copy(V, 1, P - 1);
  P := Pos('+', V);
  if P > 0 then V := Copy(V, 1, P - 1);
  for I := 1 to N do
  begin
    P := Pos('.', V);
    if P = 0 then V := '' else V := Copy(V, P + 1, Length(V));
  end;
  P := Pos('.', V);
  if P > 0 then V := Copy(V, 1, P - 1);
  Result := StrToIntDef(Trim(V), -1);
end;

{ V é igual ou mais nova do que Min. Uma versão que não se consegue ler conta como mais antiga. }
function VersionAtLeast(const V, Min: String): Boolean;
var
  I, A, B: Integer;
begin
  Result := False;
  if VersionPart(V, 0) < 0 then Exit;
  for I := 0 to 2 do
  begin
    A := VersionPart(V, I);
    if A < 0 then A := 0;
    B := VersionPart(Min, I);
    if B < 0 then B := 0;
    if A > B then
    begin
      Result := True;
      Exit;
    end;
    if A < B then Exit;
  end;
  Result := True;
end;

{ O texto entre aspas a seguir a "Key" num JSON simples (sem o interpretar todo). }
function JsonString(const Text, Key: String): String;
var
  P: Integer;
  T: String;
begin
  Result := '';
  P := Pos('"' + Key + '"', Text);
  if P = 0 then Exit;
  T := Copy(Text, P + Length(Key) + 2, 200);
  P := Pos('"', T);
  if P = 0 then Exit;
  T := Copy(T, P + 1, 200);
  P := Pos('"', T);
  if P = 0 then Exit;
  Result := Copy(T, 1, P - 1);
end;

{ A versão de um SDK do Flutter, lida dos ficheiros dele: bin\cache\flutter.version.json
  (frameworkVersion) ou, nos mais antigos, o ficheiro "version". '' se não houver. }
function FlutterVersionOf(const Sdk: String): String;
var
  S: AnsiString;
  Lines: TArrayOfString;
begin
  Result := '';
  if LoadStringFromFile(AddBackslash(Sdk) + 'bin\cache\flutter.version.json', S) then
    Result := Trim(JsonString(String(S), 'frameworkVersion'));
  if (Result = '') and LoadStringsFromFile(AddBackslash(Sdk) + 'version', Lines) then
    if GetArrayLength(Lines) > 0 then Result := Trim(Lines[0]);
  if (Length(Result) > 40) or (VersionPart(Result, 0) < 0) then Result := '';
end;

function IsFlutterSdk(const Dir: String): Boolean;
begin
  Result := (Dir <> '') and FileExists(AddBackslash(Dir) + 'bin\flutter.bat');
end;

var
  FlutterDetected: Boolean;
  FlutterOtherDir: String;  { um SDK fora da pasta do DartRAD, ou '' }
  FlutterOtherVer: String;  { a versão dele, ou '' se não se leu }
  FlutterOtherOk: Boolean;  { a versão chega para o IDE }

{ Procura um SDK do Flutter fora da pasta do DartRAD: FLUTTER_ROOT, a pasta real do flutter.bat do
  PATH (a pasta-mãe de bin, se tiver bin\flutter.bat: um atalho ou "shim" noutra pasta não conta) e
  os sítios do costume. O primeiro que exista ganha. }
procedure DetectFlutter;
var
  Cands: TArrayOfString;
  Bat, Dir: String;
  I: Integer;
begin
  if FlutterDetected then Exit;
  FlutterDetected := True;
  SetArrayLength(Cands, 5);
  Cands[0] := GetEnv('FLUTTER_ROOT');
  Bat := FileSearch('flutter.bat', GetEnv('PATH'));
  if Bat <> '' then Cands[1] := ExtractFileDir(ExtractFileDir(Bat));
  Cands[2] := ExpandConstant('{%USERPROFILE}\flutter');
  Cands[3] := 'C:\flutter';
  Cands[4] := 'C:\src\flutter';
  for I := 0 to GetArrayLength(Cands) - 1 do
  begin
    Dir := RemoveBackslashUnlessRoot(Trim(Cands[I]));
    { Um caminho de rede (\\servidor\... ou \\?\UNC\...) não conta: o IDE correria um flutter.bat de
      outra máquina (LOW da Segurança, 10/12; o Produto recusa o mesmo no flutter_encontrado.txt). }
    if Copy(Dir, 1, 2) = '\\' then
    begin
      Log('Flutter: caminho de rede ignorado: ' + Dir);
      Continue;
    end;
    if IsFlutterSdk(Dir) then
    begin
      FlutterOtherDir := Dir;
      FlutterOtherVer := FlutterVersionOf(Dir);
      FlutterOtherOk := VersionAtLeast(FlutterOtherVer, '{#FlutterMinVersion}');
      Log('Flutter encontrado: ' + Dir + ' (versão ' + FlutterOtherVer + '; mínima {#FlutterMinVersion}; chega: ' +
        IntToStr(Ord(FlutterOtherOk)) + ')');
      Exit;
    end;
  end;
  Log('Flutter: nenhum SDK fora da pasta do DartRAD.');
end;

function FlutterFound: Boolean;
begin
  DetectFlutter;
  Result := FileExists(ExpandConstant('{app}\flutter\bin\flutter.bat')) or (FlutterOtherDir <> '');
end;

{ O primeiro destes ficheiros que exista, ou ''. }
function FirstFile(const A, B, C, D: String): String;
begin
  Result := '';
  if (A <> '') and FileExists(A) then Result := A
  else if (B <> '') and FileExists(B) then Result := B
  else if (C <> '') and FileExists(C) then Result := C
  else if (D <> '') and FileExists(D) then Result := D;
end;

function GitPath: String;
begin
  Result := FileSearch('git.exe', GetEnv('PATH'));
  if Result = '' then
    Result := FirstFile(ExpandConstant('{app}\git\cmd\git.exe'), ExpandConstant('{commonpf64}\Git\cmd\git.exe'),
      ExpandConstant('{localappdata}\Programs\Git\cmd\git.exe'), '');
end;

function GitFound: Boolean;
begin
  Result := GitPath <> '';
end;

{ Só o 3.12 ou o 3.13 contam: um py.exe no PATH pode ser só de um 3.11, onde a voz do LaLa não
  instala (o av 19 não tem roda para ele). Sem um destes dois, o setup descarrega o 3.12. }
function PythonPath: String;
begin
  Result := FirstFile(ExpandConstant('{localappdata}\Programs\Python\Python312\python.exe'),
    ExpandConstant('{localappdata}\Programs\Python\Python313\python.exe'),
    ExpandConstant('{commonpf64}\Python312\python.exe'), ExpandConstant('{commonpf64}\Python313\python.exe'));
end;

function PythonFound: Boolean;
begin
  Result := PythonPath <> '';
end;

function UvPath: String;
begin
  Result := FileSearch('uv.exe', GetEnv('PATH'));
  if Result = '' then Result := FirstFile(ExpandConstant('{%USERPROFILE}\.local\bin\uv.exe'), '', '', '');
end;

function UvFound: Boolean;
begin
  Result := UvPath <> '';
end;

function OllamaPath: String;
begin
  Result := FileSearch('ollama.exe', GetEnv('PATH'));
  if Result = '' then Result := FirstFile(ExpandConstant('{localappdata}\Programs\Ollama\ollama.exe'), '', '', '');
end;

function OllamaFound: Boolean;
begin
  Result := OllamaPath <> '';
end;

{ A primeira pasta de instalação que o vswhere dá com estes requisitos ('' = qualquer Visual Studio
  ou Build Tools). O vswhere é o do Visual Studio Installer, em Program Files, nunca o do PATH. }
function VsWhereFirst(const Requires: String): String;
var
  VsWhere, Tmp, Req: String;
  Code: Integer;
  Lines: TArrayOfString;
begin
  Result := '';
  VsWhere := ExpandConstant('{commonpf32}\Microsoft Visual Studio\Installer\vswhere.exe');
  if not FileExists(VsWhere) then Exit;
  Tmp := ExpandConstant('{tmp}\vswhere.txt');
  DeleteFile(Tmp);
  Req := '';
  if Requires <> '' then Req := ' -requires ' + Requires;
  if Exec(ExpandConstant('{cmd}'), '/C ""' + VsWhere + '" -products *' + Req + ' -property installationPath > "' + Tmp + '""',
          '', SW_HIDE, ewWaitUntilTerminated, Code) then
    if LoadStringsFromFile(Tmp, Lines) then
      if GetArrayLength(Lines) > 0 then Result := Trim(Lines[0]);
end;

{ Um Windows SDK (10 ou 11; os dois registam-se em v10.0) com a pasta Include. É o que o Flutter
  procura para compilar apps Windows. }
function WindowsSdkDir: String;
var
  Dir: String;
begin
  Result := '';
  if not RegQueryStringValue(HKLM32, 'SOFTWARE\Microsoft\Microsoft SDKs\Windows\v10.0', 'InstallationFolder', Dir) then
    if not RegQueryStringValue(HKLM64, 'SOFTWARE\Microsoft\Microsoft SDKs\Windows\v10.0', 'InstallationFolder', Dir) then
      Exit;
  if DirExists(AddBackslash(Dir) + 'Include') then Result := RemoveBackslashUnlessRoot(Dir);
end;

const
  VSNone = 0;     { nenhum Visual Studio: descarregam-se as Build Tools }
  VSNoCpp = 1;    { Visual Studio sem a carga de C++: o utilizador acrescenta-a }
  VSNoSdk = 2;    { com C++ mas sem Windows SDK: o utilizador acrescenta o SDK }
  VSReady = 3;

var
  VSDir: String;  { a pasta do Visual Studio com C++, para a página-resumo }

function VSState: Integer;
begin
  VSDir := VsWhereFirst('Microsoft.VisualStudio.Component.VC.Tools.x86.x64');
  if VSDir <> '' then
  begin
    if WindowsSdkDir <> '' then Result := VSReady else Result := VSNoSdk;
  end
  else if VsWhereFirst('') <> '' then
    Result := VSNoCpp
  else
    Result := VSNone;
  Log('Visual Studio: estado ' + IntToStr(Result) + ' (0 nenhum, 1 sem C++, 2 sem Windows SDK, 3 pronto) ' + VSDir);
end;

{ O Visual Studio está pronto para compilar apps Windows: C++ e um Windows SDK. }
function VSCppFound: Boolean;
begin
  Result := VSState = VSReady;
end;

{ m3-lancamento-24: o que falta do C++, para a mensagem do fim. Só sem nenhum Visual Studio é que correr o setup de novo
  resolve; nos outros casos diz-se o que fazer no Visual Studio Installer. }
function VSEmFalta: String;
begin
  Result := '';
  case VSState of
    VSNone: Result := CustomMessage('NeedVS');
    VSNoCpp: Result := CustomMessage('NeedVSNoCpp');
    VSNoSdk: Result := CustomMessage('NeedVSNoSdk');
  end;
end;

{ Memória física em GB (0 se não se souber). }
function RamGB: Integer;
var
  M: TMemoryStatusEx;
begin
  Result := 0;
  M.dwLength := 64;
  if GlobalMemoryStatusEx(M) then
    Result := Round(M.ullTotalPhys / 1073741824.0);
end;

function InitializeSetup: Boolean;
var
  Gb: Integer;
begin
  Result := True;
  if VerificationMode then
    Log('MODO DE VERIFICAÇÃO (/VERIFICACAO): sem atalhos, associação, registo de desinstalação, PATH nem descargas.');
  Gb := RamGB;
  if (Gb > 0) and (Gb < 8) and not WizardSilent then
    Result := MsgBox(FmtMessage(CustomMessage('LowRam'), [IntToStr(Gb)]), mbConfirmation, MB_YESNO) = IDYES;
end;

function OnDownloadProgress(const Url, FileName: String; const Progress, ProgressMax: Int64): Boolean;
begin
  if NowName <> '' then DownloadPage.Msg2Label.Caption := NowName;
  Result := True;
end;

procedure SupportLinkClick(Sender: TObject);
var
  Code: Integer;
begin
  ShellExec('open', '{#SupportUrl}', '', '', SW_SHOWNORMAL, ewNoWait, Code);
end;

{ Último ecrã: uma linha de texto e a ligação para a página de apoios. Sem caixa de marcar. }
procedure AddSupportLink;
var
  Txt, Link: TNewStaticText;
begin
  Txt := TNewStaticText.Create(WizardForm);
  Txt.Parent := WizardForm.FinishedPage;
  Txt.Left := WizardForm.FinishedLabel.Left;
  Txt.Top := WizardForm.FinishedPage.ClientHeight - ScaleY(44);
  Txt.Width := WizardForm.FinishedLabel.Width;
  Txt.Caption := CustomMessage('SupportText');
  Link := TNewStaticText.Create(WizardForm);
  Link.Parent := WizardForm.FinishedPage;
  Link.Left := Txt.Left;
  Link.Top := Txt.Top + ScaleY(18);
  Link.Caption := '{#SupportUrlText}';
  Link.Cursor := crHand;
  Link.Font.Color := clBlue;
  Link.Font.Style := [fsUnderline];
  Link.OnClick := @SupportLinkClick;
end;

procedure LaLaLinkClick(Sender: TObject);
var
  Code: Integer;
begin
  ShellExec('open', CustomMessage('LaLaFullUrl'), '', '', SW_SHOWNORMAL, ewNoWait, Code);
end;

{ m3-lancamento-22 (decisão de 18/12): no lugar da opção "LaLa completo", uma ligação por baixo da lista dos
  componentes. A lista encolhe para lhe dar lugar; o FlutterLabel, quando aparece, fica entre as duas. }
procedure AddLaLaLink;
var
  Link: TNewStaticText;
begin
  WizardForm.ComponentsList.Height := WizardForm.ComponentsList.Height - ScaleY(22);
  Link := TNewStaticText.Create(WizardForm);
  Link.Parent := WizardForm.SelectComponentsPage;
  Link.Left := WizardForm.ComponentsList.Left;
  Link.Top := WizardForm.ComponentsList.Top + WizardForm.ComponentsList.Height + ScaleY(4);
  Link.Caption := CustomMessage('LaLaFullLink');
  Link.Cursor := crHand;
  Link.Font.Color := clBlue;
  Link.Font.Style := [fsUnderline];
  Link.Anchors := [akLeft, akBottom];
  Link.OnClick := @LaLaLinkClick;
end;

{ m3-lancamento-8 / HIGH de 10/12: a única pasta antiga que o setup desinstala é a da 0.4. }
function PastaDa04(const Dir: String): Boolean;
begin
  Result := CompareText(RemoveBackslashUnlessRoot(Dir),
    ExpandConstant('{localappdata}\Programs\DartRAD')) = 0;
end;

{ Uma pasta com o Flutter, o Git ou o LaLa ao lado nunca é desinstalada pelo setup. }
function PastaComFerramentas(const Dir: String): Boolean;
var
  D: String;
begin
  D := RemoveBackslashUnlessRoot(Dir);
  Result := DirExists(D + '\flutter') or DirExists(D + '\git') or DirExists(ExtractFileDir(D) + '\LaLa');
end;

procedure InitializeWizard;
begin
  { A 0.4 não fica em %LOCALAPPDATA%\Programs: passa para a pasta nova (UsePreviousAppDir=yes). }
  if PastaDa04(WizardForm.DirEdit.Text) then
#ifdef SetupVerdadeiro
    WizardForm.DirEdit.Text := ExpandConstant('{sd}\{#Suite}\DartRAD IDE');
#else
    WizardForm.DirEdit.Text := ExpandConstant('{sd}\{#Suite}\{#AppName}');
#endif
  DownloadPage := CreateDownloadPage(SetupMessage(msgWizardPreparing), SetupMessage(msgPreparingDesc), @OnDownloadProgress);
  { Nunca o URL: o nome do ficheiro como reserva, e o da ferramenta em OnDownloadProgress. }
  DownloadPage.ShowBaseNameInsteadOfUrl := True;
  AddSupportLink;
  AddLaLaLink;
  FlutterLabel := TNewStaticText.Create(WizardForm);
  FlutterLabel.Parent := WizardForm.SelectComponentsPage;
  FlutterLabel.Left := WizardForm.ComponentsList.Left;
  FlutterLabel.Width := WizardForm.ComponentsList.Width;
  FlutterLabel.Height := ScaleY(36);
  FlutterLabel.AutoSize := False;
  FlutterLabel.WordWrap := True;
  FlutterLabel.Visible := False;
end;

procedure Want(const Name, Url, FileName, Sha: String; const MB: Integer);
var
  N: Integer;
begin
  N := GetArrayLength(WantFile);
  SetArrayLength(WantName, N + 1);
  SetArrayLength(WantUrl, N + 1);
  SetArrayLength(WantFile, N + 1);
  SetArrayLength(WantSha, N + 1);
  WantName[N] := Name;
  WantUrl[N] := Url;
  WantFile[N] := FileName;
  WantSha[N] := Sha;
  WantMB := WantMB + MB;
end;

procedure Found(const What: String);
begin
  FoundText := FoundText + '      ' + What + #13#10;
end;

procedure Note(const Name, Reason: String);
begin
  NotesText := NotesText + '  • ' + Name + ': ' + Reason + #13#10;
end;

{ O Flutter da pasta do DartRAD já existe (reinstalação por cima). }
function FlutterInApp: Boolean;
begin
  Result := FileExists(ExpandConstant('{app}\flutter\bin\flutter.bat'));
end;

{ O que as opções escolhidas pedem e ainda não existe, o que se encontrou e o que fica para o
  utilizador fazer. A página-resumo (Pronto a instalar) mostra-o, e é a mesma lista que o
  NextButtonClick descarrega: nada se descarrega sem passar por ela. }
procedure BuildWants;
var
  Vs: Integer;
begin
  SetArrayLength(WantName, 0);
  SetArrayLength(WantUrl, 0);
  SetArrayLength(WantFile, 0);
  SetArrayLength(WantSha, 0);
  WantMB := 0;
  FoundText := '';
  NotesText := '';
  DetectFlutter;
  if WizardIsComponentSelected('flutter') then
  begin
    if FlutterInApp then
      Found('Flutter SDK: ' + ExpandConstant('{app}\flutter'))
    else if FlutterOtherOk and not ComponentsSeen then
      { Sem a página dos componentes (instalação silenciosa): o Flutter que já existe e chega fica. }
      Found('Flutter SDK ' + FlutterOtherVer + ': ' + FlutterOtherDir)
    else
      Want('Flutter SDK {#FlutterVersion}', '{#FlutterUrl}', 'Flutter SDK {#FlutterVersion}.zip', '{#FlutterSha}', {#FlutterMB});
  end
  else if FlutterOtherDir <> '' then
    Found('Flutter SDK ' + FlutterOtherVer + ': ' + FlutterOtherDir);
  if WizardIsComponentSelected('git') then
  begin
    if ForceDownloads or not GitFound then
      Want(CustomMessage('NameGit'), '{#GitUrl}', 'Git (MinGit).zip', '{#GitSha}', {#GitMB})
    else
      Found('Git: ' + GitPath);
  end;
  if WizardIsComponentSelected('vsbuild') then
  begin
    if ForceDownloads then Vs := VSNone else Vs := VSState;
    case Vs of
      VSNone: Want(CustomMessage('NameVS'), '{#VSUrl}', 'Visual Studio Build Tools.exe', '', {#VSMB});
      VSNoCpp: Note(CustomMessage('NameVS'), CustomMessage('VSNoCpp'));
      VSNoSdk: Note(CustomMessage('NameVS'), CustomMessage('VSNoSdk'));
      VSReady: Found(CustomMessage('NameVS') + ': ' + VSDir + ' (Windows SDK: ' + WindowsSdkDir + ')');
    end;
  end;
  if WizardIsComponentSelected('lala\tools') then
  begin
    if ForceDownloads or not PythonFound then
      Want('Python {#PythonVersion}', '{#PythonUrl}', 'Python {#PythonVersion}.exe', '{#PythonSha}', {#PythonMB})
    else
      Found('Python: ' + PythonPath);
    if ForceDownloads or not UvFound then
      Want('uv {#UvVersion}', '{#UvUrl}', 'uv {#UvVersion}.zip', '{#UvSha}', {#UvMB})
    else
      Found('uv: ' + UvPath);
    if ForceDownloads or not OllamaFound then
      Want('Ollama {#OllamaVersion}', '{#OllamaUrl}', 'Ollama {#OllamaVersion}.exe', '{#OllamaSha}', {#OllamaMB})
    else
      Found('Ollama: ' + OllamaPath);
  end;
end;

{ O texto da página-resumo: o que se encontrou (pasta e versão), o que se descarrega e o total. }
function DownloadSummary(const NewLine, Space: String): String;
var
  I: Integer;
begin
  Result := '';
  if FoundText <> '' then
    Result := Result + CustomMessage('MemoFound') + NewLine + FoundText + NewLine;
  if GetArrayLength(WantName) = 0 then
    Result := Result + CustomMessage('MemoNothing') + NewLine
  else
  begin
    Result := Result + CustomMessage('MemoDownload') + NewLine;
    for I := 0 to GetArrayLength(WantName) - 1 do
      Result := Result + Space + WantName[I] + NewLine;
    Result := Result + FmtMessage(CustomMessage('MemoTotal'), [IntToStr(WantMB)]) + NewLine;
  end;
  if NotesText <> '' then
    Result := Result + NewLine + CustomMessage('MemoNotes') + NewLine + NotesText;
end;

function UpdateReadyMemo(Space, NewLine, MemoUserInfoInfo, MemoDirInfo, MemoTypeInfo,
  MemoComponentsInfo, MemoGroupInfo, MemoTasksInfo: String): String;
begin
  BuildWants;
  Result := MemoDirInfo + NewLine + NewLine + MemoTypeInfo + NewLine + NewLine + MemoComponentsInfo + NewLine + NewLine;
  if MemoGroupInfo <> '' then Result := Result + MemoGroupInfo + NewLine + NewLine;
  if MemoTasksInfo <> '' then Result := Result + MemoTasksInfo + NewLine + NewLine;
  Result := Result + DownloadSummary(NewLine, Space);
  Log('Página-resumo:' + #13#10 + DownloadSummary(#13#10, '      '));
end;

{ Na página dos componentes, a primeira vez: um Flutter que já existe e chega desmarca a componente;
  um mais antigo deixa-a marcada (recomendado) e diz como usar o dele. }
procedure CurPageChanged(CurPageID: Integer);
begin
  if (CurPageID <> wpSelectComponents) or ComponentsSeen then Exit;
  ComponentsSeen := True;
  DetectFlutter;
  if (FlutterOtherDir = '') or FlutterInApp then Exit;
  if FlutterOtherOk then
  begin
    WizardSelectComponents('!flutter');
    if VersionAtLeast('{#FlutterVersion}', FlutterOtherVer) then
      FlutterLabel.Caption := FmtMessage(CustomMessage('FlutterOk'), [FlutterOtherDir, FlutterOtherVer])
    else
      FlutterLabel.Caption := FmtMessage(CustomMessage('FlutterNewer'), [FlutterOtherDir, FlutterOtherVer]);
  end
  else if FlutterOtherVer = '' then
    FlutterLabel.Caption := FmtMessage(CustomMessage('FlutterOld'), [FlutterOtherDir, '?'])
  else
    FlutterLabel.Caption := FmtMessage(CustomMessage('FlutterOld'), [FlutterOtherDir, FlutterOtherVer]);
  WizardForm.ComponentsList.Height := WizardForm.ComponentsList.Height - ScaleY(40);
  FlutterLabel.Top := WizardForm.ComponentsList.Top + WizardForm.ComponentsList.Height + ScaleY(4);
  FlutterLabel.Visible := True;
end;

{ O ficheiro foi pedido NESTA passagem e está descarregado (e verificado). Um ficheiro que tenha
  ficado de uma tentativa anterior, com outras opções, não conta. }
function Downloaded(const FileName: String): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to GetArrayLength(WantFile) - 1 do
    if WantFile[I] = FileName then
      Result := FileExists(ExpandConstant('{tmp}\') + FileName);
end;

{ O instalador das ferramentas C++ não tem SHA-256 fixo: só serve se a assinatura Authenticode
  for válida e da Microsoft (verificar_assinatura.ps1). Se a verificação não puder correr, recusa.
  Detail fica com o que a verificação viu, para a mensagem. }
function MicrosoftSigned(const FileName: String; var Detail: String): Boolean;
var
  Code: Integer;
  Script, OutFile: String;
  Res: AnsiString;
begin
  Result := False;
  Detail := '';
  ExtractTemporaryFile('verificar_assinatura.ps1');
  Script := ExpandConstant('{tmp}\verificar_assinatura.ps1');
  OutFile := ExpandConstant('{tmp}\assinatura.txt');
  DeleteFile(OutFile);
  if not Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'),
       '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + Script + '" -Ficheiro "' + FileName +
       '" -Saida "' + OutFile + '"', '', SW_HIDE, ewWaitUntilTerminated, Code) then
  begin
    Detail := 'PowerShell: ' + SysErrorMessage(Code);
    Exit;
  end;
  if LoadStringFromFile(OutFile, Res) then Detail := Trim(String(Res));
  if Detail = '' then Detail := 'PowerShell: ' + IntToStr(Code);
  Result := Code = 0;
  Log('Assinatura de ' + FileName + ': ' + Detail);
end;

function LaLaDir: String; forward;
function LaLaAlheia: Boolean; forward;

{ Antes de instalar: descarrega o que as opções escolhidas precisam e ainda não existe. Cada
  ficheiro é pedido à parte, para uma falha não travar os outros, e é verificado pelo SHA-256 (o
  Inno recusa-o e não o deixa na pasta temporária se não bater certo) ou, no da Microsoft, pela assinatura.
  O que falhar é dito pelo nome da ferramenta; o DartRAD Studio instala-se na mesma. }
function NextButtonClick(CurPageID: Integer): Boolean;
var
  I: Integer;
  Failed, Detail, Reason: String;
  Aborted: Boolean;
begin
  Result := True;
  { m3-lancamento-23: avisa antes de copiar, para a pessoa poder parar. Cancelar fica na página dos componentes. }
  if (CurPageID = wpSelectComponents) and not WizardSilent and WizardIsComponentSelected('lala') and LaLaAlheia then
    Result := MsgBox(FmtMessage(CustomMessage('LaLaAlheia'), [LaLaDir]) + CustomMessage('LaLaAlheiaSeguir'),
      mbConfirmation, MB_OKCANCEL) = IDOK;
  if CurPageID <> wpReady then Exit;
  { A mesma lista que a página-resumo mostrou (refeita, para uma instalação silenciosa que não a viu). }
  BuildWants;
  Log('O que se descarrega:' + #13#10 + DownloadSummary(#13#10, '      '));
  { m3-lancamento-24: as notas (Visual Studio sem C++ ou sem SDK) não são falhas: estão na página-resumo e, no fim,
    no VSEmFalta. }
  Problems := '';
  if GetArrayLength(WantFile) = 0 then Exit;
  if VerificationMode then
  begin
    { Sem descargas: o PrepareToInstall pára a instalação com esta lista. }
    for I := 0 to GetArrayLength(WantName) - 1 do
      VerificationRefused := VerificationRefused + WantName[I] + '; ';
    Log('MODO DE VERIFICAÇÃO: ia descarregar ' + VerificationRefused + 'a instalação pára.');
    Exit;
  end;
  Failed := '';
  Aborted := False;
  DownloadPage.Show;
  try
    for I := 0 to GetArrayLength(WantFile) - 1 do
    begin
      if Aborted then Break;
      DeleteFile(ExpandConstant('{tmp}\') + WantFile[I]);
      DownloadPage.Clear;
      DownloadPage.Add(WantUrl[I], WantFile[I], WantSha[I]);
      NowName := WantName[I];
      DownloadPage.Msg2Label.Caption := NowName;
      Reason := '';
      try
        DownloadPage.Download;
      except
        if DownloadPage.AbortedByUser then
          Aborted := True
        else
          Reason := GetExceptionMessage;
      end;
      if (Reason = '') and not Aborted and (WantFile[I] = 'Visual Studio Build Tools.exe') then
        if not MicrosoftSigned(ExpandConstant('{tmp}\') + WantFile[I], Detail) then
          Reason := FmtMessage(CustomMessage('BadSignature'), [Detail]);
      if Reason <> '' then
      begin
        DeleteFile(ExpandConstant('{tmp}\') + WantFile[I]);
        Log('DESCARGA FALHOU: ' + WantName[I] + ' (' + WantUrl[I] + '): ' + Reason);
        Failed := Failed + '  • ' + WantName[I] + ': ' + Reason + #13#10;
      end;
    end;
  finally
    DownloadPage.Hide;
  end;
  if Aborted then
    Result := False
  else if Failed <> '' then
  begin
    { Numa instalação silenciosa com /SUPPRESSMSGBOXES não há a quem perguntar: continua (Sim). }
    Result := SuppressibleMsgBox(FmtMessage(CustomMessage('DownloadFailed'), [Failed]), mbConfirmation,
      MB_YESNO, IDYES) = IDYES;
    if Result then Problems := Problems + Failed;
  end;
end;

procedure Status(const What: String);
begin
  WizardForm.StatusLabel.Caption := FmtMessage(CustomMessage('Extracting'), [What]);
  WizardForm.FilenameLabel.Caption := '';
end;

{ Extrai um .zip com o tar.exe do Windows. }
function Unzip(const Zip, DestDir: String): Boolean;
var
  Code: Integer;
begin
  ForceDirectories(DestDir);
  Result := Exec(ExpandConstant('{sys}\tar.exe'), '-xf "' + Zip + '" -C "' + DestDir + '"', '', SW_HIDE,
    ewWaitUntilTerminated, Code) and (Code = 0);
end;

{ Junta Dir ao PATH do utilizador (HKCU\Environment), se ainda lá não estiver. }
procedure AddToUserPath(const Dir: String);
var
  Path: String;
begin
  if VerificationMode then Exit;
  if not RegQueryStringValue(HKCU, 'Environment', 'Path', Path) then Path := '';
  if Pos(';' + Uppercase(Dir) + ';', ';' + Uppercase(Path) + ';') > 0 then Exit;
  if (Path <> '') and (Copy(Path, Length(Path), 1) <> ';') then Path := Path + ';';
  RegWriteExpandStringValue(HKCU, 'Environment', 'Path', Path + Dir);
end;

procedure RemoveFromUserPath(const Dir: String);
var
  Path: String;
  P: Integer;
begin
  if not RegQueryStringValue(HKCU, 'Environment', 'Path', Path) then Exit;
  Path := ';' + Path + ';';
  P := Pos(';' + Uppercase(Dir) + ';', Uppercase(Path));
  if P = 0 then Exit;
  Delete(Path, P, Length(Dir) + 1);
  RegWriteExpandStringValue(HKCU, 'Environment', 'Path', Copy(Path, 2, Length(Path) - 2));
end;

{ O "Configurar o LaLa": corre o Instalar.cmd do LaLa com as ferramentas acabadas de instalar no
  PATH (o desta sessão ainda não as vê). }
procedure WriteLaLaLauncher;
var
  S: String;
begin
  S := '@echo off' + #13#10 +
    'rem Feito pelo instalador do DartRAD Studio: o Instalar.cmd do LaLa com o Python, o uv e o' + #13#10 +
    'rem Ollama no PATH (acabados de instalar, o Windows ainda nao os mostra a esta consola).' + #13#10 +
    'set "PATH=%LOCALAPPDATA%\Programs\Python\Launcher;%LOCALAPPDATA%\Programs\Python\Python312;' +
    '%LOCALAPPDATA%\Programs\Python\Python312\Scripts;%USERPROFILE%\.local\bin;' +
    '%LOCALAPPDATA%\Programs\Ollama;%PATH%"' + #13#10 +
    'rem O LaLa do IDE e sempre o perfil DartRAD (m3-lancamento-22); o Instalar.ps1 do LaLa le-o.' + #13#10 +
    'set "DARTRAD_LALA_PERFIL=DartRAD"' + #13#10 +
    'call "%~dp0Instalar.cmd"' + #13#10;
  SaveStringToFile(SuiteDir('') + '\LaLa\Configurar LaLa.cmd', S, False);
end;

{ Uma versão anterior noutra pasta (a 0.4 ia para %LOCALAPPDATA%\Programs\DartRAD) fica onde está:
  m3-lancamento-13 (decisão (a), 19/12) o setup não corre o desinstalador dela, que não tem assinatura nem
  hash conhecido. Regista-se no log e, no fim, avisa-se que a pasta da cópia antiga se apaga à mão: com o mesmo
  AppId, a chave de desinstalação da 0.4 é reescrita por esta instalação e já não aparece nas aplicações (VM, 19/12).
  O registo de desinstalação é escrito no fim desta instalação e fica a apontar para a pasta nova. }
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Key, OldDir: String;
  I: Integer;
begin
  { Antes de copiar seja o que for: a pasta só para esta conta, o SYSTEM e os Administradores. }
  { O mesmo sem depender do NextButtonClick (numa instalação silenciosa): nada a descarregar. }
  if VerificationMode then
  begin
    { A mesma lista da página-resumo, no registo: o que se encontrou e o que se descarregaria. }
    BuildWants;
    Log('MODO DE VERIFICAÇÃO, página-resumo:' + #13#10 + DownloadSummary(#13#10, '      '));
    VerificationRefused := '';
    for I := 0 to GetArrayLength(WantName) - 1 do
      VerificationRefused := VerificationRefused + WantName[I] + '; ';
    if WizardIsComponentSelected('vsbuild') or WizardIsComponentSelected('lala') then
      VerificationRefused := VerificationRefused + 'VS Build Tools ou LaLa; ';
  end;
  if VerificationRefused <> '' then
  begin
    Log('MODO DE VERIFICAÇÃO: pára, ia descarregar ' + VerificationRefused);
    Result := 'Modo de verificação: o setup ia descarregar ' + VerificationRefused + 'e não descarrega nada.';
    Exit;
  end;
  Result := ProtectInstallDir;
  if Result <> '' then Exit;
  { Nunca desinstala a cópia do utilizador no modo de verificação. }
  if VerificationMode then Exit;
  Key := 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{' + '{#AppGuid}' + '}_is1';
  if not RegQueryStringValue(HKCU, Key, 'Inno Setup: App Path', OldDir) then Exit;
  if CompareText(RemoveBackslashUnlessRoot(OldDir), RemoveBackslashUnlessRoot(ExpandConstant('{app}'))) = 0 then Exit;
  { HIGH de 10/12: o [UninstallDelete] da pasta antiga apagaria o flutter, o git e o LaLa. Só a 0.4 sai,
    e mesmo essa nunca se tiver ferramentas ao lado. Noutro caso as duas cópias ficam (sem apagar nada). }
  if not PastaDa04(OldDir) then
  begin
    Log('Pasta anterior mantida (não é a da 0.4): ' + OldDir);
    Exit;
  end;
  if PastaComFerramentas(OldDir) then
    Log('A pasta da 0.4 tem flutter, git ou LaLa: ' + OldDir);
  Copia04 := OldDir;
  Log('Cópia antiga da 0.4 mantida (sem assinatura nem hash conhecido, não se corre o desinstalador dela): ' + OldDir);
end;

var
  { m3-lancamento-10: o instalador do VS foi lançado (não se espera por ele). }
  VSStarted: Boolean;

{ Depois de copiar os ficheiros: instala as ferramentas descarregadas. }
procedure InstallDownloaded;
var
  T, VSExe, VSDetail: String;
  Code: Integer;
begin
  T := ExpandConstant('{tmp}\');
  if Downloaded('Git (MinGit).zip') then
  begin
    Status('Git');
    if Unzip(T + 'Git (MinGit).zip', ExpandConstant('{app}\git')) then
      AddToUserPath(ExpandConstant('{app}\git\cmd'))
    else
      Problem(CustomMessage('NameGit'), CustomMessage('ExtractFailed'));
  end;
  if Downloaded('Flutter SDK {#FlutterVersion}.zip') then
  begin
    Status('Flutter SDK {#FlutterVersion}');
    { o zip traz a pasta flutter\ }
    if not Unzip(T + 'Flutter SDK {#FlutterVersion}.zip', ExpandConstant('{app}')) then
      Problem('Flutter SDK {#FlutterVersion}', CustomMessage('ExtractFailed'));
  end;
  if Downloaded('uv {#UvVersion}.zip') then
  begin
    Status('uv');
    if Unzip(T + 'uv {#UvVersion}.zip', ExpandConstant('{%USERPROFILE}\.local\bin')) then
      AddToUserPath(ExpandConstant('{%USERPROFILE}\.local\bin'))
    else
      Problem('uv {#UvVersion}', CustomMessage('ExtractFailed'));
  end;
  if Downloaded('Python {#PythonVersion}.exe') then
  begin
    Status('Python {#PythonVersion}');
    if not Exec(T + 'Python {#PythonVersion}.exe', '/quiet InstallAllUsers=0 PrependPath=1 Include_tcltk=1 Include_launcher=1 ' +
      'InstallLauncherAllUsers=0 Include_test=0', '', SW_HIDE, ewWaitUntilTerminated, Code) then
      Problem('Python {#PythonVersion}', FmtMessage(CustomMessage('ToolSetupNotRun'), [SysErrorMessage(Code)]))
    else if (Code <> 0) and (Code <> 3010) then
      Problem('Python {#PythonVersion}', FmtMessage(CustomMessage('ToolSetupFailed'), [IntToStr(Code)]));
  end;
  if Downloaded('Ollama {#OllamaVersion}.exe') then
  begin
    Status('Ollama {#OllamaVersion}');
    if not Exec(T + 'Ollama {#OllamaVersion}.exe', '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-', '', SW_HIDE,
      ewWaitUntilTerminated, Code) then
      Problem('Ollama {#OllamaVersion}', FmtMessage(CustomMessage('ToolSetupNotRun'), [SysErrorMessage(Code)]))
    else if Code <> 0 then
      Problem('Ollama {#OllamaVersion}', FmtMessage(CustomMessage('ToolSetupFailed'), [IntToStr(Code)]));
  end;
  { Só chega aqui com a assinatura da Microsoft confirmada (NextButtonClick apaga-o se falhar). }
  if Downloaded('Visual Studio Build Tools.exe') then
  begin
    Status('Visual Studio Build Tools (C++)');
    { m3-lancamento-10: o instalador da Microsoft corre À VISTA (sem o modo passivo: o utilizador aceita lá
      os termos dele) e o nosso setup NÃO espera por ele (no Sandbox ficou parado sem fim). Pede
      administrador (UAC). Sai do tmp, que o Inno apaga no fim, para uma cópia em %TEMP%. }
    { Nome único por execução (nada pré-plantado com um nome fixo). }
    VSExe := ExpandConstant('{%TEMP}\DartRAD_vs_BuildTools_') + GetDateTimeString('yyyymmddhhnnsszzz', #0, #0) + '.exe';
    if not FileCopy(T + 'Visual Studio Build Tools.exe', VSExe, True) then
      VSExe := T + 'Visual Studio Build Tools.exe';
    { Condição da Segurança (fc9dca1d): o que corre elevado é verificado de novo logo antes do runas. }
    if not MicrosoftSigned(VSExe, VSDetail) then
    begin
      if VSExe <> T + 'Visual Studio Build Tools.exe' then DeleteFile(VSExe);
      Problem(CustomMessage('NameVS'), VSDetail);
    end
    { LOW (a) da Segurança: a cópia tem de ser, byte a byte, o ficheiro verificado no tmp. }
    else if GetSHA256OfFile(VSExe) <> GetSHA256OfFile(T + 'Visual Studio Build Tools.exe') then
    begin
      DeleteFile(VSExe);
      Problem(CustomMessage('NameVS'), 'SHA-256 da cópia diferente do ficheiro verificado');
    end
    else if ShellExec('runas', VSExe,
      '--add Microsoft.VisualStudio.Workload.VCTools --includeRecommended --norestart',
      '', SW_SHOW, ewNoWait, Code) then
      VSStarted := True
    else
      Problem(CustomMessage('NameVS'), FmtMessage(CustomMessage('ToolSetupNotRun'), [SysErrorMessage(Code)]));
  end;
end;

{ O tamanho em bytes de uma pasta, com as subpastas, sem seguir ligações (junções e links).
  Ok fica False se alguma pasta não se puder ler. }
function DirSize(const Dir: String; var Ok: Boolean): Int64;
var
  F: TFindRec;
begin
  Result := 0;
  if not FindFirst(AddBackslash(Dir) + '*', F) then
  begin
    Ok := False;
    Exit;
  end;
  try
    repeat
      if (F.Name = '.') or (F.Name = '..') then Continue;
      if (F.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then Continue;
      if (F.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0 then
        Result := Result + DirSize(AddBackslash(Dir) + F.Name, Ok)
      else
        Result := Result + Int64(F.SizeHigh) * 4294967296 + F.SizeLow;
    until not FindNext(F);
  finally
    FindClose(F);
  end;
end;

{ As Definições do Windows mostravam o EstimatedSize do Inno: os ficheiros do setup mais as reservas
  dos componentes (10,1 GB na 3.ª verificação, com os 7 GB das ferramentas C++, que são um programa à
  parte). Grava o tamanho real da pasta do programa, em KB, só na chave de desinstalação do próprio DartRAD e no
  ramo onde o Inno a criou (HKCU por utilizador, HKLM em modo de administrador). Se a medição falhar
  ou a chave não existir (modo de verificação), fica o valor do Inno e diz-se no log. }
procedure WriteRealEstimatedSize;
var
  Root: Integer;
  Key: String;
  Ok: Boolean;
  Bytes: Int64;
  Kb: Cardinal;
begin
  Key := 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{' + '{#AppGuid}' + '}_is1';
  if IsAdminInstallMode then Root := HKLM64 else Root := HKCU;
  if not RegKeyExists(Root, Key) then
  begin
    Log('Tamanho nas Definições: sem chave de desinstalação, fica o valor do Inno.');
    Exit;
  end;
  Ok := True;
  Bytes := DirSize(ExpandConstant('{app}'), Ok);
  if (not Ok) or (Bytes <= 0) then
  begin
    Log('Tamanho nas Definições: não foi possível medir ' + ExpandConstant('{app}') + ', fica o valor do Inno.');
    Exit;
  end;
  Kb := Bytes div 1024;
  if RegWriteDWordValue(Root, Key, 'EstimatedSize', Kb) then
    Log('Tamanho nas Definições: EstimatedSize = ' + IntToStr(Kb) + ' KB (o real de ' + ExpandConstant('{app}') + ')')
  else
    Log('Tamanho nas Definições: a escrita do EstimatedSize falhou, fica o valor do Inno.');
end;

{ Sem o Flutter na pasta do DartRAD e com outro SDK encontrado: grava o caminho do flutter.bat dele em
  flutter_encontrado.txt, na pasta do DartRAD (ANSI, uma linha), que o FlutterTool.detect do IDE lê a seguir ao
  Flutter da pasta e antes do PATH (Produto, bfabd4e0). A definição flutterPath do utilizador continua a
  mandar; o settings.json não se toca. Com o Flutter na pasta, apaga um ficheiro antigo. }
procedure WriteFoundFlutter;
var
  F: String;
begin
  F := ExpandConstant('{app}\flutter_encontrado.txt');
  DetectFlutter;
  if FlutterInApp or (FlutterOtherDir = '') then
  begin
    DeleteFile(F);
    Exit;
  end;
  if SaveStringToFile(F, FlutterOtherDir + '\bin\flutter.bat' + #13#10, False) then
    Log('Flutter para o IDE: ' + FlutterOtherDir + ' (flutter_encontrado.txt)')
  else
    Log('Não consegui gravar ' + F);
end;

{ m3-lancamento-9: o marcador que diz «esta pasta LaLa foi o nosso setup que a instalou». Só com ele
  a desinstalação apaga pasta-mãe\LaLa; uma LaLa alheia na mesma pasta-mãe fica intacta. }
function LaLaDir: String;
begin
  Result := SuiteDir('') + '\LaLa';
end;

{ Uma junção ou ligação simbólica em P ou em qualquer pasta entre P e a pasta da suite. }
function TemJuncao(const P: String): Boolean;
var
  D, Fim: String;
  R: TFindRec;
begin
  Result := False;
  D := RemoveBackslashUnlessRoot(P);
  Fim := Lowercase(RemoveBackslashUnlessRoot(SuiteDir('')));
  while Length(D) >= Length(Fim) do
  begin
    if FindFirst(D, R) then
    begin
      try
        if (R.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then
        begin
          Result := True;
          Exit;
        end;
      finally
        FindClose(R);
      end;
    end;
    if Lowercase(D) = Fim then Exit;
    D := ExtractFileDir(D);
  end;
end;

function LaLaMarker: String;
begin
  Result := LaLaDir + '\.dartrad-lala';
end;

function LaLaTemMarcador: Boolean;
var
  S: AnsiString;
begin
  Result := FileExists(LaLaMarker) and LoadStringFromFile(LaLaMarker, S) and (Pos('{#AppGuid}', String(S)) > 0);
end;

{ §7.1 (2): a venv do LaLa só sai se o marcador disser que foi criada depois do nosso setup. }
function LaLaVenvNossa: Boolean;
var
  S: AnsiString;
begin
  Result := LaLaTemMarcador and LoadStringFromFile(LaLaMarker, S) and (Pos('venv=nossa', String(S)) > 0);
end;

function ChaveDesinstalar: String;
begin
  Result := 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{' + '{#AppGuid}' + '}_is1';
end;

var
  { Medido no ssInstall, antes de copiar (§7.1 (4)): sem prova de que é nossa, uma pasta LaLa que já existia é
    alheia e nunca passa a ser marcada como nossa. O LaLaAlheiaAntes manda em tudo o que se faz na pasta. }
  VenvJaExistia, LaLaAlheiaAntes, SoSobrasAntes: Boolean;

{ m3-lancamento-23 (achado E; Líder e Segurança, 20/12): ter o IDE instalado não faz nossa uma pasta LaLa sem marcador.
  - Desde a 1.4 cada instalação regista na chave de desinstalação de quem é a LaLa. Com registo e sem marcador, é alheia.
  - Da 1.0.2 à 1.3.0 não havia marcador: só é nossa com as três provas juntas: a chave com o lala na mesma pasta da suite, o
    atualizar_biblioteca.ps1 e o nosso texto no Configurar LaLa.cmd. O zip da página do LaLa não traz nenhum dos dois
    ficheiros. O SHA do Instalar.ps1 não serve: o zip da página e a 1.3.0 têm o mesmo.
  - Se algo falta ou não se lê, é alheia: o pior que acontece é ficarem restos nossos.
  Limite: o zip da página extraído por cima da nossa LaLa conta como nossa; a desinstalação só lhe tira nomes da lista. }
const
  RegistoLaLa = 'DartRAD: LaLa';

function LaLaDeSetupAntigo: Boolean;
var
  S: String;
  Cmd: AnsiString;
begin
  Result := False;
  if RegValueExists(HKCU, ChaveDesinstalar, RegistoLaLa) then Exit;
  if not RegQueryStringValue(HKCU, ChaveDesinstalar, 'Inno Setup: Selected Components', S) then Exit;
  if Pos(',lala', ',' + Lowercase(S)) = 0 then Exit;
  if not RegQueryStringValue(HKCU, ChaveDesinstalar, 'Inno Setup: App Path', S) then Exit;
  if CompareText(ExtractFileDir(RemoveBackslashUnlessRoot(S)), SuiteDir('')) <> 0 then Exit;
  if not FileExists(LaLaDir + '\atualizar_biblioteca.ps1') then Exit;
  if not LoadStringFromFile(LaLaDir + '\Configurar LaLa.cmd', Cmd) then Exit;
  Result := Pos('Feito pelo instalador do DartRAD', String(Cmd)) > 0;
end;

{ m3-lancamento-26 (opção C; Líder e Segurança, 20/12): ao desinstalar a nossa LaLa pode sobrar algo da pessoa (uma
  biblioteca, o Python que já existia). Fica então um sinal com o AppGuid e o caminho, para a instalação seguinte não
  tomar por alheia uma pasta que só tem sobras. }
function LaLaResto: String;
begin
  Result := LaLaDir + '\.dartrad-lala-resto';
end;

{ Há alguma coisa em OpenJarvis além do .venv? Uma pasta vazia, uma ligação (também um .venv que seja ligação) ou uma
  pasta que não se lê contam: na dúvida, há. }
function OpenJarvisTemPrograma: Boolean;
var
  Pasta: String;
  R: TFindRec;
begin
  Pasta := LaLaDir + '\OpenJarvis';
  Result := DirExists(Pasta);
  if not Result or TemJuncao(Pasta) or TemJuncao(Pasta + '\.venv') or not FindFirst(Pasta + '\*', R) then Exit;
  try
    repeat
      if (R.Name <> '.') and (R.Name <> '..') and (CompareText(R.Name, '.venv') <> 0) then Exit;
    until not FindNext(R);
  finally
    FindClose(R);
  end;
  Result := False;
end;

{ Só sobras nossas: o sinal bate certo (AppGuid e caminho) e não há lá nenhum programa LaLa, nosso ou alheio. }
function LaLaSoSobras: Boolean;
var
  S: AnsiString;
begin
  Result := False;
  if TemJuncao(LaLaDir) or not FileExists(LaLaResto) or TemJuncao(LaLaResto) then Exit;
  if not LoadStringFromFile(LaLaResto, S) then Exit;
  if CompareText(Trim(UTF8Decode(S)), '{#AppGuid}' + #13#10 + LaLaDir) <> 0 then Exit;
  Result := not (FileExists(LaLaDir + '\Instalar.cmd') or FileExists(LaLaDir + '\Instalar.ps1')
    or FileExists(LaLaDir + '\Abrir LaLa.cmd') or DirExists(LaLaDir + '\gui') or DirExists(LaLaDir + '\ponte')
    or OpenJarvisTemPrograma);
end;

{ A pergunta única: a pasta LaLa que lá está é de outra pessoa? Faz-se ao sair dos componentes (aviso) e no ssInstall. }
function LaLaAlheia: Boolean;
begin
  Result := DirExists(LaLaDir) and not LaLaTemMarcador and not LaLaDeSetupAntigo and not LaLaSoSobras;
end;

{ O Inno refaz a chave em cada instalação e apaga-a ao desinstalar: o registo não deixa restos. }
procedure RegistarLaLa;
var
  Estado: String;
begin
  if LaLaTemMarcador then Estado := 'nossa'
  else if DirExists(LaLaDir) then Estado := 'alheia'
  else Estado := 'nenhuma';
  if RegWriteStringValue(HKCU, ChaveDesinstalar, RegistoLaLa, Estado) then
    Log('LaLa registada como ' + Estado)
  else
    Log('Não consegui registar de quem é a LaLa (' + Estado + ')');
end;

{ P4: o atalho «LaLa» do menu só aponta para um «Abrir LaLa.cmd» que exista. }
function AbrirLaLaExiste: Boolean;
begin
  Result := FileExists(LaLaDir + '\Abrir LaLa.cmd');
end;

{ (a'): o Check do [Files] do LaLa. O [Files] corre depois do CurStepChanged(ssInstall), onde já foi medido. }
function LaLaEraAlheia: Boolean;
begin
  Result := LaLaAlheiaAntes;
end;

{ venv=nossa só se o setup a vai criar agora (não existia) ou se o marcador anterior já o dizia. }
function VenvDoMarcador: String;
begin
  if LaLaTemMarcador then
  begin
    if LaLaVenvNossa then Result := 'nossa' else Result := 'alheia';
  end
  else if VenvJaExistia then
    Result := 'alheia'
  else
    Result := 'nossa';
end;

procedure WriteLaLaMarker(const Venv: String);
begin
  if SaveStringToFile(LaLaMarker, '{#AppGuid}' + #13#10 + 'venv=' + Venv + #13#10, False) then
    Log('Marcador do LaLa escrito (venv=' + Venv + '): ' + LaLaMarker)
  else
    Log('Não consegui escrever o marcador do LaLa: ' + LaLaMarker);
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Msg: String;
begin
  { Antes de copiar: a LaLa que já lá está é nossa? A venv já existia? }
  if CurStep = ssInstall then
  begin
    VenvJaExistia := DirExists(LaLaDir + '\OpenJarvis\.venv');
    LaLaAlheiaAntes := LaLaAlheia;
    SoSobrasAntes := not LaLaTemMarcador and LaLaSoSobras;
    if LaLaAlheiaAntes then Log('LaLa alheia (já existia, sem marcador nem prova de que é nossa); não se toca em nada: ' + LaLaDir);
  end;
  if CurStep <> ssPostInstall then Exit;
  if VerificationMode then Exit;
  InstallDownloaded;
  WriteFoundFlutter;
  if WizardIsComponentSelected('lala') and not LaLaAlheiaAntes then WriteLaLaLauncher;
  { §7.1 (4) e m3-lancamento-23: só uma LaLa nossa tem marcador, também numa atualização sem o componente lala. A venv
    que já existia conta como alheia (VenvDoMarcador). }
  { m3-lancamento-26: sem o componente, uma pasta só com sobras não passa a nossa (o sinal fica para a próxima). }
  if SoSobrasAntes and not WizardIsComponentSelected('lala') then
    Log('LaLa só com sobras e sem o componente: fica como está: ' + LaLaDir)
  else if DirExists(LaLaDir) and not LaLaAlheiaAntes then
    WriteLaLaMarker(VenvDoMarcador);
  { O sinal sai só depois de escrito o marcador; numa alheia não há marcador e não se toca nele. }
  if LaLaTemMarcador and FileExists(LaLaResto) and not TemJuncao(LaLaResto) then DeleteFile(LaLaResto);
  RegistarLaLa;
  { Depois de extrair o Flutter e o Git: o tamanho real que as Definições mostram. }
  WriteRealEstimatedSize;
  if WizardSilent then Exit;
  if LaLaAlheiaAntes and WizardIsComponentSelected('lala') then
    MsgBox(FmtMessage(CustomMessage('LaLaAlheia'), [LaLaDir]), mbInformation, MB_OK);
  if Copia04 <> '' then
    MsgBox(FmtMessage(CustomMessage('Copia04Mantida'), [Copia04]), mbInformation, MB_OK);
  if Problems <> '' then
    MsgBox(FmtMessage(CustomMessage('Problems'), [Problems]), mbInformation, MB_OK);
  if not FlutterFound then
  begin
    MsgBox(CustomMessage('NeedFlutter'), mbInformation, MB_OK);
    Exit;
  end;
  Msg := '';
  if not GitFound then Msg := Msg + CustomMessage('NeedGit') + #13#10#13#10;
  { O instalador do VS foi lançado e corre sozinho: não se diz que falta, diz-se que está a instalar. }
  if VSStarted then
    MsgBox(CustomMessage('VSStillInstalling'), mbInformation, MB_OK)
  else if not VSCppFound then Msg := Msg + VSEmFalta;
  if Msg <> '' then
    MsgBox(CustomMessage('Missing') + Trim(Msg) + CustomMessage('MissingEnd'), mbInformation, MB_OK);
end;

{ m3-lancamento-12: o instalador do LaLa cria o atalho LaLa.lnk no ambiente de trabalho. Sai com o
  LaLa, mas só se apontar para dentro da nossa pasta do LaLa (alvo, argumentos ou pasta de trabalho). }
procedure ApagarAtalhoLaLa;
var
  Lnk, Alvo, Dentro: String;
  Shell, Atalho: Variant;
begin
  Lnk := ExpandConstant('{userdesktop}\LaLa.lnk');
  if not FileExists(Lnk) then Exit;
  try
    Shell := CreateOleObject('WScript.Shell');
    Atalho := Shell.CreateShortcut(Lnk);
    Alvo := Lowercase(String(Atalho.TargetPath) + '\|' + String(Atalho.Arguments) + '\|' + String(Atalho.WorkingDirectory) + '\');
  except
    Log('Não consegui ler o atalho do LaLa: ' + Lnk);
    Exit;
  end;
  Dentro := Lowercase(AddBackslash(LaLaDir));
  if Pos(Dentro, Alvo) > 0 then
  begin
    if not DeleteFile(Lnk) then Log('Não consegui apagar o atalho do LaLa: ' + Lnk);
  end
  else
    Log('Atalho LaLa.lnk mantido (não aponta para ' + LaLaDir + ')');
end;

{ §7.1 (5): só caminhos dentro de <Suite>\LaLa, escritos por nós (sem ..). }
function DentroDoLaLa(const P: String): Boolean;
var
  Base: String;
begin
  Base := Lowercase(AddBackslash(LaLaDir));
  Result := (Pos('..', P) = 0) and (Length(P) > Length(Base))
    and (Copy(Lowercase(AddBackslash(P)), 1, Length(Base)) = Base);
end;

function EReparse(const P: String): Boolean;
var
  R: TFindRec;
begin
  Result := False;
  if FindFirst(RemoveBackslashUnlessRoot(P), R) then
  try
    Result := (R.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0;
  finally
    FindClose(R);
  end;
end;

{ Condição da Segurança: uma ligação (ficheiro ou pasta) em qualquer ponto dentro de Pasta. Não segue nada. }
function TemReparseDentro(const Pasta: String): Boolean;
var
  R: TFindRec;
begin
  Result := False;
  if not FindFirst(AddBackslash(Pasta) + '*', R) then Exit;
  try
    repeat
      if (R.Name <> '.') and (R.Name <> '..') then
      begin
        if (R.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then
        begin
          Result := True;
          Exit;
        end;
        if ((R.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0) and TemReparseDentro(AddBackslash(Pasta) + R.Name) then
        begin
          Result := True;
          Exit;
        end;
      end;
    until not FindNext(R);
  finally
    FindClose(R);
  end;
end;

function ApagarDentroDoLaLa(const P: String): Boolean;
begin
  Result := False;
  if not DirExists(P) then Exit;
  if not DentroDoLaLa(P) then
  begin
    Log('Não apago (fora da pasta do LaLa): ' + P);
    Exit;
  end;
  if TemJuncao(P) then
  begin
    Log('Não apago (junção ou ligação no caminho): ' + P);
    Exit;
  end;
  if TemReparseDentro(P) then
  begin
    Log('Não apago (há uma junção ou ligação lá dentro): ' + P);
    Exit;
  end;
  Result := DelTree(P, True, True, True);
  if not Result then Log('Não consegui apagar: ' + P);
end;

{ §7: os __pycache__ do motor e do gui; nunca entra na .venv (essa só pelo marcador) nem em junções. }
procedure ApagarPycache(const Pasta: String);
var
  R: TFindRec;
  P: String;
begin
  if not DirExists(Pasta) or TemJuncao(Pasta) then Exit;
  if not FindFirst(AddBackslash(Pasta) + '*', R) then Exit;
  try
    repeat
      if ((R.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0) and (R.Name <> '.') and (R.Name <> '..')
        and ((R.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) = 0) and (CompareText(R.Name, '.venv') <> 0) then
      begin
        P := AddBackslash(Pasta) + R.Name;
        if CompareText(R.Name, '__pycache__') = 0 then
          ApagarDentroDoLaLa(P)
        else
          ApagarPycache(P);
      end;
    until not FindNext(R);
  finally
    FindClose(R);
  end;
end;

{ m3-lancamento-19 (VM de 19/12): as bibliotecas que o atualizar_biblioteca.ps1 instalou em LaLa\acervo não
  estão no registo da desinstalação. Saem só as pastas com BIBLIOTECA.json de origem "dartrad-setup" (as do
  setup), pela ApagarDentroDoLaLa (recusa junções e ligações); uma biblioteca do utilizador fica.
  Chamada só com o marcador nosso. Primeiro a lista, depois os apagamentos (não se apaga a enumerar). }
procedure ApagarAcervoDoSetup;
var
  R: TFindRec;
  Base: String;
  Pastas: TArrayOfString;
  S: AnsiString;
  I, N: Integer;
begin
  Base := LaLaDir + '\acervo';
  if not DirExists(Base) or TemJuncao(Base) then Exit;
  N := 0;
  if FindFirst(Base + '\*', R) then
  try
    repeat
      if ((R.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0) and (R.Name <> '.') and (R.Name <> '..')
        and ((R.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) = 0) then
      begin
        SetArrayLength(Pastas, N + 1);
        Pastas[N] := Base + '\' + R.Name;
        N := N + 1;
      end;
    until not FindNext(R);
  finally
    FindClose(R);
  end;
  for I := 0 to N - 1 do
    if LoadStringFromFile(Pastas[I] + '\' + 'BIBLIOTECA.json', S) and (Pos('"dartrad-setup"', String(S)) > 0) then
      ApagarDentroDoLaLa(Pastas[I])
    else
      Log('Biblioteca mantida (não é do setup): ' + Pastas[I]);
end;

{ m3-lancamento-19: o que o [Code] escreve (Configurar LaLa.cmd, WriteLaLaLauncher) e o que a 1.3.0 instalou da
  ponte e o log refeito da 1.4 já não conhece. Por nome EXATO, ficheiro a ficheiro, sem seguir ligações; as
  pastas ponte e gui só se ficarem vazias. Chamada só com o marcador nosso. }
procedure ApagarRestosLaLa;
var
  Nomes: TArrayOfString;
  I: Integer;
  P: String;
begin
  SetArrayLength(Nomes, 5);
  Nomes[0] := 'Configurar LaLa.cmd';
  Nomes[1] := 'Abrir LaLa.cmd';
  Nomes[2] := 'LaLa remoto.cmd';
  Nomes[3] := 'gui\jarvis_gui.pyw';
  Nomes[4] := 'ponte\jarvis_ponte.py';
  for I := 0 to GetArrayLength(Nomes) - 1 do
  begin
    P := LaLaDir + '\' + Nomes[I];
    if not FileExists(P) then Continue;
    if TemJuncao(P) then
      Log('Não apago (junção ou ligação no caminho): ' + P)
    else if not DeleteFile(P) then
      Log('Não consegui apagar: ' + P);
  end;
  RemoveDir(LaLaDir + '\ponte');
  RemoveDir(LaLaDir + '\gui');
end;

{ m3-lancamento-9 (Líder, 18/12): a lista EXATA dos ficheiros do IDE da 1.2.x em app (FicheirosIde12x e
  PastasIde12x), GERADA pelo tool\gerar_lista_ide_12x.ps1 dos [Files] da release/1.2.3. Nunca à mão. }
#include "lista_ide_12x.iss"

{ Uma ligação em P ou numa pasta entre P e app (sem contar o próprio app). }
function TemReparseNoCaminho(const P: String): Boolean;
var
  D, App: String;
begin
  Result := False;
  App := Lowercase(RemoveBackslashUnlessRoot(ExpandConstant('{app}')));
  D := RemoveBackslashUnlessRoot(P);
  while Length(D) > Length(App) do
  begin
    if EReparse(D) then
    begin
      Result := True;
      Exit;
    end;
    D := ExtractFileDir(D);
  end;
end;

{ m3-lancamento-9: com o log refeito (overwrite), o que a 1.2.x instalou em app e a 1.3 já não instala
  ficava. Sai só pela lista exata, sempre dentro de app: primeiro as ligações (RemoveDir tira só a
  ligação), depois os ficheiros, depois as pastas que ficarem vazias. }
procedure ApagarRestosIde12x;
var
  F, D: TArrayOfString;
  I: Integer;
  P: String;
begin
  F := FicheirosIde12x;
  D := PastasIde12x;
  for I := 0 to GetArrayLength(D) - 1 do
  begin
    P := ExpandConstant('{app}\') + D[I];
    if EReparse(P) then RemoveDir(P);
  end;
  for I := 0 to GetArrayLength(F) - 1 do
  begin
    P := ExpandConstant('{app}\') + F[I];
    if TemReparseNoCaminho(P) then Continue;
    if FileExists(P) then DeleteFile(P);
  end;
  for I := 0 to GetArrayLength(D) - 1 do
    RemoveDir(ExpandConstant('{app}\') + D[I]);
  RemoveDir(ExpandConstant('{app}'));
end;

{ m3-lancamento-26: o «Configurar o LaLa» escreve o perfil escolhido na pasta do LaLa, fora do registo do Inno. Se
  ficasse, a pasta continuava a existir sem o marcador, e a instalação seguinte tomava-a por alheia. Só sai o nosso
  (dartrad): o do LaLa completo fica. Chamada só com o marcador nosso.
  Quando sobra algo da pessoa (uma biblioteca, o Python que já existia), a pasta fica com o sinal LaLaResto. }
procedure ApagarPerfilDartRAD;
var
  P: String;
  S: AnsiString;
begin
  P := LaLaDir + '\perfil.txt';
  if not FileExists(P) then Exit;
  if TemJuncao(P) then
  begin
    Log('Não apago (junção ou ligação no caminho): ' + P);
    Exit;
  end;
  if not LoadStringFromFile(P, S) then Exit;
  if CompareText(Trim(String(S)), 'dartrad') <> 0 then Exit;
  if not DeleteFile(P) then Log('Não consegui apagar: ' + P);
end;

{ m3-lancamento-26: o Python deixa __pycache__ pelo código todo; o Inno não tira essas pastas e, depois de saírem os
  __pycache__, ficam vazias. Tira só pastas vazias (RemoveDir), sem entrar na venv nem em ligações. }
procedure TirarPastasVazias(const Pasta: String);
var
  R: TFindRec;
begin
  if not DirExists(Pasta) or TemJuncao(Pasta) then Exit;
  if FindFirst(AddBackslash(Pasta) + '*', R) then
  try
    repeat
      if ((R.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0) and (R.Name <> '.') and (R.Name <> '..')
        and ((R.Attributes and FILE_ATTRIBUTE_REPARSE_POINT) = 0) and (CompareText(R.Name, '.venv') <> 0) then
        TirarPastasVazias(AddBackslash(Pasta) + R.Name);
    until not FindNext(R);
  finally
    FindClose(R);
  end;
  RemoveDir(Pasta);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usUninstall then RemoveFromUserPath(ExpandConstant('{app}\git\cmd'));
  { m3-lancamento-9 (§7/§7.1): a pasta do LaLa nunca sai inteira. O Inno já removeu o que instalou;
    com o nosso marcador saem só os __pycache__ e a venv se for nossa; sem ele não se apaga nada. }
  if CurUninstallStep = usPostUninstall then ApagarRestosIde12x;
  if (CurUninstallStep = usPostUninstall) and DirExists(LaLaDir) then
  begin
    { LOW da Segurança: uma pasta LaLa que seja ela própria uma junção não se toca. }
    if TemJuncao(LaLaDir) then
      Log('LaLa mantida (a pasta é uma junção ou ligação): ' + LaLaDir)
    else if LaLaTemMarcador then
    begin
      ApagarAtalhoLaLa;
      ApagarPycache(LaLaDir + '\gui');
      ApagarPycache(LaLaDir + '\OpenJarvis');
      if LaLaVenvNossa then ApagarDentroDoLaLa(LaLaDir + '\OpenJarvis\.venv');
      { m3-lancamento-19: as bibliotecas do setup e os restos por nome; o marcador sai por último. }
      ApagarAcervoDoSetup;
      ApagarRestosLaLa;
      ApagarPerfilDartRAD;
      TirarPastasVazias(LaLaDir + '\gui');
      TirarPastasVazias(LaLaDir + '\OpenJarvis');
      DeleteFile(LaLaMarker);
      RemoveDir(LaLaDir + '\acervo');
      RemoveDir(LaLaDir);
      { m3-lancamento-26: sobrou algo da pessoa: fica o sinal. Nunca por uma ligação. }
      if DirExists(LaLaDir) and not TemJuncao(LaLaResto) then
        if not SaveStringToFile(LaLaResto, UTF8Encode('{#AppGuid}' + #13#10 + LaLaDir), False) then
          Log('Não consegui escrever o sinal das sobras: ' + LaLaResto);
    end
    else
      Log('LaLa mantida (sem o marcador .dartrad-lala do DartRAD IDE): ' + LaLaDir);
  end;
  { O [UninstallDelete] corre antes de a pasta do programa sair, por isso a da suite ainda não
    estava vazia. No fim, apaga-a só se estiver vazia e só se for a nossa (C:\VBC SoftSuite). }
  if (CurUninstallStep = usPostUninstall) and (CompareText(ExtractFileName(SuiteDir('')), '{#Suite}') = 0) then
    RemoveDir(SuiteDir(''));
end;
