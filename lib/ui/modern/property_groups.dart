// Os grupos do inspetor no estilo Moderno (Comum, Posição, Aspeto, Comportamento, Dados, Outras).
// A metainformação dos componentes não diz a que grupo pertence cada propriedade: esta tabela diz,
// para as que se repetem; as outras ficam em "Outras". Dentro de cada grupo, a ordem é a da
// tabela e depois a alfabética.

/// Os grupos, pela ordem em que aparecem.
const inspectorGroups = ['Comum', 'Posição', 'Aspeto', 'Comportamento', 'Dados', 'Outras'];

const _table = <String, List<String>>{
  'Comum': [
    'Name',
    'Caption',
    'CaptionKey',
    'Text',
    'Title',
    'Subtitle',
    'Label',
    'LabelText',
    'TextHint',
    'HelperText',
    'ErrorText',
    'Items',
    'CheckedIndices',
    'ItemIndex',
    'Lines',
    'Checked',
    'Enabled',
    'Visible',
    'ReadOnly',
    'Hint',
    'Password',
    'MaxLength',
    'Max',
    'Min',
    'Url',
    'Picture',
  ],
  'Posição': [
    'Align',
    'Anchors',
    'Left',
    'Top',
    'Width',
    'Height',
    'AutoSize',
    'Alignment',
    'GroupAlignment',
    'AlignItems',
    'Padding',
    'Gap',
    'MaxContentWidth',
    'ContentWidth',
    'Position',
    'Direction',
    'Wrap',
    'OverflowBar',
    'Footer',
    'Justify',
    'Layout',
  ],
  'Aspeto': [
    'Color',
    'Color2',
    'GradientAngle',
    'Font',
    'Icon',
    'IconSize',
    'IconColor',
    'IconPosition',
    'LabelType',
    'Badge',
    'BadgeDot',
    'Style',
    'Kind',
    'Elevation',
    'BorderRadius',
    'BorderWidth',
    'BorderColor',
    'CornerRadius',
    'Opacity',
    'Dense',
    'Fit',
    'BevelOuter',
    'WordWrap',
    'TextScaleFactor',
    'Stretch',
    'Proportional',
  ],
  'Comportamento': [
    'PopupMenu',
    'DropDownMenu',
    'ShortCut',
    'ExcludeSemantics',
    'SemanticLabel',
    'FlutterMetrics',
    'AllowClear',
    'Searchable',
    'AutoPlay',
    'Active',
    'HideWhenEmpty',
  ],
  'Dados': [
    'DataSource',
    'DataSet',
    'DataField',
    'TitleField',
    'SubtitleField',
    'TrailingField',
    'ImageField',
    'LabelField',
    'ValueField',
    'Filter',
  ],
};

final _index = {
  for (final e in _table.entries)
    for (final (i, k) in e.value.indexed) k: (e.key, i),
};

/// O grupo de uma propriedade (ou de um grupo de propriedades, como Font).
String inspectorGroupOf(String key) => _index[key]?.$1 ?? 'Outras';

/// Ordena [keys] por grupo e, dentro do grupo, pela ordem da tabela e depois a alfabética.
List<String> sortForInspector(Iterable<String> keys) {
  int g(String k) => inspectorGroups.indexOf(inspectorGroupOf(k));
  int pos(String k) => _index[k]?.$2 ?? 1 << 20;
  return keys.toList()..sort((a, b) {
    final d = g(a).compareTo(g(b));
    if (d != 0) return d;
    final p = pos(a).compareTo(pos(b));
    return p != 0 ? p : a.compareTo(b);
  });
}
