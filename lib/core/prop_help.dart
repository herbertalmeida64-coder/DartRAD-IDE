// Uma frase sobre cada propriedade e evento, para o rodapé do inspetor.
// A chave "TTipo.Propriedade" tem prioridade sobre a geral "Propriedade".
import 'dart:convert';

import 'meta.dart';
import 'prop_help_en.dart';
import 'prop_types_en.dart';

// Os campos com FlutterMetrics (TEdit e TMemo): moldura, fundo, cantos e margem do Material 3.
const _m3Outlined = 'Moldura à volta do campo (o OutlineInputBorder do Flutter), em vez do sublinhado. Só com '
    'FlutterMetrics.';
const _m3Filled = 'Fundo cheio, com a cor do tema (ou a Color), como o filled do Flutter. Só com FlutterMetrics.';
const _m3Radius = 'O raio dos cantos da moldura, em píxeis. -1 (por omissão) = o do Flutter (4). Só com '
    'FlutterMetrics e Outlined.';
const _m3Padding = 'A margem interior, em píxeis, igual nos quatro lados (o contentPadding do Flutter). -1 (por '
    'omissão) = a do Flutter. Um lado diferente dá-se em ContentPaddingLeft, Top, Right ou Bottom. Só com '
    'FlutterMetrics.';
const _m3PaddingSide = 'A margem interior deste lado, em píxeis (como o EdgeInsets.only e o symmetric do Flutter). '
    '-1 (por omissão) = a do ContentPadding ou, sem ele, a do Flutter. Só com FlutterMetrics.';

