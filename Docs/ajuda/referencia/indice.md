# Referência dos componentes

Palavras-chave: paleta, componentes, lista de componentes, propriedades, eventos, referência, API.

Cada página diz para que serve o componente, as propriedades do inspetor (com o nome em código), os eventos e os métodos que se usam no código. No IDE, selecionar um componente e carregar em **F1** abre a página dele.

## Página Standard

Na paleta, a página Standard tem os componentes básicos: textos, botões, caixas de texto, listas e painéis.

- [TMainMenu](TMainMenu.md): Menu principal (duplo clique: editor de menus)
- [TPopupMenu](TPopupMenu.md): Menu de contexto: clique direito ou toque longo (duplo clique: editor de menus)
- [TLabel](TLabel.md): Texto fixo
- [TButton](TButton.md): Botão
- [TIcon](TIcon.md): Ícone Material (pelo nome)
- [TIconButton](TIconButton.md): Botão só com ícone (Hint = dica e nome para leitores de ecrã)
- [TEdit](TEdit.md): Caixa de texto de uma linha
- [TMemo](TMemo.md): Texto de várias linhas
- [TDateEdit](TDateEdit.md): Data (abre o calendário)
- [TTimeEdit](TTimeEdit.md): Hora (abre o relógio)
- [TCheckBox](TCheckBox.md): Caixa de verificação
- [TListTile](TListTile.md): Linha de lista do Material 3 (título, subtítulo, ícones; com caixa, interruptor ou rádio)
- [TComboBox](TComboBox.md): Lista pendente
- [TListBox](TListBox.md): Lista de itens
- [TPanel](TPanel.md): Painel (contentor)
- [TRadioGroup](TRadioGroup.md): Grupo de opções (só uma escolhida)
- [TGroupBox](TGroupBox.md): Moldura com título (contentor)
- [TRichLabel](TRichLabel.md): Texto com trechos em negrito, cor, sublinhado e ligações (unidade opcional, sem pacotes)
- [TRadioButton](TRadioButton.md): Botão de opção: os do mesmo grupo são exclusivos (unidade opcional, sem pacotes)
- [TCheckGroup](TCheckGroup.md): Grupo de caixas de seleção
- [TMaskEdit](TMaskEdit.md): Campo de texto com máscara de entrada

## Página Additional

Na paleta, a página Additional tem os componentes adicionais: imagens, listas ligadas a dados, grelhas, separadores, datas.

- [TSwitch](TSwitch.md): Interruptor
- [TProgressBar](TProgressBar.md): Barra de progresso
- [TActivityIndicator](TActivityIndicator.md): Círculo de «a trabalhar…» ou de percentagem (unidade opcional, sem pacotes)
- [TDivider](TDivider.md): Linha a separar, horizontal ou vertical, com rótulo opcional (unidade opcional, sem pacotes)
- [TNumberBox](TNumberBox.md): Caixa de número com limites e botões − e + (unidade opcional, sem pacotes)
- [TSearchBox](TSearchBox.md): Caixa de pesquisa com atraso, sugestões e filtro de dados (unidade opcional, sem pacotes)
- [TRichEdit](TRichEdit.md): Editor de Markdown com barra de marcas e pré-visualização (unidade opcional, sem pacotes)
- [TSecretEdit](TSecretEdit.md): Campo só de escrita para um segredo: mostra se está configurado, nunca o valor (unidade opcional, sem pacotes)
- [TBlocksEditor](TBlocksEditor.md): Editor de blocos de conteúdo (parágrafo, título, citação, lista, imagem) com ID estável (unidade opcional, sem pacotes)
- [TTrackBar](TTrackBar.md): Cursor deslizante
- [TImage](TImage.md): Imagem
- [TPageControl](TPageControl.md): Separadores com páginas (botão direito: nova página)
- [TStringGrid](TStringGrid.md): Grelha de texto (Rows: uma linha por fila, células separadas por ;)
- [TChip](TChip.md): Pílula: etiqueta, ação ou filtro (a largura é a do texto)
- [TSegmentedButton](TSegmentedButton.md): Botões segmentados: uma opção de poucas (por ex. o tema)
- [TCarousel](TCarousel.md): Carrossel de imagens (banners, fotografias), com ou sem dados
- [TChart](TChart.md): Gráfico de barras agrupadas ou empilhadas, linhas, área ou circular, com lacunas opcionais em Values e dicas personalizáveis (sem pacotes)
- [TMapView](TMapView.md): Mapa com marcadores (unidade opcional: flutter_map, OpenStreetMap)
- [TAudioPlayer](TAudioPlayer.md): Leitor de áudio (unidade opcional: acrescenta o just_audio ao projeto)
- [TListView](TListView.md): Lista ligada a dados (itens TListItem em código, ou Lines no inspetor)
- [TBlocksView](TBlocksView.md): Conteúdo rico em blocos (parágrafo, título, citação, lista, imagem)
- [TWidgetHost](TWidgetHost.md): Mostra um widget Flutter (escrito em WidgetCode ou posto em código no builder)
- [TTreeView](TTreeView.md): Árvore de nós em texto com recuo ou em código (unidade opcional, sem pacotes)
- [TPaintBox](TPaintBox.md): Área de desenho livre com OnPaint
- [TRating](TRating.md): Classificação por estrelas
- [TCalendar](TCalendar.md): Calendário mensal no formulário

