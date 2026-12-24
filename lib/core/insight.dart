// Code Insight: o que sugerir ao escrever "button1." ou com Ctrl+Espaço.
import 'dart:math' as math;

import 'lsp_cliente.dart';
import 'meta.dart';
import 'model.dart';

class Member {
  const Member(this.name, this.kind, this.type, {this.params, this.insertText, this.labelText, this.source});

  final String name;

  /// propriedade, método, evento, componente, rotina, constante (e, do servidor, classe, função…).
  final String kind;
  final String type;

  /// null = não é um método; '' = método sem parâmetros.
  final String? params;

  /// Do servidor de linguagem: o texto a inserir e o rótulo como ele os dá.
  final String? insertText;
  final String? labelText;

  /// A sugestão do servidor de onde veio (null nas do DartRAD).
  final Object? source;

  bool get fromServer => source != null;

  String get label => labelText ?? (params == null ? name : '$name($params)');
  String get insert => insertText ?? (params == null ? name : (params!.isEmpty ? '$name()' : '$name('));
}

/// O tipo de uma sugestão do servidor (o `CompletionItemKind` do LSP) em palavras do IDE.
String serverKind(int kind) => switch (kind) {
  2 || 3 || 4 => 'método',
  5 || 10 => 'propriedade',
  6 => 'variável',
  7 || 8 || 22 => 'classe',
  13 => 'enumerado',
  14 => 'palavra',
  20 || 21 => 'constante',
  9 => 'biblioteca',
  _ => 'símbolo',
};

/// Uma sugestão do servidor como as do DartRAD.
Member memberOfCompletion(LspCompletion c) {
  final paren = c.label.indexOf('(');
  final name = paren > 0 ? c.label.substring(0, paren) : c.label;
  return Member(name, serverKind(c.kind), c.detail, insertText: c.insertText, labelText: c.label, source: c);
}

/// O nome que se está a escrever antes do cursor (o que as sugestões completam).
String identifierPrefix(String before) => RegExp(r'[A-Za-z_$][\w$]*$').stringMatch(before) ?? '';

/// Até onde se podem ver sugestões do servidor (o resto corta-se: a lista não cresce sem fim).
const maxSuggestions = 200;

/// Junta as sugestões: as do DartRAD primeiro e todas; depois as do servidor que começam por
/// [prefix] e ainda não estão (pelo nome), sem repetir.
List<Member> mergeSuggestions(List<Member> local, List<Member> server, String prefix) {
  final seen = {for (final m in local) m.name};
  final p = prefix.toLowerCase();
  return [
    ...local,
    for (final m in server)
      if (m.name.toLowerCase().startsWith(p) && seen.add(m.name)) m,
  ].take(math.max(local.length, maxSuggestions)).toList();
}

/// A linha (a contar de 0) onde acaba a zona dos `import` de [text]: a primeira linha de código
/// depois dos comentários, linhas em branco e diretivas (`import`, `export`, `library`, `part`).
int importZoneEnd(String text) {
  final lines = text.split('\n');
  var lastDirective = -1;
  var inBlock = false;
  for (var i = 0; i < lines.length; i++) {
    final l = lines[i].trim();
    if (inBlock) {
      if (l.contains('*/')) inBlock = false;
      continue;
    }
    if (l.startsWith('/*')) {
      inBlock = !l.contains('*/');
      continue;
    }
    if (l.isEmpty || l.startsWith('//')) continue;
    if (RegExp(r'^(import|export|library|part)\b').hasMatch(l)) {
      lastDirective = i;
      continue;
    }
    return i;
  }
  return lastDirective + 1;
}

/// Se a edição [e] de uma sugestão é um `import` a pôr na zona dos import de [text] (só isso se
/// aceita: nunca código noutro sítio).
bool isImportZoneEdit(String text, LspTextEdit e) =>
    e.newText.trim().startsWith('import ') && e.line == e.endLine && e.line <= importZoneEnd(text);

String typeOfProp(PropDesc d) => switch (d.type) {
      PType.string || PType.picture => 'String',
      PType.icon => 'IconData?',
      PType.integer => 'int',
      PType.number => 'double',
      PType.boolean => 'bool',
      PType.color => 'Color?',
      PType.enumeration => d.enumType!,
      PType.anchors => 'Set<TAnchorKind>',
      PType.strings => 'TStrings',
      PType.component => '${d.enumType}?',
      PType.icons => 'List<IconData?>',
    };