const _props = <String, String>{
  'TListSection.InsetGrouped': 'Agrupa as linhas com margens laterais e cantos arredondados. Desligado, ocupa a largura disponível.',
  'TListSection.FormStyle': 'Aspeto da secção de um formulário do iOS: divisores a partir da margem, título e nota pequenos na cor secundária, sem margem à volta.',
  'TListSection.Header': 'Título por cima das linhas. Vazio omite o título.',
  'TListSection.Footer': 'Nota por baixo das linhas. Vazio omite a nota.',
  'TListSection.AutoSize': 'Num contentor que flui, ajusta a altura ao conteúdo. Com altura fixa, permite percorrer as linhas.',
  'TTrackBar.RangeMode': 'Mostra dois cursores para escolher um intervalo entre Min e Max. Ao arrastar, OnChange recebe Position e EndPosition já atualizados.',
  'TTrackBar.EndPosition': 'Extremo superior do intervalo. Os dois valores aparecem por ordem e dentro da escala. Sem RangeMode usa-se apenas Position.',
  'TDBImage.DataField': 'Campo binário de imagem (BLOB). Aceita Uint8List ou uma lista de bytes. Ignora textos, caminhos e endereços.',
  'TDBImage.AutoSize': 'Num contentor que flui, mantém as proporções da imagem.',
  'TDBRadioGroup.Values': 'Um valor a guardar por opção. Na falta de uma linha, usa o texto correspondente de Items. Um campo nulo ou desconhecido deixa todas as opções por marcar.',
  'TDBRadioGroup.OnClick': 'Ocorre depois de gravar a escolha no registo atual em edição.',
  'TDBDateEdit.DataField': 'Campo com data no formato AAAA-MM-DD ou um DateTime. Apagar a data grava null.',
  'TDBDateEdit.OnChange': 'Ocorre depois de o utilizador escolher ou apagar a data no registo atual.',
  'Name': 'Nome do componente. No código é o campo com a primeira letra minúscula (Button1 → button1).',
  'Left': 'Distância, em píxeis, à margem esquerda do contentor.',
  'TRating.StarCount': 'Número de estrelas, de 1 a 10.',
  'TRating.Value': 'Número de estrelas preenchidas. Zero limpa a escolha.',
  'TRating.ReadOnly': 'Impede a alteração pelo utilizador.',
  'TRating.StarColor': 'Cor das estrelas preenchidas.',
  'Top': 'Distância, em píxeis, ao topo do contentor.',
  'Width': 'Largura em píxeis.',
  'Height': 'Altura em píxeis.',
  'Align': 'Encosta o componente a um lado do contentor (alTop, alBottom, alLeft, alRight) ou ocupa '
      'o espaço que sobra (alClient). Com alinhamento, Left e Top deixam de contar.',
  'Anchors': 'Lados presos ao contentor quando ele muda de tamanho. Com akLeft e akRight estica na '
      'largura; só com akRight acompanha a margem direita.',
  'Anchors.akLeft': 'Prende à margem esquerda do contentor.',
  'Anchors.akTop': 'Prende ao topo do contentor.',
  'Anchors.akRight': 'Prende à margem direita: o componente acompanha-a (ou estica, com akLeft).',
  'Anchors.akBottom': 'Prende ao fundo: o componente acompanha-o (ou estica, com akTop).',
  'Visible': 'Se aparece na aplicação. No designer continua à vista, mais claro.',
  'Enabled': 'Se responde ao utilizador. Desligado fica esbatido e não aceita cliques nem texto.',
  'Hint': 'Dica que aparece ao parar o rato por cima.',
  'Color': 'Cor de fundo. clDefault usa a cor do tema. As cores do tema (clPrimary, clSurface, '
      'clSurfaceContainer…) seguem a cor principal do projeto e o modo claro/escuro.',
  'CaptionKey': 'Chave de tradução do Caption (ex.: homeTitle). Com Application.translate definido '
      '(no arranque), mostra o texto da língua atual; o Caption fica como reserva e é o que o designer mostra.',
  'Font': 'Letra do componente: tamanho, cor e negrito.',
  'Font.Size': 'Tamanho da letra.',
  'Font.Color': 'Cor da letra. clDefault usa a cor do tema.',
  'BackgroundPicture': 'Uma imagem de fundo, por baixo dos filhos (como um Stack de uma imagem que enche e o '
      'conteúdo por cima): a mesma origem da Picture do TImage, uma imagem do projeto (assets/images) ou um endereço '
      'http(s). Fica dentro dos cantos (BorderRadius). Vazio (a omissão) = nenhuma. Diferente do TImage: uma '
      'imagem da internet vem sem os cabeçalhos nem o URL assinado do Application (para imagens protegidas, usa '
      'um TImage); se não carregar, o painel fica com a cor (e a consola diz qual foi); com AnimationDuration, a '
      'troca da imagem não tem transição.',
  'BackgroundFit': 'Como a imagem de fundo enche o painel, com os valores do Fit do TImage: ifCover (a omissão) '
      'enche cortando as sobras, ifContain mostra-a toda, ifFill estica, ifFitWidth ocupa a largura e ifNone deixa-a '
      'no tamanho dela. O ifAuto conta como ifCover.',
  'Margin': 'Espaço à volta da caixa, em píxeis, dentro do retângulo do componente: a cor, o contorno e a sombra '
      'ficam para dentro. O Card do Flutter tem 4. Num contentor que flui com AutoSize, a altura cresce o dobro.',
  'Font.Bold': 'Letra a negrito.',
  'Font.Weight': 'Peso da letra, de 100 a 900: 400 normal, 500 médio (os titleMedium, titleSmall e label* do '
      'Material 3, e o texto dos botões), 600 semi-negrito, 700 negrito. 0 = manda o Font.Bold. Ganha ao Font.Bold.',
  'Font.Italic': 'Letra em itálico.',
  'Font.LineHeight': 'Altura de cada linha de texto, em píxeis, com o espaço a mais repartido por cima e por baixo '
      '(o height dos estilos do Flutter: o titleMedium tem 24 px numa letra de 16). 0 = a altura natural da letra.',
  'Font.LetterSpacing': 'Espaço a mais entre as letras, em píxeis (o letterSpacing dos estilos do Flutter: o '
      'bodyLarge do Material 3 tem 0,5, o labelLarge 0,1). Pode ser negativo. 0 = o da letra.',
  'TLabel.TextScaleFactor': 'Escala do texto só neste rótulo. Deixe em branco para seguir a escala do sistema '
      '(MediaQuery), incluindo as preferências de acessibilidade. Para a substituir, indique um número maior '
      'que 0 e até 10. Com 1 mantém o tamanho da letra e com 2 duplica-o.',
  'TStatusBar.Panels': 'Uma mensagem por linha. Os painéis dividem a largura disponível.',
  'TLabel.ParentFont': 'Como o ParentFont da VCL: a letra vem do widget à volta (o DefaultTextStyle do Flutter, '
      'por ex. o título de um ListTile ou de uma barra). As partes da letra escritas no rótulo (Font.Size '
      'diferente de 14, Font.Color, Font.Bold, Font.Weight, Font.Italic, Font.Name, a altura da linha e o '
      'espaçamento) continuam a mandar. Um valor igual à omissão conta como não escrito: com ParentFont não se '
      'força o tamanho 14, nem o peso normal, nem tirar o itálico do widget à volta. False (a omissão): a letra '
      'dele, como sempre.',
  'THeaderControl.Sections': 'Títulos das secções.',
  'THeaderControl.SectionWidth': 'Largura inicial de cada secção em píxeis.',
  'THeaderControl.Resizable': 'Permite arrastar as divisões.',
  'TIcon.Badge': 'Texto do distintivo no canto superior direito do ícone, por exemplo 12 para doze avisos por ler. Usa a cor e o tamanho do tema, como o Badge do TNavItem. Com o texto vazio, aparece apenas o ícone.',
  'TIconButton.Padding': 'Margem interior em píxeis nos quatro lados do ícone nos botões Material, exceto os flutuantes. '
      'O valor -1 mantém a margem automática. Use 0 (EdgeInsets.zero) para mostrar um ícone de 14 px num botão de 24 px.',
  'TPageScroller.Direction': 'fdRow percorre uma linha e fdColumn percorre uma coluna.',
  'TPageScroller.Gap': 'Espaço entre controlos.',
  'TPageScroller.Padding': 'Margem interior da faixa.',
  'TPageScroller.Step': 'Deslocamento em píxeis por clique. Zero percorre a parte visível de uma vez.',
  'TIconButton.Badge': 'Texto do distintivo no canto do ícone, como no TIcon. Uma contagem acima de 999 aparece como 999+ sem alterar o valor guardado. Deixe vazio para ocultar o distintivo.',
  'TIcon.ParentFont': 'Como o ParentFont da VCL: o tamanho e a cor vêm do widget à volta (o IconTheme do '
      'Flutter, por ex. num ListTile ou numa barra). Um IconSize diferente de 24 e uma IconColor escrita '
      'continuam a mandar (com ParentFont não se força o tamanho 24). False (a omissão): o tamanho dele, como '
      'sempre.',
  'TLabel.MaxLines': 'No máximo estas linhas, com reticências no fim quando o texto não cabe (o maxLines do '
      'Flutter, por ex. 2 numa pré-visualização). Com mais de uma, o texto muda de linha mesmo sem WordWrap. 0 = sem '
      'limite.',
  'Font.Name': 'Família da letra, por ex. Fraunces. Vazio = a fonte do tema. Tem de estar em assets/fonts '
      '(ou registada no pubspec).',
  'Caption': 'Texto mostrado no componente.',
  'TForm.Caption': 'Título da janela e da barra de título da aplicação.',
  'TSplitter.MinSize': 'Tamanho mínimo do vizinho em píxeis.',
  'TSplitter.MaxSize': 'Tamanho máximo em píxeis. Zero usa o espaço disponível.',
  'TPanel.Caption': 'Texto ao centro do painel. Deixa vazio para um painel limpo.',
  'TGroupBox.Caption': 'Título da moldura.',
  'TRadioGroup.Caption': 'Título da moldura das opções.',
  'TTabSheet.Caption': 'Texto do separador.',
  'TMenuItem.Caption': "Texto do item. & antes de uma letra marca a tecla Alt; '-' faz um separador.",
  'TMenuItem.Subtitle': 'Segunda linha no TPopupMenu. Vazio mostra só o título.',
  'TMenuItem.ItemHeight': 'Altura mínima da linha no TPopupMenu, em píxeis. Se o texto precisar de mais espaço, a linha cresce.',
  'TMenuItem.IconSize': 'Tamanho do ícone no TPopupMenu. Zero usa 18 px para o ícone e 16 px para o visto.',
  'TMenuItem.IconGap': 'Distância em píxeis entre o ícone e o título no TPopupMenu. Zero encosta os dois. Com -1 reserva uma coluna de pelo menos 24 px mesmo sem ícone.',
  'TMenuItem.Font.Size': 'Tamanho da letra do título no TPopupMenu. Zero usa o tamanho do tema.',
  'Alignment': 'Alinhamento horizontal do texto: à esquerda, ao centro ou à direita.',
  'Layout': 'Alinhamento vertical do texto: em cima, ao meio ou em baixo.',
  'WordWrap': 'Se o texto muda de linha quando não cabe na largura.',
  'TNavigationRail.ItemIndex': 'Destino selecionado entre os visíveis, a partir de zero.',
  'TNavigationRail.Leading': 'Controlo do mesmo formulário que aparece antes dos destinos. '
      'Num botão flutuante, Extended alterna entre o ícone e o ícone com a legenda.',
  'TNavigationRail.Trailing': 'Controlo do mesmo formulário que aparece depois dos destinos. '
      'Limpe a referência para o devolver ao lugar original.',
  'TNavigationRail.LabelType': 'No modo compacto, rlNone oculta os rótulos, rlSelected mostra o do destino selecionado e rlAll mostra todos. Ao recolher a faixa, volta o modo escolhido. Nos projetos antigos, RailLabels ligado equivale a rlAll e desligado a rlNone.',
  'TNavigationRail.GroupAlignment': 'Alinha o grupo de destinos no topo (gaTop), ao centro (gaCenter) ou em baixo (gaBottom).',
  'TNavigationRail.Extended': 'Mostra o rótulo ao lado de cada ícone. Sem Width explícita, a faixa mede 80 quando recolhida e 256 quando expandida.',
  'TNavigationRail.UseIndicator': 'Realça o ícone do destino selecionado com um fundo colorido.',
  'TNavigationRail.IndicatorColor': 'Cor do indicador de seleção. Com clDefault usa a cor do tema.',
  'TNavigationRail.OnChange': 'Ocorre após o OnClick do destino escolhido. ItemIndex já contém o novo índice.',
  'TNavigationBar.Style': 'nbBar é a barra inferior do Material 3 (NavigationBar). Com as medidas do Flutter '
      'ativas no projeto e sem Height, tem 80 px de altura. nbRail é a faixa lateral (NavigationRail, 80 px de largura) '
      'e nbDrawer é a lista da gaveta (NavigationDrawer). Todos usam TNavItem, ItemIndex e OnChange.',
  'TNavigationBar.RailLabels':
      'No nbRail, os rótulos de todos os destinos por baixo dos ícones. Desligado, só os ícones.',
  'TNavigationBar.Header': 'No nbDrawer, o título por cima dos destinos, com 16 de margem à volta.',
  'TListTile.Style':
      'lsMaterial, o ListTile do Material 3; lsCupertino, a linha do iOS (o CupertinoListTile do Flutter, '
      'com as medidas e a letra dele). Com um Control (caixa, interruptor, rádio) fica a do Material. '
      'No lsCupertino o Dense, o ContentPadding e o ThreeLine não contam.',
  'TListTile.Notched': 'Com lsCupertino, usa a linha recuada do iOS (CupertinoListTile.notched) para secções agrupadas.',
  'TListTile.LeadingColor': 'Com lsCupertino, mostra um quadrado desta cor à esquerda. clDefault conserva o avatar ou o ícone.',
  'TListTile.AdditionalInfo': 'Com lsCupertino, mostra texto à direita antes da seta ou do ícone. Pode usar ao mesmo tempo que Chevron.',
  'TListTile.Chevron':
      'O indicador de «abrir» do iOS à direita (a seta pequena e cinzenta), no lugar do TrailingIcon e do '
      'TrailingText. Para uma linha que leva a outro ecrã; serve nos dois estilos.',
  'TButton.Elevation': 'Elevação em repouso nos estilos bsFab, bsFabSmall e bsFabLarge, incluindo o botão expandido. Use -1 para seguir o tema, 0 para retirar a sombra ou um valor positivo em píxeis lógicos.',
  'TButton.Style': 'Aspeto do botão com relevo, cheio, contorno ou texto. Com Medidas fiéis ao Flutter e sem dimensões explícitas, os botões flutuantes bsFab, bsFabSmall e bsFabLarge medem 56, 40 e 96 px. Com texto em fluxo, bsFab alarga-se ao conteúdo e tem 56 px de altura. Numa caixa maior fica no canto inferior direito. bsCupertino e bsCupertinoFilled usam o botão do iOS. O estilo clássico usa relevo.',
  'Text': 'Texto escrito na caixa.',
  'TextHint': 'Texto de ajuda, esbatido, enquanto a caixa está vazia.',
  'Password': 'Esconde o que se escreve (palavras-passe).',
  'ReadOnly': 'Mostra o texto mas não deixa alterá-lo.',
  'MaxLength': 'Número máximo de caracteres (0 = sem limite).',
  'Lines': 'Linhas de texto iniciais. No código: memo1.lines.add(...).',
  'Checked': 'Se está ligado ou marcado.',
  'Items': 'Lista de opções, uma por linha. No código: items.add(...), items.clear().',
  'ItemIndex': 'Posição do item escolhido, a começar em 0 (-1 = nenhum).',
  'BevelOuter': 'Relevo da moldura: nenhum, afundado ou saliente.',
  'Columns': 'Em quantas colunas se distribuem as opções.',
  'TTrackBar.Position': 'Valor atual, entre Min e Max. Com as medidas do Flutter ativas no projeto e sem Height, '
      'a área de toque em Material tem 48 px. O tema do Flutter define a pista e o polegar.',
  'Position': 'Valor atual, entre Min e Max.',
  'Min': 'Valor mínimo.',
  'Max': 'Valor máximo.',
  'Picture': 'Imagem a mostrar. É copiada para a pasta assets/images do projeto.',
  'Stretch': 'Se a imagem se ajusta ao tamanho do componente.',
  'Proportional': 'Com Stretch, mantém as proporções da imagem.',
  'Interval': 'Milissegundos entre cada OnTimer (1000 = um segundo).',
  'TTextos.Lang': 'A língua das traduções, pelo código: en, es, fr… Os textos valem quando o '
      'Application.locale for desta língua. Pode haver um TTextos por língua.',
  'TTextos.Items': 'Os textos do código, um por linha: texto=tradução (o texto tal como está no código; '
      'depois do primeiro "=", a tradução). No código, TTextos.tr("Cliente gravado.") e TTextos.trf("{0} clientes", [n]). Os '
      'textos do desenho (Caption, Hint…) traduzem-se no inspetor.',
  'TActionList.Items': 'Uma ação por linha no formato Nome=Atalho, por exemplo Gravar=Ctrl+S. Só o nome cria uma ação sem atalho.',
  'TActionList.Enabled': 'Ativa as ações e os atalhos da lista.',
  'TTimer.Enabled': 'Se o temporizador está a contar.',
  'ActivePageIndex': 'Página selecionada, a começar em 0.',
  'TabBarMaxWidth': 'Largura máxima da barra das abas, em píxeis. Num componente mais largo a barra fica ao '
      'centro com esta largura; as páginas continuam à largura toda. 0 = a barra ocupa a largura toda.',
  'TabBarMargin': 'Margem à esquerda e à direita da barra das abas, em píxeis; as páginas continuam à largura '
      'toda. Conta antes do TabBarMaxWidth: com margem 20 e máximo 552, a barra tem 360 num ecrã de 400.',
  'TabBarMarginTop': 'Espaço por cima da barra das abas, em píxeis.',
  'TabBarMarginBottom': 'Espaço por baixo da barra das abas, entre ela e a página, em píxeis.',
  'TabBarHeight': 'Altura das abas em píxeis. Sem valor, 48 com Medidas fiéis ao Flutter e 28 sem a opção ou no estilo clássico. Com o ícone por cima do texto, o mínimo é 72. A faixa inclui também as margens de cima e de baixo.',
  'TImage.AutoSize': 'Num contentor que flui, a imagem enche a largura e a altura é a que as proporções dela '
      'pedem, em vez do Height. Enquanto a imagem não chega, não ocupa altura. Desligado, usa o Height.',
  'HideWhenEmpty': 'Sem imagem para mostrar (Picture vazio, ou a imagem não carregou), a TImage não ocupa '
      'espaço: num contentor que flui os vizinhos fecham o lugar dela. Volta a aparecer com outra imagem.',
  'TabsFill': 'As abas repartem a largura da barra por igual, como a TabBar do Flutter. Desligado, cada aba '
      'tem a largura do seu texto e ficam encostadas à esquerda.',
  'Horizontal':
      'Desliza para o lado em vez de para baixo (o SingleChildScrollView do Flutter com '
      'scrollDirection: Axis.horizontal): os filhos ficam numa linha, cada um com a sua largura, e '
      'num contentor que flui a altura é a do conteúdo. Para uma fila de botões ou uma tabela mais '
      'larga do que o ecrã. Com secções (TScrollHeader, TScrollSection) não conta.',
  'TabsOnly':
      'Só a faixa das abas, sem a página por baixo (uma TabBar do Flutter sem TabBarView). Tocar numa aba '
      'muda o ActivePageIndex e corre o OnChange; o resto mostra-se em código. As páginas só dão o Caption '
      'e o Icon de cada aba (no designer não se largam componentes nelas). Dá ao componente a altura da '
      'faixa (o TabBarHeight mais as margens de cima e de baixo).',
  'ColCount': 'Número de colunas da grelha.',
  'RowCount': 'Número de linhas da grelha.',
  'FixedCols': 'Colunas de cabeçalho, à esquerda (não se selecionam).',
  'FixedRows': 'Linhas de cabeçalho, em cima (não se selecionam).',
  'DefaultColWidth': 'Largura de cada coluna, em píxeis.',
  'DefaultRowHeight': 'Altura de cada linha, em píxeis.',
  'Editing': 'Deixa escrever nas células.',
  'Rows': "Conteúdo da grelha: uma linha por fila, células separadas por ';'. "
      'No código: cell(c, r) e setCell(c, r, texto).',
  'ShortCut': 'Atalho de teclado do item, por exemplo Ctrl+S, Ctrl+Shift+N ou F5.',
  'TForm.Width': 'Largura da área do formulário, sem as margens da janela.',
  'TForm.Height': 'Altura da área do formulário, sem a barra de título nem o menu.',
  'TForm.Color': 'Cor de fundo do formulário. clDefault usa a cor do estilo do projeto.',
  'TitleBar': 'Mostra a barra com o Caption no topo da aplicação.',
  'AutoScroll': 'Se o ecrã for mais baixo do que o formulário (telemóveis), deixa deslizar.',
  // Aspeto de caixa (TPanel e contentores que fluem)
  'BorderRadius': 'Raio dos cantos, em píxeis. 0 = cantos retos; 12 a 24 dá cartões modernos.',
  'BorderColor': 'Cor do contorno. clDefault = sem contorno.',
  'BorderWidth': 'Espessura do contorno, em píxeis (só com BorderColor).',
  'Elevation': 'Sombra por baixo do painel. 0 = sem sombra; 2 a 8 é o habitual.',
  'Color2': 'Segunda cor: com ela o fundo é um gradiente de Color para Color2. clDefault = cor única.',
  'GradientAngle': 'Direção do gradiente, em graus: 0 = da esquerda para a direita, 90 = de cima para baixo.',
  'TTabSheet.IconSize': 'Tamanho do ícone da aba em píxeis. Zero usa a medida de TabIconPosition.',
  'TStepper.Items': 'Títulos dos passos.',
  'TStepper.Descriptions': 'Instruções pela ordem dos passos.',
  'TStepper.ItemIndex': 'Passo atual, a partir de zero.',
  'TPageControl.TabIconPosition': 'tipLeft coloca o ícone à esquerda (18 px). tipTop coloca-o por cima do texto (24 px), com um intervalo de 10 px e uma faixa de pelo menos 72 px.',
  'TPageControl.TabStyle': 'Como se desenham as abas: tsUnderline sublinha a escolhida; tsPill põe-nas numa faixa arredondada, com a escolhida numa pílula clara; tsSegmented, numa faixa com contorno, com a escolhida no contentor secundário do tema.',
  'GradientKind': 'gkLinear: o gradiente de Color para Color2 segue o GradientAngle. gkRadial: sai do GradientCenter em círculo (Color no centro, Color2 por fora), até ao GradientRadius.',
  'GradientCenterX': 'Com gkRadial, o centro na horizontal: -1 = a borda esquerda, 0 = o meio, 1 = a borda direita (pode passar delas).',
  'GradientCenterY': 'Com gkRadial, o centro na vertical: -1 = o topo, 0 = o meio, 1 = o fundo.',
  'GradientRadius': 'Com gkRadial, o raio em frações do lado mais curto da caixa (0,5 = metade; 1 = o lado todo).',
  'CornerArcs': 'Dois arcos finos no canto de cima à direita, recortados pelos cantos arredondados (o enfeite dos cartões de destaque).',
  'CornerArcColor': 'A cor dos arcos do canto. clDefault = a cor terciária do tema.',
  'CornerArcsCorner': 'O canto onde ficam os arcos: acTopRight (o habitual), acTopLeft, acBottomLeft ou acBottomRight.',
  'CornerArcsRadius': 'O raio do arco maior, em frações do lado mais curto da caixa (0,42 por omissão; até 2).',
  'CornerArcsWidth': 'A espessura do traço dos arcos, em píxeis (1,5 por omissão; até 32).',
  'CornerArcsCount': 'Quantos arcos concêntricos (2 por omissão, até 8); cada um com 0,82 do raio do anterior. 0 = nenhum.',
  // Contentores que fluem
  'Gap': 'Espaço, em píxeis, entre os componentes de dentro.',
  'Padding': 'Margem interior, em píxeis, à volta de todos os componentes de dentro.',
  'PaddingVertical': 'A margem interior de cima e de baixo, quando é diferente da dos lados (o EdgeInsets.symmetric '
      'do Flutter): o Padding fica para os lados. -1 (por omissão) = a do Padding.',
  'TToolBar.Vertical': 'Dispõe os comandos de cima para baixo.',
  'TToolBar.Gap': 'Espaço entre comandos.',
  'TToolBar.Padding': 'Margem interior da barra.',
  'TFlowPanel.Footer': 'Só para filhos diretos de um formulário Material. ffNone mantém o painel no corpo. '
      'No primeiro painel com ffEnd ou ffCenter, o Scaffold coloca os filhos visíveis, pela ordem da árvore, '
      'no rodapé fixo (persistentFooterButtons), ao fim da linha ou ao centro. O Flutter trata da margem '
      'segura, do separador e do espaço à volta. Para agrupar ações no rodapé, use outro painel dentro deste. '
      'Com AutoSize e FlutterMetrics, o Flutter mede o texto dos botões sem ícone diretamente no rodapé. Em ecrãs estreitos, a última ação pode ficar fora da área visível. Verifique a pré-visualização na largura pretendida.',
  'TFlowPanel.OverflowBar': 'Dispõe os filhos numa linha com Justify e Gap. Se não couberem, o OverflowBar '
      'do Flutter passa todos para uma coluna, com RunGap entre eles (ou Gap se RunGap for negativo). '
      'Ignora Direction e Wrap. Por omissão está desligado.',
  'TFlowPanel.MaterialCard': 'Desenha o painel como cartão Material 3. Sem valores explícitos, a margem é 4 px, a elevação 1, o raio 12 px e o espaço interior 0.',
  'TFlowPanel.MinHeight': 'A altura mínima do painel, em píxeis, com as margens (por ex. 72, a de uma linha de lista '
      'de duas linhas do Material 3, ou o constraints: BoxConstraints(minHeight: …) do Flutter). Numa linha os filhos '
      'ficam ao centro dessa altura; numa coluna, em cima. 0 = a do conteúdo.',
  'PaddingTop': 'A margem interior de cima, quando é diferente da de baixo (o EdgeInsets.only do Flutter, por ex. '
      'top: 20, bottom: 4). -1 (por omissão) = a do PaddingVertical ou, sem ele, a do Padding.',
  'PaddingBottom': 'A margem interior de baixo, quando é diferente da de cima (o EdgeInsets.only do Flutter). -1 '
      '(por omissão) = a do PaddingVertical ou, sem ele, a do Padding.',
  'Flex': 'Dentro de uma linha, ou de uma coluna com altura (TFlowPanel sem AutoSize), a parte do espaço que '
      'sobra que este componente leva, como o flex do Flexible e do Expanded do Flutter: dois filhos com 1 e 2 '
      'dividem o resto em terços. Ganha ao alClient. 0 (a omissão) = nenhuma parte. Numa coluna que cresce com o '
      'conteúdo (dentro de algo que rola) e com Wrap não conta.',
  'TAnimatedPanel.Duration': 'Duração da transição em milissegundos. Por omissão, 300. Use 0 para mudar de imediato.',
  'TAnimatedPanel.Curve': 'Ritmo da transição. Linear mantém a velocidade. EaseInOut acelera e abranda. '
      'EaseOut e Decelerate abrandam no fim.',
  'AnimationDuration':
      'Duração, em milissegundos, das mudanças que se animam, como o duration dos widgets Animated… do '
      'Flutter: a Opacity (o AnimatedOpacity) e, nos painéis, a cor, os cantos, o contorno, a sombra e a '
      'Margin (o AnimatedContainer). 0 = mudam de uma vez. No designer não se anima. O Visible e o '
      'Enabled não se animam. Dá-se no desenho: ligada ou desligada com a aplicação a correr, o '
      'controlo é refeito (um campo lá dentro perde o foco). Cada controlo com ela ganha uma camada de '
      'desenho: usa-a nos que mudam, não em todos.',
  'AnimationCurve':
      'A curva das animações do AnimationDuration (o curve dos widgets Animated…): acLinear (a omissão), '
      'acEase, acEaseIn, acEaseOut, acEaseInOut, acFastOutSlowIn, acDecelerate, acBounceOut, acElasticOut.',
  'FlexFit': 'Com Flex: ffTight (a omissão) enche a parte toda, como o Expanded; ffLoose fica com o tamanho dele '
      '(Width ou Height), no máximo a parte, como o Flexible com fit solto.',
  'WidthFactor': 'Dentro de uma linha ou coluna (TFlowPanel, TScrollBox), a largura como parte da que o '
      'contentor lhe dá, como o widthFactor do FractionallySizedBox do Flutter: 0.5 = metade, encostado ao '
      'início. 0 (a omissão) = a Width. Numa linha só conta com Flex (a parte que leva tem limite).',
  'LayerLeft':
      'Num filho de um TLayerPanel: a distância à esquerda do painel (o left do Positioned). -1 (a omissão) = sem valor.',
  'LayerTop':
      'Num filho de um TLayerPanel: a distância ao cimo do painel (o top do Positioned). -1 = sem valor.',
  'LayerRight':
      'Num filho de um TLayerPanel: a distância à direita do painel (o right do Positioned). Sem LayerLeft nem LayerWidth, a camada fica presa à direita com a largura dela. -1 = sem valor.',
  'LayerBottom':
      'Num filho de um TLayerPanel: a distância ao fundo do painel (o bottom do Positioned). -1 = sem valor.',
  'LayerWidth':
      'Num filho de um TLayerPanel: a largura da camada (o width do Positioned). -1 = a dela, ou a que LayerLeft e LayerRight dão.',
  'LayerHeight':
      'Num filho de um TLayerPanel: a altura da camada (o height do Positioned). -1 = a dela, ou a que LayerTop e LayerBottom dão.',
  'LayerAlign':
      'Num filho de um TLayerPanel sem posição (as Layer* todas a -1): onde fica dentro do painel (o Align). laInherit = o Alignment do painel.',
  'TLayerPanel.Alignment':
      'Onde ficam as camadas sem posição (o alignment do Stack). laInherit = laTopLeft.',
  'TLayerPanel.Fit':
      'O tamanho das camadas sem posição: lfLoose cada uma com o seu; lfExpand enchem o painel (o StackFit).',
  'ClipLayers':
      'Corta o que sair do painel (o clipBehavior do Stack). Desligado, um selo pode sair pela aresta.',
  'Slot': 'Dentro de um TWidgetHost estruturado: o ramo que este componente preenche, um dos Slots do host '
      "(o argumento do widget de fora: 'title', 'leading'…; acabado em [] é uma lista, 'actions[]'). Vários "
      'filhos no mesmo ramo ficam em coluna, pela ordem. Vazio (a omissão): vai no child/children do host.',
  'HeightFactor': 'Como o WidthFactor, para a altura (o heightFactor do FractionallySizedBox): numa coluna só '
      'conta com Flex; numa linha, é parte da altura da linha. 0 (a omissão) = a Height.',
  'AlignSelf': 'Dentro de uma linha ou coluna (TFlowPanel, TScrollBox), o alinhamento deste componente no '
      'outro sentido, à parte do AlignItems do contentor: numa coluna, asStart à esquerda, asCenter ao meio, '
      'asEnd à direita e asStretch à largura toda; numa linha, em cima, ao meio, em baixo ou à altura da '
      'linha (com AutoSize, a do filho mais alto). asAuto (a omissão) segue o AlignItems. Não conta numa '
      'Wrap, num painel com ContentWidth nem fora de um contentor que flui.',
  'AlignItems': 'Alinhamento no outro sentido: faStretch estica (numa coluna, à largura toda), '
      'faStart, faCenter e faEnd encostam ao início, ao meio ou ao fim. Numa coluna que não estica, um filho com '
      'Align = alTop (ou alBottom) enche a largura na mesma, e os outros ficam onde este alinhamento os põe.',
  'ScaleContent': 'Escala o conteúdo para o tamanho que o painel tem na janela, como o FittedBox do Flutter: '
      'os filhos ficam como no desenho (Width × Height) e o conjunto aumenta ou encolhe. csScaleDown só '
      'encolhe (o que não cabe, como um título numa janela estreita); csContain escala até caber sem '
      'deformar; csFill estica cada eixo; csFitWidth e csFitHeight seguem um eixo; csCover enche e corta. '
      'O fundo, a moldura, a margem e o texto do Caption do TPanel não escalam, e no designer o conteúdo vê-se '
      'sem escala. Num TFlowPanel a largura é sempre o Width (o ContentWidth e o encolher de uma linha deixam '
      'de contar) e, com AutoSize, a altura é a do conteúdo (um filho alClient não enche). csNone = não escala.',
  'TDrawer.Width':
      'Largura da gaveta em píxeis (304 por omissão). No designer a gaveta vê-se no sítio para desenhar o '
      'conteúdo. Sem Inline, fica fora do corpo do formulário. Com dsStart, o botão de voltar ou um botão '
      'tsLeading ocupa o lugar do menu automático. A gaveta também abre com um gesto na borda. Os diálogos '
      'não têm gavetas.',
  'TDrawer.Inline': 'Mostra a gaveta sempre no corpo da página. Use Align = alClient para ocupar o espaço disponível. Coloque um TNavigationBar com Style = nbDrawer como único filho para mostrar os destinos sem uma segunda moldura. Neste modo Side, open e close não atuam.',
  'TDrawer.Side':
      'dsStart abre no início (por omissão, à esquerda em português). dsEnd usa endDrawer e abre no fim, à '
      'direita. Conta a primeira gaveta visível de cada lado. Sem ações na barra Material, o botão do fim '
      'aparece automaticamente. Com ações próprias ou na barra do iOS, ligue um botão a open(). Use '
      'close() para fechar e isOpen para consultar o estado.',
  'MaxContentWidth': 'Largura máxima do conteúdo. Em ecrãs largos fica centrado com esta largura. '
      '0 = sem limite.',
  'VisibleFromWidth': 'O painel só aparece com a janela a partir desta largura, em píxeis; mais estreita, '
      'esconde-se e não ocupa lugar (como com Visible = False). Para mostrar um painel em janelas largas e '
      'outro em estreitas, dá a um VisibleFromWidth e ao outro VisibleUntilWidth com o mesmo valor. A largura '
      'é a da janela, também num diálogo ou num TFormHost, e não a do contentor; só num filho direto de um '
      'TLayoutBox é a largura da caixa (como o LayoutBuilder do Flutter). No designer o painel vê-se sempre '
      '(num TLayoutBox, só o ramo da largura atual). 0 = sem limite.',
  'VisibleUntilWidth': 'O painel só aparece com a janela abaixo desta largura, em píxeis; a partir dela, '
      'esconde-se e não ocupa lugar. Com VisibleFromWidth, aparece só entre as duas. A largura é a da '
      'janela, como no VisibleFromWidth; num filho direto de um TLayoutBox, a da caixa. 0 = sem limite.',
  'AutoSize': 'Dentro de um contentor que flui, a altura é a do conteúdo. Desligado, usa o Height.',
  'TLabel.AutoSize': 'Dentro de um contentor que flui (TFlowPanel, TGridPanel, TScrollBox), a altura '
      'é a do texto (liga WordWrap para mudar de linha). Noutros contentores conta o Height.',
  'Direction': 'fdColumn põe os componentes de cima para baixo; fdRow da esquerda para a direita. '
      'A ordem é a da árvore Estrutura: no designer, arrastar um componente muda-lhe a ordem.',
  'Wrap': 'Quando não cabem, os componentes continuam na linha (ou coluna) seguinte.',
  'RunGap': 'Com Wrap, o espaço entre as linhas (ou colunas) que se formam, em píxeis (o runSpacing do Wrap do '
      'Flutter); o Gap fica entre os componentes de cada linha. -1 = o mesmo do Gap; 0 = encostadas.',
  'ColumnsPhone': 'Colunas quando a grelha tem menos de 600 px de largura (telemóvel).',
  'ColumnsTablet': 'Colunas entre 600 e 1000 px de largura (tablet).',
  'ColumnsDesktop': 'Colunas a partir de 1000 px de largura (computador).',
  'MinItemWidth': 'Largura mínima de cada célula: cabem tantas colunas quantas couberem. '
      '0 = usar ColumnsPhone/Tablet/Desktop.',
  'ItemHeight': 'Altura de todas as células, em píxeis. 0 = cada linha fica com a altura do componente mais '
      'alto dessa linha (bom com cartões TFlowPanel, que crescem com a letra).',
  'Icon': 'Ícone Material pelo nome (church, menu_book, play_arrow…; também _outlined/_rounded). … abre a lista com pesquisa.',
  'IconSize': 'Tamanho do ícone, em píxeis.',
  'ExcludeSemantics': 'Esconde o componente dos leitores de ecrã. Liga-o no que é só decoração (fundos, ícones repetidos, separadores).',
  'Selectable': 'Deixa selecionar e copiar o texto (códigos, chaves, JSON).',
  'TCheckGroup.Items': 'Opções do grupo.',
  'TCheckGroup.CheckedIndices': 'Índices marcados separados por vírgula, por exemplo 0,2. Ignora valores inválidos, repetidos ou fora do intervalo.',
  'TCheckGroup.Caption': 'Título da moldura das caixas de seleção.',
  'TCheckGroup.Columns': 'Número de colunas. As opções preenchem cada coluna de cima para baixo.',
  'TCheckGroup.AutoSize': 'Num contentor que flui, ajusta a altura ao título e às opções.',
  'TCheckBox.AutoSize': 'Num contentor que flui, o texto muda de linha e a caixa cresce a partir de 48 px. '
      'Desligado, usa o Height e o texto fica numa linha com … Sem Height explícito, a altura fixa é de 48 px com Medidas fiéis ao Flutter e de 25 px com a opção desligada. Com a opção ligada, sem Caption nem Width, o controlo usa a largura da área de toque do Flutter.'
      ' Um Height ou um Width gravado vale sempre, mesmo 25. Com a opção ligada, um componente largado da paleta traz só o Width gravado; o Height só se grava quando o mudas.',
  'TRadioButton.AutoSize': 'Num contentor que flui, a opção cresce com o texto a partir de 48 px. '
      'Desligado, usa o Height. Sem Height explícito, a altura fixa é de 48 px com Medidas fiéis ao Flutter e de 25 px com a opção desligada. Com a opção ligada, sem Caption nem Width, o controlo usa a largura da área de toque do Flutter.'
      ' Um Height ou um Width gravado vale sempre, mesmo 25. Com a opção ligada, um componente largado da paleta traz só o Width gravado; o Height só se grava quando o mudas.',
  'TImage.ErrorText': 'Texto mostrado quando a imagem da internet não carrega. Vazio = um ícone de imagem partida.',
  'KeyboardType': 'Teclado que aparece no telemóvel: ktNumber (só números), ktDecimal (números com vírgula), '
      'ktEmail (com @), ktUrl, ktPhone ou ktText (normal).',
  'TMemo.AutoSize': 'Num contentor que flui, a caixa cresce com o texto, de MinLines até MaxLines linhas '
      '(depois desliza). Desligado, usa o Height.',
  'MinLines': 'Com AutoSize, quantas linhas a caixa mostra quando está vazia.',
  'MaxLines': 'Com AutoSize, até quantas linhas a caixa cresce (0 = sem limite).',
  'TRadioButton.GroupName':
      'O nome do grupo: os botões do formulário com o mesmo nome são exclusivos (marcar um desmarca os outros). Vazio = os irmãos, os do mesmo pai.',
  'TNumberBox.Value': 'O número. Fica sempre entre MinValue e MaxValue e arredondado às casas do modo.',
  'TNumberBox.MinValue': 'O menor valor aceite. Escrever menos fica preso a este limite e mostra o erro até se corrigir.',
  'TNumberBox.MaxValue': 'O maior valor aceite. Escrever mais fica preso a este limite e mostra o erro até se corrigir.',
  'TNumberBox.Mode': 'nbmInteger só aceita inteiros; nbmFloat aceita decimais (sem os zeros do fim); nbmCurrency mostra sempre as casas de Decimal.',
  'TNumberBox.Decimal': 'As casas decimais (0 a 10) do modo decimal e do modo moeda.',
  'TNumberBox.Increment': 'Quanto os botões − e + mudam o valor (stepUp e stepDown).',
  'TNumberBox.ShowButtons': 'Mostra os botões − e + ao lado do campo.',
  'TNumberBox.Prefix': 'Texto fixo antes do número, como € ou £.',
  'TNumberBox.Suffix': 'Texto fixo depois do número, como kg ou %.',
  'TRichEdit.OnLinkClick':
      'Acontece ao tocar numa ligação da pré-visualização: linkUrl é o endereço (só http, https ou mailto). O texto da ligação '
      'pode não ser o endereço: mostra o endereço ao utilizador antes de o abrir.',
  'ValueJson': 'O documento de blocos em JSON: {"version": 1, "blocks": [{"id": "b1", "type": "heading", "text": "…"}]}. Também lê a lista simples do TBlocksView. Vazio = sem blocos.',
  'AllowedTypes': 'Os tipos de bloco que se podem acrescentar, um por linha: paragraph, heading, quote, list e image. Vazio = todos.',
  'MaxBlocks': 'O número máximo de blocos (200 por omissão, até 1000).',
  'PreviewImages': 'Descarrega as imagens (http e https) na pré-visualização. Desligado, mostra o endereço em vez da imagem: um documento que vem de fora não faz pedidos de rede sozinho.',
  'IsConfigured': 'Se já há um segredo guardado (quem o diz é o servidor). O campo só mostra «Configurado»: nunca o valor.',
  'LastChangedAt': 'Quando o segredo mudou por último, em texto livre (por ex. 2026-12-09 14:30). Só se mostra.',
  'ButtonCaption': 'O texto do botão (Substituir por omissão).',
  'ClearAfterSubmit': 'Apaga a caixa depois de o OnReplace correr (ligado por omissão). O valor nunca fica guardado no campo.',
  'TBlocksEditor.ShowPreview': 'Mostra por baixo da lista a pré-visualização dos blocos (o TBlocksView).',
  'TEditableRows.Columns': 'As colunas, uma por linha: campo ou campo=Título. Vazio = todos os campos do conjunto de dados. A chave do registo convém ficar de fora: editá-la muda a chave.',
  'TEditableRows.ReadOnly': 'Mostra as linhas mas não deixa editá-las.',
  'TRichEdit.Lines': 'O Markdown, uma linha por entrada. No código: richEdit1.markdown (tudo de uma vez) ou richEdit1.lines.',
  'AllowedMarks': 'As marcas da barra e da pré-visualização, uma por linha: bold, italic, heading, list e link. Vazio = todas.',
  'ShowPreview': 'Mostra a pré-visualização do Markdown em vez da caixa de texto (o botão da barra troca-o).',
  'TSearchBox.SearchDelay': 'Os milissegundos sem teclas até o OnSearch correr (0 = a cada tecla). Enter, escolher uma sugestão e limpar pesquisam logo.',
  'TSearchBox.ShowClear': 'Mostra o × para limpar a pesquisa quando há texto.',
  'TSearchBox.Suggestions': 'Sugestões (uma por linha): ao escrever, mostram-se as que contêm o texto, sem diferença de maiúsculas nem de acentos.',
  'TSearchBox.Style': 'ssMaterial é a caixa do Material; ssCupertino, a do iOS.',
  'TSearchBox.FilterDataSet': 'O conjunto de dados (por ex. um TMemTable) que a pesquisa filtra: só ficam os registos que contêm o texto.',
  'TSearchBox.FilterFields': 'Os campos onde a pesquisa procura (um por linha). Vazio = todos os campos.',
  'ValueChecked': 'O valor (de texto) do campo que marca a caixa. Num campo bool não se usa: true marca.',
  'ValueUnchecked': 'O valor (de texto) do campo que desmarca a caixa. Tocar na caixa escreve este ou o ValueChecked no registo.',
  'ListSource': 'O TDataSource da tabela que dá a lista (por ex. as cidades). O DataSource é o do registo que se edita.',
  'ListField': 'O campo da tabela da lista que se mostra (o nome da cidade).',
  'KeyField': 'O campo da tabela da lista que se guarda em DataField (o id da cidade). Vazio = o próprio ListField.',
  'TDialog.Kind': 'dkAlert é a caixa de alerta (título, conteúdo e botões); dkSimple, a de opções; dkFullScreen ocupa o ecrã todo.',
  'TDialog.Buttons': 'Um botão por linha: a primeira é a recusa e a última o botão principal. Vazio = Cancelar e OK. O showModal devolve o índice do que se tocou.',
  'Dismissible': 'Tocar fora, carregar em Esc ou o botão Voltar fecha (com null, sem escolher). Desligado, só se fecha por um botão ou pelo close.',
  'TDialog.MaxWidth': 'A largura máxima da caixa, em píxeis (de 200 a 2000).',
  'ScrollContent': 'O conteúdo desliza quando não cabe na caixa.',
  'TBottomSheet.Modal': 'Com fundo escurecido (a folha modal). Desligado, a folha deixa o resto do ecrã livre.',
  'DragHandle': 'Mostra a barra de pega no alto da folha.',
  'SheetHeightFactor': 'A fração do ecrã que a folha ocupa (0 a 1). 0 = a altura do conteúdo.',
  'Draggable': 'Arrasta-se para crescer (com SheetHeightFactor acima de 0).',
  'UseSafeArea': 'Respeita as zonas do ecrã onde nada se vê (o entalhe, a barra do sistema).',
  'TRichLabel.MaxLines': 'No máximo estas linhas, com reticências no fim (0 = sem limite).',
  'Animate': 'Se o círculo roda. Desligado, no ecrã fica só o espaço (o designer mostra sempre o círculo).',
  'TActivityIndicator.Position': 'Progresso de 0 a 100. Com -1, o círculo roda. Com Medidas fiéis ao Flutter e sem Width, Height nem Size, o círculo mede 40 px. Sem a opção, ou em caixas com dimensões dadas, Size mantém os 36 px por omissão.',
  'Size': 'O lado do círculo, em píxeis.',
  'StrokeWidth': 'A espessura do traço do círculo, em píxeis.',
  'Adaptive': 'Usa o estilo da plataforma: o círculo do iOS e do macOS, em vez do Material.',
  'Spans':
      'Os trechos do texto, uma linha cada: texto;opção;opção… com b (negrito), i, u (sublinhado), s (riscado), '
      'color=clRed ou #RRGGBB, size=18 e link=https://… ; \\n muda de linha; \\; escreve um ;.',
  'Orientation': 'doHorizontal desenha uma linha deitada e doVertical uma linha de pé. Em Material, sem altura ou largura indicada, a faixa ocupa 16 px na direção perpendicular à linha.',
  'Thickness': 'A espessura da linha, em píxeis.',
  'Indent': 'A margem do início da linha, em píxeis.',
  'EndIndent': 'A margem do fim da linha, em píxeis.',
  'DateFormat':
      'Como mostrar um texto que seja uma data (como 2026-12-10): um padrão (`d \'de\' MMMM \'de\' y`, `dd/MM`, `EEEE`…) ou dateLong, dateWithWeekday ou dateShort; na língua da aplicação. Vazio: o texto como está. Um texto que não seja uma data fica como está.',
  'TProgressBar.Style': 'pbNormal mostra o valor de Position. pbMarquee anima o indicador quando não se sabe quanto falta. Com Medidas fiéis ao Flutter e sem Height, a barra linear mede 4 px.',
  'TProgressBar.Circular': 'Mostra um círculo em vez da barra. Sem Width nem Height mede 36 × 36 px. Num retângulo, o diâmetro é o lado menor. Para indicar espera, use Style = pbMarquee.',
  'TExpander.Caption': 'Texto do cabeçalho; tocar nele abre ou fecha o painel.',
  'TExpander.Icon': 'Ícone opcional à esquerda do texto do cabeçalho (vazio = sem ícone).',
  'Expanded': 'Se o conteúdo está à vista. No designer vê-se sempre, para poderes editar os componentes de dentro.',
  'TExpander.AutoSize': 'A altura é a do cabeçalho mais a do conteúdo (abre e fecha com animação). '
      'Desligado, usa o Height e o conteúdo desliza.',
  'IconColor': 'Cor do ícone. clDefault = a cor do texto no tema.',
  'TIconButton.IconColor': 'Cor do ícone. Com clDefault e bsText no corpo do formulário, o tema Material usa clOnSurfaceVariant. Na barra de título prevalece a cor da barra.',
  'IconPosition': 'Onde fica o ícone: ipLeft à esquerda do texto, ipRight à direita, ipTop por cima.',
  'TIconButton.Style': 'bsText mostra só o ícone, bsFilled usa a cor principal, bsElevated um fundo suave e bsOutlined um contorno. Sem Width nem Height no corpo do formulário Material, os quatro estilos usam uma área de toque de 48 por 48 px e um ícone de 24 px por omissão.',
  'TIconButton.Hint': 'Dica ao parar o rato e o nome dito pelos leitores de ecrã. Num botão só com ícone, põe sempre um.',
  'Fit': 'Como a imagem enche o espaço: ifCover enche e corta as sobras (fotos, capas), ifContain mostra '
      'tudo, ifFill estica, ifFitWidth acerta a largura. ifAuto = como dizem Stretch e Proportional.',
  'TImage.Circular': 'Recorta um avatar centrado no lado menor da caixa. Tem prioridade sobre BorderRadius. Com Fit = ifAuto, enche o círculo sem deformar a imagem.',
  'TImage.ZoomEnabled': 'Permite ampliar a imagem com dois dedos ou a roda do rato e arrastá-la dentro do recorte. O gesto fica desligado no designer.',
  'TImage.BorderRadius': 'Raio dos cantos da imagem, em píxeis.',
  'TImage.Picture': 'A imagem: um ficheiro do projeto (… escolhe e copia para assets/images) ou um endereço http(s). '
      'Para imagens protegidas, usa Application.resolveImageUrl / imageHeaders no arranque. '
      'No designer, uma imagem da internet não se carrega: fica um espaço reservado com o endereço, e ela '
      'aparece ao executar.',
  'TListView.Lines': 'Itens fixos, um por linha: Título;Subtítulo. Em código, listView.items = [TListItem(...)] '
      'substitui-os (com ícone, imagem, data, etiqueta e secções).',
  'EmptyText': 'Texto mostrado quando a lista não tem itens.',
  'Separators': 'Linha fina entre os itens.',
  'Dense': 'Itens mais baixos (listas compridas).',
  'ShowChevron': 'Mostra › à direita dos itens quando há OnItemClick.',
  'TBlocksView.Lines': 'Conteúdo fixo: linhas com # são títulos, > citações, - itens de lista; as outras são '
      'parágrafos. Em código, blocksView.blocks = lista de blocos da API.',
  'TBlocksView.Gap': 'Espaço entre blocos, em píxeis.',
  'TSegmentedButton.Style': 'ssMaterial, a barra segmentada do Material 3; ssCupertino, o controlo segmentado do iOS (o CupertinoSegmentedControl do Flutter); ssCupertinoSliding, o controlo do iOS com o seletor deslizante (o CupertinoSlidingSegmentedControl). Os dois do iOS escolhem uma só opção: MultiSelect e Icons não se aplicam.',
  'TSwitch.Style': 'swMaterial, o interruptor do Material 3; swCupertino, o interruptor do iOS (o CupertinoSwitch do Flutter).',
  'TSwitch.WordWrap': 'Se o texto muda de linha quando não cabe (letra grande, línguas compridas).',
  'TRadioGroup.AutoSize': 'Dentro de um contentor que flui, a altura é a das opções (cresce com a letra).',
  'TSwitch.AutoSize': 'Dentro de um contentor que flui, a altura é a do texto (com WordWrap).',
  'TWidgetHost.Slots': 'Os ramos do widget de fora, um por linha: os argumentos Widget do construtor que o '
      "WidgetCode usa como variáveis ('title', 'leading'; acabado em [] uma lista, 'actions[]'), por ex. "
      'ListTile(leading: leading, title: title). Cada filho diz o seu ramo no Slot; um ramo sem filhos fica '
      'null (o argumento opcional ausente) e um ramo lista fica vazio. Um ramo com filhos que o WidgetCode '
      'não usa, ou um filho num ramo que não está aqui, é um erro: o código gerado não compila e diz porquê. '
      'Vazio (a omissão): o host de sempre, com os filhos em child/children.',
  'TWidgetHost.AutoSize': 'Desligado (o habitual), usa o Height: widgets que deslizam (Bíblia, PDF) precisam de '
      'altura. Ligado, num contentor que flui, a altura é a do widget.',
  'TFlowPanel.AutoSize': 'Em coluna: a altura é a do conteúdo. Em linha: a largura também encolhe ao conteúdo '
      '(pílulas, etiquetas); dentro de uma coluna, usa AlignItems faStart no pai para não esticar.',
  'SemanticLabel': 'O que os leitores de ecrã dizem deste componente. Vazio = o que ele mostra. Põe-no em '
      'imagens, ícones e cartões que só têm desenho.',
  'PopupMenu': 'O menu de contexto (um TPopupMenu do formulário) que abre com o clique direito do rato ou com '
      'um toque longo neste componente. Vazio = nenhum.',
  'TListTile.Caption': 'O título da linha (o title do ListTile).',
  'TListTile.Subtitle': 'A linha de baixo, mais pequena e mais clara (o subtitle). Vazio = nenhuma.',
  'TListTile.Icon': 'O ícone à esquerda (o leading). Nas linhas com caixa, interruptor ou rádio fica do lado '
      'contrário ao controlo (o secondary do Flutter). Vazio = nenhum.',
  'TListTile.TrailingIcon': 'O ícone à direita (o trailing), por ex. chevron_right. Só nas linhas sem controlo.',
  'TListTile.TrailingText': 'Um texto curto à direita, por ex. um preço ou uma contagem. Só sem controlo e sem '
      'TrailingIcon.',
  'TListTile.Control': 'A variante: tcNone (só a linha, o ListTile), tcCheckBox (CheckboxListTile), tcSwitch '
      '(SwitchListTile) ou tcRadio (RadioListTile). Com controlo, tocar na linha muda o Checked.',
  'TListTile.Checked': 'O estado da caixa, do interruptor ou do rádio. Marcar um rádio desmarca os outros do '
      'mesmo GroupName no mesmo contentor.',
  'TListTile.GroupName': 'Rádios com o mesmo nome, no mesmo contentor, são um grupo: só um fica marcado. Vazio = '
      'sozinho.',
  'TListTile.ControlSide': 'De que lado fica o controlo: csAuto como no Flutter (caixa e interruptor no fim, '
      'rádio no início), csLeading no início, csTrailing no fim.',
  'TListTile.ThreeLine': 'Três linhas (88 px no telemóvel): o subtítulo pode ocupar duas.',
  'TListTile.AvatarColor': 'Um avatar redondo à esquerda (o CircleAvatar do Flutter, 40 px), no lugar do Icon, com esta '
      'cor de fundo. Também aparece com AvatarText ou AvatarImage (com a cor do tema). clDefault e os dois vazios = sem '
      'avatar.',
  'TListTile.AvatarText': 'O texto dentro do avatar, por ex. uma inicial. Vazio = nenhum.',
  'TListTile.AvatarImage': 'A imagem do avatar: um endereço http ou um recurso do projeto (assets/...). Vazio = '
      'nenhuma.',
  'TListTile.AvatarIcon': 'Um ícone dentro do avatar redondo (o CircleAvatar com um Icon do Flutter). Vazio = '
      'nenhum; com AvatarText, fica o texto.',
  'TMaskEdit.EditMask': '0 ou # aceita um algarismo, L uma letra de A a Z e A qualquer dos dois. Os restantes caracteres são literais.',
  'TMaskEdit.ShowCounter': 'Com MaxLength, mostra o contador de caracteres.',
  'TMaskEdit.PrefixIcon': 'Ícone no início do campo.',
  'TMaskEdit.SuffixIcon': 'Ícone no fim do campo. Com OnSuffixClick passa a botão.',
  'TMaskEdit.FlutterMetrics': 'Usa as medidas do TextField Material 3 e a densidade da plataforma.',
  'TMaskEdit.Outlined': _m3Outlined,
  'TMaskEdit.Filled': _m3Filled,
  'TMaskEdit.BorderRadius': _m3Radius,
  'TMaskEdit.ContentPadding': _m3Padding,
  'TMaskEdit.ContentPaddingLeft': _m3PaddingSide,
  'TMaskEdit.ContentPaddingTop': _m3PaddingSide,
  'TMaskEdit.ContentPaddingRight': _m3PaddingSide,
  'TMaskEdit.ContentPaddingBottom': _m3PaddingSide,
  'TMaskEdit.Text': 'Texto com os separadores.',
  'TMaskEdit.LabelText': 'Rótulo que sobe para a borda ao preencher o campo.',
  'TEdit.Outlined': _m3Outlined,
  'TMemo.Outlined': _m3Outlined,
  'TEdit.Filled': _m3Filled,
  'TMemo.Filled': _m3Filled,
  'TEdit.BorderRadius': _m3Radius,
  'TMemo.BorderRadius': _m3Radius,
  'TEdit.ContentPadding': _m3Padding,
  'TMemo.ContentPadding': _m3Padding,
  'TMemo.ShowCounter': 'Com MaxLength, mostra o contador por baixo do campo, à direita ("0/200"), como no TEdit.',
  'TEdit.ContentPaddingLeft': _m3PaddingSide,
  'TEdit.ContentPaddingTop': _m3PaddingSide,
  'TEdit.ContentPaddingRight': _m3PaddingSide,
  'TEdit.ContentPaddingBottom': _m3PaddingSide,
  'TMemo.ContentPaddingLeft': _m3PaddingSide,
  'TMemo.ContentPaddingTop': _m3PaddingSide,
  'TMemo.ContentPaddingRight': _m3PaddingSide,
  'TMemo.ContentPaddingBottom': _m3PaddingSide,
  'TMemo.FlutterMetrics': 'As medidas do TextField do Flutter (Material 3), como no TEdit: sem o campo denso. Com '
      'Outlined, Filled, BorderRadius e ContentPadding, a moldura, o fundo, os cantos e a margem do original.',
  'TListTile.Dense': 'A versão densa do Flutter: 48, 64 ou 76 px em vez de 56, 72 ou 88.',
  'TListTile.ContentPadding': 'A margem dos lados, em píxeis (o contentPadding do Flutter): 0 encosta o texto e o '
      'controlo aos lados, como numa linha dentro de um cartão que já tem margem. -1 (por omissão) = a do Flutter, '
      '16 px. A altura não muda.',
  'TListTile.AutoSize': 'Num contentor que flui, a altura é a do ListTile do Flutter (56, 72 ou 88 px no '
      'telemóvel, com a densidade da plataforma). Desligado, usa o Height. Se faltar, a linha Material '
      'mede 56 px com título, 72 com subtítulo ou 88 com ThreeLine. Com Dense mede 48, 64 ou 76 px.',
  'TButton.FlutterMetrics': 'As medidas dos botões do Flutter (Material 3), com a densidade da plataforma como '
      'numa app Flutter sem tema próprio: no telemóvel, altura de 40 com área de toque de 48; no computador, a '
      'densidade compacta. Margens de 12 px (texto) ou 24 (cheio, com contorno), largura mínima de 64 e cantos '
      'redondos. Com AutoSize fica do tamanho do TextButton ou FilledButton do Flutter; sem AutoSize enche a '
      'largura e a altura é a do Flutter, ao centro. Com Medidas fiéis ao Flutter, o bsElevated sem Height mantém a '
      'altura do Flutter mesmo com largura fixa, e com Height e sem AutoSize fica centrado nessa caixa. '
      'Desligado, o botão é mais compacto e enche a caixa.',
  'TButton.MinHeight': 'Com FlutterMetrics, a altura mínima do botão à vista, em píxeis (o minimumSize do Flutter, por '
      'ex. Size.fromHeight(48) num botão a toda a largura, com Align = alTop). No computador a densidade compacta '
      'tira-lhe 8, como no Flutter. 0 = a do Material 3 (40 no telemóvel).',
  'TEdit.FlutterMetrics': 'Usa as medidas do TextField do Flutter com a densidade da plataforma. Sem Height, '
      'a altura acompanha o tema, o rótulo e as linhas de ajuda ou erro. Desligado, mantém o campo denso com contorno.',
  'TIconButton.InTitleBar': 'O botão vai para a barra de título do formulário, à direita (as actions da AppBar), '
      'pela ordem da árvore Estrutura, e não ocupa lugar no corpo; o designer desenha-o lá. Só as ações: a seta '
      'ou o botão à esquerda (leading) não se escolhem. Na Estrutura continua onde está. Se não couberem, o título '
      'encolhe primeiro; se nem assim couberem, transbordam como na AppBar do Flutter. Com TitleBar = False fica '
      'no corpo.',
  'TButton.InTitleBar': 'O botão vai para a barra de título do formulário, à direita (as actions da AppBar), com '
      'o texto e o ícone (o TextButton.icon do Flutter, com Style = bsText), pela ordem da árvore e junto dos '
      'TIconButton que também lá estão; não ocupa lugar no corpo e fica do tamanho do conteúdo. O designer '
      'desenha-o lá. Com TitleBar = False fica no corpo.',
  'TButton.TitleBarSide': 'Com InTitleBar, o lado da barra: tsActions (por omissão) à direita, nas ações; '
      'tsLeading à esquerda, no lugar do botão de voltar (o leading da AppBar, ou o lado esquerdo da barra do iOS, '
      'por ex. o "Cancelar"). Só um vai para a esquerda, o primeiro da árvore (TButton ou TIconButton): os outros '
      'ficam nas ações. Com TitleBar = False fica no corpo.',
  'TIconButton.TitleBarSide': 'Com InTitleBar, o lado da barra: tsActions (por omissão) à direita, nas ações; '
      'tsLeading à esquerda, no lugar do botão de voltar (o leading da AppBar, por ex. o menu que abre a gaveta). '
      'Só um vai para a esquerda: se houver mais, os outros ficam nas ações. Com TitleBar = False fica no corpo.',
  'TEdit.PrefixIcon': 'Ícone no início do campo (o prefixIcon do Flutter), por ex. search. Vazio = nenhum.',
  'TEdit.SuffixIcon': 'Ícone no fim do campo (o suffixIcon), por ex. clear. Com OnSuffixClick passa a botão. Vazio = '
      'nenhum.',
  'TEdit.PasswordToggle': 'Com Password, um olho no fim do campo mostra e esconde a palavra-passe (o caso mais comum '
      'do suffixIcon). Ganha ao SuffixIcon; o Password não muda.',
  'TEdit.ShowCounter': 'Com MaxLength, mostra o contador por baixo do campo, à direita ("0/120"), como o '
      'TextField do Flutter por omissão. Com FlutterMetrics o campo fica com a altura do Flutter (mais 20 px com '
      'AutoSize). Desligado, o limite conta mas não se vê.',
  'TEdit.LabelText': 'O rótulo do campo: fica dentro dele enquanto está vazio e sobe para a borda quando se '
      'escreve (o labelText do Flutter). Vazio = nenhum.',
  'PageStyle': 'O estilo da página: psMaterial (a omissão), com a barra do Material, ou psCupertino, a página '
      'do iOS (o CupertinoPageScaffold com a CupertinoNavigationBar): o Caption ao meio da barra, o botão da '
      'esquerda (TitleBarSide = tsLeading) e as ações da barra (InTitleBar) nos lados, e o "voltar" do iOS '
      'quando o formulário foi aberto por cima de outro (um botão tsLeading fica no lugar dele). O corpo, o menu '
      'principal e os atalhos ficam iguais. A barra do iOS tem sempre 44 de altura (o TitleBarHeight não conta) '
      'e não há título grande (LargeTitle) nem tema clássico. Um TDrawer abre com open() (por ex. num botão '
      'tsLeading) ou pelo gesto da borda: a barra do iOS não põe o botão de menu.',
  'IosLargeTitle': 'Com PageStyle = psCupertino, a barra do iOS com título grande (a CupertinoNavigationBar.large do Flutter): '
      '96 px de altura, os 44 da barra e os 52 do título, que não encolhe ao deslizar. Sem ela a barra tem 44 px.',
  'LargeTitle': 'Título grande do Material 3: a barra fica com 64 px e o Caption aparece em grande no topo do '
      'conteúdo; ao deslizar, o título grande sai do ecrã e o da barra aparece. ltMedium abre com 112 px, '
      'ltLarge com 152 (o SliverAppBar.medium e o .large do Flutter). Desliza com o TScrollBox que enche o '
      'formulário (Align = alClient), também dentro de um TPanel alClient (uma moldura à volta da lista), ou '
      'com o próprio formulário; sem conteúdo que deslize fica aberto. Com '
      'ele, o TitleBarHeight não conta. No designer não se vê.',
  'TitleBarHeight': 'Altura da barra de título, em píxeis. Sem valor explícito, a barra compacta Material mede '
      '44 px ou, com as medidas do Flutter ativas no projeto, 56 px. O título grande e a barra do iOS mantêm as suas alturas.',
  'TFlowPanel.ContentWidth': 'Para um painel em coluna posto numa linha ou numa Wrap (dentro de outro TFlowPanel '
      'fdRow) ou numa coluna que não estica os filhos: fica com a largura do filho mais largo em vez do Width '
      '(um botão feito de ícone e texto, um cartão pequeno). Os filhos ficam com a largura deles: AlignItems '
      'faStretch conta como faStart. Um painel em linha já encolhe com AutoSize.',
  'DialogContentWidth':
      'Só com DialogAutoHeight. Ligado, o diálogo fica com a largura do conteúdo (como um AlertDialog do '
      'Flutter), entre 280 e 560 px (o máximo do Material 3), em vez do Width do desenho: um texto comprido '
      'alarga-o até caber numa linha (e, com WordWrap, passa à linha seguinte a partir dos 560). A largura '
      'vem dos textos, dos botões e dos campos; os controlos que se adaptam à largura (TMemo, TCheckBox, '
      'TRadioGroup, listas) não a aumentam. Com filhos em posições fixas, o meio mede o Width.',
  'DialogAutoHeight': 'Conta quando o formulário abre com showModal, e no widget() (numa app Flutter feita fora do '
      'DartRAD), que devolve a mesma janela, ao centro. Ligado, o diálogo fica com a altura do '
      'conteúdo (como um AlertDialog do Flutter) e o Caption aparece como título de diálogo. Os filhos alTop '
      'ficam em cima e os alBottom em baixo; o filho alClient (um TFlowPanel ou um TScrollBox) fica ao meio e '
      'desliza se o diálogo não couber no ecrã. Desligado, o showModal usa o Width e o Height do desenho. O '
      'designer mostra sempre o Height do desenho.',
  'Justify': 'Onde ficam os filhos no sentido em que fluem, quando sobra espaço: fjStart no início, fjCenter '
      'ao centro, fjEnd no fim (numa linha, encostados à direita, como os botões de um diálogo), '
      'fjSpaceBetween com o espaço repartido entre eles. Depois de reservar o Gap, fjSpaceAround deixa em '
      'cada ponta metade do espaço extra entre dois filhos. Com fjSpaceEvenly, a parcela é igual nas pontas '
      'e entre os filhos. Com Wrap, cada linha ou coluna reparte o seu espaço. Só conta quando o painel é maior do que o conteúdo: '
      'numa linha com AutoSize que encolhe ao conteúdo, ou com um filho alClient, não faz nada.',
  'DropDownMenu': 'O menu (um TPopupMenu do formulário) que abre por baixo do botão quando se toca nele. O '
      'OnClick do botão corre antes de o menu abrir. Vazio = nenhum.',
  'TMenuItem.Icon': 'Ícone Material à esquerda do texto do item. Vazio = sem ícone. Num item marcado '
      '(Checked) aparece o visto no lugar dele.',
  'SelectedIcon':'Ícone quando o destino está escolhido (por ex. a versão cheia do ícone). Vazio = o mesmo Icon.',
  'Badge': 'Número ou texto pequeno por cima do ícone (por ex. avisos por ler). Vazio = nenhum.',
  'TNavigationBar.ItemIndex': 'O destino escolhido (0 = o primeiro).',
  'WideBreakpoint': 'A partir desta largura de ecrã, a barra mostra-se como barra de topo com texto.',
  'MoveToTopWhenWide': 'Se a barra está em baixo (alBottom), passa para cima nos ecrãs largos.',
  'WideStyle':
      'True: a partir do WideBreakpoint a barra vira barra de topo com texto. False: é sempre a barra de '
      'baixo do Material 3, em qualquer largura (como o NavigationBar do Flutter).',
  'TNavItem.Caption': 'Texto do destino.',
  'TNavItem.Badge': 'Texto sobre o ícone do destino, também quando selecionado. Uma contagem acima de 999 aparece como 999+ sem alterar o valor guardado. Deixe vazio para ocultar o texto.',
  'TNavItem.BadgeDot': 'Mostra um ponto em vez do texto de Badge. Desligue para recuperar o texto guardado.',
  'TNavItem.SectionHeader': 'No nbDrawer, apresenta este título antes do destino. O título não ocupa um índice.',
  'TNavItem.DividerBefore': 'No nbDrawer, desenha uma divisória antes do título e do destino. Não altera o ItemIndex.',
  'TNavItem.Visible': 'Se o destino aparece na barra.',
  'TButton.AutoSize': 'Num contentor que flui, a largura é a do texto e do ícone (o Width não conta); numa linha '
      'cheia, encurta com … em vez de cortar.',
  'Kind': 'ckLabel = etiqueta só para mostrar (Fixado, Novo); ckAction = botão pequeno; ckFilter = filtro que '
      'se liga e desliga (Checked); ckChoice = escolher um de vários (Checked, o ChoiceChip); ckInput = uma '
      'entrada com o «x» de apagar (OnDelete, o InputChip).',
  'TChip.Checked': 'Filtro ligado (só no Kind ckFilter; tocar muda-o antes do OnClick).',
  'TChip.FlutterMetrics':
      'As medidas dos chips do Flutter (Material 3), com a densidade e a área de toque da plataforma como numa '
      'app Flutter sem tema próprio: no telemóvel, 32 px à vista e 48 com a área de toque, com a letra e o ícone '
      'do chip (o que mudares na letra passa por cima). Num contentor que flui fica com essa altura (o Height não '
      'conta); posto à mão, a caixa precisa da altura toda. Só nos Kind ckAction e ckFilter, e não no estilo clássico.',
  'TSegmentedButton.Items': 'As opções, uma por linha (poucas: 2 a 5). Em código, segmentedButton.icons = [...] '
      'põe ícones pela mesma ordem.',
  'TSegmentedButton.ItemIndex': 'A opção escolhida (0 = a primeira).',
  'TSegmentedButton.FlutterMetrics': 'Desenha com o SegmentedButton do Flutter (Material 3), com a densidade e a '
      'área de toque da plataforma como numa app Flutter sem tema próprio: no telemóvel, 40 px à vista e 48 com a '
      'área de toque. Num contentor que flui fica com esse tamanho (o Width e o Height não contam). Se as opções '
      'não couberem, transbordam como no Flutter. Desligado, a barra é a do DartRAD: o tamanho do componente, e '
      'os textos compridos passam a duas linhas.',
  'ShowSelectedIcon': 'Mostra o ✓ na opção escolhida.',
  'TAudioPlayer.Url': 'Endereço do áudio (http/https). Em código: audio.url = ...; para URLs assinados, '
      'audio.resolveUrl = (u) async => ...; cabeçalhos em audio.headers (nunca no .rform).',
  'Title': 'Título por cima dos botões. Vazio = nenhum.',
  'AutoPlay': 'Começa a tocar quando o formulário aparece.',
  'ShowSpeed': 'Mostra o botão de velocidade (0,75× a 2×).',
  'SkipSeconds': 'Quantos segundos recuam e avançam os botões ↺ e ↻.',
  'TAudioPlayer.AutoSize': 'Num contentor que flui, a altura é a do leitor (cresce com a letra).',
  'ErrorText': 'Mensagem de erro por baixo do campo, a vermelho. Vazio = sem erro. Põe-na ao validar e limpa-a '
      'quando estiver certo (num contentor que flui o campo cresce para a mostrar).',
  'HelperText': 'Texto de ajuda por baixo do campo (por ex. o formato esperado). Vazio = nenhum.',
  'TEdit.AutoSize': 'Num contentor que flui, a altura cresce para mostrar o ErrorText/HelperText.',
  'TMemo.MaxLength': 'Número máximo de caracteres (0 = sem limite).',
  'TMemo.LabelText': 'O rótulo do campo: fica dentro dele enquanto está vazio e sobe para a borda quando se '
      'escreve (o labelText do Flutter). Vazio = nenhum.',
  'DateText': 'A data, como AAAA-MM-DD (por ex. 2026-12-04). Vazio = sem data. Em código: dateEdit.date.',
  'TDateEdit.Range': 'Ative para escolher duas datas no calendário. DateText guarda o início e EndDateText o fim. '
      'Confirmar ou apagar as duas datas dispara OnChange uma vez. Cancelar mantém a seleção.',
  'TDateEdit.EndDateText': 'Último dia do intervalo, inclusive (AAAA-MM-DD). Só se usa com Range ativo. '
      'Em código, leia ou altere endDate.',
  'FirstDate': 'Primeira data que se pode escolher (AAAA-MM-DD). Vazio = 1900.',
  'LastDate': 'Última data que se pode escolher (AAAA-MM-DD). Vazio = 2100.',
  'TimeText': 'A hora, como HH:MM em 24 h (por ex. 19:30). Vazio = sem hora. Em código: timeEdit.time.',
  'AllowClear': 'Mostra um × para apagar o valor.',
  'TCalendar.DateText': 'Dia escolhido no formato AAAA-MM-DD.',
  'TCalendar.FirstDate': 'Primeiro dia permitido. Vazio usa 1900-01-01.',
  'TCalendar.LastDate': 'Último dia permitido. Vazio usa 2100-12-31.',
  'TDateEdit.AutoSize': 'Num contentor que flui, a altura cresce para mostrar o ErrorText/HelperText.',
  'TTimeEdit.AutoSize': 'Num contentor que flui, a altura cresce para mostrar o ErrorText/HelperText.',
  'Opacity': 'Opacidade: 1 = normal, 0,7 esmaece (por ex. o que já passou), 0 = invisível mas ocupa o lugar.',
  'Reorderable': 'Deixa mudar a ordem dos itens arrastando-os (pela pega à direita). Sem secções nem separadores.',
  'Filter': 'Extensões aceites, separadas por ; (por ex. jpg;jpeg;png;pdf). Vazio = todos os ficheiros.',
  'TTreeView.Items': 'Os nós em texto: uma linha por nó e dois espaços (ou um tab) de recuo por nível. Até 2000 nós e 20 níveis. Em código usa-se nodes e addNode.',
  'TTreeView.Indent': 'Os píxeis de recuo por nível (de 8 a 64).',
  'TTreeView.RowHeight': 'A altura de cada linha, em píxeis (de 24 a 96).',
  'TTreeView.ShowLines': 'Mostra as linhas verticais que ligam os nós ao pai.',
  'TTreeView.ShowCheckBoxes': 'Mostra uma caixa antes de cada nó: marcar um pai marca os filhos, e os filhos todos marcados marcam o pai.',
  'TTreeView.ExpandLevel': 'Os níveis abertos ao criar a árvore: -1 = todos, 0 = nenhum, n = até ao nível n.',
  'TSaveDialog.Title': 'Título da caixa Guardar. Vazio = o do sistema.',
  'TSaveDialog.FileName': 'O nome sugerido (só o nome: as pastas, os caracteres proibidos e os invisíveis saem). Depois de gravar, fica com o nome escolhido. Se o nome vem de dados de fora (um anexo, um endereço), confere a extensão: .exe, .lnk e .url abrem programas.',
  'TSaveDialog.DefaultExt': 'A extensão que se acrescenta se o nome não tiver (por ex. pdf). Sem ela, usa-se a primeira do Filter.',
  'TSaveDialog.Filter': 'Extensões separadas por ; (por ex. csv;txt). A caixa de gravar não filtra: a primeira serve de extensão de omissão.',
  'TSaveDialog.InitialDir': 'A pasta onde a caixa abre. Vazio = a do sistema.',
  'TSelectDirectoryDialog.Title': 'Título da caixa Escolher pasta. Vazio = o do sistema.',
  'TSelectDirectoryDialog.InitialDir': 'A pasta onde a caixa abre. Vazio = a do sistema.',
  'TOpenDialog.Title': 'Título da caixa Abrir. Vazio = o do sistema.',
  'TColorDialog.Color': 'A cor com que a caixa abre e, depois de um execute() que devolve true, a cor escolhida.',
  'TColorDialog.Title': 'Título da caixa de cor. Vazio = "Cor".',
  'TWindowTitle.Title': 'Título fixo para a janela. Vazio (o habitual) = o Caption do formulário onde o componente '
      'está, que muda com o código e com a língua.',
  'OkCaption':'Texto do botão que confirma a escolha.',
  'CancelCaption': 'Texto do botão que desiste.',
  'Multiple': 'Deixa escolher vários ficheiros de uma vez.',
  'MaxSeconds': 'A gravação pára sozinha ao fim destes segundos (0 = sem limite).',
  'BitRate': 'Qualidade em bits por segundo: 64000 chega para voz; 128000 para música.',
  'Mono': 'Grava num só canal (voz): metade do tamanho.',
  'WidgetCode': 'Um widget Flutter já existente para mostrar aqui, escrito em Dart (por ex. HomeScreen() ou '
      'MyChart(data: dados)). O DartRAD gera o builder. Vazio = pô-lo em código (host.builder = ...). '
      'Se o host tiver componentes lá dentro, o código recebe-os em child (todos, em coluna) e em '
      'children (a lista): por ex. MeuCartao(child: child).',
  'Imports': 'Os imports de que o WidgetCode precisa, um por linha (por ex. package:minha_app/screens/home.dart '
      'ou ../screens/home.dart).',
  'ContentWidth': 'Numa linha ou numa Wrap (TFlowPanel fdRow), ou numa coluna que não estica os filhos, '
      'o host fica com a largura do widget (uma pílula, um chip) em vez do Width.',
  'CenterItems': 'Centra os componentes de cada linha (a última, incompleta, fica ao meio).',
  // ---- Página Data
  'JsonData': 'Os registos iniciais, em JSON: uma lista de objetos, por ex. [{"nome": "Ana"}, {"nome": "Rui"}]. '
      'Em código: memTable1.setRows([...]).',
  'Active': 'Abre os dados quando o formulário aparece. Desligado, abre-se em código com open().',
  'TMemTable.FileName': 'O ficheiro JSON onde os registos ficam guardados, entre execuções da app. Só o nome '
      '(clientes.json) fica na pasta de dados da app (no Windows, %APPDATA%\\<título da app>); também aceita '
      'um caminho completo. Ao abrir lê-se o ficheiro; enquanto não existir, começa-se pelo JsonData. Vazio = só '
      'em memória. Na web não há ficheiros.',
  'TMemTable.AutoSave': 'Grava o FileName depois de cada Post e de cada Delete. Desligado, grava-se em código '
      'com saveToFile(). Não grava por cima de um ficheiro que não se leu (estragado, ou ainda a abrir). Um '
      'erro ao gravar vai para o OnError.',
  'DataSet': 'O conjunto de dados (TMemTable, TSupabaseTable…) de onde vêm os registos.',
  'TRESTRequest.DataSet': 'Um conjunto de dados (TMemTable) que recebe os registos da resposta. Vazio = '
      'lês a resposta em código (json, content).',
  'DataSource': 'O TDataSource que liga este controlo aos dados.',
  'DataField': 'O campo do registo atual que este controlo mostra (e grava, no TDBEdit).',
  'TitleField': 'O campo que dá o título de cada item.',
  'SubtitleField': 'O campo que dá a linha de baixo de cada item (vazio = sem ela).',
  'ImageField': 'O campo com o endereço (http/https) da imagem de cada item.',
  'TrailingField': 'O campo mostrado à direita de cada item (uma data, um preço…).',
  'VisibleButtons': 'Os botões a mostrar, um por linha: first, prior, next, last, insert, delete, edit, post, '
      'cancel, refresh. Vazio = todos.',
  'ConfirmDelete': 'Pergunta antes de apagar o registo.',
  'ItemTemplateName':
      'O nome de outro TItemList ou TItemGrid do formulário de onde esta lista usa o modelo de item (os filhos dele), '
      'sem repetir o desenho. Vazio, um nome que não existe ou um ciclo = o modelo desta lista.',
  'FilterText':
      'Só mostra os registos que têm este texto (sem diferença de maiúsculas nem de acentos). Vazio = todos. '
      'Em código, setFilter muda o texto e os campos onde se procura.',
  'TItemList.ItemCount': 'Quantos itens, sem DataSource (com ele, há um por registo e {campo} nos textos dos '
      'filhos troca-se pelo valor). Os filhos do TItemList são o modelo de um item; na app repete-se só para os '
      'itens que se veem. Em código, enche cada item no onItem: itemList1.onItem = (item) => '
      "(item['LabelNome'] as TLabel).caption = nomes[item.index]. Nos eventos dos filhos, "
      'TItemView.of(sender) dá o item (index e record).',
  'TItemList.Separator': 'O que fica entre os itens: isNone (nada), isGap (um espaço de SeparatorSize) ou '
      'isDivider (uma linha, numa faixa de SeparatorSize).',
  'TItemList.SeparatorSize': 'Altura do separador entre os itens, em píxeis. Sem valor, isGap ocupa 8 px; com Medidas fiéis ao Flutter, isDivider centra uma linha de 1 px numa faixa de 16 px.',
  'TItemList.DesignCount': 'Só no designer: quantas cópias esbatidas do modelo se veem por baixo dele. Ligada '
      'a um TDataSource de um TMemTable, cada cópia mostra um registo do JsonData (no máximo DesignCount); sem '
      'registos, os {campo} ficam à vista. 0 = só o modelo. Na app não conta: lá há um item por registo.',
  'TItemGrid.ItemCount': 'Quantas células, sem DataSource (com ele, há uma por registo e {campo} nos textos dos '
      'filhos troca-se pelo valor). Os filhos do TItemGrid são o modelo de uma célula; na app repete-se só para '
      'as que se veem. Em código, enche cada célula no onItem, como no TItemList; nos eventos dos filhos, '
      'TItemView.of(sender) dá a célula (index e record). Dentro de algo que já rola (sem altura própria), '
      'a grelha fica com a altura de todas as células e constrói-as todas: para milhares, dá-lhe uma altura '
      'ou põe-na numa secção ssList de um TScrollBox.',
  'TItemGrid.Columns': 'Quantas colunas tem a grelha (quando MinItemWidth é 0). Numa secção ssGrid de um '
      'TScrollBox, cada item é uma célula da secção e contam as colunas dela.',
  'TItemGrid.MinItemWidth': 'A largura mínima de cada célula: cabem tantas colunas quantas couberem na largura '
      'da grelha (num ecrã largo, mais colunas). 0 = as Columns.',
  'TItemGrid.ItemHeight': 'A altura de cada célula, em píxeis. 0 = células quadradas (a largura da coluna).',
  'TItemGrid.Spacing': 'O espaço entre as células, na mesma linha e entre as linhas, em píxeis.',
  'TItemGrid.RunSpacing': 'O espaço entre as linhas, em píxeis (o mainAxisSpacing do GridView), à parte do Spacing, '
      'que fica entre as células da mesma linha. -1 (a omissão) = o Spacing.',
  'TItemGrid.ItemAspectRatio': 'A largura sobre a altura de cada célula (o childAspectRatio do GridView): 2 = '
      'duas vezes mais larga do que alta. 0 (a omissão) = quadradas. O ItemHeight, se escrito, manda. No '
      'designer, uma célula nunca tem menos de 48 de altura (para o modelo se poder editar).',
  'TItemGrid.MaxItemWidth': 'A largura máxima de cada célula (o maxCrossAxisExtent do GridView.extent): a grelha '
      'tem as colunas precisas para nenhuma passar dela. 0 (a omissão) = as Columns ou o MinItemWidth; ganha '
      'a esses. Como o ItemAspectRatio e o RunSpacing, vale com a grelha solta ou numa secção ssList de um '
      'TScrollBox; numa secção ssGrid, as células são as da secção (com as medidas dela).',
  'TItemGrid.DesignCount': 'Só no designer: quantas cópias esbatidas do modelo enchem as células a seguir a ele. '
      'Ligada a um TDataSource de um TMemTable, cada cópia mostra um registo do JsonData (no máximo '
      'DesignCount); sem registos, os {campo} ficam à vista. 0 = só o modelo. Na app não conta.',
  'TScrollHeader.Kind': 'O tamanho do cabeçalho, como o SliverAppBar do Flutter: shSmall (56, o do AppBar, com '
      'o título na barra), shMedium (abre com 112 e recolhe para 64, o SliverAppBar.medium) ou shLarge (abre '
      'com 152 e recolhe para 64, o SliverAppBar.large); no médio e no grande o título grande fica em baixo.',
  'TScrollHeader.FlexibleTitle':
      'Coloca o Caption na parte inferior do cabeçalho, alinhado ao início (FlexibleSpaceBar). O título '
      'diminui ao recolher. Com shSmall, defina ExpandedHeight acima de 56 para haver espaço para '
      'recolher. Desligado por omissão, mantém o título do Kind escolhido.',
  'TScrollHeader.FlexibleColor': 'Cor do fundo do FlexibleSpaceBar. Desvanece ao recolher e deixa ver a Color da barra.',
  'TScrollHeader.FlexibleColor2': 'Com FlexibleColor, forma um gradiente vertical até esta cor. Sozinha, dá um fundo liso.',
  'TScrollHeader.BackgroundPicture': 'Imagem de fundo que cobre o espaço flexível. Escolha um recurso do projeto ou um endereço http(s). O designer não descarrega imagens da internet.',
  'TScrollHeader.CollapseMode': 'Ao recolher, o fundo sobe um quarto da distância em cmParallax, a distância toda em cmPin e fica imóvel em cmNone. Pinned controla a barra.',
  'TScrollHeader.Pinned': 'Ao rolar, o cabeçalho fica no topo (recolhido, no médio e no grande). Desligado '
      '(a omissão), sai com o conteúdo.',
  'TScrollHeader.Floating': 'O cabeçalho volta a aparecer logo que se rola para cima, sem ir ao início.',
  'TScrollHeader.Snap': 'Com Floating: o cabeçalho aparece e desaparece de uma vez, sem ficar a meio (liga '
      'também o Floating).',
  'TScrollHeader.ExpandedHeight': 'A altura do cabeçalho aberto, em píxeis. 0 (a omissão) = a do Kind: 56, '
      '112 ou 152.',
  'TScrollHeader.BackButton': 'A seta de voltar à esquerda do título, como o Voltar do sistema (pergunta antes se '
      'o formulário tem OnCloseQuery). Só aparece quando há um ecrã por baixo a que voltar. Desligado (a omissão): '
      'sem seta.',
  'TScrollSection.Kind': 'Como a secção põe os filhos: ssBox (a omissão) num bloco, em coluna, como um '
      'TFlowPanel (o SliverToBoxAdapter); ssList numa lista preguiçosa, só com os que se veem (a SliverList), '
      'e um TItemList lá dentro dá os itens dele à mesma rolagem; ssGrid numa grelha preguiçosa (a '
      'SliverGrid: Columns ou MinItemWidth, ItemHeight), onde cada filho é uma célula e um TItemList dá uma '
      'célula por item; ssFill no espaço que sobra da vista (o SliverFillRemaining), com um filho alClient a '
      'esticar nele.',
  'TScrollSection.Columns': 'Com ssGrid: quantas colunas, quando o MinItemWidth é 0.',
  'TScrollSection.MinItemWidth': 'Com ssGrid: a largura mínima de cada célula; cabem tantas colunas quantas '
      'couberem na largura, como no TGridPanel. 0 (a omissão) = as Columns.',
  'TScrollSection.ItemHeight': 'Com ssGrid: a altura de cada célula, em píxeis (o mainAxisExtent). 0 (a '
      'omissão) = células quadradas, como a grelha do Flutter.',
  'TDBGrid.Columns': 'As colunas, uma por linha: campo=Título (por ex. nome=Nome), ou campo=Título=largura '
      '(cidade=Cidade=120). Vazio = uma coluna por campo dos dados, com o nome do campo no cabeçalho. A cor '
      'ou o ícone de cada célula dão-se em código, no cellStyle (por ex. no OnCreate).',
  'TDBGrid.DefaultColWidth': 'A largura das colunas que não dizem a sua no Columns, em píxeis.',
  'TDBGrid.RowHeight': 'A altura de cada linha e do cabeçalho, em píxeis.',
  'TDBGrid.ShowHeader': 'Mostra a linha dos títulos das colunas.',
  'BaseUrl': 'O endereço base da API (por ex. https://api.exemplo.pt/v1); os pedidos juntam-lhe o Resource.',
  'Headers': 'Cabeçalhos HTTP, um por linha, "Nome: valor" (por ex. Accept: application/json). Não ponhas '
      'aqui chaves secretas: ficam dentro da aplicação.',
  'Timeout': 'Segundos de espera pela resposta antes de desistir.',
  'Client': 'O TRESTClient com o endereço base e os cabeçalhos comuns.',
  'Method': 'O método HTTP: rmGET (ler), rmPOST (criar), rmPUT/rmPATCH (alterar), rmDELETE (apagar).',
  'Resource': 'O caminho a juntar ao BaseUrl; {nome} é trocado pelo parâmetro com esse nome (por ex. livros/{id}).',
  'Params': 'Parâmetros, um por linha, "nome=valor": os que aparecem no Resource como {nome} entram no '
      'caminho, os outros vão na query (?nome=valor).',
  'Body': 'O corpo do pedido (normalmente JSON), para POST, PUT e PATCH.',
  'RootElement': 'Onde estão os registos na resposta, com pontos (por ex. data.items). Vazio = a própria resposta.',
  'RaiseOnError': 'Uma resposta de erro (4xx/5xx) lança uma exceção. Desligado, vês statusCode e segues.',
  'TSupabaseConnection.Url': 'O endereço do projeto Supabase (https://xxxx.supabase.co).',
  'AnonKey': 'A chave pública (anon) do projeto: é segura numa aplicação só com as regras RLS ligadas nas '
      'tabelas. Nunca a chave service_role.',
  'Connection': 'A TSupabaseConnection com o endereço e a chave do projeto.',
  'TableName': 'O nome da tabela (ou vista) no Supabase.',
  'Select': 'As colunas a ler: * para todas, ou por ex. id,titulo,autor(nome).',
  'TSupabaseTable.Filter': 'Filtros do PostgREST separados por &, por ex. estado=eq.publicado&ano=gte.2020.',
  'OrderBy': 'A ordem, por ex. criado_em.desc ou nome.asc,id.asc.',
  'Bucket': 'O bucket do Storage onde ficam os ficheiros (letras, dígitos, _ - e .).',
  'AllowedMimeTypes':
      'Os tipos de ficheiro aceites, um por linha: image/png, ou image/* para todas as imagens. Vazio = qualquer tipo.',
  'MaxBytes': 'O tamanho máximo de um ficheiro em bytes (10485760 = 10 MB; 0 = o que o servidor aceitar). Vê-se antes de o ler.',
  'Limit': 'Quantos registos ler no máximo (0 = sem limite).',
  'Offset':
      'Quantos registos saltar antes de ler (0 = desde o princípio). Com o Limit é o princípio da página: em código, '
      'nextPage, prevPage e firstPage andam por páginas.',
  'PrimaryKey': 'A coluna que identifica cada registo, para gravar e apagar (normalmente id).',
  // ---- Lista com rótulo, botões segmentados, abas, carrossel, gráfico e mapa
  'TComboBox.Label': 'Rótulo por cima do campo. Com ele, a lista usa o DropdownMenu. Sem Height, o campo reserva 56 px com Medidas fiéis ao Flutter e 25 px sem a opção.',
  'Searchable': 'Escrever no campo filtra a lista: bom para listas compridas.',
  'Icons': 'Um ícone Material por opção, pela ordem dos Items (por ex. light_mode). Linha vazia = sem ícone.',
  'MultiSelect': 'Deixa escolher várias opções (como filtros); em código, selectedIndexes e selectedItems.',
  'TTabSheet.Icon': 'Ícone da aba. TabIconPosition define a posição em relação ao texto.',
  'TCarousel.Items': 'Um slide por linha: o endereço da imagem e, depois de |, a legenda '
      '(https://exemplo.pt/foto.jpg | Retiro 2026).',
  'TCarousel.ImageField': 'Com DataSource: o campo com o endereço da imagem de cada slide.',
  'TCarousel.TitleField': 'Com DataSource: o campo com a legenda de cada slide.',
  'ItemExtent': 'Largura de cada slide em pixels. 0 = a largura toda; menos que a largura deixa ver o seguinte.',
  'TCarousel.AutoPlay': 'Segundos até avançar sozinho para o slide seguinte (0 = só com o dedo).',
  'ShowIndicator': 'Mostra os pontos por baixo, com o slide à vista realçado.',
  'CornerRadius': 'Raio dos cantos de cada slide, em pixels.',
  'TCarousel.Fit': 'Como a imagem enche o slide: ifCover corta para encher, ifContain mostra-a toda.',
  'TChart.Kind': 'O tipo de gráfico: barras (ckBar, ckHorizontalBar), linha (ckLine), área (ckArea) ou circular (ckPie, ckDonut).',
  'Values': 'Um valor por linha, rótulo=valor (por ex. Janeiro=12). Com DataSource usa-se o LabelField e o ValueField.',
  'TChart.Title': 'Título por cima do gráfico (vazio = sem título).',
  'LabelField': 'Com DataSource: o campo com o rótulo de cada valor.',
  'ValueField': 'Com DataSource: o campo com o número de cada barra, ponto ou fatia.',
  'ShowValues': 'Escreve o valor junto de cada barra ou ponto (na circular, a percentagem).',
  'TChart.MinValueLabelPercent': 'Com ShowValues ativo, define a percentagem mínima para escrever o rótulo numa fatia de tarte ou donut. Com 8, uma fatia de 7% fica sem rótulo e uma de 8% mostra 8%. Aceita valores de 0 a 100. Por omissão, mantém o critério original de mais de 0,3 radianos (cerca de 4,8%).',
  'ShowLegend': 'Na circular, mostra ao lado a cor e o rótulo de cada fatia.',
  'SeriesColor': 'Cor das barras e da linha (clDefault = a cor principal do tema). A circular usa tons à volta dela.',
  'TChart.PointColors':
      'Uma cor por barra ou fatia, uma por linha: a cor (pela ordem dos pontos) ou rótulo=cor, por exemplo '
      'Contrato A=clRed ou #2e7d32. Só com uma série.',
  'TChart.EmptyAsGap': 'Trata um campo vazio de Values como uma lacuna. As linhas e áreas interrompem-se nesse ponto. Uma barra em falta fica sem segmento nem dica e soma zero ao empilhamento. Um 0 escrito continua a poder ser selecionado.',
  'TChart.Stacked': 'Empilha as séries ckBar pela ordem indicada, a partir de zero e por sinal. As linhas (ckLine) e as áreas (ckArea) conservam os seus valores. ShowTooltips mostra a soma com sinal e o valor de cada série de barras.',
  'TChart.ShowTooltips': 'Ao tocar numa barra, num ponto ou numa fatia, mostra o rótulo e o valor.',
  'TChart.TooltipFormat': r'O formato vazio conserva a dica de ShowTooltips. Use {serie} para o nome da série, {x} para o rótulo, {valor} para o valor formatado da dica e \n para mudar de linha. Numa barra empilhada, {total} mostra a soma com sinal no mesmo formato. Nos outros pontos fica vazio. O inspetor assinala os marcadores desconhecidos, que aparecem como texto.',
  'TChart.TooltipValueFormat': r'Moeda dos valores e totais da dica. Escreva locale|símbolo, por exemplo pt_PT|€, pt_BR|R$ ou en|$. Aceita pt_PT, pt_BR e en. Use um sinal monetário, uma ou duas letras maiúsculas antes de $ ou três letras maiúsculas como EUR. Se o formato estiver vazio ou for inválido, a dica usa YAxisFormat.',
  'TChart.Series':
      'Uma série por linha: Título;field=campo;kind=ckLine;dash;color=clGray. kind: ckBar, ckLine ou ckArea (vazio = o Kind do gráfico); '
      'dash = a tracejado; field = o campo do DataSource (com Values, cada linha leva rótulo=v1;v2 e a 1.ª série lê o v1, a 2.ª o v2). '
      'Vazio = uma série só. Exemplo: Planeado;field=planeado;kind=ckLine;dash;color=clGray',
  'XAxisKind': 'Como se leem os rótulos do eixo X: akCategory (pela ordem), akNumber ou akDate (o espaço fica proporcional ao valor).',
  'XAxisFormat': 'O formato dos rótulos do X: dd/MM ou MMM yyyy nas datas; 0 ou 0.0 nos números. Vazio = automático.',
  'YAxisMin': 'O mínimo do eixo Y (um número). Vazio = automático.',
  'YAxisMax': 'O máximo do eixo Y (um número). Vazio = automático.',
  'YAxisFormat': 'O formato dos valores no Y e por cima dos pontos: 0, 0.0, 0k (milhares), 0.0M (milhões), R\$ 0. Vazio = automático.',
  'TChart.YAxisWidth': 'Largura do eixo Y em píxeis lógicos nos gráficos de barras verticais, linhas e áreas. Com 0, o gráfico mede os rótulos. Use o mesmo valor, por exemplo 44, para alinhar as grelhas de dois painéis com rótulos diferentes. Um rótulo demasiado comprido fica abreviado.',
  'ReferenceLines':
      'Uma linha de referência por linha: h=valor;Rótulo;color=clRed;dash (horizontal, no valor do Y) ou v=valor;Rótulo (vertical, no X). '
      'No eixo de datas o v= aceita 2026-12-09 ou now (hoje); nas categorias, o rótulo da categoria. Exemplo: h=1250000;Contrato;dash',
  'LegendPosition': 'Onde fica a legenda: lpAuto (à direita na circular, em baixo com várias séries), lpTop, lpBottom ou lpRight.',
  'Latitude': 'Latitude do centro do mapa ao abrir (por ex. 38.7223 em Lisboa).',
  'Longitude': 'Longitude do centro do mapa ao abrir (por ex. -9.1393 em Lisboa).',
  'Zoom': 'Aproximação: 3 mostra um país, 13 uma cidade, 18 uma rua.',
  'Markers': 'Um marcador por linha: latitude, longitude, título (por ex. 38.7223, -9.1393, Igreja).',
  'LatitudeField': 'Com DataSource: o campo com a latitude de cada marcador.',
  'LongitudeField': 'Com DataSource: o campo com a longitude de cada marcador.',
  'TMapView.TitleField': 'Com DataSource: o campo com o título de cada marcador.',
  'TileUrl': 'O endereço das imagens do mapa, com {z}, {x} e {y}. O OpenStreetMap só aceita uso leve: para '
      'uma aplicação com muitos utilizadores, usa um fornecedor de mapas com chave.',
  'Attribution': 'A atribuição que o fornecedor das imagens exige (no OpenStreetMap, © OpenStreetMap).',
  'UserAgentPackageName': 'O id da aplicação (por ex. pt.exemplo.app), enviado ao servidor das imagens, como o '
      'OpenStreetMap pede.',
  'Interactive': 'Deixa arrastar e aproximar com os dedos. Desligado, o mapa fica fixo.',
  'TDBCheckBox.AutoSize': 'Num contentor que flui, o texto muda de linha e a caixa cresce com ele. Desligado, usa o Height e o texto fica numa linha com …',
  'TDBMemo.AutoSize': 'Num contentor que flui, a caixa cresce com o texto, de MinLines até MaxLines linhas '
      '(depois desliza). Desligado, usa o Height.',
  'TDBMemo.Outlined': _m3Outlined,
  'TDBMemo.Filled': _m3Filled,
  'TDBMemo.BorderRadius': _m3Radius,
  'TDBMemo.ContentPadding': _m3Padding,
  'TDBMemo.ShowCounter': 'Com MaxLength, mostra o contador por baixo do campo, à direita ("0/200"), como no TEdit.',
  'TDBMemo.ContentPaddingLeft': _m3PaddingSide,
  'TDBMemo.ContentPaddingTop': _m3PaddingSide,
  'TDBMemo.ContentPaddingRight': _m3PaddingSide,
  'TDBMemo.ContentPaddingBottom': _m3PaddingSide,
  'TDBMemo.FlutterMetrics': 'As medidas do TextField do Flutter (Material 3), como no TEdit: sem o campo denso. Com '
      'Outlined, Filled, BorderRadius e ContentPadding, a moldura, o fundo, os cantos e a margem do original.',
  'TDBMemo.MaxLength': 'Número máximo de caracteres (0 = sem limite).',
  'TDBMemo.LabelText': 'O rótulo do campo: fica dentro dele enquanto está vazio e sobe para a borda quando se '
      'escreve (o labelText do Flutter). Vazio = nenhum.',
  'TDBComboBox.Label': 'Rótulo por cima do campo (estilo Material 3). Com ele, a lista usa o DropdownMenu.',
  'TDBLookupComboBox.Label': 'Rótulo por cima do campo (estilo Material 3). Com ele, a lista usa o DropdownMenu.',
};

