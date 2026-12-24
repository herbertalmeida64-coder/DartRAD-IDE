// Metadados dos componentes: propriedades, eventos e valores por omissão.
// Dart puro (sem Flutter), para poder ser usado também em linha de comandos.

import 'dart:math' as math;

import 'catalog_hints.dart';

/// Uma escala inválida não pode ocultar o texto nem substituir a escala do sistema.
bool validLabelTextScale(Object? value) => value is num && value > 0 && value <= 10;

enum PType {
  string,
  integer,
  number,
  boolean,
  color,
  enumeration,
  anchors,
  strings,
  picture,

  /// Ícone Material pelo nome ('church', 'menu_book'…); no código fica Icons.nome.
  icon,

  /// Lista de ícones Material pelo nome, um por linha ('church', '' = sem ícone); no código
  /// fica [Icons.church, null].
  icons,

  /// Outro componente do formulário, pelo nome (como o DataSource do Delphi); o enumType diz
  /// de que tipo tem de ser (TDataSource, TDataSet, TRESTClient…). No código fica a ligação
  /// `dbEdit1.dataSource = dataSource1;`, depois de criados todos os componentes.
  component,
}

class PropDesc {
  const PropDesc(this.key, this.type,
      {this.def, this.enumType, this.designOnly = false});

  /// Nome mostrado no inspetor (Caption, Font.Size…).
  final String key;
  final PType type;

  /// Valor por omissão, em formato JSON (igual ao do runtime).
  final Object? def;
  final String? enumType;

  /// Só existe no designer (ex.: posição de um componente não visual).
  final bool designOnly;

  /// Nome da propriedade em Dart (caption, fontSize…).
  String get dart {
    final parts = key.split('.');
    return lowerFirst(parts.first) + parts.skip(1).join();
  }

  String get group => key.contains('.') ? key.substring(0, key.indexOf('.')) : '';
  String get label => key.contains('.') ? key.substring(key.indexOf('.') + 1) : key;
}

bool isNavigationContainer(String type) => type == 'TNavigationBar' || type == 'TNavigationRail';

class CompMeta {
  const CompMeta({
    required this.type,
    required this.page,
    required this.baseName,
    required this.props,
    this.width = 75,
    this.height = 25,
    this.container = false,
    this.nonVisual = false,
    this.fixed = false,
    this.flow = false,
    this.unit,
    this.events = const [],
    this.nameProp,
    this.hint = '',
    this.kinds = const [],
  });

  final String type;

  /// As palavras com que se descreve o componente (lib/core/catalog_hints.dart): a seleção do catálogo do
  /// assistente pontua os tipos por elas.
  String get hints => kComponentHints[type] ?? '';
  final String page;
  final String baseName;
  final List<PropDesc> props;
  final double width, height;
  final bool container, nonVisual;

  /// Posição e tamanho dados pelo contentor (TTabSheet): não se move.
  final bool fixed;

  /// Contentor que dispõe os filhos por ordem (TFlowPanel, TGridPanel,
  /// TScrollBox): Left/Top dos filhos não contam e arrastar muda a ordem.
  final bool flow;

  /// Unidade opcional onde está o componente ('audio' → lib/rad/dartrad_audio.dart
  /// e o pacote just_audio), ou null se está no runtime principal.
  final String? unit;
  final List<String> events;

  /// Propriedade que recebe o nome ao criar (Caption, Text, Lines).
  final String? nameProp;
  final String hint;

  /// Os tipos de que este componente também é (o TMemTable é um TDataSet): para as
  /// propriedades que apontam para outro componente.
  final List<String> kinds;

  PropDesc? prop(String key) {
    for (final p in props) {
      if (p.key == key) return p;
    }
    return null;
  }

  String? get defaultEvent => events.isEmpty ? null : events.first;
}

// -----------------------------------------------------------------------------
// Valores enumerados e cores (iguais aos do runtime; há um teste que verifica)
// -----------------------------------------------------------------------------

const radEnumNames = <String, List<String>>{
  'TRESTMethod': ['rmGET', 'rmPOST', 'rmPUT', 'rmPATCH', 'rmDELETE'],
  'TAlign': ['alNone', 'alTop', 'alBottom', 'alLeft', 'alRight', 'alClient'],
  'TAlignment': ['taLeftJustify', 'taCenter', 'taRightJustify'],
  'TTextLayout': ['tlTop', 'tlCenter', 'tlBottom'],
  'TBevelCut': ['bvNone', 'bvLowered', 'bvRaised'],
  'TButtonStyle': [
    'bsElevated',
    'bsFilled',
    'bsOutlined',
    'bsText',
    'bsFab',
    'bsFabSmall',
    'bsFabLarge',
    'bsCupertino',
    'bsCupertinoFilled',
  ],
  'TNavBarStyle': ['nbBar', 'nbRail', 'nbDrawer'],
  'TRailLabelType': ['rlNone', 'rlSelected', 'rlAll'],
  'TRailGroupAlignment': ['gaTop', 'gaCenter', 'gaBottom'],
  'TDrawerSide': ['dsStart', 'dsEnd'],
  'TFlowDirection': ['fdColumn', 'fdRow'],
  'TFlowJustify': ['fjStart', 'fjCenter', 'fjEnd', 'fjSpaceBetween', 'fjSpaceAround', 'fjSpaceEvenly'],
  'TFlowFooter': ['ffNone', 'ffEnd', 'ffCenter'],
  'TLargeTitle': ['ltNone', 'ltMedium', 'ltLarge'],
  'TPageStyle': ['psMaterial', 'psCupertino'],
  'TTileControl': ['tcNone', 'tcCheckBox', 'tcSwitch', 'tcRadio'],
  'TTileControlSide': ['csAuto', 'csLeading', 'csTrailing'],
  'TListTileStyle': ['lsMaterial', 'lsCupertino'],
  'TSwitchStyle': ['swMaterial', 'swCupertino'],
  'TSegmentedStyle': ['ssMaterial', 'ssCupertino', 'ssCupertinoSliding'],
  'TTitleBarSide': ['tsActions', 'tsLeading'],
  'TFlowAlign': ['faStretch', 'faStart', 'faCenter', 'faEnd'],
  'TItemSeparator': ['isNone', 'isGap', 'isDivider'],
  'TAlignSelf': ['asAuto', 'asStart', 'asCenter', 'asEnd', 'asStretch'],
  'TFlexFit': ['ffTight', 'ffLoose'],
  'TAnimationCurve': [
    'acLinear', 'acEase', 'acEaseIn', 'acEaseOut', 'acEaseInOut', 'acFastOutSlowIn', 'acDecelerate', //
    'acBounceOut', 'acElasticOut',
  ],
  'TPanelCurve': ['pcLinear', 'pcEaseInOut', 'pcEaseOut', 'pcDecelerate'],
  'TScrollHeaderKind': ['shSmall', 'shMedium', 'shLarge'],
  'TCollapseMode': ['cmParallax', 'cmPin', 'cmNone'],
  'TSectionKind': ['ssBox', 'ssList', 'ssGrid', 'ssFill'],
  'TIconPosition': ['ipLeft', 'ipRight', 'ipTop'],
  'TChipKind': ['ckLabel', 'ckAction', 'ckFilter', 'ckChoice', 'ckInput'],
  'TImageFit': ['ifAuto', 'ifCover', 'ifContain', 'ifFill', 'ifFitWidth', 'ifNone'],
  'TGradientKind': ['gkLinear', 'gkRadial'],
  'TArcCorner': ['acTopRight', 'acTopLeft', 'acBottomLeft', 'acBottomRight'],
  'TTabIconPosition': ['tipLeft', 'tipTop'],
  'TTabStyle': ['tsUnderline', 'tsPill', 'tsSegmented'],
  'TContentScale': ['csNone', 'csScaleDown', 'csContain', 'csFill', 'csFitWidth', 'csFitHeight', 'csCover'],
  'TChartKind': ['ckBar', 'ckHorizontalBar', 'ckLine', 'ckArea', 'ckPie', 'ckDonut'],
  'TChartAxisKind': ['akCategory', 'akNumber', 'akDate'],
  'TLegendPosition': ['lpAuto', 'lpTop', 'lpBottom', 'lpRight'],
  'TKeyboardType': ['ktText', 'ktNumber', 'ktDecimal', 'ktEmail', 'ktUrl', 'ktPhone'],
  'TProgressStyle': ['pbNormal', 'pbMarquee'],
  'TDividerOrientation': ['doHorizontal', 'doVertical'],
  'TNumberMode': ['nbmInteger', 'nbmFloat', 'nbmCurrency'],
  'TDialogKind': ['dkAlert', 'dkSimple', 'dkFullScreen'],
  'TSearchStyle': ['ssMaterial', 'ssCupertino'],
  // TLayerPanel: o alignment do Stack (no contentor) e o Align de uma camada não posicionada
  // (laInherit = sem Align; no contentor vale como laTopLeft).
  'TLayerAlign': [
    'laInherit', 'laTopLeft', 'laTopCenter', 'laTopRight', 'laCenterLeft', 'laCenter', 'laCenterRight', //
    'laBottomLeft', 'laBottomCenter', 'laBottomRight',
  ],
  'TLayerFit': ['lfLoose', 'lfExpand'],
};

const radAnchorNames = ['akLeft', 'akTop', 'akRight', 'akBottom'];

const radColorValues = <String, int?>{
  'clDefault': null,
  'clBtnFace': 0xFFF0F0F0,
  'clWindow': 0xFFFFFFFF,
  'clWindowText': 0xFF000000,
  'clHighlight': 0xFF0078D7,
  'clBlack': 0xFF000000,
  'clMaroon': 0xFF800000,
  'clGreen': 0xFF008000,
  'clOlive': 0xFF808000,
  'clNavy': 0xFF000080,
  'clPurple': 0xFF800080,
  'clTeal': 0xFF008080,
  'clGray': 0xFF808080,
  'clSilver': 0xFFC0C0C0,
  'clRed': 0xFFFF0000,
  'clLime': 0xFF00FF00,
  'clYellow': 0xFFFFFF00,
  'clBlue': 0xFF0000FF,
  'clFuchsia': 0xFFFF00FF,
  'clAqua': 0xFF00FFFF,
  'clWhite': 0xFFFFFFFF,
  'clSkyBlue': 0xFFA6CAF0,
  'clMoneyGreen': 0xFFC0DCC0,
  'clCream': 0xFFFFFBF0,
  // Cores do tema (sem valor fixo: seguem a cor principal e o modo claro/escuro)
  'clPrimary': null,
  'clOnPrimary': null,
  'clPrimaryContainer': null,
  'clOnPrimaryContainer': null,
  'clSecondary': null,
  'clOnSecondary': null,
  'clSecondaryContainer': null,
  'clOnSecondaryContainer': null,
  'clSurface': null,
  'clOnSurface': null,
  'clOnSurfaceVariant': null,
  'clSurfaceContainer': null,
  'clSurfaceContainerHigh': null,
  'clSurfaceContainerHighest': null,
  'clSurfaceContainerLow': null,
  'clSurfaceContainerLowest': null,
  'clOutline': null,
  'clOutlineVariant': null,
  'clError': null,
  'clTertiary': null,
  'clOnTertiary': null,
  'clTertiaryContainer': null,
  'clOnTertiaryContainer': null,
  'clErrorContainer': null,
  'clOnErrorContainer': null,
  'clPrimaryFixed': null,
  'clPrimaryFixedDim': null,
  'clOnPrimaryFixed': null,
  'clOnPrimaryFixedVariant': null,
  'clSecondaryFixed': null,
  'clSecondaryFixedDim': null,
  'clOnSecondaryFixed': null,
  'clOnSecondaryFixedVariant': null,
  'clTertiaryFixed': null,
  'clTertiaryFixedDim': null,
  'clOnTertiaryFixed': null,
  'clOnTertiaryFixedVariant': null,
  'clOnError': null,
  'clSurfaceDim': null,
  'clSurfaceBright': null,
  'clShadow': null,
  'clScrim': null,
  'clInverseSurface': null,
  'clOnInverseSurface': null,
  'clInversePrimary': null,
  'clSurfaceTint': null,
};

