// Modelo do formulário (equivalente ao .dfm do Delphi) e do projeto.
import 'dart:convert';

import 'package:path/path.dart' as p;

import 'meta.dart';
import 'project_assets.dart';
import 'project_theme.dart';
import '../l10n/marcas.dart';

class CompModel {
  CompModel({
    required this.type,
    required this.name,
    Map<String, Object?>? props,
    Map<String, String>? events,
    Map<String, Object?>? flows,
    List<CompModel>? children,
  })  : props = props ?? {},
        events = events ?? {},
        flows = flows ?? {},
        children = children ?? [] {
    for (final c in this.children) {
      c.parent = this;
    }
  }

  String type;
  String name;
  final Map<String, Object?> props;
  final Map<String, String> events;

  /// Eventos desenhados em fluxograma (evento → JSON do EventFlow, ver core/flow.dart): o
  /// procedimento é gerado no .g.dart em vez de ser escrito na unidade.
  final Map<String, Object?> flows;
  final List<CompModel> children;
  CompModel? parent;

  CompMeta get meta => metaOf(type);
  bool get isRoot => type == 'TForm';

  /// Contexto do desenho, apenas na raiz. Não é uma propriedade do .rform.
  bool material3Layout = false;

  /// Alturas iniciais da paleta e do designer. No ecrã o TextField mede-se
  /// pelo tema, incluindo eventuais linhas de ajuda ou de erro.
  static const flutterPaletteHeights = <String, int>{
    'TComboBox': 56,
    'TCheckBox': 48,
    'TRadioButton': 48,
    'TEdit': 56,
    'TNavigationBar': 80,
    'TTrackBar': 48,
    'TSwitch': 48,
  };

  /// Mesma medida para a caixa do designer, o inspetor e a dica de omissão.
  int? material3Default(String key) {
    if (key != 'TabBarHeight' && key != 'Height' && key != 'Width') return null;
    final natural = key == 'Height' ? flutterPaletteHeights[type] : null;
    if (natural == null && type != 'TPageControl' && type != 'TButton' && type != 'TIconButton') return null;
    var root = this;
    while (root.parent != null) {
      root = root.parent!;
    }
    if (!root.material3Layout) return null;
    if (type == 'TPageControl') return key == 'TabBarHeight' ? 48 : null;
    if (natural != null) {
      if (type == 'TEdit' && props['FlutterMetrics'] != true) return null;
      if (type == 'TSwitch' && props['Style'] == 'swCupertino') return null;
      if (type == 'TNavigationBar' && (props['Style'] ?? 'nbBar') != 'nbBar') return null;
      return natural;
    }
    if (key == 'TabBarHeight') return null;
    return switch (props['Style']) {
      'bsFabSmall' => 40,
      'bsFabLarge' => 96,
      'bsFab' when key == 'Height' || type == 'TIconButton' || (props['Caption'] ?? '') == '' => 56,
      _ => null,
    };
  }

  /// Um null explícito fica em [props] para a gravação, mas lê-se como uma omissão.
  Object? prop(String key) {
    final v = props[key];
    if (v != null) return v;
    // Ler a chave antiga sem alterar os bytes ao abrir e voltar a gravar.
    if (type == 'TNavigationRail' && key == 'LabelType' && props['RailLabels'] == true) return 'rlAll';
    return material3Default(key) ?? meta.prop(key)?.def;
  }

  double numProp(String key) => ((prop(key) as num?) ?? 0).toDouble();

  Iterable<CompModel> get descendants sync* {
    for (final c in children) {
      yield c;
      yield* c.descendants;
    }
  }

  CompModel? find(String? n) {
    if (n == null) return null;
    final l = n.toLowerCase();
    if (name.toLowerCase() == l) return this;
    for (final c in descendants) {
      if (c.name.toLowerCase() == l) return c;
    }
    return null;
  }

  /// O JSON do componente e dos filhos. Seguro: as propriedades e os flows com um número que não é
  /// finito (Infinity, -Infinity, NaN), que o jsonEncode não grava, ficam de fora e vão para
  /// [onDropped]; o modelo não muda. É o único: o encodeForm, o desfazer/refazer e as corridas do
  /// controller passam todos por ele (DECISÃO do Líder, 10/12; a Segurança, Info do 92bc3de).
  Map<String, Object?> toJson({void Function(String path)? onDropped}) => _finiteJson(this, this, onDropped);

