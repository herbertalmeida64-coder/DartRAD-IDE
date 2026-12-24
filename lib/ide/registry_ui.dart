// Ligação entre os metadados (Dart puro) e o runtime Flutter: ícones,
// criação dos componentes do designer e conversão de valores.
import 'package:flutter/material.dart';

import '../core/meta.dart';
import '../core/picture_path.dart';
import '../runtime/dartrad.dart';
import '../runtime/dartrad_audio.dart';
import '../runtime/dartrad_dbcontrols.dart';
import '../runtime/dartrad_dialogs.dart';
import '../runtime/dartrad_files.dart';
import '../runtime/dartrad_inputs.dart';
import '../runtime/dartrad_links.dart';
import '../runtime/dartrad_map.dart';
import '../runtime/dartrad_recorder.dart';
import '../runtime/dartrad_rest.dart';
import '../runtime/dartrad_tree.dart';
import '../runtime/dartrad_visuals.dart';
import '../runtime/dartrad_window.dart';
import 'material_icons.g.dart';

const Map<String, IconData> radIcons = {
  'TForm': Icons.web_asset,
  'TStatusBar': Icons.view_column_outlined,
  'TLabel': Icons.title,
  'TButton': Icons.smart_button,
  'TMaskEdit': Icons.password,
  'TEdit': Icons.input,
  'TMemo': Icons.notes,
  'TCalendar': Icons.calendar_month,
  'TDateEdit': Icons.calendar_today_outlined,
  'TTimeEdit': Icons.schedule,
  'TCheckGroup': Icons.checklist,
  'TCheckBox': Icons.check_box_outlined,
  'TListTile': Icons.view_list_outlined,
  'TComboBox': Icons.arrow_drop_down_circle_outlined,
  'TListBox': Icons.list_alt,
  'TSplitter': Icons.vertical_split,
  'TPanel': Icons.crop_square,
  'TAnimatedPanel': Icons.animation_outlined,
  'TGroupBox': Icons.select_all,
  'TSwitch': Icons.toggle_on_outlined,
  'TProgressBar': Icons.linear_scale,
  'TActivityIndicator': Icons.autorenew,
  'TRichLabel': Icons.format_color_text,
  'TDivider': Icons.horizontal_rule,
  'TRadioButton': Icons.radio_button_checked,
  'TNumberBox': Icons.pin_outlined,
  'TSearchBox': Icons.search,
  'TRichEdit': Icons.edit_note,
  'TBlocksEditor': Icons.view_agenda_outlined,
  'TSecretEdit': Icons.password,
  'TRating': Icons.star_half,
  'TTrackBar': Icons.tune,
  'TPaintBox': Icons.brush_outlined,
  'TImage': Icons.image_outlined,
  'TActionList': Icons.keyboard_alt_outlined,
  'TTimer': Icons.timer_outlined,
  'TTextos': Icons.translate,
  'TRadioGroup': Icons.radio_button_checked,
  'TStepper': Icons.format_list_numbered,
  'TPageControl': Icons.tab,
  'TTabSheet': Icons.tab_unselected,
  'THeaderControl': Icons.view_column,
  'TStringGrid': Icons.grid_on,
  'TMainMenu': Icons.menu,
  'TPopupMenu': Icons.menu_open,
  'TMenuItem': Icons.short_text,
  'TToolBar': Icons.view_week_outlined,
  'TFlowPanel': Icons.view_agenda_outlined,
  'TGridPanel': Icons.grid_view,
  'TPageScroller': Icons.swap_horiz,
  'TScrollBox': Icons.swap_vert,
  'TScrollHeader': Icons.web_asset,
  'TScrollSection': Icons.view_agenda_outlined,
  'TDrawer': Icons.view_sidebar_outlined,
  'TDialog': Icons.chat_bubble_outline,
  'TTreeView': Icons.account_tree_outlined,
  'TBottomSheet': Icons.vertical_align_top,
  'TLayoutBox': Icons.aspect_ratio,
  'TLayerPanel': Icons.layers_outlined,
  'TListSection': Icons.view_agenda_outlined,
  'TExpander': Icons.unfold_more,
  'TIcon': Icons.emoji_symbols,
  'TIconButton': Icons.radio_button_unchecked,
  'TChip': Icons.label_outline,
  'TSegmentedButton': Icons.view_week_outlined,
  'TAudioPlayer': Icons.graphic_eq,
  'TOpenDialog': Icons.folder_open_outlined,
  'TSaveDialog': Icons.save_alt_outlined,
  'TSelectDirectoryDialog': Icons.drive_folder_upload_outlined,
  'TLinks': Icons.share_outlined,
  'TColorDialog': Icons.palette_outlined,
  'TWindowTitle': Icons.web_asset_outlined,
  'TAudioRecorder': Icons.mic_none,
  'TListView': Icons.view_list_outlined,
  'TBlocksView': Icons.article_outlined,
  'TWidgetHost': Icons.widgets_outlined,
  'TNavigationRail': Icons.view_sidebar_outlined,
  'TNavigationBar': Icons.call_to_action_outlined,
  'TNavItem': Icons.radio_button_checked_outlined,
  'TFormHost': Icons.web_asset_outlined,
  'TMemTable': Icons.table_chart_outlined,
  'TDataSource': Icons.cable,
  'TDBText': Icons.text_fields,
  'TDBImage': Icons.image_outlined,
  'TDBRadioGroup': Icons.radio_button_checked,
  'TDBDateEdit': Icons.edit_calendar,
  'TDBCheckBox': Icons.check_box_outlined,
  'TDBMemo': Icons.notes,
  'TEditableRows': Icons.edit_note,
  'TDBComboBox': Icons.arrow_drop_down_circle_outlined,
  'TDBLookupComboBox': Icons.manage_search,
  'TDBEdit': Icons.edit_note,
  'TDBListView': Icons.view_list,
  'TItemList': Icons.view_day_outlined,
  'TItemGrid': Icons.grid_view,
  'TDBGrid': Icons.table_view_outlined,
  'TDBNavigator': Icons.skip_next_outlined,
  'TRESTClient': Icons.cloud_outlined,
  'TRESTRequest': Icons.cloud_sync_outlined,
  'TSupabaseConnection': Icons.storage_outlined,
  'TSupabaseTable': Icons.table_rows_outlined,
  'TSupabaseStorage': Icons.cloud_upload_outlined,
  'TCarousel': Icons.view_carousel_outlined,
  'TChart': Icons.bar_chart,
  'TMapView': Icons.map_outlined,
};