final _themeAlpha = RegExp(r'^(cl[A-Za-z]+)@([0-9]{1,3})$');

/// Um papel conhecido e o seu alfa de 8 bits, por exemplo clSurfaceContainerHighest@77.
({String name, int alpha})? parseThemeAlpha(String value) {
  final match = _themeAlpha.firstMatch(value);
  if (match == null) return null;
  final name = match[1]!;
  if (name == 'clDefault' || !radColorValues.containsKey(name) || radColorValues[name] != null) return null;
  final alpha = int.parse(match[2]!);
  return alpha <= 255 ? (name: name, alpha: alpha) : null;
}

// -----------------------------------------------------------------------------
// Componentes
// -----------------------------------------------------------------------------

const _geom = <PropDesc>[
  PropDesc('Left', PType.integer, def: 0),
  PropDesc('Top', PType.integer, def: 0),
  PropDesc('Width', PType.integer, def: 75),
  PropDesc('Height', PType.integer, def: 25),
  PropDesc('Align', PType.enumeration, def: 'alNone', enumType: 'TAlign'),
  PropDesc('AlignSelf', PType.enumeration, def: 'asAuto', enumType: 'TAlignSelf'),
  PropDesc('Flex', PType.integer, def: 0),
  PropDesc('FlexFit', PType.enumeration, def: 'ffTight', enumType: 'TFlexFit'),
  PropDesc('WidthFactor', PType.number, def: 0),
  PropDesc('HeightFactor', PType.number, def: 0),
  PropDesc('Slot', PType.string, def: ''),
  PropDesc('Anchors', PType.anchors, def: ['akLeft', 'akTop']),
  // Só contam num filho direto de um TLayerPanel (o Positioned e o Align do Flutter); -1 = sem valor.
  PropDesc('LayerLeft', PType.number, def: -1),
  PropDesc('LayerTop', PType.number, def: -1),
  PropDesc('LayerRight', PType.number, def: -1),
  PropDesc('LayerBottom', PType.number, def: -1),
  PropDesc('LayerWidth', PType.number, def: -1),
  PropDesc('LayerHeight', PType.number, def: -1),
  PropDesc('LayerAlign', PType.enumeration, def: 'laInherit', enumType: 'TLayerAlign'),
];

/// As propriedades de um filho de um TLayerPanel (só aparecem no inspetor desses filhos).
const layerChildProps = {
  'LayerLeft', 'LayerTop', 'LayerRight', 'LayerBottom', 'LayerWidth', 'LayerHeight', 'LayerAlign', //
};

/// A posição de sempre, que dentro de um TLayerPanel não conta (lá a posição são as Layer*).
const layerHiddenProps = {
  'Left', 'Top', 'Width', 'Height', 'Align', 'Anchors', //
  'AlignSelf', 'Flex', 'FlexFit', 'WidthFactor', 'HeightFactor',
};

const _appearance = <PropDesc>[
  PropDesc('Visible', PType.boolean, def: true),
  PropDesc('Enabled', PType.boolean, def: true),
  PropDesc('Hint', PType.string, def: ''),
  PropDesc('SemanticLabel', PType.string, def: ''),
  PropDesc('ExcludeSemantics', PType.boolean, def: false),
  PropDesc('Opacity', PType.number, def: 1),
  PropDesc('Color', PType.color, def: 'clDefault'),
  PropDesc('PopupMenu', PType.component, enumType: 'TPopupMenu'),
];

const _common = <PropDesc>[
  ..._appearance,
  PropDesc('AnimationDuration', PType.integer, def: 0),
  PropDesc('AnimationCurve', PType.enumeration, def: 'acLinear', enumType: 'TAnimationCurve'),
];

const _font = <PropDesc>[
  PropDesc('Font.Size', PType.number, def: 14),
  PropDesc('Font.Color', PType.color, def: 'clDefault'),
  PropDesc('Font.Bold', PType.boolean, def: false),
  PropDesc('Font.Weight', PType.integer, def: 0),
  PropDesc('Font.Italic', PType.boolean, def: false),
  PropDesc('Font.Name', PType.string, def: ''),
  PropDesc('Font.LineHeight', PType.number, def: 0),
  PropDesc('Font.LetterSpacing', PType.number, def: 0),
];

const _caption = PropDesc('Caption', PType.string, def: '');

/// Chave de tradução do Caption (Application.translate). '' = texto fixo.
const _captionKey = PropDesc('CaptionKey', PType.string, def: '');

/// Aspeto de caixa dos painéis (TBoxStyle no runtime).
const _box = <PropDesc>[
  PropDesc('BorderRadius', PType.number, def: 0),
  PropDesc('BorderColor', PType.color, def: 'clDefault'),
  PropDesc('BorderWidth', PType.number, def: 1),
  PropDesc('Elevation', PType.number, def: 0),
  PropDesc('Color2', PType.color, def: 'clDefault'),
  PropDesc('GradientAngle', PType.number, def: 90),
  PropDesc('GradientKind', PType.enumeration, def: 'gkLinear', enumType: 'TGradientKind'),
  PropDesc('GradientCenterX', PType.number, def: 0),
  PropDesc('GradientCenterY', PType.number, def: 0),
  PropDesc('GradientRadius', PType.number, def: 0.5),
  PropDesc('CornerArcs', PType.boolean, def: false),
  PropDesc('CornerArcColor', PType.color, def: 'clDefault'),
  PropDesc('CornerArcsCorner', PType.enumeration, def: 'acTopRight', enumType: 'TArcCorner'),
  PropDesc('CornerArcsRadius', PType.number, def: 0.42),
  PropDesc('CornerArcsWidth', PType.number, def: 1.5),
  PropDesc('CornerArcsCount', PType.number, def: 2),
  PropDesc('Margin', PType.number, def: 0),
];

/// A imagem de fundo dos painéis (TPanel e TFlowPanel; exceção de fidelidade G).
const _background = <PropDesc>[
  PropDesc('BackgroundPicture', PType.picture, def: ''),
  PropDesc('BackgroundFit', PType.enumeration, def: 'ifCover', enumType: 'TImageFit'),
];

/// A moldura, o fundo, o raio e a margem interior dos campos com FlutterMetrics (TEdit e TMemo).
const _fieldM3 = <PropDesc>[
  PropDesc('Outlined', PType.boolean, def: false),
  PropDesc('Filled', PType.boolean, def: false),
  PropDesc('BorderRadius', PType.number, def: -1),
  PropDesc('ContentPadding', PType.number, def: -1),
  PropDesc('ContentPaddingLeft', PType.number, def: -1),
  PropDesc('ContentPaddingTop', PType.number, def: -1),
  PropDesc('ContentPaddingRight', PType.number, def: -1),
  PropDesc('ContentPaddingBottom', PType.number, def: -1),
];

/// Visibilidade pela largura da janela (os painéis: um para janelas largas, outro para estreitas).
const _byWidth = <PropDesc>[
  PropDesc('VisibleFromWidth', PType.number, def: 0),
  PropDesc('VisibleUntilWidth', PType.number, def: 0),
];
/// O conteúdo do painel escala para o tamanho dele, como o FittedBox (TPanel e TFlowPanel).
const _scaleContent = PropDesc('ScaleContent', PType.enumeration, def: 'csNone', enumType: 'TContentScale');

/// Propriedades comuns aos contentores que fluem (TFlowContainer).
const _flow = <PropDesc>[
  PropDesc('Gap', PType.number, def: 8),
  PropDesc('Padding', PType.number, def: 8),
  PropDesc('PaddingVertical', PType.number, def: -1),
  PropDesc('PaddingTop', PType.number, def: -1),
  PropDesc('PaddingBottom', PType.number, def: -1),
  PropDesc('AlignItems', PType.enumeration, def: 'faStretch', enumType: 'TFlowAlign'),
  PropDesc('MaxContentWidth', PType.number, def: 0),
];