  /// Lê o componente e os filhos de um .rform. O nome vai para o código gerado (campos, variáveis,
  /// comentários) e para os nomes de ficheiro: tem de ser um identificador, senão é [FormatException]
  /// (o carregador já a trata), nunca texto do ficheiro tal e qual no código.
  factory CompModel.fromJson(Map<String, Object?> j) => CompModel(
        type: _tipoDoJson(j['type']),
        name: _nomeDoJson(j['name']),
        props: Map<String, Object?>.from(j['props'] as Map? ?? const {}),
        events: Map<String, String>.from(j['events'] as Map? ?? const {}),
        flows: Map<String, Object?>.from(j['flows'] as Map? ?? const {}),
        children: [
          for (final c in (j['children'] as List? ?? const []))
            CompModel.fromJson(Map<String, Object?>.from(c as Map)),
        ],
      );

  CompModel clone() =>
      CompModel.fromJson(jsonDecode(jsonEncode(toJson())) as Map<String, Object?>);

  @override
  String toString() => '$name: $type';
}

String _nomeDoJson(Object? n) {
  if (n is! String) throw FormatoComMarcas('o nome de um componente tem de ser texto');
  if (!isIdentifier(n)) throw FormatoComMarcas('nome de componente inválido no .rform: "{0}"', [_curto(n)]);
  return n;
}

String _tipoDoJson(Object? t) {
  if (t is! String || !isIdentifier(t)) throw FormatoComMarcas('o tipo de um componente tem de ser um identificador');
  return t;
}

String _curto(String s) => s.length <= 40 ? s : '${s.substring(0, 40)}…';

CompModel newFormModel(String name, {String? caption}) => CompModel(
      type: 'TForm',
      name: name,
      props: {'Caption': caption ?? name},
    );

/// O texto do .rform de [root]. Todas as escritas de um formulário passam por aqui (a gravação do
/// projeto, os .rform da reimportação, o assistente): nenhum número que não é finito (Infinity,
/// -Infinity, NaN), que o JSON não grava, chega ao texto. A propriedade ou o flow que o tenha fica
/// de fora e vai para [onDropped] (`Formulário.Componente.Propriedade`, ou `….flows.Evento`); o
/// modelo não muda. A defesa da gravação (DECISÃO do Líder, 10/12; a Segurança, LOW do ae14d26).
String encodeForm(CompModel root, {void Function(String path)? onDropped}) => const JsonEncoder.withIndent('  ')
    .convert({'format': 'dartrad-form/1', 'form': root.toJson(onDropped: onDropped)});

/// Um número escrito pelo utilizador (o inspetor, o assistente, o editor de fluxos), com vírgula ou
/// ponto; null se não for um número ou se não for finito: o `num.tryParse` aceita "Infinity" e
/// "NaN", que o modelo não pode ter (DECISÃO do Líder, 10/12).
num? parseFiniteNumber(String s) {
  final n = num.tryParse(s.trim().replaceAll(',', '.'));
  return n != null && n.isFinite ? n : null;
}

/// Se [v] (um valor de uma propriedade ou de um flow) só tem números finitos.
bool isFiniteJson(Object? v) => switch (v) {
      double d => d.isFinite,
      Map<Object?, Object?> m => m.values.every(isFiniteJson),
      List<Object?> l => l.every(isFiniteJson),
      _ => true,
    };

/// O caminho de [c] (em [root]) para uma nota: `Formulário.` ou `Formulário.Componente.`.
String _pathOf(CompModel root, CompModel c) => c == root ? '${root.name}.' : '${root.name}.${c.name}.';

/// Só propriedades conhecidas que vieram a null, incluindo versões por língua.
/// Uma chave ausente (mesmo quando o valor por omissão é null) não dá aviso.
Iterable<String> nullPropertyPaths(CompModel root) sync* {
  for (final c in [root, ...root.descendants]) {
    for (final e in c.props.entries) {
      if (e.value != null) continue;
      final at = e.key.indexOf('@');
      final key = at < 0 ? e.key : e.key.substring(0, at);
      if (c.meta.prop(key) == null) continue;
      if (at >= 0 && (!isTranslatable(key) || !kLangCode.hasMatch(e.key.substring(at + 1)))) continue;
      yield '${_pathOf(root, c)}${e.key}';
    }
  }
}