const _p = 'propriedade', _m = 'método';

const _component = [
  Member('name', _p, 'String'),
  Member('tag', _p, 'Object?'),
  Member('parent', _p, 'TComponent?'),
  Member('className', _p, 'String'),
];

const _control = [
  Member('left', _p, 'double'),
  Member('top', _p, 'double'),
  Member('width', _p, 'double'),
  Member('height', _p, 'double'),
  Member('visible', _p, 'bool'),
  Member('enabled', _p, 'bool'),
  Member('onClick', 'evento', 'TNotifyEvent?'),
  Member('click', _m, 'void', params: ''),
  Member('show', _m, 'void', params: ''),
  Member('hide', _m, 'void', params: ''),
  Member('setBounds', _m, 'void', params: 'left, top, width, height'),
];

const _dataSet = [
  Member('open', _m, 'Future<void>', params: ''),
  Member('close', _m, 'void', params: ''),
  Member('refresh', _m, 'Future<void>', params: ''),
  Member('first', _m, 'void', params: ''),
  Member('last', _m, 'void', params: ''),
  Member('next', _m, 'void', params: ''),
  Member('prior', _m, 'void', params: ''),
  Member('moveTo', _m, 'void', params: 'indice'),
  Member('edit', _m, 'void', params: ''),
  Member('insert', _m, 'void', params: '[valores]'),
  Member('post', _m, 'Future<void>', params: ''),
  Member('cancel', _m, 'void', params: ''),
  Member('delete', _m, 'Future<void>', params: ''),
  Member('setRows', _m, 'void', params: 'registos'),
  Member('fieldText', _m, 'String', params: 'campo'),
  Member('fieldNames', _p, 'List<String>'),
  Member('rows', _p, 'List<TRecord>'),
  Member('current', _p, 'TRecord?'),
  Member('recordCount', _p, 'int'),
  Member('recNo', _p, 'int'),
  Member('index', _p, 'int'),
  Member('bof', _p, 'bool'),
  Member('eof', _p, 'bool'),
  Member('state', _p, 'TDataSetState'),
  Member('filterText', _p, 'String'),
  Member('filterFields', _p, 'List<String>'),
  Member('postAndMove', _m, 'Future<bool>', params: 'indice'),
  Member('lastError', _p, 'Object?'),
];

