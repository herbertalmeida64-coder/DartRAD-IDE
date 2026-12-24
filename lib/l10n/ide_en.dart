// Traduções para inglês do texto do IDE (chave: o português, tal como está no tr('...')).
// O teste test/l10n_test.dart diz quais faltam.
import 'ide_en_atualizacoes.dart';
import 'ide_en_lala_fornecedores.dart';
import 'ide_en_depurador_fora.dart';
import 'ide_en_descricao.dart';
import 'ide_en_insight.dart';
import 'ide_en_opcao_atualizacoes.dart';
import 'ide_en_fornecedores.dart';
import 'ide_en_confianca.dart';
import 'ide_en_dados_desenho.dart';
import 'ide_en_ficheiros.dart';
import 'ide_en_host_args.dart';
import 'ide_en_icones.dart';
import 'ide_en_ficheiros_app.dart';
import 'ide_en_moderno.dart';
import 'ide_en_tema.dart';
import 'ide_en_lala_erros.dart';
import 'ide_en_mensagens_core.dart';

const ideStringsEn = <String, String>{
  'Preparar o ambiente…': 'Set up the environment…',
  'Preparar o ambiente': 'Set up the environment',
  'Faltam as ferramentas de C++ para compilar para Windows.': 'The C++ tools for building for Windows are missing.',
  'As ferramentas de C++ estão incompletas.': 'The C++ tools are incomplete.',
  'As ferramentas de C++ estão prontas': 'The C++ tools are ready',
  'Isto só consulta o seu computador: não instala nem altera nada.':
      'This only looks at your computer: it installs and changes nothing.',
  'Verificar de novo': 'Check again',
  'Rodapé: {0} ações ficam fora da janela de {1}. Com esta largura passam a coluna e as últimas ficam abaixo do ecrã. Alargue a janela ou tire ações do rodapé.':
      'Footer: {0} actions fall outside the {1} window. At this width they stack in a column and the last ones end up below the screen. Widen the window or remove actions from the footer.',
  ...ideStringsEnLalaFornecedores,
  'A procurar um navegador para a Web…': 'Looking for a browser for the web…',
  'O Chrome não foi encontrado: a app abre no Edge.': 'Chrome was not found: the app opens in Edge.',
  'Não encontrei um navegador que o Flutter possa usar (Chrome ou Edge): a app serve-se neste computador e abre-se no navegador por omissão.':
      'No browser that Flutter can use (Chrome or Edge) was found: the app is served on this computer and opens in the default browser.',
  'Aplicação terminada com erro (código {0}). Motivo: {1}': 'Application ended with an error (code {0}). Reason: {1}',
  'Marcadores desconhecidos em TooltipFormat: {0}': 'Unknown markers in TooltipFormat: {0}',
  ...ideStringsEnDepuradorFora,
  ...ideStringsEnTema,
  ...ideStringsEnLalaErros,
  ...ideStringsEnModerno,
  ...ideStringsEnIcones,
  ...ideStringsEnFicheirosApp,
  ...ideStringsEnHostArgs,
  ...ideStringsEnFicheiros,
  ...ideStringsEnAtualizacoes,
  ...ideStringsEnInsight,
  ...ideStringsEnDescricao,
  ...ideStringsEnOpcaoAtualizacoes,
  ...ideStringsEnFornecedores,
  ...ideStringsEnDadosDesenho,
  ...ideStringsEnConfianca,
  ...ideStringsEnMensagensCore,
  // Exemplos dos comentários de ide_l10n.dart (o teste também os encontra).
  '...': '...',
  'Versão {0}': 'Version {0}',
  '{0} componentes': '{0} components',

  // Diálogos
  'Nome do projeto': 'Project name',
  'Pasta onde criar': 'Folder to create it in',
  'Escolher pasta': 'Choose folder',
  'Cancelar': 'Cancel',
  'Criar': 'Create',
  'Uma linha por item': 'One line per item',
  'OK': 'OK',
  'Falta o dart.exe do Flutter': "Flutter's dart.exe is missing",
  // m5-ide-1-1-1: o aviso de Flutter em falta ao abrir.
  'Falta o Flutter SDK': 'The Flutter SDK is missing',
  'O DartRAD IDE precisa do Flutter SDK para criar, executar e compilar apps. '
          'Se já o instalaste, escolhe o flutter.bat na pasta bin do Flutter. Se ainda não o tens, segue o guia de instalação.':
      'DartRAD IDE needs the Flutter SDK to create, run and build apps. '
      'If you already installed it, choose flutter.bat in the Flutter bin folder. Otherwise, follow the installation guide.',
  'Escolher o flutter.bat…': 'Choose flutter.bat…',
  'Escolhe o flutter.bat da pasta bin do Flutter': 'Choose flutter.bat from the Flutter bin folder',
  'Falta o {0}: sem ele não se compila nem se executa. Muitas vezes é o antivírus que o apaga por '
          'engano; vê "O antivírus bloqueou ou apagou o dart.exe" nas Perguntas frequentes (Ajuda).':
      '{0} is missing: without it nothing builds or runs. Often an antivirus deletes it by mistake; see '
      '"The antivirus blocked or deleted dart.exe" in the Frequently asked questions (Help).',
  'Cor': 'Color',
  'Cores com nome': 'Named colors',
  'Outras': 'Others',
  'Hexadecimal ou cor do tema': 'Hex or theme color',
  '#RRGGBB, #AARRGGBB ou clPrimary@77': '#RRGGBB, #AARRGGBB or clPrimary@77',
  'Alterações por gravar': 'Unsaved changes',
  'Ecrãs já importados': 'Screens already imported',
  'Estes formulários já vieram destes ecrãs: {0}. Substituí-los pela importação nova? A versão '
          'anterior fica em importacao_anterior/. Se os mantiveres, a versão nova fica em reimportacao/ '
          'para comparar.':
      'These forms already came from these screens: {0}. Replace them with the new import? The previous '
      'version is kept in importacao_anterior/. If you keep them, the new version goes to reimportacao/ '
      'so you can compare.',
  'Manter e comparar': 'Keep and compare',
  'Substituir': 'Replace',
  'Há alterações por gravar. Gravar antes de continuar?': 'There are unsaved changes. Save before continuing?',
  'Não gravar': "Don't save",
  'Gravar': 'Save',
  'DartRAD IDE': 'DartRAD IDE',
  'IDE visual para apps Flutter': 'visual IDE for Flutter apps',
  'Flutter e o logótipo associado são marcas da Google LLC. Dart e o logótipo associado são marcas da Google LLC. Não somos apoiados pela Google LLC nem temos ligação a ela.':
      'Flutter and the related logo are trademarks of Google LLC. Dart and the related logo are trademarks of Google LLC. We are not endorsed by or affiliated with Google LLC.',
  'Desenho visual de formulários ao estilo Delphi, código em Dart, aplicações Flutter para Windows, Android e Web.':
      'Delphi-style visual form design, Dart code, Flutter apps for Windows, Android and the Web.',
  'Atalhos': 'Shortcuts',
  'Licenças': 'Licenses',
  '#6C217E (vazio = a do DartRAD)': '#6C217E (empty = DartRAD default)',
  'Opções do projeto': 'Project options',
  'Medidas fiéis ao Flutter (Material 3 e iOS)': 'Flutter-faithful sizing (Material 3 and iOS)',
  'Muda o aspeto das abas, das listas pendentes, dos botões flutuantes, dos progressos e do texto das páginas iOS.':
      'Changes the appearance of tabs, drop-down lists, floating action buttons, progress indicators and the text of iOS pages.',
  'Título da aplicação': 'Application title',
  'Formulário principal': 'Main form',
  'Estilo visual dos componentes': 'Component visual style',
  'Material (moderno)': 'Material (modern)',
  'Windows clássico': 'Classic Windows',
  'Tema da aplicação': 'Application theme',
  'Fonte do texto': 'Text font',
  '(a do sistema)': '(system default)',
  'Do sistema': 'System',
  'Claro': 'Light',
  'Escuro': 'Dark',
  'Arranque (opcional)': 'Startup (optional)',
  'app/arranque.dart#arrancar': 'app/startup.dart#start',
  'Ícone': 'Icon',
  'Pesquisar (em inglês: church, book, play, music…)': 'Search (church, book, play, music…)',
  'Cheio': 'Filled',
  'Contorno': 'Outlined',
  'Arredondado': 'Rounded',
  'Cantos vivos': 'Sharp',
  'Sem ícone': 'No icon',
  'Opções': 'Options',
  'Caminho do flutter.bat': 'Path to flutter.bat',
  'Deixa vazio para procurar automaticamente.': 'Leave empty to search automatically.',
  'Língua do IDE': 'IDE language',
  'A do Windows': 'Same as Windows',
  'A Ajuda abre na mesma língua. As mensagens do Flutter continuam em inglês.':
      'Help opens in the same language. The Flutter messages stay in English.',

  // Ajuda
  'Voltar (Alt+←)': 'Back (Alt+←)',
  'Avançar (Alt+→)': 'Forward (Alt+→)',
  'Perguntar ao assistente': 'Ask the assistant',
  'Fechar (Esc)': 'Close (Esc)',
  'Pesquisar na Ajuda': 'Search the Help',
  'Manual': 'Manual',
  'Mais': 'More',
  'Copiar': 'Copy',
  'Código copiado': 'Code copied',
  'O manual ainda só existe em português.': 'The manual is only in Portuguese for now.',

  // Ficheiros
  'Projetos DartRAD': 'DartRAD projects',
  'Ecrãs Flutter (Dart)': 'Flutter screens (Dart)',

  // Menus
  'Novo projeto…': 'New project…',
  'Projeto de exemplo…': 'Sample project…',
  'Galeria de componentes…': 'Component gallery…',
  'Abrir projeto…': 'Open project…',
  'Abrir projeto Flutter existente…': 'Open existing Flutter project…',
  'Importar ecrãs Flutter…': 'Import Flutter screens…',
  '(vazio)': '(empty)',
  '(sem barra de título)': '(no title bar)',
  '(já não existe)': '(no longer exists)',
  'Já não existe nesta pasta': 'No longer in this folder',
  'Procurar componente (Ctrl+Alt+P)': 'Find component (Ctrl+Alt+P)',
  'Nenhum componente com "{0}"': 'No component with "{0}"',
  'Reabrir': 'Reopen',
  'Novo formulário': 'New form',
  'Gravar tudo': 'Save all',
  'Fechar projeto': 'Close project',
  'Ficheiro': 'File',
  'Desfazer': 'Undo',
  'Refazer': 'Redo',
  'Cortar': 'Cut',
  'Colar': 'Paste',
  'Eliminar': 'Delete',
  'Selecionar tudo': 'Select all',
  'Alinhar': 'Align',
  'Trazer para a frente': 'Bring to front',
  'Enviar para trás': 'Send to back',
  'Editar': 'Edit',
  'Alternar formulário/código': 'Toggle form/code',
  'Código gerado': 'Generated code',
  'Limpar mensagens': 'Clear messages',
  'Tema': 'Theme',
  'Ver': 'View',
  'Opções do projeto…': 'Project options…',
  'Tornar formulário principal': 'Make main form',
  'Obter pacotes (pub get)': 'Get packages (pub get)',
  'Abrir pasta do projeto': 'Open project folder',
  'Projeto': 'Project',
  'Recarregar a quente': 'Hot reload',
  'Parar': 'Stop',
  'Compilar para Windows (.exe)': 'Build for Windows (.exe)',
  'Compilar para Android (.apk)': 'Build for Android (.apk)',
  'Compilar para a Web': 'Build for the Web',
  'Executar': 'Run',
  'Opções…': 'Options…',
  'Assistente… (LaLa, Claude, bibliotecas, agentes, API local)':
      'Assistant… (LaLa, Claude, libraries, agents, local API)',
  'Flutter doctor': 'Flutter doctor',
  'Saída completa': 'Full output',
  'Não foi possível iniciar o Flutter doctor. Verifique a pasta do Flutter SDK nas Opções.': 'Could not start Flutter doctor. Check the Flutter SDK path in Options.',
  'Uma verificação falhou. Consulte a saída e volte a correr o Flutter doctor.': 'A check failed to run. Review the output and run Flutter doctor again.',
  'Verifique a instalação do Android Studio.': 'Check the Android Studio installation.',
  'Verifique as ferramentas de C++ para desktop e o Windows SDK no Visual Studio Installer.': 'Check the desktop C++ tools and Windows SDK in Visual Studio Installer.',
  'Verifique o Chrome ou o Edge para executar aplicações Web.': 'Check Chrome or Edge to run web apps.',
  'Verifique a ligação ao dispositivo ou inicie um emulador.': 'Check the device connection or start an emulator.',
  'Verifique a ligação à rede.': 'Check your network connection.',
  'Verifique a pasta e a versão do Flutter SDK.': 'Check the Flutter SDK path and version.',
  'Consulte a verificação assinalada na saída.': 'Review the flagged check in the output.',
  'Verifique as cmdline-tools no gestor do Android SDK.': 'Check cmdline-tools in the Android SDK Manager.',
  'Aceite as licenças do Android SDK no terminal (flutter doctor --android-licenses). O DartRAD não as aceita por si.': 'Accept the Android SDK licenses in the terminal (flutter doctor --android-licenses). DartRAD does not accept them for you.',
  'Verifique o JDK usado para Android.': 'Check the JDK used for Android.',
  'Verifique a pasta e as ferramentas instaladas do Android SDK.': 'Check the Android SDK path and installed tools.',
  'O Flutter indicou um problema. Consulte os detalhes na saída.': 'Flutter reported a problem. Review the output for details.',
  'O resultado está incompleto. Volte a correr o Flutter doctor.': 'The result is incomplete. Run Flutter doctor again.',
  'O Flutter não encontrou problemas.': 'Flutter found no issues.',
  'Ferramentas': 'Tools',
  'Ajuda do componente selecionado': 'Help for the selected component',
  'Referência dos componentes': 'Component reference',
  'Perguntas frequentes': 'Frequently asked questions',
  'Receitas (exemplos)': 'Recipes (examples)',
  'Do Delphi para o DartRAD': 'From Delphi to DartRAD',
  'Atalhos de teclado': 'Keyboard shortcuts',
  'Novidades': "What's new",
  'Perguntar ao assistente…': 'Ask the assistant…',
  'Licenças de código aberto': 'Open source licenses',
  'Sobre o DartRAD IDE': 'About DartRAD IDE',
  'Apoiantes fundadores': 'Founding supporters',
  'Apoiantes': 'Supporters',
  'Apoiar o DartRAD IDE…': 'Support DartRAD IDE…',
  'A tua app compilou. O DartRAD IDE é grátis e é pago por quem o usa.':
      'Your app built. DartRAD IDE is free and paid for by the people who use it.',
  'Ver como apoiar': 'See how to support it',
  'Não mostrar outra vez': "Don't show again",
  'Ajuda': 'Help',

  // Barra de ferramentas
  'Novo projeto (Ctrl+Shift+N)': 'New project (Ctrl+Shift+N)',
  'Abrir projeto (Ctrl+O)': 'Open project (Ctrl+O)',
  'Gravar tudo (Ctrl+S)': 'Save all (Ctrl+S)',
  'Desfazer (Ctrl+Z)': 'Undo (Ctrl+Z)',
  'Refazer (Ctrl+Y)': 'Redo (Ctrl+Y)',
  'Alternar formulário/código (F12)': 'Toggle form/code (F12)',
  'Assistente: LaLa ou Claude (Ctrl+Shift+A)': 'Assistant: LaLa or Claude (Ctrl+Shift+A)',
  'Recarregar a quente (Ctrl+R)': 'Hot reload (Ctrl+R)',
  'Parar (Ctrl+F2)': 'Stop (Ctrl+F2)',
  'Compilar para Windows (Ctrl+F9)': 'Build for Windows (Ctrl+F9)',
  'Compilar APK Android': 'Build Android APK',

  // Painéis
  'Estrutura': 'Structure',
  'Inspetor de objetos': 'Object Inspector',
  'Mensagens': 'Messages',
  'Copiar sem nomes: ligado (o texto copiado sai sem a conta nem caminhos completos). Clique para desligar.':
      'Copy without names: on (the copied text has no account name or full paths). Click to turn off.',
  'Copiar sem nomes: desligado (copia as linhas como estão). Clique para ligar.':
      'Copy without names: off (copies the lines as they are). Click to turn on.',
  'Copiar tudo': 'Copy all',
  'Limpar': 'Clear',
  'Assistente': 'Assistant',
  'Opções do assistente': 'Assistant options',
  'Esconder (Ctrl+Shift+A)': 'Hide (Ctrl+Shift+A)',
  'Design': 'Design',
  'Código': 'Code',
  'Gerado': 'Generated',
  'Modificado': 'Modified',
  'Sem projeto aberto': 'No project open',
  'Pronto': 'Ready',
  'F1 ajuda  ·  F9 executar  ·  F12 formulário/código  ·  versão {0}': 'F1 help  ·  F9 run  ·  F12 form/code  ·  version {0}',
  'Abrir projeto Flutter': 'Open Flutter project',
  'Um projeto feito fora do DartRAD': 'A project made outside DartRAD',

  // Ecrã inicial
  'Formulários ao estilo Delphi, código Dart, apps Flutter': 'Delphi-style forms, Dart code, Flutter apps',
  'Começar': 'Start',
  'Novo projeto': 'New project',
  'Começar com um formulário vazio': 'Start with an empty form',
  'Abrir projeto': 'Open project',
  'Escolher um ficheiro .radproj': 'Choose a .radproj file',
  'Projeto de exemplo': 'Sample project',
  '"Olá DartRAD", já com eventos escritos': '"Hello DartRAD", with events already written',
  'Galeria de componentes': 'Component gallery',
  'Todos os componentes num só formulário': 'Every component on a single form',
  'Recentes': 'Recent',
  'Muda-se em Ferramentas ▸ Opções': 'Change it in Tools ▸ Options',

  // Publicar para Android
  'Publicar para Android…': 'Publish for Android…',
  'Publicar para Android': 'Publish for Android',
  'Publicar': 'Publish',
  'Publicação pronta': 'Publication ready',
  'Fechar': 'Close',
  'Abrir a pasta': 'Open the folder',
  'Keystores Java': 'Java keystores',
  'Chave de assinatura (keystore)': 'Signing key (keystore)',
  'Criar nova': 'Create new',
  'Usar existente': 'Use existing',
  'Ficheiro da keystore (.jks)': 'Keystore file (.jks)',
  'Escolher ficheiro': 'Choose file',
  'Alias da chave': 'Key alias',
  'Nome (CN)': 'Name (CN)',
  'Organização (opcional)': 'Organisation (optional)',
  'País (2 letras)': 'Country (2 letters)',
  'Validade (anos)': 'Validity (years)',
  'Palavra-passe': 'Password',
  'Confirmar a palavra-passe': 'Confirm password',
  'Palavra-passe da keystore': 'Keystore password',
  'Palavra-passe da chave': 'Key password',
  'vazio = a mesma': 'empty = the same',
  'Versão': 'Version',
  'Nome da versão': 'Version name',
  'Número de compilação': 'Build number',
  'Saída': 'Output',
  'App Bundle (.aab)': 'App Bundle (.aab)',
  'APK': 'APK',
  'O App Bundle é o formato que o Google Play pede.': 'The App Bundle is the format Google Play asks for.',
  'O APK instala-se diretamente num telemóvel (fora do Google Play).':
      'The APK installs straight onto a phone (outside Google Play).',
  'Guarda uma cópia da keystore e da palavra-passe num sítio seguro. Se as perderes, não podes publicar atualizações desta app no Google Play.': 'Keep a copy of the keystore and its password somewhere safe. If you lose them, you cannot publish updates of this app on Google Play.',
  'Fica no pubspec.yaml (version: nome+número). Cada envio para o Google Play tem de ter um número de compilação maior do que o anterior.': 'It is saved in pubspec.yaml (version: name+number). Every upload to Google Play needs a higher build number than the previous one.',
  'A palavra-passe fica em android/key.properties, que o DartRAD põe no .gitignore. Nada é enviado para a internet.': 'The password is stored in android/key.properties, which DartRAD adds to .gitignore. Nothing is sent to the internet.',
  'Este App Bundle (.aab) é o ficheiro que se envia na Google Play Console. O DartRAD não o envia: és tu que o carregas lá.': 'This App Bundle (.aab) is the file you upload in the Google Play Console. DartRAD does not upload it: you do that yourself.',
  'Este APK assinado pode instalar-se diretamente num telemóvel Android. Para o Google Play usa o App Bundle (.aab).':
      'This signed APK can be installed straight onto an Android phone. For Google Play, use the App Bundle (.aab).',
  'Indica o ficheiro da keystore.': 'Enter the keystore file.',
  'O alias usa só letras, números, _ . e - (por exemplo: upload).':
      'The alias uses only letters, digits, _ . and - (for example: upload).',
  'Escreve o teu nome (ou o da empresa): fica no certificado.':
      'Enter your name (or your company\'s): it goes into the certificate.',
  'O país escreve-se com duas letras (PT, BR…), ou fica vazio.': 'The country is two letters (PT, US…), or empty.',
  'A validade é de 25 a 100 anos (o Google Play pede pelo menos 25).':
      'Validity is 25 to 100 years (Google Play asks for at least 25).',
  'A palavra-passe tem de ter pelo menos 6 carateres.': 'The password must have at least 6 characters.',
  'As duas palavras-passe não são iguais.': 'The two passwords do not match.',
  'Escreve a palavra-passe da keystore.': 'Enter the keystore password.',
  'A versão escreve-se com números separados por pontos, como 1.0.0.':
      'The version is numbers separated by dots, such as 1.0.0.',
  'O número de compilação é um inteiro entre 1 e 2100000000.': 'The build number is an integer from 1 to 2100000000.',
  'O build.gradle não tem a estrutura esperada (falta o bloco android { }). Não foi alterado: configura a assinatura à mão (Ajuda ▸ Executar e compilar).': 'The build.gradle does not have the expected structure (the android { } block is missing). It was not changed: set up signing by hand (Help ▸ Run and build).',
  'A publicar para Android…': 'Publishing for Android…',
  'O projeto não tem a pasta android (android/app/build.gradle.kts). Cria-a na pasta do projeto com: flutter create --platforms=android .': 'The project has no android folder (android/app/build.gradle.kts). Create it in the project folder with: flutter create --platforms=android .',
  'Não encontrei o Android SDK, que é preciso para compilar para Android. Instala o Android Studio (traz o SDK) e vê o que falta em Ferramentas ▸ Flutter doctor.': 'The Android SDK was not found, and it is needed to build for Android. Install Android Studio (it includes the SDK) and see what is missing in Tools ▸ Flutter doctor.',
  'Não encontrei o keytool (vem com o Java e com o Android Studio). Instala o Android Studio ou define a variável JAVA_HOME.': 'keytool was not found (it comes with Java and with Android Studio). Install Android Studio or set the JAVA_HOME variable.',
  'Versão {0} gravada no pubspec.yaml.': 'Version {0} saved in pubspec.yaml.',
  'Já existe um ficheiro em {0}: não foi substituído. Escolhe "Usar existente" ou outro caminho.':
      'A file already exists at {0}: it was not replaced. Choose "Use existing" or another path.',
  'O keytool não criou a keystore (código {0}).': 'keytool did not create the keystore (code {0}).',
  'Keystore criada: {0}': 'Keystore created: {0}',
  'Guarda uma cópia desta keystore e da palavra-passe num sítio seguro (fora deste computador). Se a perderes, não podes publicar atualizações desta app no Google Play.': 'Keep a copy of this keystore and its password somewhere safe (off this computer). If you lose it, you cannot publish updates of this app on Google Play.',
  'Não encontrei a keystore {0}.': 'Keystore {0} was not found.',
  'A keystore não abriu com essa palavra-passe, ou não tem a chave "{0}".':
      'The keystore did not open with that password, or it has no key "{0}".',
  'Keystore confirmada: {0} (chave "{1}").': 'Keystore checked: {0} (key "{1}").',
  'android/key.properties escrito (tem as palavras-passe: fica fora do Git).':
      'android/key.properties written (it holds the passwords: it stays out of Git).',
  '.gitignore atualizado: o key.properties (e a keystore, se estiver no projeto) não vão para o Git.':
      '.gitignore updated: key.properties (and the keystore, if it is inside the project) stay out of Git.',
  'Assinatura release configurada em {0} (cópia do original em {1}).':
      'Release signing set up in {0} (copy of the original in {1}).',
  'O {0} já lê o key.properties.': '{0} already reads key.properties.',
  'O {0} já tem uma assinatura release própria e não foi alterado: o key.properties só conta se essa configuração o ler.': '{0} already has its own release signing and was not changed: key.properties only counts if that configuration reads it.',
  'A compilar para Android (release)…': 'Building for Android (release)…',
  'O Flutter não encontrou o Android SDK. Corre Ferramentas ▸ Flutter doctor para ver o que falta.':
      'Flutter did not find the Android SDK. Run Tools ▸ Flutter doctor to see what is missing.',
  'A compilação falhou (código {0}).': 'The build failed (code {0}).',
  'Pronto em {0} s: {1}  (clica para abrir a pasta)': 'Done in {0} s: {1}  (click to open the folder)',
  'Não foi possível publicar: {0}': 'Could not publish: {0}',
  // Importar tema (design tokens)
  'Importar tema (design tokens)…': 'Import theme (design tokens)…',
  'Importar tema (design tokens)': 'Import theme (design tokens)',
  'Tema importado de {0} ({1}): {2} tokens aplicados.': 'Theme imported from {0} ({1}): {2} tokens applied.',
  'Design tokens (JSON)': 'Design tokens (JSON)',
  'Cor principal': 'Primary color',
  'Cor secundária': 'Secondary color',
  'Cor terciária': 'Tertiary color',
  'Cor de erro': 'Error color',
  'superfície': 'surface',
  'fundo': 'background',
  'texto': 'text',
  'ícone': 'icon',
  'contorno': 'border',
  'sucesso': 'success',
  'aviso': 'warning',
  'informação': 'info',
  'sombra': 'shadow',
  'véu': 'overlay',
  'ligação': 'link',
  'texto sobre a cor': 'text on the color',
  'não usado: o tema não tem lugar para {0}': 'not used: the theme has no slot for {0}',
  'não usado: o DartRAD gera esta cor ({0}) a partir da principal':
      'not used: DartRAD derives this color ({0}) from the primary one',
  'não usado: outro token ficou com este lugar': 'not used: another token took this slot',
  'não usado: o nome não diz o papel (escolhe o lugar à mão)':
      "not used: the name doesn't say its role (pick the slot by hand)",
  'não usado: alias por resolver ({0})': 'not used: unresolved alias ({0})',
  'ignorado': 'ignored',
  'O ficheiro não é JSON válido: {0}': 'The file is not valid JSON: {0}',
  'Não encontrei design tokens neste ficheiro (W3C, Tokens Studio ou Figma Variables).':
      'No design tokens found in this file (W3C, Tokens Studio or Figma Variables).',
  'Não foi possível ler o ficheiro: {0}': 'Could not read the file: {0}',
  'Outro ficheiro…': 'Another file…',
  '{0} tokens: {1} usados, {2} não usados.': '{0} tokens: {1} used, {2} not used.',
  'Aplicar': 'Apply',
  'Valores do modo': 'Values from mode',
  'Modo do tema': 'Theme mode',
  'Manter o do projeto': "Keep the project's",
  'não usado': 'not used',
  'ignorar': 'ignore',
  'O DartRAD gera o modo escuro e as outras cores (superfícies, textos, contornos) a partir destas. '
          'Os lugares sem token ficam como estão no projeto.':
      'DartRAD derives dark mode and the other colors (surfaces, text, borders) from these. '
      'Slots without a token keep the project value.',
  'A fonte {0} não está em assets/fonts: até a juntares, a app usa a do sistema.':
      "The font {0} is not in assets/fonts: until you add it, the app uses the system font.",
  'Principal': 'Primary',
  'Secundária': 'Secondary',
  'Terciária': 'Tertiary',
  'Erro': 'Error',
  'Superfície': 'Surface',
  'Texto de exemplo': 'Sample text',
  'Botão': 'Button',
  // Modelos de projeto (Ficheiro ▸ Novo projeto a partir de modelo)
  'Novo projeto a partir de modelo…': 'New project from template…',
  'Novo projeto a partir de modelo': 'New project from template',
  'A partir de modelo': 'From a template',
  'Lista, login, loja ou painel, prontos a executar': 'List, login, shop or dashboard, ready to run',
  'Modelo': 'Template',
  'Sem acentos nem espaços: só letras de A a Z, números e _ (a começar por letra).':
      'No accents or spaces: only letters A to Z, digits and _ (starting with a letter).',
  'Falta o {0} do Flutter ({1}). Um antivírus pode tê-lo retirado: põe a pasta do Flutter nas '
          'exceções do antivírus e volta a instalar o DartRAD IDE (ou o Flutter).':
      'Flutter\'s {0} is missing ({1}). An antivirus may have removed it: add the Flutter folder to the '
          'antivirus exceptions and install DartRAD IDE (or Flutter) again.',
  'Não se encontrou o Flutter ({0}). Escolhe o flutter.bat em Ferramentas ▸ Opções….':
      'Flutter was not found ({0}). Choose flutter.bat in Tools ▸ Options….',
  'A pasta {0} ficou para trás: {1}': 'The folder {0} was left behind: {1}',
  'Não foi possível criar o projeto': 'The project could not be created',
  'Código de saída: {0}': 'Exit code: {0}',
  'Pasta do projeto: {0}': 'Project folder: {0}',
  'Flutter: {0}': 'Flutter: {0}',
  'Últimas linhas da saída:': 'Last lines of the output:',
  'Escolhe a pasta.': 'Choose the folder.',
  'Fica em: {0}': 'Goes to: {0}',
  'Cada modelo é uma app completa, com dados de exemplo escritos em código (não precisa de internet). O DartRAD corre "flutter create": pode demorar meio minuto.':
      'Each template is a complete app with sample data written in code (no internet needed). DartRAD runs '
      '"flutter create": it can take half a minute.',
  'Modelo "{0}": {1} formulários. Carrega em F9 para o executar.':
      'Template "{0}": {1} forms. Press F9 to run it.',
  // Nomes e descrições dos modelos (lib/core/modelos.dart; o teste test/modelos_test.dart verifica-os)
  'Lista com detalhe': 'List with details',
  'Contactos com pesquisa e uma ficha para criar, editar e apagar.':
      'Contacts with search and a form to create, edit and delete them.',
  'Login e área reservada': 'Login and members area',
  'Entrar com email e palavra-passe (validados) e uma página inicial com mensagens.':
      'Sign in with email and password (validated) and a home page with messages.',
  'Loja': 'Shop',
  // Nomes propostos dos projetos de modelo (defaultName em core/modelos.dart)
  'Contactos': 'Contacts',
  'AreaReservada': 'MembersArea',
  'Painel': 'Dashboard',
  'Catálogo em grelha com filtros, ficha do produto e carrinho com o total.':
      'Catalogue grid with filters, product page and a cart with the total.',
  // Editor de fluxogramas (lógica de eventos em ações)
  '(escolher)': '(choose)',
  'Abrir formulário': 'Open form',
  'Ao gravar o fluxograma, o esqueleto Future<void> nome(TComponent sender) async aparece na unidade.':
      'When the flowchart is saved, the skeleton Future<void> name(TComponent sender) async appears in the unit.',
  'Apagar': 'Delete',
  'Aviso em baixo (SnackBar)': 'Bottom notice (SnackBar)',
  'Campo': 'Field',
  'Chamar procedimento': 'Call procedure',
  'Como': 'How',
  'Comparação': 'Comparison',
  'Componente': 'Component',
  'Condição': 'Condition',
  'Condição (Se…)': 'Condition (If…)',
  'Conjunto de dados': 'Dataset',
  'Cor (clRed, clPrimary ou #RRGGBB)': 'Colour (clRed, clPrimary or #RRGGBB)',
  'Código Dart': 'Dart code',
  'Código gerado (no .g.dart)': 'Generated code (in the .g.dart)',
  'Dados': 'Data',
  'Dados (TDataSet)': 'Data (TDataSet)',
  'Descer': 'Move down',
  'Duplicar': 'Duplicate',
  'Erro de sintaxe: {0}': 'Syntax error: {0}',
  'Escolhe uma ação no fluxograma para ver as propriedades. Os textos aceitam {expressão}, por ex. "Olá, {editNome.text}".':
      'Pick an action in the flowchart to see its properties. Texts accept {expression}, e.g. "Hello, {editNome.text}".',
  'Escrever a condição em Dart': 'Write the condition in Dart',
  'Esperar': 'Wait',
  'Esta ação não tem propriedades.': 'This action has no properties.',
  'Expressão': 'Expression',
  'Falso': 'False',
  'Fechar este formulário': 'Close this form',
  'Fim': 'End',
  'Fluxograma de {0}': 'Flowchart of {0}',
  'Formulário': 'Form',
  'Inserir componente.propriedade': 'Insert component.property',
  'Interface': 'Interface',
  'Lógica': 'Logic',
  'Mensagem de erro': 'Error message',
  'Milissegundos': 'Milliseconds',
  'Modal (espera que feche)': 'Modal (waits until it closes)',
  'Mostrar': 'Show',
  'Mostrar mensagem': 'Show message',
  'Mudar propriedade': 'Change property',
  'Navegação': 'Navigation',
  'No ramo Erro, restRequest.lastError diz o que falhou.': 'In the Error branch, restRequest.lastError says what failed.',
  'Nome do procedimento': 'Procedure name',
  'Não': 'No',
  'Operação': 'Operation',
  'Parar aqui': 'Stop here',
  'Passar a código': 'Turn into code',
  'Pedido REST': 'REST request',
  'Pergunta': 'Question',
  'Perguntar (Sim/Não)': 'Ask (Yes/No)',
  'Propriedade': 'Property',
  'Pôr aqui a próxima ação da paleta': 'Put the next palette action here',
  'Regra': 'Rule',
  'Sim': 'Yes',
  'Subir': 'Move up',
  'Substituir este': 'Replace this one',
  'Texto': 'Text',
  'Tirar o fluxograma': 'Remove the flowchart',
  'Título': 'Title',
  'Usar uma expressão': 'Use an expression',
  'Validar campo': 'Validate field',
  'Valor': 'Value',
  'Valor (expressão)': 'Value (expression)',
  'Valor (uma linha por item)': 'Value (one line per item)',
  'Verdadeiro': 'True',

  // Editor de fluxogramas: paleta, teclado, avisos e listas com nomes
  'Clica numa ação para a pôr a seguir à escolhida.': 'Click an action to put it after the selected one.',
  'Clica numa ação para a pôr no fim.': 'Click an action to put it at the end.',
  'Clica numa ação para a pôr no ramo escolhido.': 'Click an action to put it in the chosen branch.',
  'Ainda não há ações': 'No actions yet',
  'Clica numa ação da lista à esquerda para começar. Depois, o "+" de cada ramo diz onde entra a seguinte.':
      'Click an action in the list on the left to start. After that, the "+" of each branch says where the next one goes.',
  'Nenhuma ação escolhida': 'No action selected',
  'Subir (Alt+↑)': 'Move up (Alt+↑)',
  'Descer (Alt+↓)': 'Move down (Alt+↓)',
  'Duplicar (Ctrl+D)': 'Duplicate (Ctrl+D)',
  'Apagar (Del)': 'Delete (Del)',
  'Comparar com': 'Compare with',
  'Olá, {editNome.text}': 'Hello, {editNome.text}',
  'Expressão Dart: o resultado é o valor.': 'Dart expression: its result is the value.',
  'Texto: aceita {expressão} lá dentro.': 'Text: accepts {expression} inside.',
  'Confirmar': 'Confirm',
  'Tem a certeza?': 'Are you sure?',
  'Campo obrigatório': 'Required field',
  'é igual a': 'is equal to',
  'é diferente de': 'is different from',
  'é menor que': 'is less than',
  'é menor ou igual a': 'is less than or equal to',
  'é maior que': 'is greater than',
  'é maior ou igual a': 'is greater than or equal to',
  'está vazio': 'is empty',
  'está preenchido': 'is filled in',
  'contém': 'contains',
  'é verdadeiro': 'is true',
  'é falso': 'is false',
  'Obrigatório (não pode ficar vazio)': 'Required (cannot be empty)',
  'Email válido': 'Valid email',
  'Número': 'Number',
  'Ir para o primeiro registo (first)': 'Go to the first record (first)',
  'Registo anterior (prior)': 'Previous record (prior)',
  'Registo seguinte (next)': 'Next record (next)',
  'Ir para o último registo (last)': 'Go to the last record (last)',
  'Novo registo (insert)': 'New record (insert)',
  'Editar o registo (edit)': 'Edit the record (edit)',
  'Gravar o registo (post)': 'Save the record (post)',
  'Cancelar a edição (cancel)': 'Cancel the edit (cancel)',
  'Apagar o registo (delete)': 'Delete the record (delete)',
  'Abrir (open)': 'Open (open)',
  'Atualizar (refresh)': 'Refresh (refresh)',
  'Falta escolher o componente.': 'Choose the component.',
  'Falta escolher a propriedade.': 'Choose the property.',
  'Falta escolher o campo a validar.': 'Choose the field to validate.',
  'Falta escolher o formulário.': 'Choose the form.',
  'Falta escolher o conjunto de dados.': 'Choose the dataset.',
  'Falta escolher o TRESTRequest.': 'Choose the TRESTRequest.',
  'Falta o nome do procedimento.': 'The procedure name is missing.',
  'Falta o valor a comparar (sem ele, a condição é sempre verdadeira).':
      'The value to compare is missing (without it, the condition is always true).',
  '1 ação por completar': '1 action to complete',
  '{0} ações por completar': '{0} actions to complete',
  'Põe pelo menos uma ação no fluxograma.': 'Put at least one action in the flowchart.',
  'O evento fica sem procedimento. Ctrl+Z no IDE desfaz.': 'The event is left without a handler. Ctrl+Z in the IDE undoes it.',
  'Escreve este código na unidade: o evento deixa de ser um fluxograma.':
      'Writes this code into the unit: the event stops being a flowchart.',
  'Descartar as alterações?': 'Discard the changes?',
  'O fluxograma foi alterado. Se saíres agora, as alterações perdem-se.':
      'The flowchart was changed. If you leave now, the changes are lost.',
  'Descartar': 'Discard',
  'Continuar a editar': 'Keep editing',

  // Revisão de design 2: textos que estavam fora de tr() (diálogos, inspetor, paleta, janela principal)
  'O DartRAD corre "flutter create" (Windows, Android e Web). Pode demorar meio minuto.':
      'DartRAD runs "flutter create" (Windows, Android and Web). It can take half a minute.',
  'Editor de listas — {0}': 'List editor — {0}',
  'Cada linha é um item. Enter cria uma linha nova.': 'Each line is an item. Enter starts a new line.',
  'Executar (com a app aberta, aplica as alterações a quente)': 'Run (with the app open, applies the changes live)',
  'Compilar para Windows': 'Build for Windows',
  'Foco no inspetor de objetos': 'Focus the Object Inspector',
  'Desfazer / refazer': 'Undo / redo',
  'Eliminar o que está selecionado': 'Delete the selection',
  'Setas': 'Arrow keys',
  'Mover (Ctrl: 1 px; Shift: redimensionar)': 'Move (Ctrl: 1 px; Shift: resize)',
  'Alt ao arrastar': 'Alt while dragging',
  'Ignorar a grelha': 'Ignore the grid',
  'Shift ao colocar': 'Shift while placing',
  'Manter o componente escolhido na paleta': 'Keep the component selected in the palette',
  'Versão {0} · VBC SoftSuite': 'Version {0} · VBC SoftSuite',
  '{0} componentes em {1} páginas ({2}). Assistentes: LaLa (local) e Claude. F1 abre a Ajuda; Ajuda ▸ Novidades mostra o que mudou.':
      '{0} components in {1} pages ({2}). Assistants: LaLa (local) and Claude. F1 opens Help; Help ▸ What\'s new shows what changed.',
  '© 2026 Herbert Junior (VBC SoftSuite). O Flutter, o Dart e os pacotes abaixo têm as suas próprias licenças.':
      '© 2026 Herbert Junior (VBC SoftSuite). Flutter, Dart and the packages below have their own licenses.',
  'Botões, caixas e grelhas com relevos 3D, como no Delphi 7. Aplica-se ao designer e à aplicação.':
      'Buttons, boxes and grids with 3D bevels, as in Delphi 7. Applies to the designer and to the app.',
  'Componentes Material do Flutter. Aplica-se ao designer e à aplicação.':
      'Flutter Material components. Applies to the designer and to the app.',
  'As fontes da lista são as de assets/fonts (ficam registadas no pubspec ao gravar). Para os ecrãs acompanharem o modo escuro, usa as cores do tema (clPrimary, clSurface…) em vez de cores fixas.':
      'The fonts in the list are the ones in assets/fonts (registered in the pubspec on save). For screens to follow dark mode, use theme colors (clPrimary, clSurface…) instead of fixed colors.',
  'Função async corrida antes do primeiro formulário (caminho a partir de lib/).':
      'Async function run before the first form (path relative to lib/).',
  'Nenhum ícone com "{0}".': 'No icon matching "{0}".',

  // Editor da lista de ícones
  '(sem ícone)': '(no icon)',
  'Tirar da lista': 'Remove from the list',
  'Ícones — {0}': 'Icons — {0}',
  'Sem ícones': 'No icons',
  'Carrega em "Adicionar ícone" para escolher o primeiro.': 'Press "Add icon" to choose the first one.',
  'Adicionar ícone': 'Add icon',
  'Um ícone por item, pela mesma ordem. Clica numa linha para escolher o ícone.':
      'One icon per item, in the same order. Click a row to choose its icon.',
  'Um ícone por item, pela ordem dos Items. Clica numa linha para escolher o ícone; um item sem ícone mostra só o texto.':
      'One icon per item, in the order of Items. Click a row to choose its icon; an item without an icon shows only its text.',

  // Formulário a partir de descrição
  'Diz os campos, os botões e o que cada botão faz. Ctrl+Enter gera.':
      'Say which fields and buttons it has and what each button does. Ctrl+Enter generates.',
  '1 componente': '1 component',
  '1 procedimento de evento': '1 event handler',
  '{0} procedimentos de evento': '{0} event handlers',
  '1 aviso (vai também para as Mensagens):': '1 warning (also sent to Messages):',
  '… e mais {0}.': '… and {0} more.',

  // Inspetor de objetos
  '{0} componentes selecionados': '{0} components selected',
  'Propriedades': 'Properties',
  'Eventos': 'Events',
  'Duplo clique no nome do evento (ou Enter, ou …) cria o procedimento e abre o código. O botão do fluxograma desenha o evento com ações, sem escrever código. Escreve um nome e Enter para usar outro procedimento.':
      'Double-click the event name (or Enter, or …) to create the handler and open the code. The flowchart button draws the event with actions, without writing code. Type a name and press Enter to use another handler.',
  'Seleciona um só componente para ver os eventos.': 'Select a single component to see its events.',
  'Este componente não tem eventos.': 'This component has no events.',
  'Negrito': 'Bold',
  ': valor diferente do predefinido': ': value differs from the default',
  '{0}  ·  predefinido: {1}': '{0}  ·  default: {1}',
  'outro componente do formulário ({0})': 'another component on the form ({0})',
  'texto  ·  (o nome do formulário não se muda aqui)': 'text  ·  (the form name cannot be changed here)',
  '(TStrings) 1 linha': '(TStrings) 1 line',
  '(TStrings) {0} linhas': '(TStrings) {0} lines',
  '(nenhum)': '(none)',
  '(nenhuma)': '(none)',
  '1 ícone': '1 icon',
  '{0} ícones': '{0} icons',
  'Imagens': 'Images',
  '→ {0} · fluxograma': '→ {0} · flowchart',
  '(sem procedimento: Enter cria {0})': '(no handler: Enter creates {0})',
  '{0} (já não existe)': '{0} (no longer exists)',
  'Não há nenhum {0} no formulário': 'There is no {0} on the form',
  '{0} já não existe neste formulário.': '{0} no longer exists on this form.',
  'Procedimentos existentes': 'Existing handlers',
  '(desligar)': '(disconnect)',
  'Editar o fluxograma': 'Edit the flowchart',
  'Desenhar em fluxograma (sem escrever código)': 'Draw as a flowchart (no code to write)',
  'Abrir o código do evento': 'Open the event code',

  // Paleta e mensagens
  'Seta (sem componente)': 'Arrow (no component)',
  '(clique e depois clique no formulário; duplo clique para pôr já)':
      '(click, then click on the form; double-click to place it right away)',
  'Sem mensagens. O resultado de executar e compilar aparece aqui.':
      'No messages. The output of running and building appears here.',

  // Publicar para Android
  'Esconder as palavras-passe': 'Hide the passwords',
  'Mostrar as palavras-passe': 'Show the passwords',
  'Falta corrigir 1 campo (está assinalado acima).': '1 field needs fixing (it is marked above).',
  'Falta corrigir {0} campos (estão assinalados acima).': '{0} fields need fixing (they are marked above).',

  // Importar tema
  'Não deu para usar este ficheiro': 'This file could not be used',
  'Escolhe outro em "Outro ficheiro…".': 'Choose another one with "Another file…".',
  'Como fica o tema da aplicação': 'How the app theme will look',

  // Janela principal
  'Importar': 'Import',
  'Abrir': 'Open',
  'Alinhar à esquerda': 'Align left',
  'Alinhar centros na horizontal': 'Align centers horizontally',
  'Alinhar à direita': 'Align right',
  'Alinhar em cima': 'Align top',
  'Alinhar centros na vertical': 'Align centers vertically',
  'Alinhar em baixo': 'Align bottom',
  'Espaçar igualmente na horizontal (3 ou mais)': 'Space equally horizontally (3 or more)',
  'Espaçar igualmente na vertical (3 ou mais)': 'Space equally vertically (3 or more)',
  'Mesma largura': 'Same width',
  'Mesma altura': 'Same height',
  'Centrar no contentor (horizontal)': 'Center in the container (horizontal)',
  'Centrar no contentor (vertical)': 'Center in the container (vertical)',
  'Esconder o assistente': 'Hide the assistant',
  'Mostrar o assistente': 'Show the assistant',
  'Seguir o Windows': 'Follow Windows',
  'Aplicar alterações (reinício a quente)': 'Apply changes (hot restart)',
  'Mudar para o tema claro': 'Switch to the light theme',
  'Mudar para o tema escuro': 'Switch to the dark theme',
  'Aplicar alterações à app aberta (F9)': 'Apply changes to the running app (F9)',
  'Executar (F9)': 'Run (F9)',
  '{0} (formulário principal)': '{0} (main form)',
  'por gravar': 'unsaved',
  '{0} (o 1.º selecionado é a referência)': '{0} (the first selected is the reference)',
  '{0}.g.dart · gerado a partir do desenho do formulário. Não se edita: o teu código fica no separador Código.':
      '{0}.g.dart · generated from the form design. Not editable: your code lives in the Code tab.',
  'Desenho do formulário (F12 alterna)': 'Form design (F12 toggles)',
  'O teu código Dart (F12 alterna)': 'Your Dart code (F12 toggles)',
  'Código gerado a partir do formulário (só leitura)': 'Code generated from the form (read-only)',
  'Setas movem · Shift+setas redimensionam · Ctrl: 1 px · Alt ao arrastar: sem grelha':
      'Arrows move · Shift+arrows resize · Ctrl: 1 px · Alt while dragging: no grid',
  'Ctrl+Espaço: sugestões · escreve "componente." para ver os membros':
      'Ctrl+Space: suggestions · type "component." to see its members',
  '{0} selecionados': '{0} selected',
  'Lin {0}, Col {1}': 'Ln {0}, Col {1}',
  'A colocar: {0}': 'Placing: {0}',
  'Os projetos que abrires aparecem aqui.': 'The projects you open appear here.',

  // Novo formulário a partir de descrição
  'Novo formulário a partir de descrição…': 'New form from description…',
  'Novo formulário a partir de descrição': 'New form from description',
  'LaLa (no teu computador)': 'LaLa (on your computer)',
  'Descreve o ecrã: o {0} desenha-o e tu revês antes de o criar.':
      'Describe the screen: {0} designs it and you review it before it is created.',
  'Nome do formulário': 'Form name',
  'Nome inválido': 'Invalid name',
  'Já existe': 'Already exists',
  'Descrição': 'Description',
  'Ex.: ecrã de inscrição num evento com nome, email, telefone, número de pessoas, '
          'um interruptor "preciso de transporte" e um botão Inscrever que valida o email.':
      'E.g.: event sign-up screen with name, email, phone, number of people, '
          'a "I need transport" switch and a Sign up button that checks the email.',
  '{0} avisos (vão também para as Mensagens):': '{0} warnings (also sent to Messages):',
  'Gerar': 'Generate',
  'Gerar de novo': 'Generate again',
  'Criar formulário': 'Create form',
  'Painel de administração': 'Admin dashboard',
  'Barra de navegação com resumo em cartões, tabela de encomendas, clientes e definições.':
      'Navigation bar with summary cards, an orders table, customers and settings.',

  // Opções do assistente
  'low — rápido e barato, para perguntas simples': 'low — fast and cheap, for simple questions',
  'medium — equilíbrio': 'medium — balanced',
  'high — recomendado para desenhar e programar': 'high — recommended for designing and coding',
  'xhigh — mais cuidadoso, gasta mais': 'xhigh — more careful, costs more',
  'max — o máximo (lento e caro)': 'max — the maximum (slow and expensive)',
  'Chave guardada (encriptada nesta conta do Windows).': 'Key saved (encrypted for this Windows account).',
  'Falta a chave.': 'The key is missing.',
  'Ligação OK: respondeu {0} (custo de uma fração de cêntimo).':
      'Connection OK: {0} answered (cost: a fraction of a cent).',
  'Agentes externos': 'External agents',
  'API local': 'Local API',
  'LaLa: a atualizar os índices de {0}…': 'LaLa: updating the indexes of {0}…',
  'A atualizar os índices; o progresso aparece no painel Mensagens.':
      'Updating the indexes; progress is shown in the Messages panel.',
  'LaLa: índices atualizados.': 'LaLa: indexes updated.',
  'LaLa: a indexação terminou com o código {0}.': 'LaLa: indexing ended with code {0}.',
  'Estado': 'Status',
  'Ligado: LaLa {0}, modelo {1}{2}': 'Connected: LaLa {0}, model {1}{2}',
  ' (ocupado)': ' (busy)',
  'A verificar…': 'Checking…',
  'Desligado': 'Off',
  'Verificar': 'Check',
  'Ligar': 'Connect',
  'Ponte do LaLa': 'LaLa bridge',
  'O LaLa completo, com voz, instala-se à parte. Ver a página do LaLa': 'The full LaLa, with voice, installs separately. See the LaLa page',
  'Pasta do LaLa (para a biblioteca)': 'LaLa folder (for the library)',
  'O IDE já não usa a ponte do LaLa: o LaLa fala direto com o Ollama. O endereço da ponte que tinhas guardado fica como está, mas já não conta.':
      'The IDE no longer uses the bridge: LaLa talks directly to Ollama. The bridge address you had saved stays as it is, but no longer counts.',
  'O código de acesso é lido de ~/.openjarvis/ponte_token.txt (o mesmo da app do telemóvel); '
          'nunca é mostrado nem gravado pelo DartRAD.':
      'The access code is read from ~/.openjarvis/ponte_token.txt (the same one the phone app uses); '
          'DartRAD never shows or stores it.',
  'Pasta do LaLa (para a biblioteca e o "Ligar")': 'LaLa folder (for the library and "Connect")',
  'Encontrado: rag.py e o ambiente Python do LaLa.': 'Found: rag.py and the LaLa Python environment.',
  'Não encontrei {0} e {1} aqui.': 'Could not find {0} and {1} here.',
  'Bibliotecas onde pesquisar': 'Libraries to search',
  'Sem a pasta do LaLa não há biblioteca.': 'Without the LaLa folder there is no library.',
  'A ler as bibliotecas do LaLa…': 'Reading the LaLa libraries…',
  '{0}  (sem índice)': '{0}  (no index)',
  'Atualizar os índices das bibliotecas escolhidas': 'Update the indexes of the selected libraries',
  'Só reprocessa o que mudou. Usa o rag.py do LaLa e o modelo de embeddings do Ollama, tudo neste PC.':
      'Only reprocesses what changed. Uses the LaLa rag.py and the Ollama embeddings model, all on this PC.',
  'Versão das bibliotecas do DartRAD': 'DartRAD library versions',
  '{0}: versão {1}, fontes de {2}': '{0}: version {1}, sources from {2}',
  'Bibliotecas do LaLa: {0}': 'LaLa libraries: {0}',
  '{0} {1} (fontes de {2})': '{0} {1} (sources from {2})',
  'O setup substituiu o índice por um mais novo; o anterior ficou em {0}.':
      'Setup replaced the index with a newer one; the previous one was kept at {0}.',
  'Chave da API (os custos vão para os teus créditos de API)': 'API key (costs are charged to your API credits)',
  'Chave: {0}. Cola outra para a substituir.': 'Key: {0}. Paste another one to replace it.',
  'Cola aqui a chave (sk-ant-…)': 'Paste the key here (sk-ant-…)',
  'Guardar': 'Save',
  'Chave apagada.': 'Key deleted.',
  'Crias a chave em console.anthropic.com ▸ API Keys. Fica encriptada com a proteção de dados '
          'do Windows (só a tua conta a lê) em {0}. Se a variável de '
          'ambiente ANTHROPIC_API_KEY existir, é essa que se usa.':
      'Create the key at console.anthropic.com ▸ API Keys. It is stored encrypted with Windows data '
          'protection (only your account can read it) in {0}. If the '
          'ANTHROPIC_API_KEY environment variable exists, that one is used instead.',
  '{0} — {1} / {2} por milhão de tokens': '{0} — {1} / {2} per million tokens',
  'Esforço (quanto pensa antes de responder)': 'Effort (how much it thinks before answering)',
  'Pode alterar o projeto (desenho e código)': 'May change the project (design and code)',
  'Desligado: só lê e sugere. Tudo o que faz desfaz-se com Ctrl+Z ou "Reverter".':
      'Off: it only reads and suggests. Everything it does can be undone with Ctrl+Z or "Revert".',
  'Mostrar o resumo do raciocínio': 'Show the reasoning summary',
  'Endereço da API (avançado)': 'API address (advanced)',
  'Normalmente https://api.anthropic.com. Muda só para um serviço compatível com a API do Claude.':
      'Normally https://api.anthropic.com. Change it only for a service compatible with the Claude API.',
  'Testar a ligação': 'Test the connection',
  'Outros agentes que o assistente pode consultar (ferramenta consultar_agente). "API do Claude": '
          'outro Claude, com outra chave, outro modelo ou instruções próprias. "Webhook JSON": qualquer '
          'serviço que receba POST {"pergunta": "..."} e responda {"resposta": "..."}.':
      'Other agents the assistant can consult (consultar_agente tool). "Claude API": '
          'another Claude, with another key, another model or its own instructions. "JSON webhook": any '
          'service that accepts POST {"pergunta": "..."} and answers {"resposta": "..."}.',
  'Ainda não há agentes externos.': 'There are no external agents yet.',
  'API do Claude · {0}': 'Claude API · {0}',
  'Remover': 'Remove',
  'Ligar outro agente': 'Connect another agent',
  'Agente {0}': 'Agent {0}',
  'Nome (sem espaços)': 'Name (no spaces)',
  'Tipo': 'Type',
  'Webhook JSON (qualquer serviço)': 'JSON webhook (any service)',
  'API do Claude (outra chave ou modelo)': 'Claude API (another key or model)',
  'Endereço (vazio = https://api.anthropic.com)': 'Address (empty = https://api.anthropic.com)',
  'URL do webhook': 'Webhook URL',
  'Para que serve (vai também como instruções de sistema)': 'What it is for (also sent as system instructions)',
  'Para que serve (o assistente lê isto)': 'What it is for (the assistant reads this)',
  'Chave / token (vazio = manter a atual)': 'Key / token (empty = keep the current one)',
  'Chave / token (opcional)': 'Key / token (optional)',
  'Nome: letras, números, _ ou -.': 'Name: letters, digits, _ or -.',
  'Já há um agente com esse nome.': 'There is already an agent with that name.',
  'URL inválido.': 'Invalid URL.',
  'Copiar (com o token)': 'Copy (with the token)',
  'Copiado.': 'Copied.',
  'Deixa outros agentes (Claude Code, Claude Desktop, scripts, outros programas) ligarem-se a este '
          'DartRAD: veem o projeto, usam as mesmas ferramentas do assistente e podem falar com ele. '
          'Só aceita ligações deste computador (127.0.0.1) e com o token.':
      'Lets other agents (Claude Code, Claude Desktop, scripts, other programs) connect to this '
          'DartRAD: they see the project, use the same tools as the assistant and can talk to it. '
          'It only accepts connections from this computer (127.0.0.1) that carry the token.',
  'Ligada em {0}': 'Running at {0}',
  'Desligada': 'Off',
  'Porta': 'Port',
  'Esconder': 'Hide',
  'Token novo. Os agentes ligados precisam do novo token.': 'New token. Connected agents need the new token.',
  'Novo token': 'New token',
  'Ligar o Claude Code a este DartRAD (MCP):': 'Connect Claude Code to this DartRAD (MCP):',
  'Ver o estado do projeto (REST):': 'See the project state (REST):',
  'Pontos de entrada: POST /mcp (protocolo MCP), GET /api, GET /api/estado, '
          'POST /api/assistente {"mensagem": "..."}, POST /api/ferramentas/<nome>. '
          'Pedidos ao assistente gastam os teus créditos de API, como os teus.':
      'Endpoints: POST /mcp (MCP protocol), GET /api, GET /api/estado, '
          'POST /api/assistente {"mensagem": "..."}, POST /api/ferramentas/<name>. '
          'Requests to the assistant spend your API credits, just like your own.',

  // Painel do assistente
  'A procurar o LaLa…': 'Looking for LaLa…',
  'O LaLa não está ligado.': 'LaLa is not running.',
  'Ligar o LaLa': 'Start LaLa',
  'Tentar de novo': 'Try again',
  '"Ligar o LaLa" abre a janela "{0}" (a ponte local, só em 127.0.0.1). '
          'Fechar essa janela desliga-o.':
      '"Start LaLa" opens the "{0}" window (the local bridge, 127.0.0.1 only). '
          'Closing that window stops it.',
  'Não encontrei o LaLa em {0}. Indica a pasta nas opções do assistente.':
      'Could not find LaLa in {0}. Set the folder in the assistant options.',
  'LaLa local (OpenJarvis modificado, com Ollama): gratuito, nada sai do PC':
      'Local LaLa (a modified OpenJarvis, with Ollama): free, nothing leaves the PC',
  'Claude pela API: altera o projeto sozinho; usa os teus créditos':
      'Claude through the API: changes the project by itself; uses your credits',
  '(modelo da ponte)': '(bridge model)',
  '{0} (o da ponte)': '{0} (the bridge one)',
  'Corre no teu PC: sem custos de API.': 'Runs on your PC: no API costs.',
  '  local · grátis': '  local · free',
  'Custo estimado: última resposta / toda a sessão.': 'Estimated cost: last answer / whole session.',
  '{0} tokens de entrada ({1} da cache), {2} de saída.': '{0} input tokens ({1} from cache), {2} output.',
  'Reverter as alterações desta resposta': 'Revert the changes of this answer',
  'Para usar o assistente, cola a tua chave da API do Claude (console.anthropic.com). '
          'Fica encriptada nesta conta do Windows e os custos vão para os teus créditos de API.':
      'To use the assistant, paste your Claude API key (console.anthropic.com). '
          'It is stored encrypted for this Windows account and costs are charged to your API credits.',
  'Configurar': 'Set up',
  'Pergunta ao LaLa sobre Flutter, Dart ou o teu formulário: ele consulta a biblioteca e sugere código que inseres com um clique.':
      'Ask LaLa about Flutter, Dart or your form: it searches the library and suggests code that you insert with one click.',
  'Pede ao Claude para desenhar formulários, escrever eventos ou explicar erros.':
      'Ask Claude to design forms, write events or explain errors.',
  'Faz um formulário de login com nome, palavra-passe e botão Entrar.':
      'Make a login form with name, password and a Sign in button.',
  'Quando carrego em Cumprimentar, mostra também a hora.': 'When I press Greet, also show the time.',
  'Porque é que o projeto não compila?': 'Why does the project not compile?',
  // painel do assistente com o LaLa (m5-ide-1-4-32)
  'Como mostro uma lista de nomes num ListView?': 'How do I show a list of names in a ListView?',
  'Criar formulário a partir desta descrição': 'Create a form from this description',
  'A trabalhar…': 'Working…',
  'Pergunta ao LaLa… (Enter envia, Shift+Enter muda de linha)': 'Ask LaLa… (Enter sends, Shift+Enter adds a line)',
  'Pede ao Claude… (Enter envia, Shift+Enter muda de linha)': 'Ask Claude… (Enter sends, Shift+Enter adds a line)',
  'Nova conversa': 'New conversation',
  'Enviar (Enter)': 'Send (Enter)',
  'Raciocínio: {0}': 'Reasoning: {0}',
  'Inserir no código (no cursor)': 'Insert into the code (at the cursor)',

  // Editor de menus
  'Subitem': 'Subitem',
  'Item': 'Item',
  'Editor de menus — {0}': 'Menu editor — {0}',
  'Novo item (a seguir)': 'New item (after this one)',
  'Novo subitem': 'New subitem',
  'Separador': 'Separator',
  'Subir um nível': 'Move up one level',
  'Descer um nível (fica submenu do de cima)': 'Move down one level (becomes a submenu of the item above)',
  'Eliminar (com os subitens)': 'Delete (with its subitems)',
  'Sem itens. Carrega em "Novo item".': 'No items. Press "New item".',
  'Escolhe um item à esquerda.': 'Pick an item on the left.',
  '& antes da letra de Alt; - é separador': '& before the Alt letter; - is a separator',
  'O código de cada item (OnClick) escreve-se como nos botões: '
          'no designer, clica no item do menu do formulário.':
      'The code of each item (OnClick) is written as for buttons: '
          'in the designer, click the item in the form menu.',

  // Ajuda
  '  (em código: {0})': '  (in code: {0})',
  'Explica-me o {0} do DartRAD com um exemplo.': 'Explain the DartRAD {0} to me with an example.',
  'Tenho uma dúvida sobre "{0}": ': 'I have a question about "{0}": ',
  'Nada encontrado para "{0}".': 'Nothing found for "{0}".',
  'Índice': 'Index',

  // Menu de contexto do designer
  'Nova página': 'New page',
  'Novo destino': 'New destination',
  'Editor de menus…': 'Menu editor…',
  'Duplo clique': 'Double-click',
  'Evento {0}': '{0} event',

  // Mensagens e estado do controlador
  'A criar o projeto…': 'Creating the project…',
  'Projeto criado em {0}': 'Project created in {0}',
  'A pasta do projeto tem {0} caracteres. Num caminho comprido a compilação para Windows pode falhar '
          '(erro FTK1011): se acontecer, passa o projeto para uma pasta curta.':
      'The project folder has {0} characters. On a long path the Windows build can fail '
          '(error FTK1011): if it does, move the project to a short folder.',
  'Não foi possível criar o projeto: {0}': 'Could not create the project: {0}',
  'Projeto aberto: {0}': 'Project opened: {0}',
  'A propriedade {0} está nula. Foi usado o valor por omissão.': 'Property {0} is null. The default value was used.',
  'Não foi possível abrir o projeto: {0}': 'Could not open the project: {0}',
  'Importados {0} ecrã(s) Flutter. Relatório em {1}': 'Imported {0} Flutter screen(s). Report in {1}',
  'A rever: ': 'To review: ',
  'Não foi possível importar: {0}': 'Could not import: {0}',
  'Projeto Flutter aberto: {0}': 'Flutter project opened: {0}',
  'Modo adotado: o teu lib/main.dart não é tocado. Para mostrar um formulário na tua app: '
          'Navigator.push(context, MaterialPageRoute(builder: (_) => TForm1().widget())); e no MaterialApp '
          'põe navigatorKey: radNavigatorKey (import "rad/dartrad.dart") para o showMessage e o show() funcionarem.':
      'Adopted mode: your lib/main.dart is not touched. To show a form in your app: '
          'Navigator.push(context, MaterialPageRoute(builder: (_) => TForm1().widget())); and in the MaterialApp '
          'set navigatorKey: radNavigatorKey (import "rad/dartrad.dart") so that showMessage and show() work.',
  'Não foi possível abrir o projeto Flutter: {0}': 'Could not open the Flutter project: {0}',
  'Acrescentado {0} a {1}.dart (como o uses do Delphi).': 'Added {0} to {1}.dart (like the Delphi uses clause).',
  'Projeto gravado.': 'Project saved.',
  'Erro ao gravar: {0}': 'Error while saving: {0}',
  'Dispositivo inválido: {0}': 'Invalid device: {0}',
  'O assistente quer executar a app': 'The assistant wants to run the app',
  'Um agente externo quer alterar o código': 'An external agent wants to change the code',
  'O assistente quer alterar o código': 'The assistant wants to change the code',
  'O assistente quer escrever este código no projeto. O código corre no teu computador quando executares o projeto: lê-o antes de aceitar.':
      'The assistant wants to write this code into the project. The code runs on your computer when you run the project: read it before accepting.',
  'O pedido veio de {0}. Só aceites se foste tu a pedir esta alteração: o código corre no teu computador quando executares o projeto.':
      'The request came from {0}. Only accept it if you asked for this change: the code runs on your computer when you run the project.',
  'Recusar': 'Refuse',
  '{0} linhas': '{0} lines',
  'Alterar': 'Change',
  'O assistente pediu para compilar e executar o projeto (como o F9). Só aceites se '
          'foste tu a pedir para executar ou testar. O código do projeto corre no teu computador.':
      'The assistant asked to build and run the project (like F9). Only accept if you asked it to run '
          'or test. The project\'s code runs on your computer.',
  'Não executar': 'Don\'t run',
  'Não há nenhum projeto aberto.': 'There is no project open.',
  'Nome inválido: "{0}".': 'Invalid name: "{0}".',
  'Já existe o formulário {0}.': 'Form {0} already exists.',
  'Novo formulário {0} a partir da descrição ({1} componentes). '
          'O código dos eventos foi verificado só na sintaxe: ao correr (F9), o compilador aponta o resto.':
      'New form {0} from the description ({1} components). '
          'The event code was only checked for syntax: when you run (F9), the compiler points out the rest.',
  'Novo formulário {0}. Para o abrir em código: {1} e depois {2}': 'New form {0}. To open it from code: {1} and then {2}',
  'O {0} não tem páginas: botão direito ▸ Nova página.': '{0} has no pages: right-click ▸ New page.',
  'O {0} tem TabsOnly: só mostra as abas, não as páginas.': '{0} has TabsOnly: it shows only the tabs, not the pages.',
  'Início': 'Home',
  'Pesquisar': 'Search',
  'Definições': 'Settings',
  'Nome repetido: "{0}".': 'Duplicate name: "{0}".',
  '{0} → {1} (posição {2})': '{0} → {1} (position {2})',
  'O nome do formulário não se muda aqui.': 'The form name cannot be changed here.',
  '"{0}" é uma palavra reservada.': '"{0}" is a reserved word.',
  'Já existe um componente chamado "{0}".': 'There is already a component called "{0}".',
  'Seleciona pelo menos um componente': 'Select at least one component',
  'Seleciona pelo menos {0} componentes (Shift+clique)': 'Select at least {0} components (Shift+click)',
  '{0} copiado': '{0} copied',
  '{0} componentes copiados': '{0} components copied',
  'Imagem da internet: aparece ao executar (o designer não a vai buscar).':
      'Internet image: shown when you run the app (the designer does not fetch it).',
  'Os itens de menu editam-se no editor de menus (duplo clique no MainMenu).':
      'Menu items are edited in the menu editor (double-click the MainMenu).',
  'As páginas (TTabSheet) só se colam num TPageControl.': 'Pages (TTabSheet) can only be pasted into a TPageControl.',
  'Nome de procedimento inválido: "{0}"': 'Invalid procedure name: "{0}"',
  'Fluxograma de {0}.{1}: {2} ações (procedimento {3}, gerado).':
      'Flowchart of {0}.{1}: {2} actions (procedure {3}, generated).',
  'Imagem copiada para {0}': 'Image copied to {0}',
  'Não foi possível usar a imagem: {0}': 'Could not use the image: {0}',
  '↻ Recarregamento a quente (r)': '↻ Hot reload (r)',
  '↻ Reinício a quente (R): o desenho do formulário mudou': '↻ Hot restart (R): the form design changed',
  'A executar…': 'Running…',
  'Aplicação terminada (código {0}).': 'Application ended (code {0}).',
  'A parar a aplicação…': 'Stopping the application…',
  'A compilar ({0})…': 'Building ({0})…',
  'Compilado em {0} s → {1}  (clica para abrir a pasta)': 'Built in {0} s → {1}  (click to open the folder)',
  'Pacotes atualizados.': 'Packages updated.',
  'pub get falhou ({0}).': 'pub get failed ({0}).',

  // Camadas do TLayerPanel na Estrutura (m4-importador-1-1-23)
  'camada {0}': 'layer {0}',
  'camada {0} (em cima)': 'layer {0} (top)',
  'camada {0} (em baixo)': 'layer {0} (bottom)',
  'Subir a camada': 'Move the layer up',
  'Descer a camada': 'Move the layer down',
  // Mapa de rotas (m7-importador-100-7)
  'Mapa de rotas…': 'Route map…',
  'Mapa de rotas': 'Route map',
  'O projeto não tem mapa de rotas ({0}, ao lado do .radproj). O importador escreve-o a partir das GoRoute de um projeto Flutter; também se pode escrever à mão.':
      'The project has no route map ({0}, next to the .radproj). The importer writes it from the GoRoutes of a Flutter project; it can also be written by hand.',
  'O {0} não tem rotas.': '{0} has no routes.',
  'parâmetros: {0}': 'parameters: {0}',
  'nome: {0}': 'name: {0}',
  'o {0} tem mais de 1 MB: não se lê.': '{0} is larger than 1 MB: it is not read.',
  'A rota {0} abre o {1}, que não está no projeto.': 'The route {0} opens {1}, which is not in the project.',

  // Fluxogramas
  'Falta escolher a operação.': 'Choose the operation.',
  'Escolher numa lista': 'Pick from a list',
  'Escolheu': 'Picked',
  'Cancelou': 'Canceled',
  'Escolher': 'Pick',
  'Opções (uma por linha)': 'Options (one per line)',
  'Guardar a escolha em': 'Store the choice in',
  'Propriedade de texto': 'Text property',
  'Faltam as opções da lista.': 'The list has no options.',

  // Tradução dos textos da app no designer (inspetor e TTextos)
  'Textos em:': 'Texts in:',
  'língua do desenho': 'design language',
  'Nova língua…': 'New language…',
  'Nova língua dos textos': 'New text language',
  'Código da língua (en, es, fr, pt_BR…)': 'Language code (en, es, fr, pt_BR…)',
  'Os textos traduzíveis deste formulário ganham uma versão nesta língua; na app, mudam quando o Application.locale muda.':
      "This form's translatable texts get a version in this language; in the app, they change when Application.locale changes.",
  '"{0}" não é um código de língua (por exemplo: en, es, pt_BR).': '"{0}" is not a language code (for example: en, es, pt_BR).',
  'em {0}; no desenho: "{1}"': 'in {0}; in the design: "{1}"',
  'Textos do código — {0}': 'Code texts — {0}',
  'Texto no código (TTextos.tr, TTextos.trf)': 'Text in the code (TTextos.tr, TTextos.trf)',
  'Tradução': 'Translation',
  'Tradução ({0})': 'Translation ({0})',
  'Apagar a linha': 'Delete the row',
  'Nova linha': 'New row',
  'No código, TTextos.tr("texto") e TTextos.trf("{0} clientes", [n]) mostram a tradução quando a app está nesta língua; sem tradução, fica o texto.':
      'In the code, TTextos.tr("text") and TTextos.trf("{0} customers", [n]) show the translation when the app is in this language; without a translation, the text stays.',
  'O texto não pode ter "=": é o que separa o texto da tradução.': 'The text cannot contain "=": it separates the text from the translation.',
  'Este texto já está numa linha acima.': 'This text is already in a row above.',
  // Modo de programador do Windows (E3 da +15)
  'Este projeto usa plugins, e o Windows só os compila com o Modo de programador ligado (Definições ▸ Sistema ▸ Para programadores). O DartRAD IDE não o liga sozinho.':
      'This project uses plugins, and Windows only builds them with Developer Mode on (Settings ▸ System ▸ For developers). DartRAD IDE does not turn it on by itself.',
  'Modo de programador do Windows': 'Windows Developer Mode',
  'Este projeto usa componentes com plugins (por exemplo TOpenDialog, TAudioPlayer, TAudioRecorder ou TMapView). Para compilar uma app com plugins, o Flutter precisa do Modo de programador do Windows, que vem desligado.':
      'This project uses components with plugins (for example TOpenDialog, TAudioPlayer, TAudioRecorder or TMapView). To build an app with plugins, Flutter needs Windows Developer Mode, which is off by default.',
  'Liga-o em Definições ▸ Sistema ▸ Para programadores ▸ Modo de programador, e depois carrega outra vez em Executar. O DartRAD IDE não muda definições do Windows sozinho.':
      'Turn it on in Settings ▸ System ▸ For developers ▸ Developer Mode, then press Run again. DartRAD IDE does not change Windows settings by itself.',
  'Abrir as definições de programador': 'Open developer settings',
  'LaLa não instalado.': 'LaLa is not installed.',
  'O LaLa só devolveu raciocínio, sem resposta (cortado no limite). Tenta de novo ou escolhe outro modelo.':
      'LaLa only returned its reasoning, with no answer (cut off at the limit). Try again or choose another model.',
  'A procurar o Ollama…': 'Looking for Ollama…',
  'O LaLa do IDE fala direto com o Ollama deste PC (127.0.0.1). Instala o Ollama e abre-o; os modelos aparecem aqui.':
      'The IDE\'s LaLa talks directly to the Ollama on this PC (127.0.0.1). Install Ollama and open it; the models show up here.',
  '(modelo por omissão)': '(default model)',
  '{0} (por omissão)': '{0} (default)',
  'A resposta do LaLa não traz o formulário: pode ter ficado só pelo raciocínio, cortada no limite da ponte. Tenta de novo ou escolhe outro modelo.':
      'The LaLa answer has no form: it may have stopped at its reasoning, cut off at the bridge limit. Try again or choose another model.',
};