## Página Layout

Na paleta, a página Layout tem os contentores que dispõem os filhos por ordem (ecrãs que se adaptam) e navegação.

- [TNavigationRail](TNavigationRail.md): Faixa lateral de navegação com ícones, rótulos e indicador de seleção
- [TNavigationBar](TNavigationBar.md): Barra de navegação (em baixo no telemóvel, em cima nos ecrãs largos)
- [TFormHost](TFormHost.md): Mostra outro formulário dentro deste (escolhido em código)
- [TFlowPanel](TFlowPanel.md): Painel que dispõe os filhos em coluna, em linha ou no rodapé de um formulário Material
- [TGridPanel](TGridPanel.md): Grelha que muda o número de colunas com a largura do ecrã
- [TScrollBox](TScrollBox.md): Área que desliza na vertical, com os filhos em coluna
- [TScrollHeader](TScrollHeader.md): Cabeçalho que recolhe, dentro de um TScrollBox (o SliverAppBar); os filhos são as ações
- [TScrollSection](TScrollSection.md): Secção de um TScrollBox: um bloco ou uma lista preguiçosa (os slivers)
- [TLayoutBox](TLayoutBox.md): O LayoutBuilder: os filhos escolhem-se pela largura da caixa (VisibleFromWidth/UntilWidth)
- [TLayerPanel](TLayerPanel.md): Painel de camadas (o Stack): os filhos uns por cima dos outros, o primeiro por baixo
- [TDrawer](TDrawer.md): Gaveta lateral: abre pelo botão de menu da barra (como o Drawer do Flutter)
- [TDialog](TDialog.md): Caixa de diálogo: os filhos são o conteúdo; abre com showModal (unidade opcional, sem pacotes)
- [TBottomSheet](TBottomSheet.md): Folha que sobe do fundo: os filhos são o conteúdo; abre com showModal (unidade opcional, sem pacotes)
- [TListSection](TListSection.md): Secção de lista do iOS com cabeçalho, linhas e rodapé
- [TExpander](TExpander.md): Painel recolhível: tocar no cabeçalho abre ou fecha o conteúdo
- [TStepper](TStepper.md): Assistente por passos
- [THeaderControl](THeaderControl.md): Cabeçalho com secções redimensionáveis
- [TSplitter](TSplitter.md): Divisor ajustável entre painéis
- [TToolBar](TToolBar.md): Barra de ferramentas com deslocamento
- [TStatusBar](TStatusBar.md): Barra de estado com texto ou painéis
- [TPageScroller](TPageScroller.md): Faixa de controlos com setas de deslocamento
- [TAnimatedPanel](TAnimatedPanel.md): Painel com transições de tamanho, cor, opacidade e conteúdo

## Página Data

Na paleta, a página Data tem os dados ligados aos controlos, como no Delphi: tabelas em memória, APIs REST e Supabase.