const _extra = <String, List<Member>>{
  'TEdit': [
    Member('text', _p, 'String'),
    Member('clear', _m, 'void', params: ''),
    Member('selectAll', _m, 'void', params: ''),
    Member('controller', _p, 'TextEditingController'),
  ],
  'TPaintBox': [
    Member('canvas', _p, 'Canvas?'),
    Member('paintSize', _p, 'Size'),
    Member('repaint', _m, 'void', params: ''),
  ],
  'TMemo': [
    Member('text', _p, 'String'),
    Member('clear', _m, 'void', params: ''),
    Member('controller', _p, 'TextEditingController'),
  ],
  'TCalendar': [
    Member('date', _p, 'DateTime'),
  ],
  'TComboBox': [Member('text', _p, 'String')],
  'TCheckGroup': [
    Member('itemIndex', _p, 'int'),
    Member('isChecked', _m, 'bool', params: 'index'),
    Member('setChecked', _m, 'void', params: 'index, value'),
  ],
  'TRadioGroup': [Member('text', _p, 'String')],
  'TPageControl': [
    Member('pages', _p, 'List<TTabSheet>'),
    Member('activePage', _p, 'TTabSheet?'),
  ],
  'TStatusBar': [
    Member('itemIndex', _p, 'int'),
  ],
  'TTabSheet': [Member('activate', _m, 'void', params: '')],
  'THeaderControl': [
    Member('itemIndex', _p, 'int'),
    Member('widthOf', _m, 'double', params: 'index'),
  ],
  'TStringGrid': [
    Member('cell', _m, 'String', params: 'col, row'),
    Member('setCell', _m, 'void', params: 'col, row, valor'),
    Member('clearCells', _m, 'void', params: ''),
    Member('col', _p, 'int'),
    Member('row', _p, 'int'),
  ],
  'TActionList': [
    Member('itemIndex', _p, 'int'),
    Member('actionName', _p, 'String'),
    Member('execute', _m, 'bool', params: 'index'),
  ],
  'TMainMenu': [Member('items', _p, 'List<TMenuItem>')],
  'TPopupMenu': [
    Member('items', _p, 'List<TMenuItem>'),
    Member('popup', _m, 'Future<void>', params: 'x, y'),
    Member('popupComponent', _p, 'TComponent?'),
  ],
  'TColorDialog': [Member('execute', _m, 'Future<bool>', params: '')],
  'TMenuItem': [
    Member('items', _p, 'List<TMenuItem>'),
    Member('click', _m, 'void', params: ''),
  ],
  'TForm': [
    Member('show', _m, 'Future<void>', params: ''),
    Member('showModal', _m, 'Future<Object?>', params: ''),
    Member('close', _m, 'void', params: '[resultado]'),
    Member('replaceWith', _m, 'Future<void>', params: 'outroForm'),
    Member('findComponent', _m, 'TComponent?', params: 'nome'),
    Member('mainMenu', _p, 'TMainMenu?'),
    Member('modalResult', _p, 'Object?'),
    Member('routeParams', _p, 'Map<String, String>'),
    Member('canClose', _p, 'bool'),
    Member('context', _p, 'BuildContext?'),
  ],
  'TMemTable': [
    ..._dataSet,
    Member('saveToFile', _m, 'Future<void>', params: ''),
    Member('filePath', _p, 'String'),
  ],
  'TSupabaseStorage': [
    Member('uploadBytes', _m, 'Future<String?>', params: 'bytes, path, {contentType}'),
    Member('uploadFile', _m, 'Future<String?>', params: 'filePath, path'),
    Member('objectPath', _p, 'String'),
    Member('busy', _p, 'bool'),
    Member('lastError', _p, 'Object?'),
  ],
  'TSupabaseTable': [
    ..._dataSet,
    Member('page', _p, 'int'),
    Member('hasNextPage', _p, 'bool'),
    Member('nextPage', _m, 'Future<void>', params: ''),
    Member('prevPage', _m, 'Future<void>', params: ''),
    Member('firstPage', _m, 'Future<void>', params: ''),
  ],
  'TDataSource': [Member('dataSet', _p, 'TDataSet?')],
  'TItemList': [
    Member('refresh', _m, 'void', params: ''),
    Member('items', _p, 'List<Map<String, Object?>>?'),
    Member('itemTemplateName', _p, 'String'),
  ],
  'TItemGrid': [
    Member('refresh', _m, 'void', params: ''),
    Member('items', _p, 'List<Map<String, Object?>>?'),
    Member('itemTemplateName', _p, 'String'),
  ],
  'TRESTRequest': [
    Member('execute', _m, 'Future<void>', params: ''),
    Member('statusCode', _p, 'int'),
    Member('content', _p, 'String'),
    Member('json', _p, 'Object?'),
    Member('responseHeaders', _p, 'Map<String, String>'),
  ],
  'TSupabaseConnection': [Member('accessToken', _p, 'String?')],
  'TSegmentedButton': [
    Member('text', _p, 'String'),
    Member('selectedIndexes', _p, 'Set<int>'),
    Member('selectedItems', _p, 'List<String>'),
  ],
  'TCarousel': [
    Member('itemIndex', _p, 'int'),
    Member('selectedItem', _p, 'TCarouselItem?'),
    Member('effectiveItems', _p, 'List<TCarouselItem>'),
  ],
  'TDBLookupComboBox': [
    Member('listSource', _p, 'TDataSource?'),
    Member('dataSource', _p, 'TDataSource?'),
  ],
  'TDBImage': [Member('dataSource', _p, 'TDataSource?')],
  'TDBRadioGroup': [Member('dataSource', _p, 'TDataSource?')],
  'TDBDateEdit': [Member('dataSource', _p, 'TDataSource?')],
  'TDBCheckBox': [Member('dataSource', _p, 'TDataSource?')],
  'TDBMemo': [Member('dataSource', _p, 'TDataSource?')],
  'TEditableRows': [
    Member('dataSource', _p, 'TDataSource?'),
    Member('columns', _p, 'TStrings'),
    Member('rowIndex', _p, 'int'),
    Member('rowValues', _p, 'Map<String, String>'),
    Member('rowError', _p, 'String'),
    Member('commitRow', _m, 'Future<bool>', params: 'index, values'),
  ],
  'TDBComboBox': [Member('dataSource', _p, 'TDataSource?')],
  'TSaveDialog': [
    Member('execute', _m, 'Future<bool>', params: 'bytes'),
    Member('saveText', _m, 'Future<bool>', params: 'texto'),
    Member('path', _p, 'String'),
    Member('lastError', _p, 'String?'),
  ],
  'TSelectDirectoryDialog': [
    Member('execute', _m, 'Future<bool>', params: ''),
    Member('path', _p, 'String'),
    Member('lastError', _p, 'String?'),
  ],
  'TTreeView': [
    Member('nodes', _p, 'List<TTreeNode>'),
    Member('visibleNodes', _p, 'List<TTreeNode>'),
    Member('selectedNode', _p, 'TTreeNode?'),
    Member('selectedPath', _p, 'String'),
    Member('checkedNodes', _p, 'List<TTreeNode>'),
    Member('node', _p, 'TTreeNode?'),
    Member('addNode', _m, 'TTreeNode', params: 'texto, {data}'),
    Member('findNode', _m, 'TTreeNode?', params: 'texto'),
    Member('select', _m, 'void', params: 'no'),
    Member('toggle', _m, 'void', params: 'no'),
    Member('setChecked', _m, 'void', params: 'no, valor'),
    Member('expandAll', _m, 'void', params: ''),
    Member('collapseAll', _m, 'void', params: ''),
    Member('nodesChanged', _m, 'void', params: ''),
    Member('removeNode', _m, 'void', params: 'no'),
    Member('itemsProblems', _p, 'List<String>'),
  ],
  'TDialog': [
    Member('showModal', _m, 'Future<int?>', params: ''),
    Member('show', _m, 'void', params: ''),
    Member('hide', _m, 'void', params: ''),
    Member('close', _m, 'void', params: '[resultado]'),
    Member('isOpen', _p, 'bool'),
    Member('buttonIndex', _p, 'int'),
    Member('result', _p, 'int?'),
    Member('buttons', _p, 'TStrings'),
  ],
  'TBottomSheet': [
    Member('showModal', _m, 'Future<Object?>', params: ''),
    Member('show', _m, 'void', params: ''),
    Member('hide', _m, 'void', params: ''),
    Member('close', _m, 'void', params: '[resultado]'),
    Member('isOpen', _p, 'bool'),
    Member('result', _p, 'Object?'),
  ],
  'TNumberBox': [
    Member('stepUp', _m, 'void', params: ''),
    Member('stepDown', _m, 'void', params: ''),
  ],
  'TSecretEdit': [
    Member('secret', _p, 'String'),
    Member('hasPending', _p, 'bool'),
    Member('replace', _m, 'void', params: ''),
    Member('clear', _m, 'void', params: ''),
  ],
  'TBlocksEditor': [
    Member('blocks', _p, 'List<Map<String, Object?>>'),
    Member('validate', _m, 'List<String>', params: ''),
    Member('isValid', _p, 'bool'),
    Member('allowedTypes', _p, 'TStrings'),
  ],
  'TRichEdit': [
    Member('markdown', _p, 'String'),
    Member('lines', _p, 'TStrings'),
    Member('allowedMarks', _p, 'TStrings'),
    Member('linkUrl', _p, 'String'),
  ],
  'TSearchBox': [
    Member('searchText', _p, 'String'),
    Member('clear', _m, 'void', params: ''),
    Member('suggestions', _p, 'TStrings'),
    Member('filterFields', _p, 'TStrings'),
  ],
  'TRichLabel': [
    Member('linkUrl', _p, 'String'),
    Member('spans', _p, 'TStrings'),
  ],
  'TChart': [
    Member('points', _p, 'List<(String, double)>'),
    Member('seriesData', _p, 'List<RadChartSeries>'),
    Member('pointSeries', _p, 'int'),
    Member('pointIndex', _p, 'int'),
  ],
  'TMapView': [
    Member('moveTo', _m, 'void', params: 'latitude, longitude, {zoom}'),
    Member('fitMarkers', _m, 'void', params: ''),
    Member('markerIndex', _p, 'int'),
    Member('selectedMarker', _p, 'TMapMarker?'),
    Member('effectiveMarkers', _p, 'List<TMapMarker>'),
    Member('tapLatitude', _p, 'double'),
    Member('tapLongitude', _p, 'double'),
  ],
  'TStrings': [
    Member('count', _p, 'int'),
    Member('add', _m, 'int', params: 's'),
    Member('insert', _m, 'void', params: 'indice, s'),
    Member('delete', _m, 'void', params: 'indice'),
    Member('clear', _m, 'void', params: ''),
    Member('indexOf', _m, 'int', params: 's'),
    Member('text', _p, 'String'),
    Member('items', _p, 'List<String>'),
    Member('isEmpty', _p, 'bool'),
    Member('assign', _m, 'void', params: 'lista'),
    Member('beginUpdate', _m, 'void', params: ''),
    Member('endUpdate', _m, 'void', params: ''),
  ],
  'TAssets': [
    Member('text', _m, 'Future<String>', params: 'chave'),
    Member('bytes', _m, 'Future<Uint8List>', params: 'chave'),
    Member('isDeclared', _m, 'bool', params: 'chave'),
    Member('declare', _m, 'void', params: 'chaves'),
  ],
  'Application': [
    Member('title', _p, 'String'),
    Member('mainForm', _p, 'TForm?'),
    Member('terminate', _m, 'void', params: ''),
    Member('themeMode', _p, 'TThemeMode'),
    Member('textScale', _p, 'double'),
    Member('seedColor', _p, 'Color?'),
    Member('secondaryColor', _p, 'Color?'),
    Member('tertiaryColor', _p, 'Color?'),
    Member('errorColor', _p, 'Color?'),
    Member('fontFamily', _p, 'String?'),
    Member('lightTheme', _p, 'ThemeData?'),
    Member('darkTheme', _p, 'ThemeData?'),
    Member('lightColors', _p, 'ColorScheme Function(ColorScheme)?'),
    Member('darkColors', _p, 'ColorScheme Function(ColorScheme)?'),
    Member('controlRadius', _p, 'double?'),
    Member('cardRadius', _p, 'double?'),
    Member('dialogRadius', _p, 'double?'),
    Member('density', _p, 'VisualDensity?'),
    Member('locale', _p, 'Locale?'),
    Member('supportedLocales', _p, 'List<Locale>'),
    Member('localizationsDelegates', _p, 'List<LocalizationsDelegate>'),
    Member('translate', _p, 'String? Function(String key)?'),
    Member('builder', _p, 'TransitionBuilder?'),
    Member('onRoute', _p, 'void Function(String path)?'),
    Member('routes', _p, 'TRouteMap?'),
    Member('openRoute', _m, 'bool', params: 'path'),
    Member('resolveImageUrl', _p, 'Future<String> Function(String url)?'),
    Member('imageHeaders', _p, 'Map<String, String>? Function(String url)?'),
    Member('imageLoader', _p, 'Future<Uint8List?> Function(String url)?'),
    Member('refresh', _m, 'void', params: ''),
  ],
};

