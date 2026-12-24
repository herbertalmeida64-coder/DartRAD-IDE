// Inglês das frases fixas da referência gerada (help_reference.dart): a chave é a frase
// portuguesa tal como está no gerador, com {0}, {1}… no lugar dos valores.
// Os textos escritos à mão por componente estão em help_reference_en.dart.
const refTextEn = <String, String>{
  'Palavras-chave': 'Keywords',

  // Índice
  'paleta, componentes, lista de componentes, propriedades, eventos, referência, API.':
      'palette, components, component list, properties, events, reference, API.',
  'Cada página diz para que serve o componente, as propriedades do inspetor (com o nome em código), '
          'os eventos e os métodos que se usam no código. No IDE, selecionar um componente e carregar em **F1** '
          'abre a página dele.':
      'Each page says what the component is for, its Object Inspector properties (with the name used in code), '
      'its events and the methods you use in code. In the IDE, select a component and press **F1** '
      'to open its page.',
  '## Página {0}': '## {0} page',
  'Na paleta, a página {0} tem os {1}.': 'On the palette, the {0} page has {1}.',
  '## Componentes que vivem dentro de outros': '## Components that live inside others',
  'Não estão na paleta: criam-se a partir do componente que os contém (botão direito).':
      'They are not on the palette: you create them from the component that contains them (right-click).',
  '## Outras páginas': '## Other pages',
  'o formulário (ecrã), os seus eventos e como abrir e fechar formulários.':
      'the form (screen), its events and how to open and close forms.',
  'a aplicação inteira (tema, línguas, rotas, imagens).': 'the whole application (theme, languages, routes, images).',
  'os ficheiros que a app leva, lidos em código (texto e bytes).': 'the files the app carries, read in code (text and bytes).',
  'as listas de texto (Items, Lines).': 'the text lists (Items, Lines).',
  'showMessage, confirmDlg, intToStr e companhia.': 'showMessage, confirmDlg, intToStr and friends.',
  'clRed, clPrimary e as outras cores que se escrevem no código.':
      'clRed, clPrimary and the other colors you write in code.',
  'posição, tamanho, Align, Anchors, Visible, Font… (iguais em todos).':
      'position, size, Align, Anchors, Visible, Font… (the same in every component).',

  // Página de um componente
  'Na paleta: página **{0}**.': 'On the palette: **{0}** page.',
  'É um contentor: podes pôr outros componentes dentro.': 'It is a container: you can put other components inside it.',
  'É um contentor que flui: os filhos ficam uns a seguir aos outros pela ordem da árvore Estrutura '
          '(Left e Top não contam; no designer, arrastar muda a ordem).':
      'It is a flow container: the children are laid out one after another in the order of the Structure tree '
      '(Left and Top are ignored; in the designer, dragging changes the order).',
  'É não visual: no designer aparece como um ícone e na aplicação não se vê.':
      'It is non-visual: in the designer it shows as an icon and in the application it is not visible.',
  'Vive na unidade opcional **{0}** (`lib/rad/{1}`): ao gravar, o DartRAD '
          'acrescenta {2} ao pubspec.yaml só nos '
          'projetos que o usam.':
      'It lives in the optional unit **{0}** (`lib/rad/{1}`): on save, DartRAD '
      'adds {2} to pubspec.yaml only in the '
      'projects that use it.',
  'Vive na unidade opcional **{0}** (`lib/rad/{1}`): ao gravar, o DartRAD copia-a para o projeto só nos '
          'projetos que a usam; não precisa de nenhum pacote.':
      'It lives in the optional unit **{0}** (`lib/rad/{1}`): on save, DartRAD copies it into the project only in '
      'the projects that use it; it needs no package.',
  'No código, o componente `{0}1` chama-se `{1}1`.': 'In code, the component `{0}1` is called `{1}1`.',
  '## Propriedades': '## Properties',
  '| Propriedade | Em código | Tipo | Predefinido | Para que serve |':
      '| Property | In code | Type | Default | What it is for |',
  ' (tamanho ao criar: {0} × {1})': ' (size when created: {0} × {1})',
  ' (tamanho ao criar: {0} × {1}; com as Medidas fiéis ao Flutter, altura {2})':
      ' (size when created: {0} × {1}; with Flutter-faithful sizing, height {2})',
  'Também tem as [propriedades comuns](comuns.md): {0}{1}.': 'It also has the [common properties](comuns.md): {0}{1}.',
  'Valores de `{0}`: {1} (em código: `{2}`).': 'Values of `{0}`: {1} (in code: `{2}`).',
  '## Eventos': '## Events',
  'No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código '
          '(`{0}`).':
      'In the Object Inspector, Events tab: double-click the event to create the procedure in the code '
      '(`{0}`).',
  '| Evento | Em código | Quando acontece |': '| Event | In code | When it fires |',
  '## Em código': '## In code',
  'Além das propriedades acima (com o nome em código), o componente tem:':
      'Besides the properties above (with the name used in code), the component has:',
  '## Exemplo': '## Example',
  'Ver também: {0}': 'See also: {0}',
  '(do componente)': "(the component's)",
  '## Membros': '## Members',

  // Tipos de membro (insight.dart)
  'propriedade': 'property',
  'método': 'method',
  'evento': 'event',
  'rotina': 'routine',
  'constante': 'constant',
  'classe': 'class',

  // Propriedades comuns
  'Left, Top, Width, Height, Align, Anchors, Visible, Enabled, Hint, Opacity, Font, posição, '
          'tamanho, esconder, desativar, letra, tipo de letra.':
      'Left, Top, Width, Height, Align, Anchors, Visible, Enabled, Hint, Opacity, Font, position, '
      'size, hide, disable, font, typeface.',
  'Estas propriedades existem em quase todos os componentes visuais e funcionam sempre da mesma maneira. '
          'Nos contentores que fluem (TScrollBox, TFlowPanel, TGridPanel, TExpander), Left, Top e Anchors dos filhos '
          'não contam: conta a ordem.':
      'These properties exist in almost every visual component and always work the same way. '
      'In flow containers (TScrollBox, TFlowPanel, TGridPanel, TExpander), the Left, Top and Anchors of the '
      'children are ignored: the order is what counts.',
  'A propriedade **Color** (cor de fundo) também existe em quase todos; ver [Cores](cores.md).':
      'The **Color** property (background color) also exists in almost all of them; see [Colors](cores.md).',

  // Rotinas globais
  'Funções do runtime (`lib/rad/dartrad.dart`) que se usam em qualquer formulário, como as da VCL '
          '(ShowMessage, IntToStr…). No editor, **Ctrl+Espaço** mostra-as.':
      'Runtime functions (`lib/rad/dartrad.dart`) that you can use in any form, like the VCL ones '
      '(ShowMessage, IntToStr…). In the editor, **Ctrl+Space** lists them.',
  'showMessage, ShowMessage, mensagem, diálogo, confirmar, MessageDlg, InputBox, '
          'converter número, IntToStr, StrToInt, data, hora, Now.':
      'showMessage, ShowMessage, message, dialog, confirm, MessageDlg, InputBox, '
      'convert number, IntToStr, StrToInt, date, time, Now.',
  '| Rotina | Devolve | Para que serve |': '| Routine | Returns | What it is for |',

  // Cores
  'cor, cores, Color, clRed, clPrimary, tema, modo escuro, #RRGGBB.':
      'color, colors, Color, clRed, clPrimary, theme, dark mode, #RRGGBB.',
  'No inspetor, as propriedades de cor (Color, Font.Color, BorderColor…) aceitam um nome da lista, '
          '`#RRGGBB` ou `clDefault` (a cor do tema). Em código usam-se as mesmas constantes (`label1.fontColor = '
          'clRed;`) ou qualquer `Color` do Flutter (`Color(0xFF6C217E)`).':
      'In the Object Inspector, the color properties (Color, Font.Color, BorderColor…) accept a name from the list, '
      '`#RRGGBB` or `clDefault` (the theme color). In code you use the same constants (`label1.fontColor = '
      'clRed;`) or any Flutter `Color` (`Color(0xFF6C217E)`).',
  '## Cores do tema': '## Theme colors',
  'O tema do projeto fornece a cor de cada papel nos modos claro e escuro.':
      'The project theme provides the color of each role in light and dark modes.',
  'Os 25 papéis já disponíveis nas versões anteriores são os seguintes.':
      'The following 25 roles were available in earlier versions.',
  'Os 21 papéis seguintes completam o `ColorScheme` do Material 3.':
      'These 21 additional roles complete the Material 3 `ColorScheme`.',
  'Para ajustar a transparência, abra a caixa de cor no inspetor e escreva '
      '`clSurfaceContainerHighest@77`. O número depois de `@` define o alfa de 0 (transparente) a 255 '
      '(opaco). Em Dart, use `clSurfaceContainerHighest.withAlpha(77)`. O papel continua a acompanhar o '
      'tema.':
      'To adjust transparency, open the color dialog in the Object Inspector and enter '
          '`clSurfaceContainerHighest@77`. The number after `@` sets the alpha from 0 (transparent) to 255 '
          '(opaque). In Dart, use `clSurfaceContainerHighest.withAlpha(77)`. The role still follows the theme.',
  'O `TIconButton` de estilo `bsText` no corpo do formulário usa `clOnSurfaceVariant` no tema '
      'Material. Para escolher outra cor, defina `IconColor`.':
      'In a Material theme, a `TIconButton` with style `bsText` in the form body uses '
          '`clOnSurfaceVariant`. Set `IconColor` to choose another color.',
  '## Cores fixas': '## Fixed colors',
  'Não mudam com o tema:': 'They do not change with the theme:',
};