/// O [CompModel.toJson] de [c] sem as entradas não finitas dos props e dos flows (uma cópia).
Map<String, Object?> _finiteJson(CompModel c, CompModel root, void Function(String path)? onDropped) {
  Map<String, Object?> keep(Map<String, Object?> m, String prefix) {
    final out = <String, Object?>{};
    for (final e in m.entries) {
      if (isFiniteJson(e.value)) {
        out[e.key] = e.value;
      } else {
        onDropped?.call('$prefix${e.key}');
      }
    }
    return out;
  }

  final path = _pathOf(root, c);
  final props = keep(c.props, path);
  // -1 repõe a elevação do tema. O zero explícito retira a sombra do FAB.
  if (c.type == 'TButton' && props['Elevation'] == -1) props.remove('Elevation');
  final flows = keep(c.flows, '${path}flows.');
  return {
    'type': c.type,
    'name': c.name,
    if (props.isNotEmpty) 'props': props,
    if (c.events.isNotEmpty) 'events': c.events,
    if (flows.isNotEmpty) 'flows': flows,
    if (c.children.isNotEmpty) 'children': [for (final k in c.children) _finiteJson(k, root, onDropped)],
  };
}

/// Tira de [root] e dos componentes dele as propriedades e os flows com um número que não é finito,
/// e devolve-os como no [encodeForm]. Para a gravação, antes do código gerado (o .g.dart também não
/// os deve receber); a importação do finamp com os tipos falhava toda por um Width Infinity.
List<String> dropNonFiniteProps(CompModel root) {
  final dropped = <String>[];
  void drop(Map<String, Object?> m, String prefix) {
    final bad = [
      for (final e in m.entries)
        if (!isFiniteJson(e.value)) e.key,
    ];
    for (final k in bad) {
      m.remove(k);
      dropped.add('$prefix$k');
    }
  }

  void walk(CompModel c) {
    final path = _pathOf(root, c);
    drop(c.props, path);
    drop(c.flows, '${path}flows.');
    c.children.forEach(walk);
  }

  walk(root);
  return dropped;
}

CompModel decodeForm(String text) {
  try {
    final j = jsonDecode(text) as Map<String, Object?>;
    return CompModel.fromJson(Map<String, Object?>.from(j['form'] as Map));
  } on TypeError {
    // Um campo em falta ou de outro tipo num .rform alheio: o mesmo erro que um nome inválido.
    throw FormatoComMarcas('o .rform tem um campo em falta ou do tipo errado');
  }
}

class RadProject {
  RadProject({
    required this.dir,
    required this.name,
    required this.forms,
    required this.mainForm,
    String? title,
    this.style = 'material',
    this.m3Metrics = true,
    this.startup = '',
    this.seedColor = '',
    this.secondaryColor = '',
    this.tertiaryColor = '',
    this.errorColor = '',
    this.fontFamily = '',
    this.themeMode = 'system',
    this.theme,
    this.adopted = false,
    this.runDevice = 'windows',
    List<String> assets = const [],
  }) : title = title ?? name,
       _assets = List.unmodifiable(assets);

  /// Os ficheiros da app que não são imagens (áudio, dados, documentos, fontes), como `assets/data/x.json`.
  /// Lida do .radproj passa pela lista branca ([validateAssetList]); ao gravar volta a validar-se. Vazia = o
  /// .radproj não a tem.
  List<String> get assets => _assets;
  set assets(List<String> v) => _assets = List.unmodifiable(v);
  List<String> _assets;

  /// Quantos ficheiros da lista já não estavam na pasta ao abrir o projeto (saíram da lista; aviso fixo
  /// [kAssetDroppedNotice]). Não se grava.
  int assetsDropped = 0;

  /// Onde o F9 corre a app: o id de um dispositivo do `flutter devices` ('windows' por omissão,
  /// 'chrome', o de um telemóvel ou emulador). Fica no .radproj.
  String runDevice;

  /// Os projetos anteriores à 1.3 não têm a chave e mantêm as medidas originais.
  bool m3Metrics;

  /// Projeto Flutter que já existia (aberto com 'Abrir projeto Flutter existente'):
  /// o DartRAD só gere lib/forms e lib/rad; não toca no lib/main.dart, no runner
  /// do Windows nem nas fontes do pubspec.
  bool adopted;