const globals = [
  Member('showMessage', 'rotina', 'Future<void>', params: 'mensagem'),
  Member('showSnackBar', 'rotina', 'void', params: 'mensagem, {action, onAction}'),
  Member('confirmDlg', 'rotina', 'Future<bool>', params: 'titulo, mensagem, {confirm, cancel, destructive}'),
  Member('messageDlg', 'rotina', 'Future<bool>', params: 'mensagem'),
  Member('inputBox', 'rotina', 'Future<String>', params: 'titulo, pergunta, [valor]'),
  Member('pickDlg', 'rotina', 'Future<T?>', params: 'titulo, itens, {label, selected, cancel, emptyText, search}'),
  Member('showLicenses', 'rotina', 'Future<void>', params: '{name, version, legalese}'),
  Member('now', 'rotina', 'DateTime', params: ''),
  Member('timeToStr', 'rotina', 'String', params: 'data'),
  Member('dateToStr', 'rotina', 'String', params: 'data'),
  Member('formatDateTime', 'rotina', 'String', params: 'data, [padrao, lingua]'),
  Member('intToStr', 'rotina', 'String', params: 'i'),
  Member('strToInt', 'rotina', 'int', params: 's'),
  Member('strToIntDef', 'rotina', 'int', params: 's, padrao'),
  Member('floatToStr', 'rotina', 'String', params: 'x'),
  Member('strToFloat', 'rotina', 'double', params: 's'),
  Member('strToFloatDef', 'rotina', 'double', params: 's, padrao'),
  Member('Application', 'classe', 'Application'),
  Member('TAssets', 'classe', 'TAssets'),
  Member('sender', 'parâmetro', 'TComponent'),
];

