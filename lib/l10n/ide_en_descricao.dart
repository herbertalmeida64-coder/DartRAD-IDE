// Traduções para inglês dos avisos de «Descrever o formulário» (o que o IDE corrigiu na resposta do modelo, em
// assistant/form_from_description.dart). ide_en.dart junta-as.
const ideStringsEnDescricao = <String, String>{
  'Nome "{0}" inválido ou repetido: trocado.': 'Name "{0}" is invalid or repeated: replaced.',
  'Tipo "{0}" não existe no DartRAD: ficou de fora (os filhos ficaram).':
      'Type "{0}" does not exist in DartRAD: left out (its children were kept).',
  'Tipo "{0}" não existe no DartRAD: ficou de fora.': 'Type "{0}" does not exist in DartRAD: left out.',
  'O menu acrescenta-se no editor: largue um TMainMenu e faça duplo clique nele.':
      'Add the menu in the editor: drop a TMainMenu and double-click it.',
  'O tipo {0} não estava na lista enviada ao modelo: aceite na mesma.':
      'Type {0} was not in the list sent to the model: accepted anyway.',
  'TTabSheet fora de um TPageControl: os filhos ficaram no contentor de cima.':
      'TTabSheet outside a TPageControl: its children went to the container above.',
  'TNavItem fora de uma TNavigationBar ou TNavigationRail: ficou de fora.': 'TNavItem outside a TNavigationBar or TNavigationRail: left out.',
  '{0} ({1}) não é contentor: os filhos ficaram ao lado.': '{0} ({1}) is not a container: its children were placed next to it.',
  '{0}.{1} = "{2}": não há um {3} com esse nome.': '{0}.{1} = "{2}": there is no {3} with that name.',
  'Evento {0} de "{1}": esse componente não existe.': 'Event {0} of "{1}": that component does not exist.',
  '{0} não tem o evento "{1}".': '{0} has no event "{1}".',
  'Evento {0}.{1} repetido: ficou o primeiro.': 'Event {0}.{1} repeated: the first one was kept.',
  'O formulário': 'The form',
  'A verificar o contexto do servidor…': 'Checking the server context…',
  'O contexto do servidor ({0} tokens) é menor do que o pedido (cerca de {1} tokens) mais a resposta (até {2}): '
          'o servidor pode descartar o início do pedido e a resposta sai sem o catálogo. Aumente o num_ctx no Ollama '
          '(por exemplo, 32768) ou use um modelo com mais contexto.':
      'The server context ({0} tokens) is smaller than the request (about {1} tokens) plus the answer (up to {2}): '
          'the server may drop the start of the request and the answer comes out without the catalog. Raise num_ctx '
          'in Ollama (for example, 32768) or use a model with a larger context.',
  '{0}: par de propriedade inválido ({1}): ficou de fora.': '{0}: invalid property pair ({1}): left out.',
  '{0}: propriedade "{1}" repetida: ficou a primeira.': '{0}: property "{1}" repeated: the first one was kept.',
  '{0}.{1} ({2}): valor "{3}" não serve ({4}).': '{0}.{1} ({2}): value "{3}" is not valid ({4}).',
  '{0} não tem a propriedade "{1}" (tem: {2}).': '{0} has no property "{1}" (it has: {2}).',
  'só as de todos': 'only the common ones',
  'O {0} errou: segunda tentativa, com os erros.': '{0} made mistakes: second attempt, with the errors.',
  'O {0} errou duas vezes: isto é um rascunho. Revê os avisos antes de o criar.':
      '{0} made mistakes twice: this is a draft. Review the warnings before creating it.',
  'Criar o rascunho': 'Create the draft',
};