  /// Função assíncrona corrida antes do primeiro formulário, como
  /// 'app/arranque.dart#arrancar' (caminho a partir de lib/ e nome da função):
  /// abrir a base de dados, ler definições, preparar traduções e serviços.
  /// '' = nenhuma.
  String startup;

  /// Tema (estilo Material): cor principal, secundária, terciária e de erro
  /// ('#RRGGBB' ou um nome clXxx; '' = a do DartRAD), fonte ('' = a do sistema)
  /// e modo ('system', 'light' ou 'dark').
  String seedColor;
  String secondaryColor;
  String tertiaryColor;
  String errorColor;
  String fontFamily;
  String themeMode;

  /// O bloco "tema" versionado (papéis por modo, raios, densidade); null = o .radproj não o tem.
  ProjectTheme? theme;

  /// O ficheiro e a função do [startup] ('' se não houver).
  (String file, String function)? get startupParts {
    final i = startup.indexOf('#');
    if (startup.trim().isEmpty || i <= 0 || i == startup.length - 1) return null;
    final file = startup.substring(0, i).trim(), function = startup.substring(i + 1).trim();
    // Vão para o import e para uma chamada no main.dart gerado: um caminho simples e um identificador.
    if (!_startupFile.hasMatch(file) || !isIdentifier(function)) return null;
    // Nem esquemas que não sejam package: (file:, http:, uma unidade C:), nem "//" (partilhas de rede), nem
    // ".." como segmento (sair da pasta do projeto).
    final esquemaOk = !file.contains(':') || file.startsWith('package:');
    if (!esquemaOk || file.contains('//') || file.split('/').contains('..')) return null;
    return (file, function);
  }

  static final _startupFile = RegExp(r'^[A-Za-z0-9_][A-Za-z0-9_:./-]*\.dart$');

  /// Estilo visual: 'material' ou 'classic' (Windows clássico).
  String style;
  bool get classic => style == 'classic';

  final String dir;
  String name;
  String title;
  final List<String> forms;
  String mainForm;

  String get file => p.join(dir, '$name.radproj');
  String get packageName => packageNameFor(name);

  String formFile(String form) => _formsFile(form, 'rform');
  String userUnitFile(String form) => _formsFile(form, 'dart');
  String genUnitFile(String form) => _formsFile(form, 'g.dart');

  /// O ficheiro de [form] em lib/forms. Recusa um nome que sairia da pasta (defesa em
  /// profundidade: os nomes vindos de ficheiros já são validados por [isSafeFormName]).
  String _formsFile(String form, String ext) {
    final forms = p.join(dir, 'lib', 'forms');
    final f = p.join(forms, '${unitName(form)}.$ext');
    if (!p.isWithin(forms, f)) throw ArgumentError.value(form, 'form', 'nome fora de lib/forms');
    return f;
  }

  Map<String, Object?> toJson() => {
        'format': 'dartrad-project/1',
        'name': name,
        'title': title,
        'mainForm': mainForm,
        'style': style,
        'forms': forms,
        if (m3Metrics) 'm3Metrics': true,
        if (adopted) 'adopted': true,
        if (startup.isNotEmpty) 'startup': startup,
        if (runDevice != 'windows') 'runDevice': runDevice,
        if (assets.isNotEmpty) 'assets': assets,
        if (seedColor.isNotEmpty ||
            secondaryColor.isNotEmpty ||
            tertiaryColor.isNotEmpty ||
            errorColor.isNotEmpty ||
            fontFamily.isNotEmpty ||
            themeMode != 'system')
          'theme': {
            if (seedColor.isNotEmpty) 'seedColor': seedColor,
            if (secondaryColor.isNotEmpty) 'secondaryColor': secondaryColor,
            if (tertiaryColor.isNotEmpty) 'tertiaryColor': tertiaryColor,
            if (errorColor.isNotEmpty) 'errorColor': errorColor,
            if (fontFamily.isNotEmpty) 'fontFamily': fontFamily,
            if (themeMode != 'system') 'mode': themeMode,
          },
        if (theme case final t?) 'tema': t.toJson(),
      };

