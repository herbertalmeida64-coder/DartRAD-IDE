// Traduções para inglês dos ficheiros do projeto e do alvo do F9 (à parte de ide_en.dart, para não se
// cruzar com as outras frentes; ide_en.dart junta-as).
const ideStringsEnFicheiros = <String, String>{
  // Alvo do F9
  'O alvo novo vale a partir da próxima vez que executares.': 'The new target applies the next time you run.',
  'Executar no Windows': 'Run on Windows',
  'Executar no Chrome': 'Run in Chrome',
  'Telemóvel': 'Phone',
  'Executar num telemóvel ou emulador ligado': 'Run on a connected phone or emulator',
  '{0} (emulador)': '{0} (emulator)',
  'A procurar…': 'Searching…',
  'Nenhum telemóvel ou emulador ligado': 'No phone or emulator connected',
  'Procurar dispositivos': 'Find devices',
  'Onde o F9 corre a app': 'Where F9 runs the app',
  'Alvo: {0}': 'Target: {0}',

  // Ficheiros do projeto
  'Separadores abertos ({0})': 'Open tabs ({0})',
  'Este ficheiro não abre no editor: {0}': 'This file does not open in the editor: {0}',
  'Não foi possível abrir {0}: {1}': 'Could not open {0}: {1}',
  '{0} gravado.': '{0} saved.',
  'O pubspec.yaml mudou.': 'pubspec.yaml changed.',
  'Obter pacotes': 'Get packages',
  '{0} mudou fora do IDE: voltou a ler-se.': '{0} changed outside the IDE: it was reloaded.',
  'Já existe {0}.': '{0} already exists.',
  'A unidade de um formulário muda de nome com o Name do formulário.':
      "A form's unit is renamed through the form's Name.",
  'Não foi possível mudar o nome: {0}': 'Could not rename: {0}',
  'Há alterações por gravar: grava antes de mudar o nome.': 'There are unsaved changes: save before renaming.',
  '{0} mudou fora do IDE e tem alterações por gravar: escolhe qual fica.':
      '{0} changed outside the IDE and has unsaved changes: choose which version to keep.',
  'O nome de "{0}" não mudou: ficaram alterações por gravar em {1}. Vê as Mensagens.':
      '"{0}" was not renamed: unsaved changes remain in {1}. See Messages.',
  'Não foi possível gravar tudo': 'Could not save everything',
  'A pasta "{0}" contém lib/forms, com as unidades dos formulários: não muda de nome nem se elimina na árvore.':
      'The folder "{0}" contains lib/forms, with the form units: it is not renamed or deleted in the tree.',
  'Há alterações que não se gravaram (o pormenor está nas Mensagens). O que ficou por gravar continua aberto.':
      'Some changes could not be saved (details in Messages). What was not saved stays open.',
  'O projeto não foi gravado: o pubspec.yaml tem alterações por gravar.':
      'The project was not saved: pubspec.yaml has unsaved changes.',
  'As unidades dos formulários não se eliminam na árvore dos ficheiros.':
      'Form units are not deleted from the file tree.',
  'Não foi possível eliminar {0}: {1}': 'Could not delete {0}: {1}',
  '{0} foi para a Reciclagem.': '{0} was moved to the Recycle Bin.',
  'Gerado a partir do desenho do formulário: só de leitura (é refeito ao gravar).':
      'Generated from the form design: read-only (it is rebuilt on save).',
  'O runtime do DartRAD (lib/rad): só de leitura (o IDE escreve-o ao gravar).':
      'The DartRAD runtime (lib/rad): read-only (the IDE writes it on save).',
  'Ficheiro grande (mais de 1 MB): aberto só para leitura.': 'Large file (over 1 MB): opened read-only.',
  'Este ficheiro não está em UTF-8: aberto só para leitura.': 'This file is not UTF-8: opened read-only.',
  'Este ficheiro mudou fora do IDE e tem alterações por gravar aqui.':
      'This file changed outside the IDE and has unsaved changes here.',
  'Carregar do disco': 'Load from disk',
  'Manter as minhas': 'Keep mine',
  'Novo ficheiro Dart': 'New Dart file',
  'Nome (ex.: cliente ou ClienteApi)': 'Name (e.g. customer or CustomerApi)',
  'Nova pasta': 'New folder',
  'Nome da pasta': 'Folder name',
  'Mudar o nome': 'Rename',
  'Nome novo': 'New name',
  'Eliminar "{0}"? Vai para a Reciclagem do Windows.': 'Delete "{0}"? It goes to the Windows Recycle Bin.',
  'Os imports que apontam para este ficheiro deixam de funcionar.':
      'Imports that point to this file will stop working.',
  'Novo ficheiro Dart…': 'New Dart file…',
  'Nova pasta…': 'New folder…',
  'Mudar o nome…': 'Rename…',
  'Eliminar…': 'Delete…',
  'Mostrar no Explorador': 'Show in Explorer',
  'Atualizar': 'Refresh',
  'Ficheiros': 'Files',
  'Ficheiros do projeto': 'Project files',

  // Procurar no projeto e testes
  'Os testes passaram.': 'The tests passed.',
  'Há testes a falhar (código {0}).': 'Some tests are failing (code {0}).',
  'Procurar "{0}": {1} linhas.': 'Search "{0}": {1} lines.',
  '(só as primeiras {0})': '(only the first {0})',
  'Procurar no projeto': 'Search in project',
  'Texto a procurar': 'Text to search for',
  'Procurar no projeto…': 'Search in project…',
  'Correr os testes (flutter test)': 'Run the tests (flutter test)',
  // Code Insight (m5-ide-1-2-2)
  'Code Insight': 'Code Insight',
  'Code Insight: não se encontrou o Dart do SDK; fica desligado neste projeto.':
      "Code Insight: the SDK's Dart was not found; it stays off in this project.",
  'Os import dos outros ficheiros não foram corrigidos (o Code Insight não respondeu).':
      'The imports in other files were not fixed (Code Insight did not answer).',
  'Code Insight: edição fora da pasta do projeto recusada: {0}': 'Code Insight: edit outside the project folder refused: {0}',
  'Import corrigidos em {0} ficheiro(s).': 'Imports fixed in {0} file(s).',
  'Não foi possível corrigir os import de {0}: {1}': 'Could not fix the imports of {0}: {1}',
  'Code Insight desligado: este computador tem menos de 8 GB de RAM e o servidor de linguagem ocupa '
          'cerca de 1 GB. Liga-o em Ferramentas ▸ Opções.':
      'Code Insight is off: this computer has less than 8 GB of RAM and the language server takes about 1 GB. '
      'Turn it on in Tools ▸ Options.',
  'Erros e avisos do Dart no editor e no painel Problemas, e os import corrigidos ao mudar o '
          'nome de um ficheiro. Usa o servidor de linguagem do Dart, que ocupa cerca de 1 GB de memória '
          'com um projeto aberto. Desligado, o IDE fica como sem ele.':
      'Dart errors and warnings in the editor and in the Problems panel, and imports fixed when a file is '
      'renamed. It uses the Dart language server, which takes about 1 GB of memory with a project open. '
      'When off, the IDE works as it does without it.',
  'Code Insight a arrancar…': 'Code Insight starting…',
  'Code Insight desligado (o servidor caiu duas vezes)': 'Code Insight off (the server crashed twice)',
  'Code Insight parado': 'Code Insight stopped',
  'Problemas: {0} erros, {1} avisos, {2} outros': 'Problems: {0} errors, {1} warnings, {2} others',
  'servidor {0} MB': 'server {0} MB',
  'O servidor de linguagem do Dart não arrancou: {0}': 'The Dart language server did not start: {0}',
  'O servidor de linguagem do Dart caiu (código {0}): a arrancar outra vez.':
      'The Dart language server crashed (code {0}): starting it again.',
  'O servidor de linguagem do Dart caiu outra vez (código {0}): o Code Insight fica desligado até o voltares '
          'a ligar em Ferramentas ▸ Opções.':
      'The Dart language server crashed again (code {0}): Code Insight stays off until you turn it back on '
      'in Tools ▸ Options.',
  'Sem definição para ir.': 'No definition to go to.',
  'Definição fora do projeto: {0}': 'Definition outside the project: {0}',
  'Code Insight: uma edição fora da zona dos import foi recusada.':
      'Code Insight: an edit outside the import section was refused.',
  'Sem referências.': 'No references.',
  'Referências: {0}': 'References: {0}',
  'Código de fora do projeto (SDK ou pacote): só para leitura, não se grava.':
      'Code from outside the project (SDK or package): read-only, it is not saved.',
  // Depurador (m5-ide-1-2-1)
  'A depurar: a arrancar…': 'Debugging: starting…',
  'A depurar': 'Debugging',
  'Parado em {0}': 'Stopped at {0}',
  'Nesta versão, a depuração é só no Windows: escolhe o Windows como destino para depurar.':
      'In this version, debugging is Windows only: choose Windows as the target to debug.',
  'Só se põem pontos de paragem em ficheiros Dart.': 'Breakpoints can only be set in Dart files.',
  'Só se põem pontos de paragem no código da app (lib/).': 'Breakpoints can only be set in the app code (lib/).',
  'Este código é gerado e refeito ao gravar: põe o ponto de paragem na unidade do formulário.':
      "This code is generated and rewritten on save: put the breakpoint in the form's unit.",
  'Pouca memória livre: a depuração pode ficar lenta. Fecha outras aplicações se puderes.':
      'Little free memory: debugging may be slow. Close other applications if you can.',
  'Com esta memória, desligar o Code Insight durante a depuração deixa-a mais leve (Ferramentas ▸ Opções).':
      'With this much memory, turning Code Insight off while debugging makes it lighter (Tools ▸ Options).',
  'Sem projeto aberto.': 'No project open.',
  'A arrancar…': 'Starting…',
  'A correr': 'Running',
  'Parada': 'Paused',
  'Depuração': 'Debugging',
  'Continuar (Shift+F9)': 'Continue (Shift+F9)',
  'Passo por cima (F8)': 'Step over (F8)',
  'Entrar (F7)': 'Step into (F7)',
  'Sair (Shift+F8)': 'Step out (Shift+F8)',
  // Git integrado (m5-ide-1-2-4)
  'Juntar um ficheiro que parece um segredo?': 'Add a file that looks like a secret?',
  '"{0}" pode ter palavras-passe ou chaves. Num repositório partilhado ficam à vista de todos.': '"{0}" may hold passwords or keys. In a shared repository everyone can see them.',
  'Juntar': 'Add',
  'Commit (ramo {0})': 'Commit (branch {0})',
  'Repositório em: {0}': 'Repository at: {0}',
  'Nada mudou no projeto.': 'Nothing changed in the project.',
  'Parece um segredo: fica fora, a não ser que o marques.': 'Looks like a secret: left out unless you tick it.',
  'Gerado pelo IDE.': 'Generated by the IDE.',
  'Fora do projeto, não entram: {0} ficheiro(s).': 'Outside the project, not included: {0} file(s).',
  'Mensagem': 'Message',
  'Commit feito.': 'Commit done.',
  'O git precisa do teu nome e do teu email. Num terminal: git config --global user.name "O teu nome" e git config --global user.email "o.teu@email". O IDE não os escreve.': 'Git needs your name and email. In a terminal: git config --global user.name "Your name" and git config --global user.email "your@email". The IDE does not write them.',
  'Commit': 'Commit',
  'Histórico': 'History',
  'Ainda não há commits.': 'No commits yet.',
  'Iniciar repositório': 'Initialize repository',
  'Cria um repositório git na pasta do projeto. Não faz nenhum commit.': 'Creates a git repository in the project folder. It makes no commit.',
  'Criar o .gitignore proposto': 'Create the proposed .gitignore',
  'Iniciar': 'Initialize',
  'Repositório git iniciado.': 'Git repository initialized.',
  'Não foi possível iniciar o repositório.': 'Could not initialize the repository.',
  'Commit…': 'Commit…',
  'Iniciar repositório…': 'Initialize repository…',
  '(duplo clique para pôr no formulário; o código fica na app)': '(double-click to put it on the form; the code stays in the app)',
  '(clique para pôr no formulário; o código fica na app)': '(click to put it on the form; the code stays in the app)',
  'não há projeto aberto: não foi gravado': 'no project is open: not saved',
  'Escreve a mensagem do commit.': 'Write the commit message.',
  'O commit não foi feito: {0}': 'The commit was not made: {0}',
  'O estado do git não se leu: {0}': 'The git status could not be read: {0}',
  'Não foi possível ler o diff: {0}': 'Could not read the diff: {0}',
  'Escolhe pelo menos um ficheiro.': 'Pick at least one file.',
  'A ler…': 'Reading…',
  'Diff grande: mostram-se as primeiras {0} linhas; {1} linha(s) a mais ficam de fora.':
      'Large diff: the first {0} lines are shown; {1} more line(s) are left out.',
  // Confiança no projeto (m5-ide-1-2-7)
  'Projeto de fora: o Git, o Code Insight e o depurador ficam desligados até carregares em '
          '"Confio neste projeto" (no menu Git ou na barra de estado).':
      'Project from elsewhere: Git, Code Insight and the debugger stay off until you press '
      '"I trust this project" (in the Git menu or the status bar).',
  'O depurador está desligado neste projeto de fora: carrega em "Confio neste projeto" (menu Git) '
          'para o ligar.':
      'The debugger is off in this project from elsewhere: press "I trust this project" (Git menu) to turn '
      'it on.',
  'Este projeto não foi criado aqui, por isso o Git e o Code Insight (e o depurador) estão desligados. '
          'A configuração de um projeto de fora pode pedir para correr programas: os do repositório git e os '
          'plugins do analisador do Dart (o analysis_options.yaml do projeto pode carregar plugins). Liga-os só '
          'se confias em quem te deu o projeto. A escolha fica nas tuas definições, não no projeto, e não é a do '
          'aviso de Executar.':
      'This project was not created here, so Git and Code Insight (and the debugger) are off. The settings '
      'of a project from elsewhere can ask to run programs: those of the git repository and the Dart '
      'analyzer plugins (the project\'s analysis_options.yaml can load plugins). Turn them on only if you trust '
      'whoever gave you the project. The choice is kept in your settings, not in the project, and it is not '
      'the one of the Run notice.',
  'Pasta: {0}': 'Folder: {0}',
  'Git e Code Insight ligados neste projeto (de confiança).': 'Git and Code Insight turned on for this project (trusted).',
  'projeto de fora: Git e Code Insight desligados': 'project from elsewhere: Git and Code Insight off',
  'Confio neste projeto…': 'I trust this project…',
  'Confio neste projeto': 'I trust this project',
  'Repositório: {0}': 'Repository: {0}',
  'Não há git: instala o componente Git do setup.': 'No git found: install the Git component of the setup.',
  'O git encontrado é antigo demais (precisa do {0} ou mais novo): {1}. Instala o componente Git do setup.':
      'The git found is too old (needs {0} or newer): {1}. Install the Git component of the setup.',
  'git: desligado (projeto de fora)': 'git: off (project from elsewhere)',
  'Git ligado neste projeto (de confiança).': 'Git turned on for this project (trusted).',
  'O Git do IDE está desligado neste projeto porque ele não foi criado aqui. A configuração de um '
          'repositório que vem de fora pode pedir para correr programas. Liga-o só se confias em quem te '
          'deu o projeto. A escolha fica nas tuas definições, não no projeto.':
      "The IDE's Git is off for this project because it was not created here. The settings of a "
      'repository from elsewhere can ask to run programs. Turn it on only if you trust whoever gave you '
      'the project. The choice is kept in your settings, not in the project.',
  '{0} ficheiro(s) temporário(s) de gravações interrompidas apagado(s).': '{0} temporary file(s) from interrupted saves deleted.',
  // F2 (m5-ide-1-2-5)
  'O F2 precisa do Code Insight ligado.': 'F2 needs Code Insight turned on.',
  'Este nome não se pode mudar aqui.': 'This name cannot be renamed here.',
  '"{0}" não é um nome válido em Dart.': '"{0}" is not a valid Dart name.',
  'O Code Insight não respondeu.': 'Code Insight did not answer.',
  'Nome mudado: {0} alterações em {1} ficheiro(s) (Editar ▸ Desfazer a mudança de nome).':
      'Renamed: {0} changes in {1} file(s) (Edit ▸ Undo the rename).',
  'Mudança de nome desfeita.': 'Rename undone.',
  'Este nome é do desenhador: muda-o no Name do Inspetor (o código acompanha).':
      "This name belongs to the designer: change it in the Inspector's Name (the code follows).",
  'O F2 não muda nomes de ficheiro: a mudança foi recusada inteira.':
      'F2 does not rename files: the whole change was refused.',
  'O Code Insight não deu nada a mudar.': 'Code Insight found nothing to change.',
  'A mudança foi recusada inteira: toca num ficheiro fora do projeto ({0}).':
      'The whole change was refused: it touches a file outside the project ({0}).',
  'A mudança foi recusada inteira: toca em código gerado ({0}).':
      'The whole change was refused: it touches generated code ({0}).',
  'A mudança foi recusada inteira: {0} não existe.': 'The whole change was refused: {0} does not exist.',
  '{0} mudou entretanto: a mudança foi recusada inteira (carrega outra vez em F2).':
      '{0} changed in the meantime: the whole change was refused (press F2 again).',
  'A mudança foi recusada inteira: {0}': 'The whole change was refused: {0}',
  'Mudar "{0}" para "{1}"': 'Rename "{0}" to "{1}"',
  '{0} alterações em {1} ficheiro(s):': '{0} changes in {1} file(s):',
  'Mudar': 'Rename',
  'Mudar o nome de "{0}"': 'Rename "{0}"',
  'Não é um nome válido em Dart.': 'Not a valid Dart name.',
  'Seguinte': 'Next',
  'Desfazer a mudança de nome': 'Undo the rename',
  'Ficaram mudados (repõe-nos à mão): {0}.': 'Left changed (restore them by hand): {0}.',
  'A mudança foi recusada inteira: as alterações de {0} não batem certo com o texto.':
      'The whole change was refused: the changes for {0} do not match the text.',
  'A mudança foi recusada inteira: não foi possível escrever {0} ({1}).':
      'The whole change was refused: could not write {0} ({1}).',
  '{0} mudou depois da mudança de nome: o desfazer foi recusado.': '{0} changed after the rename: the undo was refused.',
  // Ctrl+. (m5-ide-1-2-5)
  'O Ctrl+. precisa do Code Insight ligado.': 'Ctrl+. needs Code Insight turned on.',
  'Correção aplicada: {0}': 'Fix applied: {0}',
  'Nada a mudar: {0}': 'Nothing to change: {0}',
  'Sem correções para aqui.': 'No fixes here.',
  'Correções rápidas': 'Quick fixes',
  'Git': 'Git',
  'Ver alterações': 'View changes',
  'Alterações em {0}': 'Changes in {0}',
  'Sem alterações por gravar no git.': 'No uncommitted changes.',
  'estado do git por saber': 'git status unknown',
  'git: {0} · {1} por gravar': 'git: {0} · {1} uncommitted',
};
