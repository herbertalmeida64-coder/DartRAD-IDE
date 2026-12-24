// Inglês das linhas que o core manda já preenchidas (P3 da 1.3): a chave é o modelo em português
// com marcas {0}…, que o trLinha casa com o texto; as partes que variam também passam pelo trLinha.
// Só modelos com texto fixo à volta das marcas (um modelo só com «{0}» casaria com tudo).
const ideLinhasEnCore = <String, String>{
  'A imagem de {0}.{1} não foi carregada porque o caminho é inválido.':
      'The image for {0}.{1} was not loaded because its path is invalid.',
  // mapa de rotas: validateRouteMap
  'o caminho "{0}" não começa por /': 'the path "{0}" does not start with /',
  'o caminho {0} tem ?, # ou * (não se lê como caminho de uma rota)':
      'the path {0} has ?, # or * (it does not read as a route path)',
  'o caminho {0} tem um segmento vazio (//)': 'the path {0} has an empty segment (//)',
  'o caminho {0} tem um % mal escrito': 'the path {0} has a badly written %',
  'o caminho {0} tem um parâmetro sem nome (:)': 'the path {0} has a parameter without a name (:)',
  'o formulário "{0}" da rota {1} não é um nome válido': 'the form "{0}" of the route {1} is not a valid name',
  'a rota {0} abre o {1}, que não está no projeto': 'the route {0} opens {1}, which is not in the project',
  'o caminho {0} repete-se': 'the path {0} is repeated',
  'o caminho {0} nunca casa: o {1} vem antes com a mesma forma': 'the path {0} never matches: {1} comes first with the same shape',
  'o nome "{0}" repete-se': 'the name "{0}" is repeated',
  'o caminho {0} tem o parâmetro :{1} mais de uma vez': 'the path {0} has the parameter :{1} more than once',
  // mapa de rotas: leitura do ficheiro
  'o {0} não é JSON: {1}': '{0} is not JSON: {1}',
  'o {0} não é um mapa de rotas ({1})': '{0} is not a route map ({1})',
  'o {0} não tem a lista "routes"': '{0} has no "routes" list',
  'a rota {0} do {1} não tem "path" e "form" em texto': 'route {0} of {1} has no "path" and "form" as text',
  'a rota {0} do {1} tem um "name" que não é texto': 'route {0} of {1} has a "name" that is not text',
  // procura de atualizações (HttpException, já preenchida)
  'o servidor respondeu HTTP {0}': 'the server answered HTTP {0}',
  // avisos da gravação do projeto
  'Mapa de rotas ({0}): {1}': 'Route map ({0}): {1}',
  'não é um ficheiro (uma pasta ou uma ligação): não se lê': 'it is not a file (a folder or a link): it is not read',
  'não se consegue ler ({0})': 'it cannot be read ({0})',
  'A rever: {0} tinha um número que não é finito (Infinity ou NaN) e saiu do formulário':
      'To review: {0} had a number that is not finite (Infinity or NaN) and was removed from the form',
  // widgets do projeto (project_widgets) e ramos do host (codegen): a faixa do designer (P4)
  'A classe {0} já não existe no projeto: o {1} fica como está.':
      'The class {0} no longer exists in the project: {1} stays as it is.',
  'O código do {0} já não é um {1}(…) que se leia.': 'The code of {0} is no longer a readable {1}(…).',
  'O argumento {0} já não existe em {1}.': 'The argument {0} no longer exists in {1}.',
  'Há argumentos posicionais a mais para {0}.': 'There are too many positional arguments for {0}.',
  'Falta o argumento obrigatório {0} de {1}.': 'The required argument {0} of {1} is missing.',
  "O ramo '{0}' do {1} não é um nome de variável (só letras, algarismos e _).":
      "The branch '{0}' of {1} is not a variable name (only letters, digits and _).",
  "O ramo '{0}' do {1} tem {2} filho(s) mas o WidgetCode não usa '{3}': ficavam calados.":
      "The branch '{0}' of {1} has {2} child(ren) but the WidgetCode does not use '{3}': they would stay silent.",
  "O {0} está no ramo '{1}', que o {2} não tem (Slots: {3}).": "{0} is in the branch '{1}', which {2} does not have (Slots: {3}).",
  // dados de desenho (dados_desenho): as Mensagens ao pré-visualizar (P4)
  'O {0} não é um ficheiro do projeto (é um link, ou fica fora dele): não se lê.':
      'The {0} is not a project file (it is a link, or lies outside it): it is not read.',
  'O {0} é grande demais (mais de 1 MB): não se lê.': 'The {0} is too big (more than 1 MB): it is not read.',
  'O {0} não se pôde ler: {1}.': 'The {0} could not be read: {1}.',
  'O {0} não compila (linha {1}): {2}': 'The {0} does not compile (line {1}): {2}',
  'Uma chave das amostras não é um texto simples ({0}): o DartRAD não a vê.':
      'A key of the amostras is not a plain string ({0}): DartRAD does not see it.',
  'Falta a função envolver(Widget app) no {0}.': 'The function envolver(Widget app) is missing in {0}.',
  'Falta o mapa amostras no {0}.': 'The amostras map is missing in {0}.',
  "A amostra '{0}' é de um formulário que o projeto não tem ({1}).":
      "The sample '{0}' is for a form the project does not have ({1}).",
  // flutter_tool e project_files: recusas para o cmd e a Reciclagem, nas Mensagens (P4)
  '{0}: caminho recusado: tem um carácter que o cmd interpretaria':
      '{0}: path refused: it has a character that cmd would interpret',
  '{0}: argumento recusado: tem um carácter que o cmd interpretaria ("{1}")':
      '{0}: argument refused: it has a character that cmd would interpret ("{1}")',
  'argumento recusado: tem um carácter que o cmd interpretaria ("{0}")':
      'argument refused: it has a character that cmd would interpret ("{0}")',
  'o PowerShell saiu com o código {0}': 'PowerShell exited with code {0}',
  // ícone da app (app_icon, #28): o motivo de «O ícone da app não mudou» (P4)
  'A imagem não existe: {0}': 'The image does not exist: {0}',
  'A imagem tem mais de {0} MB.': 'The image is larger than {0} MB.',
  'A imagem tem de ser quadrada, de {0} a {1} píxeis de lado.': 'The image must be square, from {0} to {1} pixels per side.',
  'Fora da pasta do projeto: {0}': 'Outside the project folder: {0}',
  'Uma pasta do caminho é um link: {0}': 'A folder in the path is a link: {0}',
  'O ficheiro é um link: {0}': 'The file is a link: {0}',
  'O caminho sai da pasta do projeto: {0}': 'The path leaves the project folder: {0}',
  // git: o motivo de «Recusado: {0}.» (gitCommandProblem; LOW da Segurança na P3) (P4)
  'comando do git não permitido: {0}': 'git command not allowed: {0}',
  'o add não leva "{0}": só caminhos de ficheiros': 'the add does not take "{0}": only file paths',
  'o commit não leva {0}': 'the commit does not take {0}',
};