  /// Lê um .radproj. Os nomes (projeto, formulários) viram nomes de ficheiro e o runDevice vai
  /// para a linha de comandos do `flutter run`: um valor fora das regras dá [FormatException].
  factory RadProject.fromJson(String dir, Map<String, Object?> j) {
    final name = j['name'], mainForm = j['mainForm'], list = j['forms'], device = j['runDevice'] ?? 'windows';
    if (name is! String || mainForm is! String || device is! String || list is! List || list.any((f) => f is! String)) {
      throw FormatoComMarcas('falta um campo ou tem o tipo errado (name, mainForm, forms, runDevice)');
    }
    final forms = List<String>.from(list);
    final runDevice = device;
    for (final n in [name, mainForm, ...forms]) {
      if (!isSafeFormName(n)) throw FormatoComMarcas('nome inválido no .radproj: "{0}"', [n]);
    }
    if (!isSafeRunDevice(runDevice)) throw FormatoComMarcas('dispositivo inválido no .radproj: "{0}"', [runDevice]);
    // (a lista de ficheiros da app é entrada não confiável: só a sintaxe aqui, a frase fixa sem o caminho)
    final List<String> assets;
    try {
      assets = validateAssetList(j['assets']);
    } on AssetListInvalid catch (e) {
      throw FormatoComMarcas(e.message);
    }
    return RadProject._fromJson(dir, j, name, mainForm, forms, runDevice, assets);
  }

  factory RadProject._fromJson(String dir, Map<String, Object?> j, String name, String mainForm,
          List<String> forms, String runDevice, List<String> assets) =>
      RadProject(
        dir: dir,
        name: name,
        title: j['title'] as String?,
        mainForm: mainForm,
        style: j['style'] as String? ?? 'material',
        m3Metrics: j['m3Metrics'] == true,
        forms: forms,
        startup: j['startup'] as String? ?? '',
        adopted: j['adopted'] == true,
        runDevice: runDevice,
        assets: assets,
        seedColor: (j['theme'] as Map?)?['seedColor'] as String? ?? '',
        secondaryColor: (j['theme'] as Map?)?['secondaryColor'] as String? ?? '',
        tertiaryColor: (j['theme'] as Map?)?['tertiaryColor'] as String? ?? '',
        errorColor: (j['theme'] as Map?)?['errorColor'] as String? ?? '',
        fontFamily: (j['theme'] as Map?)?['fontFamily'] as String? ?? '',
        themeMode: (j['theme'] as Map?)?['mode'] as String? ?? 'system',
        theme: j.containsKey('tema') ? ProjectTheme.fromJson(j['tema']) : null,
      );
}

String unitName(String form) => snakeCase(form);

const _windowsReserved = {
  'con', 'prn', 'aux', 'nul', //
  'com1', 'com2', 'com3', 'com4', 'com5', 'com6', 'com7', 'com8', 'com9',
  'lpt1', 'lpt2', 'lpt3', 'lpt4', 'lpt5', 'lpt6', 'lpt7', 'lpt8', 'lpt9',
};

/// Um nome de projeto ou de formulário que pode virar nome de ficheiro: um identificador (letra
/// ou _, depois letras, dígitos e _) cuja unidade não é um nome reservado do Windows (con.dart
/// seria um dispositivo). Fecha a escrita fora da pasta do projeto ("..\", "C:\", "\\servidor").
bool isSafeFormName(String s) => isIdentifier(s) && !_windowsReserved.contains(unitName(s).toLowerCase());

/// Um id de dispositivo do `flutter devices` ('windows', 'chrome', 'emulator-5554',
/// '192.168.1.5:5555'): só letras, dígitos e . _ : -. Vai para a linha de comandos do
/// `flutter run`, que no Windows passa pelo cmd (o flutter é um .bat): & | ; espaços e aspas, nunca.
bool isSafeRunDevice(String s) => RegExp(r'^[A-Za-z0-9][A-Za-z0-9_.:\-]{0,127}$').hasMatch(s);
String formClassName(String form) => 'T$form';
String fieldName(String comp) => lowerFirst(comp);

String packageNameFor(String name) {
  var s = snakeCase(name).replaceAll(RegExp(r'[^a-z0-9_]'), '_');
  if (s.isEmpty || RegExp(r'^\d').hasMatch(s)) s = 'app_$s';
  if (dartReserved.contains(s)) s = '${s}_app';
  return s;
}