const _events = <String, String>{
  'TMaskEdit.OnChange': 'O utilizador alterou o texto.',
  'TMaskEdit.OnSuffixClick': 'O utilizador tocou no ícone do fim do campo.',
  'TMaskEdit.OnSubmit': 'O utilizador confirmou o texto com Enter.',
  'TListView.OnSwipeLeft': 'Ao deslizar a linha para a esquerda, itemIndex e selectedItem identificam o item. Para o remover, atualize items ou Lines no evento. Sem alteração, a linha volta ao sítio.',
  'TListView.OnSwipeRight': 'Ao deslizar a linha para a direita, consulte itemIndex e selectedItem. Cada sentido tem uma ação independente. Só os sentidos com evento aceitam o gesto.',
  'TEdit.OnSuffixClick': 'Acontece quando se toca no ícone do fim do campo (o SuffixIcon), por ex. para o limpar.',
  'TPaintBox.OnPaint': 'Desenhe aqui. A tela só está disponível durante este evento.',
  'TListTile.OnTrailingClick': 'Com ele, o TrailingIcon passa a botão: o toque no botão corre este evento (por ex. '
      'marcar como favorito) e não o OnClick da linha.',
  'TListTile.OnChange': 'Acontece depois de um toque mudar o Checked (nas linhas com caixa, interruptor ou rádio).',
  'OnClick': 'Acontece quando se clica no componente.',
  'TCheckGroup.OnClick': 'O utilizador marcou ou desmarcou uma opção. itemIndex já indica a posição alterada.',
  'TCheckBox.OnClick': 'Acontece quando se marca ou desmarca a caixa (checked já tem o valor novo).',
  'TRating.OnChange': 'Ocorre quando o utilizador muda a classificação.',
  'TSwitch.OnClick': 'Acontece quando se liga ou desliga o interruptor.',
  'TCalendar.OnChange': 'O utilizador escolheu um dia diferente.',
  'TRadioGroup.OnClick': 'Acontece quando se escolhe uma opção (itemIndex já tem a nova).',
  'TStatusBar.OnPanelClick': 'O utilizador tocou num painel. Consulte itemIndex.',
  'TListBox.OnClick': 'Acontece quando se escolhe um item (itemIndex já tem o novo).',
  'TActionList.OnExecute': 'Ocorre quando o atalho ou execute chama a ação.',
  'TMenuItem.OnClick': 'Acontece quando se escolhe o item no menu ou se carrega no atalho.',
  'OnPopup': 'Acontece antes de o menu de contexto abrir: liga, desliga ou esconde aqui os itens conforme o '
      'componente em que se clicou (popupComponent).',
  'OnChange': 'Acontece quando o valor muda (o utilizador escreve, escolhe ou arrasta).',
  'TStepper.OnChange': 'O utilizador mudou de passo.',
  'TStepper.OnFinish': 'O utilizador confirmou o último passo.',
  'TPageControl.OnChange': 'Acontece quando se muda de página.',
  'THeaderControl.OnSectionClick': 'O utilizador escolheu a secção itemIndex.',
  'THeaderControl.OnSectionResize': 'A largura da secção itemIndex mudou.',
  'TStringGrid.OnChange': 'Acontece quando se escreve numa célula.',
  'TDBGrid.OnCellClick': 'Acontece ao tocar numa célula, depois de o registo dela passar a ser o atual: '
      'selectedField diz o campo tocado.',
  'OnSelectCell': 'Acontece quando se seleciona uma célula (col e row dizem qual).',
  'OnTimer': 'Acontece a cada Interval milissegundos, enquanto Enabled estiver ligado.',
  'OnCreate': 'Acontece uma vez, quando o formulário é criado: bom sítio para valores iniciais.',
  'OnShow': 'Acontece sempre que o formulário aparece.',
  'OnClose': 'Acontece quando o formulário fecha.',
  'OnSubmit': 'Acontece ao carregar em Enter ou no botão "ir" do teclado do telemóvel (por ex. pesquisar ou entrar sem tocar no botão).',
  'OnError': 'Acontece quando a imagem da internet não carrega (por ex. para a esconder ou mostrar outra).',
  'OnCloseQuery': 'Acontece antes de o formulário fechar (Close ou o botão Voltar do telemóvel). Põe '
      'canClose = false para o impedir (por ex. depois de perguntar "Sair sem guardar?" com confirmDlg). '
      'Pode ser async.',
  'TExpander.OnChange': 'Acontece quando o utilizador abre ou fecha o painel (Expanded já tem o valor novo).',
  'OnLocaleChange': 'Acontece quando a língua da aplicação muda com o formulário aberto: refaz aqui os '
      'textos montados em código (os que têm CaptionKey já mudam sozinhos).',
  'TSplitter.OnMoved': 'O arrasto alterou o tamanho do vizinho.',
  'TPanel.OnClick': 'Acontece quando se toca no painel. Na aplicação o painel reage como um cartão.',
  'OnItemClick': 'Acontece quando se toca num item: itemIndex e selectedItem (com o teu data) dizem qual.',
  'TNavigationBar.OnChange': 'Acontece quando se escolhe um destino (itemIndex já tem o novo): troca aqui o formulário do TFormHost.',
  'TNavItem.OnClick': 'Acontece quando se escolhe este destino na barra.',
  'TChip.OnClick': 'Acontece quando se toca na pílula (num filtro, Checked já tem o valor novo).',
  'TChip.OnDelete': 'Acontece quando se toca no «x» de apagar de um ckInput (sem ele, o «x» não aparece).',
  'OnStateChange': 'Acontece quando o estado muda (a tocar, pausa, acabou, erro): vê state, position e duration.',
  'OnLayout': 'Acontece quando as restrições da caixa mudam (o builder do LayoutBuilder): lê layoutMaxWidth e '
      'layoutMaxHeight e põe as medidas nos componentes (por ex. painel1.width = layoutBox1.layoutMaxWidth / 2). '
      'A primeira vez corre antes de os filhos se desenharem; as seguintes, quando a largura ou a altura mudam.',
  'OnReorder': 'Acontece depois de o utilizador mudar a ordem: os itens já estão na ordem nova; reorderFrom e '
      'reorderTo dizem o que mudou. Guarda aqui a ordem nos teus dados.',
  'TRadioButton.OnChange': 'Acontece quando o botão fica marcado ou desmarcado (também quando outro do grupo o desmarca).',
  'TSearchBox.OnSearch': 'Acontece depois do SearchDelay sem teclas, ao Enter, ao escolher uma sugestão e ao limpar: searchText tem o texto.',
  'TSearchBox.OnClear': 'Acontece quando o utilizador limpa a pesquisa com o ×.',
  'TDialog.OnShow': 'Acontece quando a caixa abre (showModal ou show).',
  'TDialog.OnClose': 'Acontece quando a caixa fecha: result tem o índice do botão (null se se fechou sem escolher).',
  'TDialog.OnButtonClick': 'Acontece quando se toca num botão, antes de fechar: buttonIndex tem o índice.',
  'TBottomSheet.OnShow': 'Acontece quando a folha abre.',
  'TBottomSheet.OnClose': 'Acontece quando a folha fecha: result tem o que se passou ao close (null se se dispensou).',
  'TTreeView.OnChange': 'Acontece quando muda o nó selecionado (selectedNode, selectedPath).',
  'TTreeView.OnExpanded': 'Acontece quando um nó se abre (node é o nó).',
  'TTreeView.OnCollapsed': 'Acontece quando um nó se fecha (node é o nó).',
  'TTreeView.OnNodeClick': 'Acontece quando se toca num nó ou se carrega em Enter nele (node é o nó).',
  'TTreeView.OnCheck': 'Acontece quando se marca ou desmarca um nó (node e node.checked).',
  'OnLinkClick':
      'Acontece quando o utilizador toca numa ligação (link=…): linkUrl tem o endereço. Abre-o sempre com TLinks.openUrl (que valida o esquema) e nunca com launchUrl direto nem com Process.',
  'OnTick': 'Acontece cerca de 4 vezes por segundo durante a gravação: mostra elapsed e level.',
  'TAudioRecorder.OnStateChange': 'Acontece quando a gravação começa, pausa, retoma ou pára (vê state).',
  'OnRefresh': 'Acontece quando se puxa a área para baixo, no topo ("puxar para atualizar"). '
      'Se o procedimento for async, o círculo de espera fica até ele acabar.',
  'OnAfterOpen': 'Acontece depois de abrir os dados (recordCount já diz quantos registos há).',
  'OnAfterScroll': 'Acontece quando o registo atual muda (first, next, um toque na lista…).',
  'OnAfterPost': 'Acontece depois de gravar um registo (novo ou alterado).',
  'OnAfterDelete': 'Acontece depois de apagar um registo.',
  'TMemTable.OnError': 'Acontece quando uma operação falha: lastError diz porquê.',
  'TSupabaseStorage.OnComplete': 'Acontece quando um envio acaba bem: objectPath diz onde o ficheiro ficou.',
  'TSupabaseStorage.OnError': 'Acontece quando um envio falha (caminho, tipo ou tamanho recusados, sem rede, regras do bucket…): lastError diz porquê.',
  'TEditableRows.OnValidateRow': 'Acontece antes de gravar uma linha: rowIndex e rowValues dizem qual e o que mudou; para a recusar escreve a razão em rowError e a linha fica por gravar.',
  'TEditableRows.OnCommit': 'Acontece depois de uma linha gravada.',
  'TSecretEdit.OnReplace': 'Acontece ao substituir (botão ou Enter) com um valor escrito: lê-o em secret, só aqui dentro. O valor não se guarda nem se mostra. Só vale dentro do evento (depois de um await vem vazio) e passa por Strings do Dart, que ficam em memória até ao GC: serve para chaves de integração, não para segredos de alta garantia.',
  'TSupabaseTable.OnError': 'Acontece quando um pedido ao Supabase falha (sem rede, regras RLS…): lastError diz porquê.',
  'TRESTRequest.OnError': 'Acontece quando o pedido falha ou a resposta é um erro: statusCode e content dizem porquê.',
  'OnAfterExecute': 'Acontece quando a resposta chega: vê statusCode, json e content.',
  'TCarousel.OnItemClick': 'Acontece quando se toca num slide: itemIndex e selectedItem dizem qual.',
  'TCarousel.OnChange': 'Acontece quando o slide à vista muda (com o dedo ou no AutoPlay).',
  'TSegmentedButton.OnChange': 'Acontece quando se escolhe outra opção (itemIndex, ou selectedIndexes com MultiSelect).',
  'TChart.OnClick': 'Acontece quando se toca no gráfico.',
  'TChart.OnPointClick':
      'Acontece quando se toca numa barra, num ponto ou numa fatia: pointSeries e pointIndex dizem qual.',
  'OnMarkerClick': 'Acontece quando se toca num marcador: markerIndex e selectedMarker dizem qual.',
  'OnMapClick': 'Acontece quando se toca no mapa fora dos marcadores: tapLatitude e tapLongitude dizem onde.',
  'TDBCheckBox.OnClick': 'Acontece quando se marca ou desmarca a caixa (checked já tem o valor novo).',
};