bool _known(String t) =>
    t == 'TStrings' || t == 'TAssets' || t == 'TComponent' || t == 'TForm' || t == 'Application' || radMeta.containsKey(t);

/// Membros de um tipo (componente, TForm, TStrings, Application), por ordem alfabética.
const _noControlMembers = {'TDialog', 'TBottomSheet'};

List<Member> membersOf(String type) {
  final out = <String, Member>{};
  void addAll(Iterable<Member> l) {
    for (final m in l) {
      out.putIfAbsent(m.name, () => m);
    }
  }

  addAll(_extra[type] ?? const []);
  if (type != 'TStrings' && type != 'Application' && type != 'TAssets') {
    final meta = type == 'TForm' || radMeta.containsKey(type) ? metaOf(type) : null;
    if (meta != null) {
      for (final pd in meta.props) {
        if (!pd.designOnly) addAll([Member(pd.dart, _p, typeOfProp(pd))]);
      }
      for (final e in meta.events) {
        addAll([Member(lowerFirst(e), 'evento', 'TNotifyEvent?')]);
      }
      // A caixa e a folha não se desenham no corpo: não têm o click() nem o setBounds dos controlos.
      if (!meta.nonVisual && type != 'TForm' && !_noControlMembers.contains(type)) addAll(_control);
    }
    addAll(_component);
  }
  return out.values.toList()..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

String? _rootType(String id, CompModel form) {
  switch (id) {
    case 'sender':
      return 'TComponent';
    case 'this':
      return 'TForm';
    case 'Application':
      return 'Application';
    case 'TAssets':
      return 'TAssets';
  }
  for (final c in form.descendants) {
    if (fieldName(c.name) == id) return c.type;
  }
  return null;
}

/// Tipo-classe de um membro (para continuar a cadeia: listBox1.items.▮).
String? _classOf(String type) {
  final t = type.replaceAll('?', '');
  return _known(t) ? t : null;
}

typedef Completion = ({List<Member> items, String prefix});

/// O que completar, dado o texto antes do cursor. [explicit] = Ctrl+Espaço.
Completion? complete(String before, CompModel form, {bool explicit = false}) {
  final lineStart = before.lastIndexOf('\n') + 1;
  final line = before.substring(lineStart);
  // Não sugerir dentro de comentários nem de textos.
  if (line.contains('//') || "'".allMatches(line).length.isOdd) return null;

  bool match(Member m, String prefix) =>
      m.name.toLowerCase().startsWith(prefix.toLowerCase());

  final dot = RegExp(r'([A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*)\.([A-Za-z_]\w*)?$').firstMatch(line);
  if (dot != null) {
    final chain = dot[1]!.split('.');
    String? type = _rootType(chain.first, form);
    for (final seg in chain.skip(1)) {
      if (type == null) break;
      final mem = membersOf(type).where((x) => x.name == seg).firstOrNull;
      type = mem == null ? null : _classOf(mem.type);
    }
    if (type == null) return null;
    final prefix = dot[2] ?? '';
    final items = [
      for (final m in membersOf(type))
        if (match(m, prefix)) m,
    ];
    return items.isEmpty ? null : (items: items, prefix: prefix);
  }
  if (!explicit) return null;
  final prefix = RegExp(r'([A-Za-z_]\w*)$').firstMatch(line)?[1] ?? '';
  final all = <Member>[
    for (final c in form.descendants) Member(fieldName(c.name), 'componente', c.type),
    ...globals,
    for (final n in radColorValues.keys) Member(n, 'constante', 'Color?'),
  ];
  final items = [
    for (final m in all)
      if (match(m, prefix)) m,
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return items.isEmpty ? null : (items: items, prefix: prefix);
}