TComponent createRuntime(String type) => switch (type) {
      'TForm' => TForm(),
      'TStatusBar' => TStatusBar(),
      'TLabel' => TLabel(),
      'TButton' => TButton(),
      'TMaskEdit' => TMaskEdit(),
      'TEdit' => TEdit(),
      'TMemo' => TMemo(),
      'TCalendar' => TCalendar(),
      'TDateEdit' => TDateEdit(),
      'TTimeEdit' => TTimeEdit(),
      'TCheckGroup' => TCheckGroup(),
      'TCheckBox' => TCheckBox(),
      'TListTile' => TListTile(),
      'TComboBox' => TComboBox(),
      'TListBox' => TListBox(),
      'TSplitter' => TSplitter(),
      'TPanel' => TPanel(),
      'TAnimatedPanel' => TAnimatedPanel(),
      'TGroupBox' => TGroupBox(),
      'TSwitch' => TSwitch(),
      'TProgressBar' => TProgressBar(),
      'TActivityIndicator' => TActivityIndicator(),
      'TRichLabel' => TRichLabel(),
      'TDivider' => TDivider(),
      'TRadioButton' => TRadioButton(),
      'TNumberBox' => TNumberBox(),
      'TSearchBox' => TSearchBox(),
      'TRichEdit' => TRichEdit(),
      'TBlocksEditor' => TBlocksEditor(),
      'TSecretEdit' => TSecretEdit(),
      'TRating' => TRating(),
      'TTrackBar' => TTrackBar(),
      'TPaintBox' => TPaintBox(),
      'TImage' => TImage(),
      'TActionList' => TActionList(),
      'TTimer' => TTimer(),
      'TTextos' => TTextos(),
      'TRadioGroup' => TRadioGroup(),
      'TStepper' => TStepper(),
      'TPageControl' => TPageControl(),
      'TTabSheet' => TTabSheet(),
      'THeaderControl' => THeaderControl(),
      'TStringGrid' => TStringGrid(),
      'TMainMenu' => TMainMenu(),
      'TPopupMenu' => TPopupMenu(),
      'TMenuItem' => TMenuItem(),
      'TToolBar' => TToolBar(),
      'TFlowPanel' => TFlowPanel(),
      'TGridPanel' => TGridPanel(),
      'TPageScroller' => TPageScroller(),
      'TScrollBox' => TScrollBox(),
      'TScrollHeader' => TScrollHeader(),
      'TScrollSection' => TScrollSection(),
      'TDrawer' => TDrawer(),
      'TDialog' => TDialog(),
      'TTreeView' => TTreeView(),
      'TBottomSheet' => TBottomSheet(),
      'TLayoutBox' => TLayoutBox(),
      'TLayerPanel' => TLayerPanel(),
      'TListSection' => TListSection(),
      'TExpander' => TExpander(),
      'TIcon' => TIcon(),
      'TIconButton' => TIconButton(),
      'TChip' => TChip(),
      'TSegmentedButton' => TSegmentedButton(),
      'TAudioPlayer' => TAudioPlayer(),
      'TOpenDialog' => TOpenDialog(),
      'TSaveDialog' => TSaveDialog(),
      'TSelectDirectoryDialog' => TSelectDirectoryDialog(),
      'TLinks' => TLinks(),
      'TColorDialog' => TColorDialog(),
      'TWindowTitle' => TWindowTitle(),
      'TAudioRecorder' => TAudioRecorder(),
      'TListView' => TListView(),
      'TBlocksView' => TBlocksView(),
      'TWidgetHost' => TWidgetHost(),
      'TNavigationRail' => TNavigationRail(),
      'TNavigationBar' => TNavigationBar(),
      'TNavItem' => TNavItem(),
      'TFormHost' => TFormHost(),
      'TMemTable' => TMemTable(),
      'TDataSource' => TDataSource(),
      'TDBText' => TDBText(),
      'TDBEdit' => TDBEdit(),
      'TDBImage' => TDBImage(),
      'TDBRadioGroup' => TDBRadioGroup(),
      'TDBDateEdit' => TDBDateEdit(),
      'TDBCheckBox' => TDBCheckBox(),
      'TDBMemo' => TDBMemo(),
      'TEditableRows' => TEditableRows(),
      'TDBComboBox' => TDBComboBox(),
      'TDBLookupComboBox' => TDBLookupComboBox(),
      'TDBListView' => TDBListView(),
      'TItemList' => TItemList(),
      'TItemGrid' => TItemGrid(),
      'TDBGrid' => TDBGrid(),
      'TDBNavigator' => TDBNavigator(),
      'TRESTClient' => TRESTClient(),
      'TRESTRequest' => TRESTRequest(),
      'TSupabaseConnection' => TSupabaseConnection(),
      'TSupabaseTable' => TSupabaseTable(),
      'TSupabaseStorage' => TSupabaseStorage(),
      'TCarousel' => TCarousel(),
      'TChart' => TChart(),
      'TMapView' => TMapView(),
      _ => throw ArgumentError('Componente desconhecido: $type'),
    };