/// A ajuda da propriedade na língua [lang] ('pt' ou 'en'; o inglês está em prop_help_en.dart).
String? propHelp(String type, String key, {String lang = 'pt'}) {
  final t = lang == 'en' ? propHelpEn : _props;
  return t['$type.$key'] ?? t[key];
}

String? eventHelp(String type, String event, {String lang = 'pt'}) {
  final t = lang == 'en' ? eventHelpEn : _events;
  return t['$type.$event'] ?? t[event];
}

/// As chaves das ajudas (para o teste que exige as mesmas entradas em inglês).
Iterable<String> get propHelpKeys => _props.keys;
Iterable<String> get eventHelpKeys => _events.keys;

/// O tipo da propriedade em palavras ("texto", "True/False"...).
String propTypeLabel(PropDesc d, {String lang = 'pt'}) => lang == 'en'
    ? (propTypeLabelsEn[d.type] ?? d.enumType!)
    : switch (d.type) {
      PType.string => 'texto',
      PType.picture => 'imagem',
      PType.integer => 'número inteiro',
      PType.number => 'número',
      PType.boolean => 'True/False',
      PType.color => 'cor',
      PType.enumeration => d.enumType!,
      PType.anchors => 'conjunto',
      PType.strings => 'TStrings',
      PType.icon => 'ícone',
      PType.component => d.enumType!,
      PType.icons => 'ícones',
    };

/// O valor predefinido como aparece no inspetor.
String propDefaultLabel(PropDesc d, {String lang = 'pt'}) {
  final pt = _propDefaultLabelPt(d);
  return lang == 'en' ? (propDefaultWordsEn[pt] ?? pt) : pt;
}

String _propDefaultLabelPt(PropDesc d) {
  final v = d.def;
  return switch (d.type) {
    PType.boolean => v == true ? 'True' : 'False',
    PType.anchors => '[${(v as List? ?? const []).join(',')}]',
    PType.strings || PType.icons => '(vazio)',
    PType.number when v == null => '(vazio)',
    PType.string || PType.picture => (v as String? ?? '').isEmpty ? "''" : "'$v'",
    PType.icon => (v as String? ?? '').isEmpty ? '(nenhum)' : v as String,
    _ => v is String ? v : jsonEncode(v),
  };
}
