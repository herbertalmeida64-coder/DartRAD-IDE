// Inglês do inspetor do código nos hosts (m5-ide-1-2-3): o editor do WidgetCode, as linhas dos
// argumentos e os motivos das recusas do host_args.dart.
const ideStringsEnHostArgs = <String, String>{
  'Só o código de um TWidgetHost se edita aqui.': 'Only the code of a TWidgetHost is edited here.',
  'O código está vazio.': 'The code is empty.',
  'O código tem de ser uma só expressão.': 'The code must be a single expression.',
  'O código mudou desde que foi lido: volta a abri-lo.': 'The code changed since it was read: open it again.',
  'Escreve só o widget, sem o "(context) =>": esse já está na unidade.':
      'Write only the widget, without the "(context) =>": that is already in the unit.',
  'A unidade ficava com erros de sintaxe à volta do código do host.':
      "The unit would have syntax errors around the host's code.",
  'O argumento já não está onde foi lido.': 'The argument is no longer where it was read.',
  'Este argumento não se edita aqui, ou o valor não é do tipo dele.':
      'This argument is not edited here, or the value is not of its type.',
  '(só leitura)': '(read-only)',
  // Os widgets do projeto (m7-importador-100-11).
  'Este parâmetro não é da assinatura lida do widget.': "This parameter is not in the widget's signature as read.",
  'O argumento já está escrito.': 'The argument is already written.',
  '{0} · omissão: {1}': '{0} · default: {1}',
  'Acrescentar ({0})': 'Add ({0})',
  'Não se leram os widgets da app: {0}': "The app's widgets could not be read: {0}",
  'Há duas classes {0} na app: vale a primeira ({1}).': 'There are two {0} classes in the app: the first one counts ({1}).',
  // O código dos hosts importados (m5-ide-1-2-3, host-builder).
  '(no código da unidade)': '(in the unit code)',
  'A unidade tem erros de sintaxe neste builder.': 'The unit has syntax errors in this builder.',
  'O builder deste host é atribuído em mais de um sítio.': "This host's builder is assigned in more than one place.",
  'O builder deste host não é da forma (context) => …: só se lê.':
      "This host's builder is not of the form (context) => …: read-only.",
  'O builder deste host é atribuído dentro de uma condição, de um ciclo ou de uma closure.':
      "This host's builder is assigned inside a condition, a loop or a closure.",
  'Não se desfez nem refez a edição do código do host: o texto nessa posição da unidade já mudou.':
      'The host code edit was not undone or redone: the text at that position in the unit has changed.',
  'O código não se analisa.': 'The code cannot be analyzed.',
  'Não é um número.': 'That is not a number.',
  '{0}  ·  só leitura': '{0}  ·  read-only',
  'Essa cor vem do tema: no código do host escolhe-se uma cor fixa.':
      'That colour comes from the theme: in the host code you choose a fixed colour.',
  'Código do host — {0}': 'Host code — {0}',
  'Não se grava: {0}': 'Not saved: {0}',
  'Uma só expressão Flutter. Os literais editam-se também no inspetor.':
      'A single Flutter expression. The literals can also be edited in the inspector.',
};