final Map<String, List<Enum>> runtimeEnums = {
  'TAlign': TAlign.values,
  'TAlignment': TAlignment.values,
  'TTextLayout': TTextLayout.values,
  'TBevelCut': TBevelCut.values,
  'TButtonStyle': TButtonStyle.values,
  'TNavBarStyle': TNavBarStyle.values,
  'TRailLabelType': TRailLabelType.values,
  'TRailGroupAlignment': TRailGroupAlignment.values,
  'TDrawerSide': TDrawerSide.values,
  'TFlowDirection': TFlowDirection.values,
  'TFlowJustify': TFlowJustify.values,
  'TFlowFooter': TFlowFooter.values,
  'TLargeTitle': TLargeTitle.values,
  'TPageStyle': TPageStyle.values,
  'TTileControl': TTileControl.values,
  'TTileControlSide': TTileControlSide.values,
  'TListTileStyle': TListTileStyle.values,
  'TSwitchStyle': TSwitchStyle.values,
  'TSegmentedStyle': TSegmentedStyle.values,
  'TTitleBarSide': TTitleBarSide.values,
  'TFlowAlign': TFlowAlign.values,
  'TItemSeparator': TItemSeparator.values,
  'TAlignSelf': TAlignSelf.values,
  'TFlexFit': TFlexFit.values,
  'TAnimationCurve': TAnimationCurve.values,
  'TPanelCurve': TPanelCurve.values,
  'TScrollHeaderKind': TScrollHeaderKind.values,
  'TCollapseMode': TCollapseMode.values,
  'TSectionKind': TSectionKind.values,
  'TIconPosition': TIconPosition.values,
  'TImageFit': TImageFit.values,
  'TGradientKind': TGradientKind.values,
  'TArcCorner': TArcCorner.values,
  'TTabIconPosition': TTabIconPosition.values,
  'TTabStyle': TTabStyle.values,
  'TContentScale': TContentScale.values,
  'TChipKind': TChipKind.values,
  'TKeyboardType': TKeyboardType.values,
  'TProgressStyle': TProgressStyle.values,
  'TDividerOrientation': TDividerOrientation.values,
  'TNumberMode': TNumberMode.values,
  'TDialogKind': TDialogKind.values,
  'TSearchStyle': TSearchStyle.values,
  'TRESTMethod': TRESTMethod.values,
  'TChartKind': TChartKind.values,
  'TChartAxisKind': TChartAxisKind.values,
  'TLegendPosition': TLegendPosition.values,
  'TLayerAlign': TLayerAlign.values,
  'TLayerFit': TLayerFit.values,
};