- [TMemTable](TMemTable.md): Tabela em memória (registos em JSON ou postos em código), guardada num ficheiro com o FileName
- [TDataSource](TDataSource.md): Liga um conjunto de dados aos controlos
- [TDBText](TDBText.md): Texto ligado a um campo
- [TDBEdit](TDBEdit.md): Caixa de texto ligada a um campo
- [TDBImage](TDBImage.md): Imagem de um campo binário do registo atual
- [TDBRadioGroup](TDBRadioGroup.md): Grupo de opções ligado a um campo do registo atual
- [TDBDateEdit](TDBDateEdit.md): Calendário ligado a um campo de data do registo atual
- [TDBCheckBox](TDBCheckBox.md): Caixa de verificação ligada a um campo (unidade opcional, sem pacotes)
- [TEditableRows](TEditableRows.md): Linhas editáveis ligadas a um conjunto de dados, com validação por linha (unidade opcional, sem pacotes)
- [TDBMemo](TDBMemo.md): Memo ligado a um campo de texto (unidade opcional, sem pacotes)
- [TDBComboBox](TDBComboBox.md): Lista pendente ligada a um campo de texto (unidade opcional, sem pacotes)
- [TDBLookupComboBox](TDBLookupComboBox.md): Lista pendente que mostra outra tabela e guarda a chave (unidade opcional, sem pacotes)
- [TDBListView](TDBListView.md): Lista ligada a dados: um item por registo
- [TDBGrid](TDBGrid.md): Grelha ligada a dados: uma linha por registo, com cor ou ícone por célula
- [TItemList](TItemList.md): Lista com modelo de item: os filhos são um item, repetido por registo (ou em código)
- [TItemGrid](TItemGrid.md): Grelha com modelo de item: os filhos são uma célula, repetida por registo (ou em código)
- [TDBNavigator](TDBNavigator.md): Botões para navegar e editar os dados
- [TRESTClient](TRESTClient.md): Servidor de uma API REST (unidade opcional: http)
- [TRESTRequest](TRESTRequest.md): Pedido a uma API REST; a resposta pode encher um conjunto de dados
- [TSupabaseConnection](TSupabaseConnection.md): Ligação a um projeto Supabase (endereço e chave pública)
- [TSupabaseStorage](TSupabaseStorage.md): Envio de ficheiros ao armazenamento do Supabase (caminho, tipo e tamanho conferidos)
- [TSupabaseTable](TSupabaseTable.md): Tabela do Supabase como conjunto de dados (ler, gravar, apagar)

## Página System

Na paleta, a página System tem os componentes não visuais: temporizador, som, ficheiros, gravação.

- [TTimer](TTimer.md): Temporizador (não visual)
- [TTextos](TTextos.md): Os textos do código numa língua (texto=tradução), para TTextos.tr() e TTextos.trf()
- [TOpenDialog](TOpenDialog.md): Caixa Abrir ficheiro (unidade opcional: file_picker)
- [TSaveDialog](TSaveDialog.md): Caixa Guardar ficheiro: grava os bytes que a app lhe dá (unidade opcional: file_picker)
- [TSelectDirectoryDialog](TSelectDirectoryDialog.md): Caixa Escolher pasta (unidade opcional: file_picker; na web não existe)
- [TLinks](TLinks.md): Abrir links e partilhar (unidade opcional: url_launcher e share_plus)
- [TColorDialog](TColorDialog.md): Caixa de escolha de cor (não visual)
- [TWindowTitle](TWindowTitle.md): O título da janela segue o Caption do formulário (unidade opcional: ffi)
- [TAudioRecorder](TAudioRecorder.md): Gravador de áudio do microfone (unidade opcional: record)
- [TActionList](TActionList.md): Lista de ações e atalhos do formulário

## Componentes que vivem dentro de outros

Não estão na paleta: criam-se a partir do componente que os contém (botão direito).

- [TMenuItem](TMenuItem.md): 
- [TNavItem](TNavItem.md): 
- [TTabSheet](TTabSheet.md): 

## Outras páginas

- [TForm](TForm.md): o formulário (ecrã), os seus eventos e como abrir e fechar formulários.
- [Application](Application.md): a aplicação inteira (tema, línguas, rotas, imagens).
- [TStrings](TStrings.md): as listas de texto (Items, Lines).
- [TAssets](TAssets.md): os ficheiros que a app leva, lidos em código (texto e bytes).
- [Rotinas globais](rotinas.md): showMessage, confirmDlg, intToStr e companhia.
- [Cores](cores.md): clRed, clPrimary e as outras cores que se escrevem no código.
- [Propriedades comuns](comuns.md): posição, tamanho, Align, Anchors, Visible, Font… (iguais em todos).