const radComponents = <CompMeta>[
  // ---- Standard
  CompMeta(
    type: 'TMainMenu',
    page: 'Standard',
    baseName: 'MainMenu',
    nonVisual: true,
    hint: 'Menu principal (duplo clique: editor de menus)',
    props: [
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
  ),
  CompMeta(
    type: 'TPopupMenu',
    page: 'Standard',
    baseName: 'PopupMenu',
    nonVisual: true,
    hint: 'Menu de contexto: clique direito ou toque longo (duplo clique: editor de menus)',
    props: [
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
    events: ['OnPopup'],
  ),
  CompMeta(
    type: 'TMenuItem',
    page: '',
    baseName: 'MenuItem',
    nonVisual: true,
    fixed: true,
    nameProp: 'Caption',
    props: [
      _caption,
      _captionKey,
      PropDesc('ShortCut', PType.string, def: ''),
      PropDesc('Icon', PType.icon, def: ''),
      PropDesc('Subtitle', PType.string, def: ''),
      PropDesc('ItemHeight', PType.number, def: 36),
      PropDesc('IconSize', PType.number, def: 0),
      PropDesc('IconGap', PType.number, def: -1),
      PropDesc('Font.Size', PType.number, def: 0),
      PropDesc('Checked', PType.boolean, def: false),
      PropDesc('Enabled', PType.boolean, def: true),
      PropDesc('Visible', PType.boolean, def: true),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TNavItem',
    page: '',
    baseName: 'NavItem',
    nonVisual: true,
    fixed: true,
    nameProp: 'Caption',
    props: [
      _caption,
      _captionKey,
      PropDesc('Icon', PType.icon, def: 'circle_outlined'),
      PropDesc('SelectedIcon', PType.icon, def: ''),
      PropDesc('SectionHeader', PType.string, def: ''),
      PropDesc('DividerBefore', PType.boolean, def: false),
      PropDesc('Badge', PType.string, def: ''),
      PropDesc('BadgeDot', PType.boolean, def: false),
      PropDesc('Visible', PType.boolean, def: true),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TLabel',
    page: 'Standard',
    baseName: 'Label',
    width: 60,
    height: 20,
    nameProp: 'Caption',
    hint: 'Texto fixo',
    props: [
      ..._geom, ..._common, ..._font, _caption, _captionKey,
      PropDesc('Alignment', PType.enumeration,
          def: 'taLeftJustify', enumType: 'TAlignment'),
      PropDesc('Layout', PType.enumeration,
          def: 'tlTop', enumType: 'TTextLayout'),
      PropDesc('WordWrap', PType.boolean, def: false),
      PropDesc('MaxLines', PType.integer, def: 0),
      PropDesc('Selectable', PType.boolean, def: false),
      PropDesc('AutoSize', PType.boolean, def: true),
      PropDesc('ParentFont', PType.boolean, def: false),
      PropDesc('TextScaleFactor', PType.number),
      PropDesc('DateFormat', PType.string, def: ''),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TButton',
    page: 'Standard',
    baseName: 'Button',
    width: 90,
    height: 32,
    nameProp: 'Caption',
    hint: 'Botão',
    props: [
      ..._geom, ..._common, ..._font, _caption, _captionKey,
      PropDesc('Style', PType.enumeration,
          def: 'bsElevated', enumType: 'TButtonStyle'),
      PropDesc('Elevation', PType.number, def: -1),
      PropDesc('Icon', PType.icon, def: ''),
      PropDesc('IconPosition', PType.enumeration, def: 'ipLeft', enumType: 'TIconPosition'),
      PropDesc('AutoSize', PType.boolean, def: false),
      PropDesc('DropDownMenu', PType.component, enumType: 'TPopupMenu'),
      PropDesc('FlutterMetrics', PType.boolean, def: false),
      PropDesc('MinHeight', PType.number, def: 0),
      PropDesc('InTitleBar', PType.boolean, def: false),
      PropDesc('TitleBarSide', PType.enumeration, def: 'tsActions', enumType: 'TTitleBarSide'),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TIcon',
    page: 'Standard',
    baseName: 'Icon',
    width: 32,
    height: 32,
    hint: 'Ícone Material (pelo nome)',
    props: [
      ..._geom, ..._common,
      PropDesc('Icon', PType.icon, def: 'star_outline'),
      PropDesc('IconSize', PType.number, def: 24),
      PropDesc('Badge', PType.string, def: ''),
      PropDesc('IconColor', PType.color, def: 'clDefault'),
      PropDesc('ParentFont', PType.boolean, def: false),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TIconButton',
    page: 'Standard',
    baseName: 'IconButton',
    width: 48,
    height: 48,
    hint: 'Botão só com ícone (Hint = dica e nome para leitores de ecrã)',
    props: [
      ..._geom, ..._common,
      PropDesc('Icon', PType.icon, def: 'settings'),
      PropDesc('Badge', PType.string, def: ''),
      PropDesc('InTitleBar', PType.boolean, def: false),
      PropDesc('TitleBarSide', PType.enumeration, def: 'tsActions', enumType: 'TTitleBarSide'),
      PropDesc('IconSize', PType.number, def: 24),
      PropDesc('Padding', PType.number, def: -1),
      PropDesc('IconColor', PType.color, def: 'clDefault'),
      PropDesc('Style', PType.enumeration, def: 'bsText', enumType: 'TButtonStyle'),
      PropDesc('DropDownMenu', PType.component, enumType: 'TPopupMenu'),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TEdit',
    page: 'Standard',
    baseName: 'Edit',
    width: 150,
    height: 32,
    nameProp: 'Text',
    hint: 'Caixa de texto de uma linha',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Text', PType.string, def: ''),
      PropDesc('TextHint', PType.string, def: ''),
      PropDesc('LabelText', PType.string, def: ''),
      PropDesc('Password', PType.boolean, def: false),
      PropDesc('KeyboardType', PType.enumeration, def: 'ktText', enumType: 'TKeyboardType'),
      PropDesc('ReadOnly', PType.boolean, def: false),
      PropDesc('MaxLength', PType.integer, def: 0),
      PropDesc('ShowCounter', PType.boolean, def: false),
      PropDesc('ErrorText', PType.string, def: ''),
      PropDesc('HelperText', PType.string, def: ''),
      PropDesc('AutoSize', PType.boolean, def: true),
      PropDesc('PrefixIcon', PType.icon, def: ''),
      PropDesc('SuffixIcon', PType.icon, def: ''),
      PropDesc('PasswordToggle', PType.boolean, def: false),
      PropDesc('FlutterMetrics', PType.boolean, def: false),
      ..._fieldM3,
    ],
    events: ['OnChange', 'OnSubmit', 'OnSuffixClick'],
  ),
  CompMeta(
    type: 'TMemo',
    page: 'Standard',
    baseName: 'Memo',
    width: 185,
    height: 90,
    nameProp: 'Lines',
    hint: 'Texto de várias linhas',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Lines', PType.strings, def: <String>[]),
      PropDesc('TextHint', PType.string, def: ''),
      PropDesc('LabelText', PType.string, def: ''),
      PropDesc('ReadOnly', PType.boolean, def: false),
      PropDesc('MaxLength', PType.integer, def: 0),
      PropDesc('ErrorText', PType.string, def: ''),
      PropDesc('HelperText', PType.string, def: ''),
      PropDesc('AutoSize', PType.boolean, def: false),
      PropDesc('MinLines', PType.integer, def: 3),
      PropDesc('MaxLines', PType.integer, def: 0),
      PropDesc('ShowCounter', PType.boolean, def: false),
      PropDesc('FlutterMetrics', PType.boolean, def: false),
      ..._fieldM3,
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TDateEdit',
    page: 'Standard',
    baseName: 'DateEdit',
    width: 180,
    height: 32,
    hint: 'Data (abre o calendário)',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('DateText', PType.string, def: ''),
      PropDesc('Range', PType.boolean, def: false),
      PropDesc('EndDateText', PType.string, def: ''),
      PropDesc('FirstDate', PType.string, def: ''),
      PropDesc('LastDate', PType.string, def: ''),
      PropDesc('TextHint', PType.string, def: ''),
      PropDesc('ReadOnly', PType.boolean, def: false),
      PropDesc('AllowClear', PType.boolean, def: true),
      PropDesc('ErrorText', PType.string, def: ''),
      PropDesc('HelperText', PType.string, def: ''),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TTimeEdit',
    page: 'Standard',
    baseName: 'TimeEdit',
    width: 130,
    height: 32,
    hint: 'Hora (abre o relógio)',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('TimeText', PType.string, def: ''),
      PropDesc('TextHint', PType.string, def: ''),
      PropDesc('ReadOnly', PType.boolean, def: false),
      PropDesc('AllowClear', PType.boolean, def: true),
      PropDesc('ErrorText', PType.string, def: ''),
      PropDesc('HelperText', PType.string, def: ''),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TCheckBox',
    page: 'Standard',
    baseName: 'CheckBox',
    width: 130,
    height: 24,
    nameProp: 'Caption',
    hint: 'Caixa de verificação',
    props: [
      ..._geom, ..._common, ..._font, _caption, _captionKey,
      PropDesc('Checked', PType.boolean, def: false),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TListTile',
    page: 'Standard',
    baseName: 'ListTile',
    width: 320,
    height: 56,
    nameProp: 'Caption',
    hint: 'Linha de lista do Material 3 (título, subtítulo, ícones; com caixa, interruptor ou rádio)',
    props: [
      ..._geom, ..._common, _caption, _captionKey,
      PropDesc('Subtitle', PType.string, def: ''),
      PropDesc('Icon', PType.icon, def: ''),
      PropDesc('AvatarColor', PType.color, def: 'clDefault'),
      PropDesc('AvatarText', PType.string, def: ''),
      PropDesc('AvatarImage', PType.string, def: ''),
      PropDesc('AvatarIcon', PType.icon, def: ''),
      PropDesc('TrailingIcon', PType.icon, def: ''),
      PropDesc('TrailingText', PType.string, def: ''),
      PropDesc('IconColor', PType.color, def: 'clDefault'),
      PropDesc('Control', PType.enumeration, def: 'tcNone', enumType: 'TTileControl'),
      PropDesc('Checked', PType.boolean, def: false),
      PropDesc('GroupName', PType.string, def: ''),
      PropDesc('ControlSide', PType.enumeration, def: 'csAuto', enumType: 'TTileControlSide'),
      PropDesc('ThreeLine', PType.boolean, def: false),
      PropDesc('Dense', PType.boolean, def: false),
      PropDesc('ContentPadding', PType.number, def: -1),
      PropDesc('AutoSize', PType.boolean, def: true),
      PropDesc('Style', PType.enumeration, def: 'lsMaterial', enumType: 'TListTileStyle'),
      PropDesc('Chevron', PType.boolean, def: false),
      PropDesc('Notched', PType.boolean, def: false),
      PropDesc('LeadingColor', PType.color, def: 'clDefault'),
      PropDesc('AdditionalInfo', PType.string, def: ''),
    ],
    events: ['OnClick', 'OnChange', 'OnTrailingClick'],
  ),
  CompMeta(
    type: 'TComboBox',
    page: 'Standard',
    baseName: 'ComboBox',
    width: 150,
    height: 32,
    hint: 'Lista pendente',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Items', PType.strings, def: <String>[]),
      PropDesc('ItemIndex', PType.integer, def: -1),
      PropDesc('TextHint', PType.string, def: ''),
      PropDesc('Label', PType.string, def: ''),
      PropDesc('Searchable', PType.boolean, def: false),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TListBox',
    page: 'Standard',
    baseName: 'ListBox',
    width: 150,
    height: 100,
    hint: 'Lista de itens',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Items', PType.strings, def: <String>[]),
      PropDesc('ItemIndex', PType.integer, def: -1),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TPanel',
    page: 'Standard',
    baseName: 'Panel',
    width: 185,
    height: 41,
    container: true,
    nameProp: 'Caption',
    hint: 'Painel (contentor)',
    props: [
      ..._geom, ..._common, ..._byWidth, ..._font, _caption, _captionKey,
      PropDesc('BevelOuter', PType.enumeration,
          def: 'bvRaised', enumType: 'TBevelCut'),
      ..._box,
      ..._background,
      _scaleContent,
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TRadioGroup',
    page: 'Standard',
    baseName: 'RadioGroup',
    width: 185,
    height: 105,
    nameProp: 'Caption',
    hint: 'Grupo de opções (só uma escolhida)',
    props: [
      ..._geom, ..._common, ..._font, _caption, _captionKey,
      PropDesc('Items', PType.strings, def: <String>[]),
      PropDesc('ItemIndex', PType.integer, def: -1),
      PropDesc('Columns', PType.integer, def: 1),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TGroupBox',
    page: 'Standard',
    baseName: 'GroupBox',
    width: 185,
    height: 105,
    container: true,
    nameProp: 'Caption',
    hint: 'Moldura com título (contentor)',
    props: [..._geom, ..._common, ..._font, _caption, _captionKey],
  ),
  // ---- Additional
  CompMeta(
    type: 'TSwitch',
    page: 'Additional',
    baseName: 'Switch',
    width: 130,
    height: 30,
    hint: 'Interruptor',
    props: [
      ..._geom, ..._common, ..._font, _caption, _captionKey,
      PropDesc('Checked', PType.boolean, def: false),
      PropDesc('Style', PType.enumeration, def: 'swMaterial', enumType: 'TSwitchStyle'),
      PropDesc('WordWrap', PType.boolean, def: false),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TProgressBar',
    page: 'Additional',
    baseName: 'ProgressBar',
    width: 150,
    height: 16,
    hint: 'Barra de progresso',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Position', PType.number, def: 0),
      PropDesc('Min', PType.number, def: 0),
      PropDesc('Max', PType.number, def: 100),
      PropDesc('Style', PType.enumeration, def: 'pbNormal', enumType: 'TProgressStyle'),
      PropDesc('Circular', PType.boolean, def: false),
    ],
  ),
  CompMeta(
    type: 'TActivityIndicator',
    page: 'Additional',
    baseName: 'ActivityIndicator',
    width: 40,
    height: 40,
    unit: 'visuals',
    hint: 'Círculo de «a trabalhar…» ou de percentagem (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common,
      PropDesc('Animate', PType.boolean, def: true),
      PropDesc('Position', PType.number, def: -1),
      PropDesc('Size', PType.number, def: 36),
      PropDesc('StrokeWidth', PType.number, def: 4),
      PropDesc('Adaptive', PType.boolean, def: false),
    ],
  ),
  CompMeta(
    type: 'TRichLabel',
    page: 'Standard',
    baseName: 'RichLabel',
    width: 200,
    height: 40,
    unit: 'visuals',
    hint: 'Texto com trechos em negrito, cor, sublinhado e ligações (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Spans', PType.strings, def: <String>[]),
      PropDesc('Alignment', PType.enumeration, def: 'taLeftJustify', enumType: 'TAlignment'),
      PropDesc('WordWrap', PType.boolean, def: true),
      PropDesc('MaxLines', PType.integer, def: 0),
      PropDesc('Selectable', PType.boolean, def: false),
    ],
    events: ['OnLinkClick'],
  ),
  CompMeta(
    type: 'TDivider',
    page: 'Additional',
    baseName: 'Divider',
    width: 150,
    height: 16,
    unit: 'visuals',
    hint: 'Linha a separar, horizontal ou vertical, com rótulo opcional (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common, ..._font, _caption, _captionKey,
      PropDesc('Orientation', PType.enumeration, def: 'doHorizontal', enumType: 'TDividerOrientation'),
      PropDesc('Thickness', PType.number, def: 1),
      PropDesc('Indent', PType.number, def: 0),
      PropDesc('EndIndent', PType.number, def: 0),
    ],
  ),
  CompMeta(
    type: 'TRadioButton',
    page: 'Standard',
    baseName: 'RadioButton',
    width: 130,
    height: 24,
    nameProp: 'Caption',
    unit: 'inputs',
    hint: 'Botão de opção: os do mesmo grupo são exclusivos (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common, ..._font, _caption, _captionKey,
      PropDesc('Checked', PType.boolean, def: false),
      PropDesc('GroupName', PType.string, def: ''),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnClick', 'OnChange'],
  ),
  CompMeta(
    type: 'TNumberBox',
    page: 'Additional',
    baseName: 'NumberBox',
    width: 150,
    height: 32,
    unit: 'inputs',
    hint: 'Caixa de número com limites e botões − e + (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Value', PType.number, def: 0),
      PropDesc('MinValue', PType.number, def: -1000000000),
      PropDesc('MaxValue', PType.number, def: 1000000000),
      PropDesc('Mode', PType.enumeration, def: 'nbmFloat', enumType: 'TNumberMode'),
      PropDesc('Decimal', PType.integer, def: 2),
      PropDesc('Increment', PType.number, def: 1),
      PropDesc('ShowButtons', PType.boolean, def: true),
      PropDesc('Prefix', PType.string, def: ''),
      PropDesc('Suffix', PType.string, def: ''),
      PropDesc('TextHint', PType.string, def: ''),
      PropDesc('ErrorText', PType.string, def: ''),
      PropDesc('HelperText', PType.string, def: ''),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TSearchBox',
    page: 'Additional',
    baseName: 'SearchBox',
    width: 200,
    height: 32,
    unit: 'inputs',
    hint: 'Caixa de pesquisa com atraso, sugestões e filtro de dados (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Text', PType.string, def: ''),
      PropDesc('TextHint', PType.string, def: 'Pesquisar'),
      PropDesc('SearchDelay', PType.integer, def: 300),
      PropDesc('ShowClear', PType.boolean, def: true),
      PropDesc('Suggestions', PType.strings, def: <String>[]),
      PropDesc('Style', PType.enumeration, def: 'ssMaterial', enumType: 'TSearchStyle'),
      PropDesc('FilterDataSet', PType.component, enumType: 'TDataSet'),
      PropDesc('FilterFields', PType.strings, def: <String>[]),
    ],
    events: ['OnChange', 'OnSearch', 'OnClear'],
  ),
  CompMeta(
    type: 'TRichEdit',
    page: 'Additional',
    baseName: 'RichEdit',
    width: 320,
    height: 200,
    unit: 'inputs',
    hint: 'Editor de Markdown com barra de marcas e pré-visualização (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Lines', PType.strings, def: <String>[]),
      PropDesc('TextHint', PType.string, def: ''),
      PropDesc('ReadOnly', PType.boolean, def: false),
      PropDesc('AllowedMarks', PType.strings, def: <String>[]),
      PropDesc('ShowPreview', PType.boolean, def: false),
    ],
    events: ['OnChange', 'OnLinkClick'],
  ),
  CompMeta(
    type: 'TSecretEdit',
    page: 'Additional',
    baseName: 'SecretEdit',
    width: 320,
    height: 76,
    unit: 'inputs',
    hint: 'Campo só de escrita para um segredo: mostra se está configurado, nunca o valor (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common,
      PropDesc('IsConfigured', PType.boolean, def: false),
      PropDesc('LastChangedAt', PType.string, def: ''),
      PropDesc('TextHint', PType.string, def: ''),
      PropDesc('ButtonCaption', PType.string, def: 'Substituir'),
      PropDesc('ClearAfterSubmit', PType.boolean, def: true),
      PropDesc('ReadOnly', PType.boolean, def: false),
    ],
    events: ['OnReplace'],
  ),
  CompMeta(
    type: 'TBlocksEditor',
    page: 'Additional',
    baseName: 'BlocksEditor',
    width: 360,
    height: 320,
    unit: 'inputs',
    hint: 'Editor de blocos de conteúdo (parágrafo, título, citação, lista, imagem) com ID estável (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common,
      PropDesc('ValueJson', PType.string, def: ''),
      PropDesc('AllowedTypes', PType.strings, def: <String>[]),
      PropDesc('ReadOnly', PType.boolean, def: false),
      PropDesc('MaxBlocks', PType.integer, def: 200),
      PropDesc('ShowPreview', PType.boolean, def: true),
      PropDesc('PreviewImages', PType.boolean, def: false),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TTrackBar',
    page: 'Additional',
    baseName: 'TrackBar',
    width: 150,
    height: 32,
    hint: 'Cursor deslizante',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Position', PType.number, def: 0),
      PropDesc('RangeMode', PType.boolean, def: false),
      PropDesc('EndPosition', PType.number, def: 10),
      PropDesc('Min', PType.number, def: 0),
      PropDesc('Max', PType.number, def: 10),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TImage',
    page: 'Additional',
    baseName: 'Image',
    width: 105,
    height: 105,
    hint: 'Imagem',
    props: [
      ..._geom, ..._common,
      PropDesc('Picture', PType.picture, def: ''),
      PropDesc('Stretch', PType.boolean, def: true),
      PropDesc('Proportional', PType.boolean, def: true),
      PropDesc('Fit', PType.enumeration, def: 'ifAuto', enumType: 'TImageFit'),
      PropDesc('BorderRadius', PType.number, def: 0),
      PropDesc('Circular', PType.boolean, def: false),
      PropDesc('ZoomEnabled', PType.boolean, def: false),
      PropDesc('ErrorText', PType.string, def: ''),
      PropDesc('AutoSize', PType.boolean, def: false),
      PropDesc('HideWhenEmpty', PType.boolean, def: false),
    ],
    events: ['OnClick', 'OnError'],
  ),
  CompMeta(
    type: 'TPageControl',
    page: 'Additional',
    baseName: 'PageControl',
    width: 289,
    height: 193,
    container: true,
    hint: 'Separadores com páginas (botão direito: nova página)',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('ActivePageIndex', PType.integer, def: 0),
      PropDesc('TabBarMaxWidth', PType.number, def: 0),
      PropDesc('TabBarMargin', PType.number, def: 0),
      PropDesc('TabBarMarginTop', PType.number, def: 0),
      PropDesc('TabBarMarginBottom', PType.number, def: 0),
      PropDesc('TabBarHeight', PType.number, def: 28),
      PropDesc('TabsFill', PType.boolean, def: false),
      PropDesc('TabsOnly', PType.boolean, def: false),
      PropDesc('TabIconPosition', PType.enumeration, def: 'tipLeft', enumType: 'TTabIconPosition'),
      PropDesc('TabStyle', PType.enumeration, def: 'tsUnderline', enumType: 'TTabStyle'),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TTabSheet',
    page: '',
    baseName: 'TabSheet',
    container: true,
    fixed: true,
    nameProp: 'Caption',
    props: [
      _caption, _captionKey, PropDesc('Icon', PType.icon, def: ''),
      PropDesc('IconSize', PType.number, def: 0),
      PropDesc('Color', PType.color, def: 'clDefault'), ..._font,
    ],
  ),
  CompMeta(
    type: 'TStringGrid',
    page: 'Additional',
    baseName: 'StringGrid',
    width: 320,
    height: 145,
    hint: 'Grelha de texto (Rows: uma linha por fila, células separadas por ;)',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('ColCount', PType.integer, def: 5),
      PropDesc('RowCount', PType.integer, def: 5),
      PropDesc('FixedCols', PType.integer, def: 1),
      PropDesc('FixedRows', PType.integer, def: 1),
      PropDesc('DefaultColWidth', PType.integer, def: 64),
      PropDesc('DefaultRowHeight', PType.integer, def: 24),
      PropDesc('Editing', PType.boolean, def: false),
      PropDesc('Rows', PType.strings, def: <String>[]),
    ],
    events: ['OnSelectCell', 'OnChange'],
  ),
  CompMeta(
    type: 'TChip',
    page: 'Additional',
    baseName: 'Chip',
    width: 100,
    height: 32,
    nameProp: 'Caption',
    hint: 'Pílula: etiqueta, ação ou filtro (a largura é a do texto)',
    props: [
      ..._geom, ..._common, ..._font, _caption, _captionKey,
      PropDesc('Icon', PType.icon, def: ''),
      PropDesc('Kind', PType.enumeration, def: 'ckLabel', enumType: 'TChipKind'),
      PropDesc('Checked', PType.boolean, def: false),
      PropDesc('FlutterMetrics', PType.boolean, def: false),
    ],
    events: ['OnClick', 'OnDelete'],
  ),
  CompMeta(
    type: 'TSegmentedButton',
    page: 'Additional',
    baseName: 'SegmentedButton',
    width: 300,
    height: 40,
    hint: 'Botões segmentados: uma opção de poucas (por ex. o tema)',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Items', PType.strings, def: <String>[]),
      PropDesc('ItemIndex', PType.integer, def: 0),
      PropDesc('ShowSelectedIcon', PType.boolean, def: true),
      PropDesc('Icons', PType.icons, def: <String>[]),
      PropDesc('MultiSelect', PType.boolean, def: false),
      PropDesc('FlutterMetrics', PType.boolean, def: false),
      PropDesc('Style', PType.enumeration, def: 'ssMaterial', enumType: 'TSegmentedStyle'),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TCarousel',
    page: 'Additional',
    baseName: 'Carousel',
    width: 320,
    height: 180,
    hint: 'Carrossel de imagens (banners, fotografias), com ou sem dados',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Items', PType.strings, def: <String>[]),
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('ImageField', PType.string, def: ''),
      PropDesc('TitleField', PType.string, def: ''),
      PropDesc('ItemExtent', PType.integer, def: 0),
      PropDesc('AutoPlay', PType.integer, def: 0),
      PropDesc('ShowIndicator', PType.boolean, def: true),
      PropDesc('CornerRadius', PType.integer, def: 12),
      PropDesc('Fit', PType.enumeration, def: 'ifCover', enumType: 'TImageFit'),
    ],
    events: ['OnItemClick', 'OnChange'],
  ),
  CompMeta(
    type: 'TChart',
    page: 'Additional',
    baseName: 'Chart',
    width: 320,
    height: 200,
    hint: 'Gráfico de barras agrupadas ou empilhadas, linhas, área ou circular, com lacunas opcionais em Values e dicas personalizáveis (sem pacotes)',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Kind', PType.enumeration, def: 'ckBar', enumType: 'TChartKind'),
      PropDesc('Values', PType.strings, def: <String>[]),
      PropDesc('Title', PType.string, def: ''),
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('LabelField', PType.string, def: ''),
      PropDesc('ValueField', PType.string, def: ''),
      PropDesc('ShowValues', PType.boolean, def: true),
      PropDesc('MinValueLabelPercent', PType.number, def: .3 * 100 / (2 * math.pi)),
      PropDesc('ShowLegend', PType.boolean, def: true),
      PropDesc('SeriesColor', PType.color, def: 'clDefault'),
      PropDesc('Series', PType.strings, def: <String>[]),
      PropDesc('XAxisKind', PType.enumeration, def: 'akCategory', enumType: 'TChartAxisKind'),
      PropDesc('XAxisFormat', PType.string, def: ''),
      PropDesc('YAxisMin', PType.string, def: ''),
      PropDesc('YAxisMax', PType.string, def: ''),
      PropDesc('YAxisFormat', PType.string, def: ''),
      PropDesc('YAxisWidth', PType.number, def: 0),
      PropDesc('ReferenceLines', PType.strings, def: <String>[]),
      PropDesc('LegendPosition', PType.enumeration, def: 'lpAuto', enumType: 'TLegendPosition'),
      PropDesc('PointColors', PType.strings, def: <String>[]),
      PropDesc('EmptyAsGap', PType.boolean, def: false),
      PropDesc('Stacked', PType.boolean, def: false),
      PropDesc('ShowTooltips', PType.boolean, def: false),
      PropDesc('TooltipFormat', PType.string, def: ''),
      PropDesc('TooltipValueFormat', PType.string, def: ''),
    ],
    events: ['OnClick', 'OnPointClick'],
  ),
  CompMeta(
    type: 'TMapView',
    page: 'Additional',
    baseName: 'MapView',
    width: 320,
    height: 240,
    unit: 'map',
    hint: 'Mapa com marcadores (unidade opcional: flutter_map, OpenStreetMap)',
    props: [
      ..._geom, ..._common,
      PropDesc('Latitude', PType.number, def: 38.7223),
      PropDesc('Longitude', PType.number, def: -9.1393),
      PropDesc('Zoom', PType.number, def: 13),
      PropDesc('Markers', PType.strings, def: <String>[]),
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('LatitudeField', PType.string, def: ''),
      PropDesc('LongitudeField', PType.string, def: ''),
      PropDesc('TitleField', PType.string, def: ''),
      PropDesc('TileUrl', PType.string, def: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'),
      PropDesc('Attribution', PType.string, def: '© OpenStreetMap'),
      PropDesc('UserAgentPackageName', PType.string, def: ''),
      PropDesc('Interactive', PType.boolean, def: true),
    ],
    events: ['OnMarkerClick', 'OnMapClick'],
  ),
  CompMeta(
    type: 'TAudioPlayer',
    page: 'Additional',
    baseName: 'AudioPlayer',
    width: 340,
    height: 110,
    unit: 'audio',
    hint: 'Leitor de áudio (unidade opcional: acrescenta o just_audio ao projeto)',
    props: [
      ..._geom, ..._common,
      PropDesc('Url', PType.string, def: ''),
      PropDesc('Title', PType.string, def: ''),
      PropDesc('AutoPlay', PType.boolean, def: false),
      PropDesc('ShowSpeed', PType.boolean, def: true),
      PropDesc('SkipSeconds', PType.integer, def: 15),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnStateChange'],
  ),
  CompMeta(
    type: 'TListView',
    page: 'Additional',
    baseName: 'ListView',
    width: 320,
    height: 240,
    hint: 'Lista ligada a dados (itens TListItem em código, ou Lines no inspetor)',
    props: [
      ..._geom, ..._common,
      PropDesc('Lines', PType.strings, def: <String>[]),
      PropDesc('EmptyText', PType.string, def: ''),
      PropDesc('Separators', PType.boolean, def: true),
      PropDesc('Dense', PType.boolean, def: false),
      PropDesc('ShowChevron', PType.boolean, def: true),
      PropDesc('Reorderable', PType.boolean, def: false),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnItemClick', 'OnReorder', 'OnSwipeLeft', 'OnSwipeRight'],
  ),
  CompMeta(
    type: 'TBlocksView',
    page: 'Additional',
    baseName: 'BlocksView',
    width: 320,
    height: 200,
    hint: 'Conteúdo rico em blocos (parágrafo, título, citação, lista, imagem)',
    props: [
      ..._geom, ..._common,
      PropDesc('Lines', PType.strings, def: <String>[]),
      PropDesc('Gap', PType.number, def: 10),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
  ),
  CompMeta(
    type: 'TWidgetHost',
    page: 'Additional',
    baseName: 'WidgetHost',
    width: 320,
    height: 240,
    hint: 'Mostra um widget Flutter (escrito em WidgetCode ou posto em código no builder)',
    container: true,
    flow: true,
    props: [
      ..._geom, ..._common,
      PropDesc('WidgetCode', PType.string, def: ''),
      PropDesc('Imports', PType.strings, def: <String>[], designOnly: true),
      PropDesc('Slots', PType.strings, def: <String>[], designOnly: true),
      PropDesc('AutoSize', PType.boolean, def: false),
      PropDesc('ContentWidth', PType.boolean, def: false),
    ],
  ),
  CompMeta(
    type: 'TNavigationRail',
    page: 'Layout',
    baseName: 'NavigationRail',
    width: 80,
    height: 400,
    container: true,
    hint: 'Faixa lateral de navegação com ícones, rótulos e indicador de seleção',
    props: [
      ..._geom, ..._common,
      PropDesc('ItemIndex', PType.integer, def: 0),
      PropDesc('LabelType', PType.enumeration, def: 'rlNone', enumType: 'TRailLabelType'),
      PropDesc('GroupAlignment', PType.enumeration, def: 'gaTop', enumType: 'TRailGroupAlignment'),
      PropDesc('Extended', PType.boolean, def: false),
      PropDesc('Leading', PType.component, enumType: 'TControl'),
      PropDesc('Trailing', PType.component, enumType: 'TControl'),
      PropDesc('UseIndicator', PType.boolean, def: true),
      PropDesc('IndicatorColor', PType.color, def: 'clDefault'),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TNavigationBar',
    page: 'Layout',
    baseName: 'NavigationBar',
    width: 400,
    height: 80,
    container: true,
    hint: 'Barra de navegação (em baixo no telemóvel, em cima nos ecrãs largos)',
    props: [
      ..._geom, ..._common,
      PropDesc('ItemIndex', PType.integer, def: 0),
      PropDesc('WideBreakpoint', PType.number, def: 1000),
      PropDesc('MoveToTopWhenWide', PType.boolean, def: true),
      PropDesc('WideStyle', PType.boolean, def: true),
      PropDesc('Style', PType.enumeration, def: 'nbBar', enumType: 'TNavBarStyle'),
      PropDesc('RailLabels', PType.boolean, def: false),
      PropDesc('Header', PType.string, def: ''),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TFormHost',
    page: 'Layout',
    baseName: 'FormHost',
    width: 320,
    height: 400,
    hint: 'Mostra outro formulário dentro deste (escolhido em código)',
    props: [..._geom, ..._common],
  ),
  // ---- Layout (os filhos ficam por ordem, sem Left/Top: ecrãs que se adaptam)
  CompMeta(
    type: 'TFlowPanel',
    page: 'Layout',
    baseName: 'FlowPanel',
    width: 240,
    height: 120,
    container: true,
    flow: true,
    hint: 'Painel que dispõe os filhos em coluna, em linha ou no rodapé de um formulário Material',
    props: [
      ..._geom, ..._common, ..._byWidth,
      PropDesc('Direction', PType.enumeration, def: 'fdColumn', enumType: 'TFlowDirection'),
      PropDesc('Wrap', PType.boolean, def: false),
      PropDesc('RunGap', PType.number, def: -1),
      PropDesc('Justify', PType.enumeration, def: 'fjStart', enumType: 'TFlowJustify'),
      PropDesc('Footer', PType.enumeration, def: 'ffNone', enumType: 'TFlowFooter'),
      PropDesc('OverflowBar', PType.boolean, def: false),
      ..._flow,
      PropDesc('MaterialCard', PType.boolean, def: false),
      PropDesc('MinHeight', PType.number, def: 0),
      PropDesc('AutoSize', PType.boolean, def: true),
      PropDesc('ContentWidth', PType.boolean, def: false),
      ..._box,
      ..._background,
      _scaleContent,
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TGridPanel',
    page: 'Layout',
    baseName: 'GridPanel',
    width: 320,
    height: 200,
    container: true,
    flow: true,
    hint: 'Grelha que muda o número de colunas com a largura do ecrã',
    props: [
      ..._geom, ..._common, ..._byWidth,
      PropDesc('ColumnsPhone', PType.integer, def: 2),
      PropDesc('ColumnsTablet', PType.integer, def: 3),
      PropDesc('ColumnsDesktop', PType.integer, def: 4),
      PropDesc('MinItemWidth', PType.number, def: 0),
      PropDesc('ItemHeight', PType.number, def: 0),
      PropDesc('CenterItems', PType.boolean, def: false),
      ..._flow,
      PropDesc('AutoSize', PType.boolean, def: true),
      ..._box,
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TScrollBox',
    page: 'Layout',
    baseName: 'ScrollBox',
    width: 320,
    height: 240,
    container: true,
    flow: true,
    hint: 'Área que desliza na vertical, com os filhos em coluna',
    props: [
      ..._geom, ..._common,
      ..._flow,
      ..._box,
      PropDesc('Horizontal', PType.boolean, def: false),
    ],
    events: ['OnRefresh'],
  ),
  CompMeta(
    type: 'TScrollHeader',
    page: 'Layout',
    baseName: 'ScrollHeader',
    width: 320,
    height: 112,
    container: true,
    flow: true,
    hint: 'Cabeçalho que recolhe, dentro de um TScrollBox (o SliverAppBar); os filhos são as ações',
    props: [
      ..._geom, ..._common,
      PropDesc('Caption', PType.string, def: ''),
      PropDesc('Kind', PType.enumeration, def: 'shSmall', enumType: 'TScrollHeaderKind'),
      PropDesc('FlexibleTitle', PType.boolean, def: false),
      PropDesc('FlexibleColor', PType.color, def: 'clDefault'),
      PropDesc('FlexibleColor2', PType.color, def: 'clDefault'),
      PropDesc('BackgroundPicture', PType.picture, def: ''),
      PropDesc('CollapseMode', PType.enumeration, def: 'cmParallax', enumType: 'TCollapseMode'),
      PropDesc('Pinned', PType.boolean, def: false),
      PropDesc('Floating', PType.boolean, def: false),
      PropDesc('Snap', PType.boolean, def: false),
      PropDesc('ExpandedHeight', PType.number, def: 0),
      PropDesc('BackButton', PType.boolean, def: false),
      PropDesc('Gap', PType.number, def: 8),
    ],
  ),
  CompMeta(
    type: 'TScrollSection',
    page: 'Layout',
    baseName: 'ScrollSection',
    width: 320,
    height: 160,
    container: true,
    flow: true,
    hint: 'Secção de um TScrollBox: um bloco ou uma lista preguiçosa (os slivers)',
    props: [
      ..._geom, ..._common,
      PropDesc('Kind', PType.enumeration, def: 'ssBox', enumType: 'TSectionKind'),
      PropDesc('Columns', PType.integer, def: 2),
      PropDesc('MinItemWidth', PType.number, def: 0),
      PropDesc('ItemHeight', PType.number, def: 0),
      ..._flow,
      ..._box,
    ],
  ),
  CompMeta(
    type: 'TLayoutBox',
    page: 'Layout',
    baseName: 'LayoutBox',
    width: 320,
    height: 200,
    container: true,
    flow: true,
    hint: 'O LayoutBuilder: os filhos escolhem-se pela largura da caixa (VisibleFromWidth/UntilWidth)',
    props: [
      ..._geom, ..._common,
      ..._flow,
      ..._box,
    ],
    events: ['OnLayout'],
  ),
  CompMeta(
    type: 'TLayerPanel',
    page: 'Layout',
    baseName: 'LayerPanel',
    width: 320,
    height: 200,
    container: true,
    hint: 'Painel de camadas (o Stack): os filhos uns por cima dos outros, o primeiro por baixo',
    props: [
      ..._geom, ..._common,
      PropDesc('Alignment', PType.enumeration, def: 'laTopLeft', enumType: 'TLayerAlign'),
      PropDesc('Fit', PType.enumeration, def: 'lfLoose', enumType: 'TLayerFit'),
      PropDesc('ClipLayers', PType.boolean, def: true),
      ..._box,
      ..._background,
    ],
  ),
  CompMeta(
    type: 'TDrawer',
    page: 'Layout',
    baseName: 'Drawer',
    width: 304,
    height: 480,
    container: true,
    flow: true,
    hint: 'Gaveta lateral: abre pelo botão de menu da barra (como o Drawer do Flutter)',
    props: [
      PropDesc('Left', PType.integer, def: 0),
      PropDesc('Top', PType.integer, def: 0),
      PropDesc('Width', PType.integer, def: 304),
      PropDesc('Height', PType.integer, def: 480),
      PropDesc('Align', PType.enumeration, def: 'alNone', enumType: 'TAlign'),
      PropDesc('Side', PType.enumeration, def: 'dsStart', enumType: 'TDrawerSide'),
      PropDesc('Inline', PType.boolean, def: false),
      PropDesc('Visible', PType.boolean, def: true),
      PropDesc('Color', PType.color, def: 'clDefault'),
      ..._flow,
    ],
  ),
  CompMeta(
    type: 'TTreeView',
    page: 'Additional',
    baseName: 'TreeView',
    width: 220,
    height: 240,
    unit: 'tree',
    hint: 'Árvore de nós em texto com recuo ou em código (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Items', PType.strings, def: <String>[]),
      PropDesc('Indent', PType.number, def: 20),
      PropDesc('RowHeight', PType.number, def: 40),
      PropDesc('ShowLines', PType.boolean, def: true),
      PropDesc('ShowCheckBoxes', PType.boolean, def: false),
      PropDesc('ExpandLevel', PType.integer, def: 0),
    ],
    events: ['OnChange', 'OnExpanded', 'OnCollapsed', 'OnNodeClick', 'OnCheck'],
  ),
  CompMeta(
    type: 'TDialog',
    page: 'Layout',
    baseName: 'Dialog',
    width: 320,
    height: 200,
    container: true,
    flow: true,
    unit: 'dialogs',
    hint: 'Caixa de diálogo: os filhos são o conteúdo; abre com showModal (unidade opcional, sem pacotes)',
    props: [
      PropDesc('Left', PType.integer, def: 0),
      PropDesc('Top', PType.integer, def: 0),
      PropDesc('Width', PType.integer, def: 320),
      PropDesc('Height', PType.integer, def: 200),
      PropDesc('Visible', PType.boolean, def: true),
      PropDesc('Color', PType.color, def: 'clDefault'),
      _caption,
      _captionKey,
      PropDesc('Kind', PType.enumeration, def: 'dkAlert', enumType: 'TDialogKind'),
      PropDesc('Buttons', PType.strings, def: <String>[]),
      PropDesc('Dismissible', PType.boolean, def: true),
      PropDesc('MaxWidth', PType.number, def: 560),
      PropDesc('ScrollContent', PType.boolean, def: true),
      ..._flow,
    ],
    events: ['OnShow', 'OnClose', 'OnButtonClick'],
  ),
  CompMeta(
    type: 'TBottomSheet',
    page: 'Layout',
    baseName: 'BottomSheet',
    width: 360,
    height: 220,
    container: true,
    flow: true,
    unit: 'dialogs',
    hint: 'Folha que sobe do fundo: os filhos são o conteúdo; abre com showModal (unidade opcional, sem pacotes)',
    props: [
      PropDesc('Left', PType.integer, def: 0),
      PropDesc('Top', PType.integer, def: 0),
      PropDesc('Width', PType.integer, def: 360),
      PropDesc('Height', PType.integer, def: 220),
      PropDesc('Visible', PType.boolean, def: true),
      PropDesc('Color', PType.color, def: 'clDefault'),
      _caption,
      _captionKey,
      PropDesc('Modal', PType.boolean, def: true),
      PropDesc('Dismissible', PType.boolean, def: true),
      PropDesc('DragHandle', PType.boolean, def: true),
      PropDesc('SheetHeightFactor', PType.number, def: 0),
      PropDesc('Draggable', PType.boolean, def: true),
      PropDesc('UseSafeArea', PType.boolean, def: true),
      ..._flow,
    ],
    events: ['OnShow', 'OnClose'],
  ),
  CompMeta(
    type: 'TListSection',
    page: 'Layout',
    baseName: 'ListSection',
    width: 320,
    height: 180,
    container: true,
    flow: true,
    hint: 'Secção de lista do iOS com cabeçalho, linhas e rodapé',
    props: [
      ..._geom, ..._common,
      PropDesc('InsetGrouped', PType.boolean, def: false),
      PropDesc('FormStyle', PType.boolean, def: false),
      PropDesc('Header', PType.string, def: ''),
      PropDesc('Footer', PType.string, def: ''),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
  ),
  CompMeta(
    type: 'TExpander',
    page: 'Layout',
    baseName: 'Expander',
    width: 320,
    height: 160,
    container: true,
    flow: true,
    nameProp: 'Caption',
    hint: 'Painel recolhível: tocar no cabeçalho abre ou fecha o conteúdo',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Caption', PType.string, def: ''),
      _captionKey,
      PropDesc('Icon', PType.icon, def: ''),
      PropDesc('Expanded', PType.boolean, def: true),
      ..._flow,
      PropDesc('AutoSize', PType.boolean, def: true),
      ..._box,
    ],
    events: ['OnChange'],
  ),
  // ---- Data
  CompMeta(
    type: 'TMemTable',
    page: 'Data',
    baseName: 'MemTable',
    nonVisual: true,
    kinds: ['TDataSet'],
    hint: 'Tabela em memória (registos em JSON ou postos em código), guardada num ficheiro com o FileName',
    props: [
      PropDesc('JsonData', PType.string, def: ''),
      PropDesc('FileName', PType.string, def: ''),
      PropDesc('FilterText', PType.string, def: ''),
      PropDesc('AutoSave', PType.boolean, def: true),
      PropDesc('Active', PType.boolean, def: true),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
    events: ['OnAfterOpen', 'OnAfterScroll', 'OnAfterPost', 'OnAfterDelete', 'OnError'],
  ),
  CompMeta(
    type: 'TDataSource',
    page: 'Data',
    baseName: 'DataSource',
    nonVisual: true,
    hint: 'Liga um conjunto de dados aos controlos',
    props: [
      PropDesc('DataSet', PType.component, enumType: 'TDataSet'),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
  ),
  CompMeta(
    type: 'TDBText',
    page: 'Data',
    baseName: 'DbText',
    width: 120,
    height: 20,
    kinds: ['TLabel'],
    hint: 'Texto ligado a um campo',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('DataField', PType.string, def: ''),
      PropDesc('DateFormat', PType.string, def: ''),
      PropDesc('Alignment', PType.enumeration,
          def: 'taLeftJustify', enumType: 'TAlignment'),
      PropDesc('WordWrap', PType.boolean, def: false),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TDBEdit',
    page: 'Data',
    baseName: 'DbEdit',
    width: 150,
    height: 32,
    kinds: ['TEdit'],
    hint: 'Caixa de texto ligada a um campo',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('DataField', PType.string, def: ''),
      PropDesc('TextHint', PType.string, def: ''),
      PropDesc('ReadOnly', PType.boolean, def: false),
      PropDesc('KeyboardType', PType.enumeration, def: 'ktText', enumType: 'TKeyboardType'),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnChange', 'OnSubmit'],
  ),
  CompMeta(
    type: 'TDBImage',
    page: 'Data',
    baseName: 'DbImage',
    width: 105,
    height: 105,
    kinds: ['TImage'],
    unit: 'dbcontrols',
    hint: 'Imagem de um campo binário do registo atual',
    props: [
      ..._geom, ..._common,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('DataField', PType.string, def: ''),
      PropDesc('Fit', PType.enumeration, def: 'ifAuto', enumType: 'TImageFit'),
      PropDesc('BorderRadius', PType.number, def: 0),
      PropDesc('AutoSize', PType.boolean, def: false),
      PropDesc('HideWhenEmpty', PType.boolean, def: false),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TDBRadioGroup',
    page: 'Data',
    baseName: 'DbRadioGroup',
    width: 185,
    height: 105,
    nameProp: 'Caption',
    kinds: ['TRadioGroup'],
    unit: 'dbcontrols',
    hint: 'Grupo de opções ligado a um campo do registo atual',
    props: [
      ..._geom, ..._common, ..._font, _caption, _captionKey,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('DataField', PType.string, def: ''),
      PropDesc('Items', PType.strings, def: <String>[]),
      PropDesc('Values', PType.strings, def: <String>[]),
      PropDesc('Columns', PType.integer, def: 1),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TDBDateEdit',
    page: 'Data',
    baseName: 'DbDateEdit',
    width: 180,
    height: 32,
    kinds: ['TDateEdit'],
    unit: 'dbcontrols',
    hint: 'Calendário ligado a um campo de data do registo atual',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('DataField', PType.string, def: ''),
      PropDesc('FirstDate', PType.string, def: ''),
      PropDesc('LastDate', PType.string, def: ''),
      PropDesc('TextHint', PType.string, def: ''),
      PropDesc('ReadOnly', PType.boolean, def: false),
      PropDesc('AllowClear', PType.boolean, def: true),
      PropDesc('ErrorText', PType.string, def: ''),
      PropDesc('HelperText', PType.string, def: ''),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TDBCheckBox',
    page: 'Data',
    baseName: 'DbCheckBox',
    width: 130,
    height: 24,
    nameProp: 'Caption',
    kinds: ['TCheckBox'],
    unit: 'dbcontrols',
    hint: 'Caixa de verificação ligada a um campo (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common, ..._font, _caption, _captionKey,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('DataField', PType.string, def: ''),
      PropDesc('ValueChecked', PType.string, def: 'true'),
      PropDesc('ValueUnchecked', PType.string, def: 'false'),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TEditableRows',
    page: 'Data',
    baseName: 'EditableRows',
    width: 400,
    height: 240,
    unit: 'dbcontrols',
    hint: 'Linhas editáveis ligadas a um conjunto de dados, com validação por linha (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('Columns', PType.strings, def: <String>[]),
      PropDesc('ReadOnly', PType.boolean, def: false),
    ],
    events: ['OnValidateRow', 'OnCommit'],
  ),
  CompMeta(
    type: 'TDBMemo',
    page: 'Data',
    baseName: 'DbMemo',
    width: 185,
    height: 90,
    kinds: ['TMemo'],
    unit: 'dbcontrols',
    hint: 'Memo ligado a um campo de texto (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('DataField', PType.string, def: ''),
      PropDesc('TextHint', PType.string, def: ''),
      PropDesc('LabelText', PType.string, def: ''),
      PropDesc('ReadOnly', PType.boolean, def: false),
      PropDesc('MaxLength', PType.integer, def: 0),
      PropDesc('ErrorText', PType.string, def: ''),
      PropDesc('HelperText', PType.string, def: ''),
      PropDesc('AutoSize', PType.boolean, def: false),
      PropDesc('MinLines', PType.integer, def: 3),
      PropDesc('MaxLines', PType.integer, def: 0),
      PropDesc('ShowCounter', PType.boolean, def: false),
      PropDesc('FlutterMetrics', PType.boolean, def: false),
      ..._fieldM3,
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TDBComboBox',
    page: 'Data',
    baseName: 'DbComboBox',
    width: 150,
    height: 32,
    kinds: ['TComboBox'],
    unit: 'dbcontrols',
    hint: 'Lista pendente ligada a um campo de texto (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('DataField', PType.string, def: ''),
      PropDesc('Items', PType.strings, def: <String>[]),
      PropDesc('TextHint', PType.string, def: ''),
      PropDesc('Label', PType.string, def: ''),
      PropDesc('Searchable', PType.boolean, def: false),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TDBLookupComboBox',
    page: 'Data',
    baseName: 'DbLookupComboBox',
    width: 150,
    height: 32,
    kinds: ['TComboBox'],
    unit: 'dbcontrols',
    hint: 'Lista pendente que mostra outra tabela e guarda a chave (unidade opcional, sem pacotes)',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('DataField', PType.string, def: ''),
      PropDesc('ListSource', PType.component, enumType: 'TDataSource'),
      PropDesc('ListField', PType.string, def: ''),
      PropDesc('KeyField', PType.string, def: ''),
      PropDesc('TextHint', PType.string, def: ''),
      PropDesc('Label', PType.string, def: ''),
      PropDesc('Searchable', PType.boolean, def: false),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TDBListView',
    page: 'Data',
    baseName: 'DbListView',
    width: 320,
    height: 240,
    kinds: ['TListView'],
    hint: 'Lista ligada a dados: um item por registo',
    props: [
      ..._geom, ..._common,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('TitleField', PType.string, def: ''),
      PropDesc('SubtitleField', PType.string, def: ''),
      PropDesc('ImageField', PType.string, def: ''),
      PropDesc('TrailingField', PType.string, def: ''),
      PropDesc('EmptyText', PType.string, def: ''),
      PropDesc('Separators', PType.boolean, def: true),
      PropDesc('Dense', PType.boolean, def: false),
      PropDesc('ShowChevron', PType.boolean, def: true),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnItemClick'],
  ),
  CompMeta(
    type: 'TDBGrid',
    page: 'Data',
    baseName: 'DbGrid',
    width: 400,
    height: 200,
    hint: 'Grelha ligada a dados: uma linha por registo, com cor ou ícone por célula',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('Columns', PType.strings, def: <String>[]),
      PropDesc('DefaultColWidth', PType.number, def: 100),
      PropDesc('RowHeight', PType.number, def: 32),
      PropDesc('ShowHeader', PType.boolean, def: true),
    ],
    events: ['OnCellClick'],
  ),
  CompMeta(
    type: 'TItemList',
    page: 'Data',
    baseName: 'ItemList',
    width: 320,
    height: 320,
    container: true,
    flow: true,
    hint: 'Lista com modelo de item: os filhos são um item, repetido por registo (ou em código)',
    props: [
      ..._geom, ..._common,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('ItemCount', PType.integer, def: 0),
      PropDesc('ItemTemplateName', PType.string, def: ''),
      PropDesc('Separator', PType.enumeration, def: 'isNone', enumType: 'TItemSeparator'),
      PropDesc('SeparatorSize', PType.number, def: 8),
      PropDesc('DesignCount', PType.integer, def: 3),
      ..._flow,
      ..._box,
    ],
  ),
  CompMeta(
    type: 'TItemGrid',
    page: 'Data',
    baseName: 'ItemGrid',
    width: 360,
    height: 360,
    container: true,
    flow: true,
    hint: 'Grelha com modelo de item: os filhos são uma célula, repetida por registo (ou em código)',
    props: [
      ..._geom, ..._common,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('ItemCount', PType.integer, def: 0),
      PropDesc('ItemTemplateName', PType.string, def: ''),
      PropDesc('Columns', PType.integer, def: 2),
      PropDesc('MinItemWidth', PType.number, def: 0),
      PropDesc('ItemHeight', PType.number, def: 0),
      PropDesc('Spacing', PType.number, def: 8),
      PropDesc('RunSpacing', PType.number, def: -1),
      PropDesc('ItemAspectRatio', PType.number, def: 0),
      PropDesc('MaxItemWidth', PType.number, def: 0),
      PropDesc('DesignCount', PType.integer, def: 6),
      ..._flow,
      ..._box,
    ],
  ),
  CompMeta(
    type: 'TDBNavigator',
    page: 'Data',
    baseName: 'DbNavigator',
    width: 340,
    height: 44,
    hint: 'Botões para navegar e editar os dados',
    props: [
      ..._geom, ..._common,
      PropDesc('DataSource', PType.component, enumType: 'TDataSource'),
      PropDesc('VisibleButtons', PType.strings, def: <String>[]),
      PropDesc('ConfirmDelete', PType.boolean, def: true),
    ],
  ),
  CompMeta(
    type: 'TRESTClient',
    page: 'Data',
    baseName: 'RestClient',
    nonVisual: true,
    unit: 'rest',
    hint: 'Servidor de uma API REST (unidade opcional: http)',
    props: [
      PropDesc('BaseUrl', PType.string, def: ''),
      PropDesc('Headers', PType.strings, def: <String>[]),
      PropDesc('Timeout', PType.integer, def: 30),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
  ),
  CompMeta(
    type: 'TRESTRequest',
    page: 'Data',
    baseName: 'RestRequest',
    nonVisual: true,
    unit: 'rest',
    hint: 'Pedido a uma API REST; a resposta pode encher um conjunto de dados',
    props: [
      PropDesc('Client', PType.component, enumType: 'TRESTClient'),
      PropDesc('Method', PType.enumeration, def: 'rmGET', enumType: 'TRESTMethod'),
      PropDesc('Resource', PType.string, def: ''),
      PropDesc('Params', PType.strings, def: <String>[]),
      PropDesc('Headers', PType.strings, def: <String>[]),
      PropDesc('Body', PType.string, def: ''),
      PropDesc('DataSet', PType.component, enumType: 'TDataSet'),
      PropDesc('RootElement', PType.string, def: ''),
      PropDesc('RaiseOnError', PType.boolean, def: true),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
    events: ['OnAfterExecute', 'OnError'],
  ),
  CompMeta(
    type: 'TSupabaseConnection',
    page: 'Data',
    baseName: 'SupabaseConnection',
    nonVisual: true,
    unit: 'rest',
    hint: 'Ligação a um projeto Supabase (endereço e chave pública)',
    props: [
      PropDesc('Url', PType.string, def: ''),
      PropDesc('AnonKey', PType.string, def: ''),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
  ),
  CompMeta(
    type: 'TSupabaseStorage',
    page: 'Data',
    baseName: 'SupabaseStorage',
    nonVisual: true,
    unit: 'rest',
    hint: 'Envio de ficheiros ao armazenamento do Supabase (caminho, tipo e tamanho conferidos)',
    props: [
      PropDesc('Connection', PType.component, enumType: 'TSupabaseConnection'),
      PropDesc('Bucket', PType.string, def: ''),
      PropDesc('AllowedMimeTypes', PType.strings, def: <String>[]),
      PropDesc('MaxBytes', PType.integer, def: 10485760),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
    events: ['OnComplete', 'OnError'],
  ),
  CompMeta(
    type: 'TSupabaseTable',
    page: 'Data',
    baseName: 'SupabaseTable',
    nonVisual: true,
    unit: 'rest',
    kinds: ['TDataSet'],
    hint: 'Tabela do Supabase como conjunto de dados (ler, gravar, apagar)',
    props: [
      PropDesc('Connection', PType.component, enumType: 'TSupabaseConnection'),
      PropDesc('TableName', PType.string, def: ''),
      PropDesc('Select', PType.string, def: '*'),
      PropDesc('Filter', PType.string, def: ''),
      PropDesc('OrderBy', PType.string, def: ''),
      PropDesc('Limit', PType.integer, def: 0),
      PropDesc('Offset', PType.integer, def: 0),
      PropDesc('PrimaryKey', PType.string, def: 'id'),
      PropDesc('FilterText', PType.string, def: ''),
      PropDesc('Active', PType.boolean, def: true),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
    events: ['OnAfterOpen', 'OnAfterScroll', 'OnAfterPost', 'OnAfterDelete', 'OnError'],
  ),
  // ---- System
  CompMeta(
    type: 'TTimer',
    page: 'System',
    baseName: 'Timer',
    nonVisual: true,
    hint: 'Temporizador (não visual)',
    props: [
      PropDesc('Interval', PType.integer, def: 1000),
      PropDesc('Enabled', PType.boolean, def: true),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
    events: ['OnTimer'],
  ),
  CompMeta(
    type: 'TTextos',
    page: 'System',
    baseName: 'Textos',
    nonVisual: true,
    hint: 'Os textos do código numa língua (texto=tradução), para TTextos.tr() e TTextos.trf()',
    props: [
      PropDesc('Lang', PType.string, def: 'en'),
      PropDesc('Items', PType.strings, def: <String>[]),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
  ),
  CompMeta(
    type: 'TOpenDialog',
    page: 'System',
    baseName: 'OpenDialog',
    nonVisual: true,
    unit: 'files',
    hint: 'Caixa Abrir ficheiro (unidade opcional: file_picker)',
    props: [
      PropDesc('Filter', PType.string, def: ''),
      PropDesc('Title', PType.string, def: ''),
      PropDesc('Multiple', PType.boolean, def: false),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
  ),
  CompMeta(
    type: 'TSaveDialog',
    page: 'System',
    baseName: 'SaveDialog',
    nonVisual: true,
    unit: 'files',
    hint: 'Caixa Guardar ficheiro: grava os bytes que a app lhe dá (unidade opcional: file_picker)',
    props: [
      PropDesc('Title', PType.string, def: ''),
      PropDesc('FileName', PType.string, def: ''),
      PropDesc('DefaultExt', PType.string, def: ''),
      PropDesc('Filter', PType.string, def: ''),
      PropDesc('InitialDir', PType.string, def: ''),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
  ),
  CompMeta(
    type: 'TSelectDirectoryDialog',
    page: 'System',
    baseName: 'SelectDirectoryDialog',
    nonVisual: true,
    unit: 'files',
    hint: 'Caixa Escolher pasta (unidade opcional: file_picker; na web não existe)',
    props: [
      PropDesc('Title', PType.string, def: ''),
      PropDesc('InitialDir', PType.string, def: ''),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
  ),
  CompMeta(
    type: 'TLinks',
    page: 'System',
    baseName: 'Links',
    nonVisual: true,
    unit: 'links',
    hint: 'Abrir links e partilhar (unidade opcional: url_launcher e share_plus)',
    props: [
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
  ),
  CompMeta(
    type: 'TColorDialog',
    page: 'System',
    baseName: 'ColorDialog',
    nonVisual: true,
    hint: 'Caixa de escolha de cor (não visual)',
    props: [
      PropDesc('Color', PType.color, def: 'clBlack'),
      PropDesc('Title', PType.string, def: ''),
      PropDesc('OkCaption', PType.string, def: 'OK'),
      PropDesc('CancelCaption', PType.string, def: 'Cancelar'),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
  ),
  CompMeta(
    type: 'TWindowTitle',
    page: 'System',
    baseName: 'WindowTitle',
    nonVisual: true,
    unit: 'window',
    hint: 'O título da janela segue o Caption do formulário (unidade opcional: ffi)',
    props: [
      PropDesc('Title', PType.string, def: ''),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
  ),
  CompMeta(
    type: 'TAudioRecorder',
    page: 'System',
    baseName: 'AudioRecorder',
    nonVisual: true,
    unit: 'recorder',
    hint: 'Gravador de áudio do microfone (unidade opcional: record)',
    props: [
      PropDesc('MaxSeconds', PType.integer, def: 0),
      PropDesc('BitRate', PType.integer, def: 64000),
      PropDesc('Mono', PType.boolean, def: true),
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
    ],
    events: ['OnTick', 'OnStateChange'],
  ),
  CompMeta(
    type: 'TPaintBox',
    page: 'Additional',
    baseName: 'PaintBox',
    width: 200, height: 140,
    hint: 'Área de desenho livre com OnPaint',
    props: [
      ..._geom, ..._common,
    ],
    events: ['OnPaint', 'OnClick'],
  ),
  CompMeta(
    type: 'TRating',
    page: 'Additional',
    baseName: 'Rating',
    width: 240, height: 48,
    hint: 'Classificação por estrelas',
    props: [
      ..._geom, ..._common,
      PropDesc('StarCount', PType.integer, def: 5),
      PropDesc('Value', PType.integer, def: 0),
      PropDesc('ReadOnly', PType.boolean, def: false),
      PropDesc('StarColor', PType.color, def: 'clDefault'),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'TStepper',
    page: 'Layout',
    baseName: 'Stepper',
    width: 320, height: 300,
    hint: 'Assistente por passos',
    props: [
      ..._geom, ..._common,
      PropDesc('Items', PType.strings, def: <String>[]),
      PropDesc('Descriptions', PType.strings, def: <String>[]),
      PropDesc('ItemIndex', PType.integer, def: 0),
    ],
    events: ['OnChange', 'OnFinish'],
  ),
  CompMeta(
    type: 'TCalendar',
    page: 'Additional',
    baseName: 'Calendar',
    width: 340, height: 330,
    hint: 'Calendário mensal no formulário',
    props: [
      ..._geom, ..._common,
      PropDesc('DateText', PType.string, def: ''),
      PropDesc('FirstDate', PType.string, def: ''),
      PropDesc('LastDate', PType.string, def: ''),
    ],
    events: ['OnChange'],
  ),
  CompMeta(
    type: 'THeaderControl',
    page: 'Layout',
    baseName: 'HeaderControl',
    width: 320, height: 40,
    hint: 'Cabeçalho com secções redimensionáveis',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('Sections', PType.strings, def: <String>[]),
      PropDesc('SectionWidth', PType.number, def: 120),
      PropDesc('Resizable', PType.boolean, def: true),
    ],
    events: ['OnSectionClick', 'OnSectionResize'],
  ),
  CompMeta(
    type: 'TCheckGroup',
    page: 'Standard',
    baseName: 'CheckGroup',
    width: 240, height: 180,
    nameProp: 'Caption',
    hint: 'Grupo de caixas de seleção',
    props: [
      ..._geom, ..._common, ..._font, _caption, _captionKey,
      PropDesc('Items', PType.strings, def: <String>[]),
      PropDesc('CheckedIndices', PType.string, def: ''),
      PropDesc('Columns', PType.integer, def: 1),
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnClick'],
  ),
  CompMeta(
    type: 'TSplitter',
    page: 'Layout',
    baseName: 'Splitter',
    width: 8, height: 180,
    hint: 'Divisor ajustável entre painéis',
    props: [
      ..._geom, ..._common,
      PropDesc('MinSize', PType.integer, def: 24),
      PropDesc('MaxSize', PType.integer, def: 0),
    ],
    events: ['OnMoved'],
  ),
  CompMeta(
    type: 'TToolBar',
    page: 'Layout',
    baseName: 'ToolBar',
    width: 320, height: 64,
    container: true, flow: true,
    hint: 'Barra de ferramentas com deslocamento',
    props: [
      ..._geom, ..._common,
      PropDesc('Vertical', PType.boolean, def: false),
      PropDesc('Gap', PType.number, def: 8),
      PropDesc('Padding', PType.number, def: 8),
    ],
    events: [],
  ),
  CompMeta(
    type: 'TStatusBar',
    page: 'Layout',
    baseName: 'StatusBar',
    width: 320, height: 32,
    hint: 'Barra de estado com texto ou painéis',
    props: [
      ..._geom, ..._common, ..._font, _caption, _captionKey,
      PropDesc('Panels', PType.strings, def: <String>[]),
    ],
    events: ['OnPanelClick'],
  ),
  CompMeta(
    type: 'TActionList',
    page: 'System',
    baseName: 'ActionList',
    width: 32, height: 32,
    nonVisual: true,
    hint: 'Lista de ações e atalhos do formulário',
    props: [
      PropDesc('Left', PType.integer, def: 0, designOnly: true),
      PropDesc('Top', PType.integer, def: 0, designOnly: true),
      PropDesc('Items', PType.strings, def: <String>[]),
      PropDesc('Enabled', PType.boolean, def: true),
    ],
    events: ['OnExecute'],
  ),
  CompMeta(
    type: 'TMaskEdit',
    page: 'Standard',
    baseName: 'MaskEdit',
    width: 180, height: 36,
    nameProp: 'Text',
    hint: 'Campo de texto com máscara de entrada',
    props: [
      ..._geom, ..._common, ..._font,
      PropDesc('EditMask', PType.string, def: ''),
      PropDesc('Text', PType.string, def: ''),
      PropDesc('TextHint', PType.string, def: ''),
      PropDesc('LabelText', PType.string, def: ''),
      PropDesc('KeyboardType', PType.enumeration, def: 'ktText', enumType: 'TKeyboardType'),
      PropDesc('ReadOnly', PType.boolean, def: false),
      PropDesc('MaxLength', PType.integer, def: 0),
      PropDesc('ShowCounter', PType.boolean, def: false),
      PropDesc('ErrorText', PType.string, def: ''),
      PropDesc('HelperText', PType.string, def: ''),
      PropDesc('PrefixIcon', PType.icon, def: ''),
      PropDesc('SuffixIcon', PType.icon, def: ''),
      PropDesc('FlutterMetrics', PType.boolean, def: false),
      ..._fieldM3,
      PropDesc('AutoSize', PType.boolean, def: true),
    ],
    events: ['OnChange', 'OnSubmit', 'OnSuffixClick'],
  ),
  CompMeta(
    type: 'TPageScroller',
    page: 'Layout',
    baseName: 'PageScroller',
    width: 320, height: 68,
    container: true, flow: true,
    hint: 'Faixa de controlos com setas de deslocamento',
    props: [
      ..._geom, ..._common,
      PropDesc('Direction', PType.enumeration, def: 'fdRow', enumType: 'TFlowDirection'),
      PropDesc('Gap', PType.number, def: 8),
      PropDesc('Padding', PType.number, def: 8),
      PropDesc('Step', PType.number, def: 120),
    ],
    events: [],
  ),
  CompMeta(
    type: 'TAnimatedPanel',
    page: 'Layout',
    baseName: 'AnimatedPanel',
    width: 240,
    height: 120,
    container: true,
    hint: 'Painel com transições de tamanho, cor, opacidade e conteúdo',
    props: [
      ..._geom, ..._appearance, ..._byWidth,
      PropDesc('Duration', PType.integer, def: 300),
      PropDesc('Curve', PType.enumeration, def: 'pcLinear', enumType: 'TPanelCurve'),
      PropDesc('Padding', PType.number, def: 0),
    ],
  ),
];

const formMeta = CompMeta(
  type: 'TForm',
  page: '',
  baseName: 'Form',
  props: [
    PropDesc('Caption', PType.string, def: ''),
    PropDesc('CaptionKey', PType.string, def: ''),
    PropDesc('Width', PType.integer, def: 480),
    PropDesc('Height', PType.integer, def: 360),
    PropDesc('Color', PType.color, def: 'clDefault'),
    PropDesc('TitleBar', PType.boolean, def: true),
    PropDesc('TitleBarHeight', PType.integer, def: 44),
    PropDesc('LargeTitle', PType.enumeration, def: 'ltNone', enumType: 'TLargeTitle'),
    PropDesc('PageStyle', PType.enumeration, def: 'psMaterial', enumType: 'TPageStyle'),
    PropDesc('IosLargeTitle', PType.boolean, def: false),
    PropDesc('AutoScroll', PType.boolean, def: true),
    PropDesc('DialogAutoHeight', PType.boolean, def: false),
    PropDesc('DialogContentWidth', PType.boolean, def: false),
  ],
  events: ['OnCreate', 'OnShow', 'OnClose', 'OnCloseQuery', 'OnLocaleChange'],
);

/// Unidade opcional: um ficheiro do runtime e os pacotes de que precisa. Só entra
/// (em lib/rad/ e no pubspec) nos projetos que usam um dos seus componentes.
class RadUnit {
  const RadUnit(this.file, this.packages, {this.extra = const [], this.androidQueries = const []});
  final String file;
  final Map<String, String> packages;

  /// As intenções que a unidade abre noutras apps, para o bloco `<queries>` do AndroidManifest.xml
  /// (o Android 11+ só deixa ver as apps que respondem às intenções declaradas aqui).
  final List<AndroidQuery> androidQueries;

  /// Outros ficheiros da unidade, que o [file] importa (por ex. a parte que só compila
  /// numa plataforma). Vão com ele para lib/rad/.
  final List<String> extra;

  /// Todos os ficheiros da unidade, o principal primeiro.
  List<String> get files => [file, ...extra];
}

const radUnits = <String, RadUnit>{
  'audio': RadUnit('dartrad_audio.dart', {'just_audio': '^0.10.6', 'just_audio_windows': '^0.2.4'}),
  'files': RadUnit('dartrad_files.dart', {'file_picker': '^13.3.3'}),
  'recorder': RadUnit('dartrad_recorder.dart', {'record': '^7.2.0'}),
  'rest': RadUnit('dartrad_rest.dart', {'http': '^1.6.0'}),
  'map': RadUnit('dartrad_map.dart', {'flutter_map': '^8.4.0', 'latlong2': '^0.10.1'}),
  'window': RadUnit('dartrad_window.dart', {'ffi': '^2.1.0'}, extra: ['dartrad_window_win.dart']),
  'visuals': RadUnit('dartrad_visuals.dart', {}),
  'inputs': RadUnit('dartrad_inputs.dart', {}),
  'dialogs': RadUnit('dartrad_dialogs.dart', {}),
  'dbcontrols': RadUnit('dartrad_dbcontrols.dart', {}),
  'tree': RadUnit('dartrad_tree.dart', {}),
  'links': RadUnit(
    'dartrad_links.dart',
    {'url_launcher': '^6.3.3', 'share_plus': '^13.3.1'},
    androidQueries: [
      (action: 'android.intent.action.VIEW', scheme: 'https'),
      (action: 'android.intent.action.DIAL', scheme: 'tel'),
      (action: 'android.intent.action.SENDTO', scheme: 'mailto'),
      (action: 'android.intent.action.VIEW', scheme: 'geo'),
    ],
  ),
};

/// Uma intenção do bloco `<queries>` do AndroidManifest.xml: a ação e o esquema dos dados.
typedef AndroidQuery = ({String action, String scheme});

/// As unidades usadas por [types] (tipos de componentes).
Set<String> unitsUsedBy(Iterable<String> types) => {for (final t in types) ?radMeta[t]?.unit};

const radPages = ['Standard', 'Additional', 'Layout', 'Data', 'System'];

/// Se um componente do tipo [type] serve onde se pede um [kind] (o TMemTable serve como
/// TDataSet).
bool compIsA(String type, String kind) {
  final meta = radMeta[type];
  if (kind == 'TControl') {
    return meta != null && !meta.nonVisual && !meta.fixed &&
        !const {'TDrawer', 'TDialog', 'TBottomSheet'}.contains(type);
  }
  return type == kind || (meta?.kinds.contains(kind) ?? false);
}

/// Os componentes cujos filhos são TMenuItem e que se editam no editor de menus.
bool isMenuType(String type) => type == 'TMainMenu' || type == 'TPopupMenu';

final Map<String, CompMeta> radMeta = {
  for (final c in radComponents) c.type: c,
};

CompMeta metaOf(String type) {
  if (type == 'TForm') return formMeta;
  final m = radMeta[type];
  if (m == null) throw ArgumentError('Componente desconhecido: $type');
  return m;
}

// -----------------------------------------------------------------------------
// Utilitários de texto
// -----------------------------------------------------------------------------

/// Os textos que levam versões por língua no inspetor ("Caption@en" no .rform; m4-importador-1-1-8).
const kTranslatableProps = {'Caption', 'Hint', 'TextHint', 'LabelText', 'HelperText', 'EmptyText', 'Subtitle', 'Label', 'Title'};

/// Se a propriedade [key] (Caption, TextHint…) aceita versões por língua.
bool isTranslatable(String key) => kTranslatableProps.contains(key);

/// O código de uma língua numa chave "Caption@en" ('en', 'pt', 'pt_br'…); outra coisa não conta.
final kLangCode = RegExp(r'^[a-z]{2,3}(_[a-z]{2,4})?$');

String lowerFirst(String s) =>
    s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);

String upperFirst(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// 'MainForm' → 'main_form', 'Form1' → 'form1'.
String snakeCase(String s) {
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    final isUpper = ch.toUpperCase() == ch && ch.toLowerCase() != ch;
    if (isUpper && i > 0 && s[i - 1] != '_') {
      final prev = s[i - 1];
      final prevLower = prev.toLowerCase() == prev && prev.toUpperCase() != prev;
      final prevDigit = RegExp(r'\d').hasMatch(prev);
      if (prevLower || prevDigit) b.write('_');
    }
    b.write(ch.toLowerCase());
  }
  return b.toString();
}

/// Texto Dart entre plicas, com os escapes necessários.
String dartQuote(String s) {
  final e = s
      .replaceAll(r'\', r'\\')
      .replaceAll("'", r"\'")
      .replaceAll(r'$', r'\$')
      .replaceAll('\r', '')
      .replaceAll('\n', r'\n');
  return "'$e'";
}

bool deepEquals(Object? a, Object? b) {
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!deepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is num && b is num) return a == b;
  return a == b;
}

const dartReserved = {
  'abstract', 'as', 'assert', 'async', 'await', 'base', 'break', 'case',
  'catch', 'class', 'const', 'continue', 'covariant', 'default', 'deferred',
  'do', 'dynamic', 'else', 'enum', 'export', 'extends', 'extension',
  'external', 'factory', 'false', 'final', 'finally', 'for', 'function',
  'get', 'hide', 'if', 'implements', 'import', 'in', 'interface', 'is',
  'late', 'library', 'mixin', 'new', 'null', 'of', 'on', 'operator', 'part',
  'required', 'rethrow', 'return', 'sealed', 'set', 'show', 'static',
  'super', 'switch', 'sync', 'this', 'throw', 'true', 'try', 'type',
  'typedef', 'var', 'void', 'when', 'while', 'with', 'yield',
};

/// Nomes que já existem no TForm e não podem ser usados por componentes.
const formMembers = {
  'name', 'caption', 'width', 'height', 'color', 'titleBar', 'autoScroll',
  'components', 'controls', 'add', 'remove', 'show', 'showModal', 'close',
  'context', 'tag', 'parent', 'className', 'modalResult', 'onCreate', 'replaceWith', 'mounted', 'widget',
  'onShow', 'onClose', 'onCloseQuery', 'canClose', 'onLocaleChange', 'mainMenu', 'findComponent', 'allComponents', 'bringToFront',
  'sendToBack', 'designWidth', 'designHeight', 'setProperty', 'loaded', 'localeChanged',
  'destroying', 'hashCode', 'runtimeType', 'toString', 'notifyListeners',
  'addListener', 'removeListener', 'dispose', 'hasListeners',
};

bool isIdentifier(String s) => RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(s);