Color? colorFromJson(Object? v) {
  if (v is! String) return null;
  if (radNamedColors.containsKey(v)) return radNamedColors[v];
  final theme = parseThemeAlpha(v);
  if (theme != null) return radNamedColors[theme.name]!.withAlpha(theme.alpha);
  var hex = v.startsWith('#') ? v.substring(1) : v;
  if (hex.length == 6) hex = 'FF$hex';
  final n = int.tryParse(hex, radix: 16);
  return n == null ? null : Color(n);
}

/// A cor para mostrar numa amostra (as cores do tema passam à cor real).
Color? colorPreview(Object? v) => radResolveColor(colorFromJson(v));

String colorToJson(Color c) {
  if (c is TThemeColor) {
    final base = TThemeColor(c.role);
    for (final e in radNamedColors.entries) {
      if (e.value == base) return c.alphaOverride == null ? e.key : '${e.key}@${c.alphaOverride}';
    }
  }
  final argb = c.toARGB32();
  for (final e in radColorValues.entries) {
    if (e.value == argb) return e.key;
  }
  return '#${argb.toRadixString(16).padLeft(8, '0').toUpperCase()}';
}

/// Converte um valor JSON do modelo para o valor que o runtime espera.
Object? jsonToRuntime(PropDesc d, Object? v) {
  // Só no espelho, 0.0 representa o campo vazio. Fica fora de (0, 10],
  // pelo que TLabel herda a escala do ambiente mesmo depois de apagar um 1.
  if (d.key == 'TextScaleFactor' && !validLabelTextScale(v)) return 0.0;
  v ??= d.def;
  switch (d.type) {
    case PType.picture:
      return usablePicture(v);
    case PType.string:
      return v as String? ?? '';
    case PType.integer:
      // Um infinito ou NaN (um .rform de fora com 1e400) não parte o espelho: vale o valor por omissão.
      final n = v as num?;
      if (n == null || !n.isFinite) return (d.def as num?)?.toInt() ?? 0;
      return n.toInt();
    case PType.number:
      final x = v as num?;
      if (x == null || !x.isFinite) return (d.def as num?)?.toDouble() ?? 0.0;
      return x.toDouble();
    case PType.boolean:
      return v == true;
    case PType.color:
      return colorFromJson(v);
    case PType.enumeration:
      final values = runtimeEnums[d.enumType]!;
      for (final e in values) {
        if (e.name == v) return e;
      }
      return values.first;
    case PType.anchors:
      return <TAnchorKind>{
        for (final s in (v as List? ?? const []))
          TAnchorKind.values.byName(s as String),
      };
    case PType.strings:
      return List<String>.from(v as List? ?? const []);
    case PType.icons:
      return <IconData?>[for (final n in (v as List? ?? const [])) radMaterialIcons['$n'.trim()]];
    case PType.icon:
      final n = v as String? ?? '';
      return n.isEmpty ? null : radMaterialIcons[n];
    case PType.component:
      // No designer as ligações entre componentes não se fazem (são só código gerado).
      return null;
  }
}
