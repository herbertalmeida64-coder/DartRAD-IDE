// Gerador de código Dart a partir do modelo do formulário, e utilitários
// para mexer na unidade do programador (inserir procedimentos de evento).
import 'flow.dart';
import 'meta.dart';
import 'model.dart';
import 'picture_path.dart';
import 'project_assets.dart' show assetsDeclareSource;
import 'project_theme.dart';
import 'project_widgets.dart' show projectClassKey;

const runtimeImport = '../rad/dartrad.dart';

/// Nome por omissão de um procedimento de evento: button1Click, formCreate…
String handlerDefault(CompModel c, String event) {
  final suffix = event.startsWith('On') ? event.substring(2) : event;
  return c.isRoot ? 'form$suffix' : '${lowerFirst(c.name)}$suffix';
}

/// Texto do .rform dentro de um comentário gerado: numa só linha e sem "*/", para nunca sair do comentário.
/// Um null fica vazio.
String noComentario(Object? v) =>
    '${v ?? ''}'.replaceAll(RegExp(r'[\r\n\u0085\u2028\u2029]+'), ' ').replaceAll('*/', '* /');

/// O gerador só escreve nomes de formulário e de componente que sejam identificadores seguros (o
/// [CompModel.fromJson] já os exige; isto cobre um modelo montado em memória): senão é [FormatException]
/// e nada se gera.
void _exigeNomesSeguros(CompModel root, {bool raizFormulario = true}) {
  if (raizFormulario ? !isSafeFormName(root.name) : !isIdentifier(root.name)) throw FormatException('nome de formulário inválido: "${root.name}"');
  for (final c in root.descendants) {
    if (!isIdentifier(c.name)) throw FormatException('nome de componente inválido: "${c.name}"');
  }
}

/// A nota que acompanha um valor que não era seguro: o gerador escreveu o valor por omissão no lugar dele.
const _reverNota = ' /* REVER: valor inválido no .rform, trocado pelo valor por omissão */';

final _corHex = RegExp(r'^#?(?:[0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$');
final _nomeSimples = RegExp(r'^[A-Za-z_]\w*$');
const _anchorKinds = {'akLeft', 'akTop', 'akRight', 'akBottom'};

/// Literal Dart para um valor JSON de uma propriedade. O valor pode vir de um .rform alheio, por isso nunca
/// é copiado tal e qual para o código: um enum só entra se for do tipo, a cor só em hexadecimal, o ícone e os
/// anchors só como nomes simples e um número só se for finito. O que falhar cai no valor por omissão da
/// propriedade, com uma nota "REVER" ao lado.
String dartLiteral(PropDesc d, Object? v) {
  String rever(String porOmissao) => '$porOmissao$_reverNota';
  switch (d.type) {
    case PType.picture:
      if (v != null && v is! String) return rever("''");
      return dartQuote(usablePicture(v));
    case PType.string:
      if (v == null) return "''";
      return v is String ? dartQuote(v) : rever("''");
    case PType.integer:
      if (v != null && v is! num) return rever('${_defaultNum(d).toInt()}');
      final n = v as num? ?? 0;
      if (!n.isFinite || n.abs() > 9007199254740992) return rever('${_defaultNum(d).toInt()}'); // acima de 2^53 não é exato (nem compila na web)
      return '${n.toInt()}';
    case PType.number:
      if (v != null && v is! num) return rever(_numLiteral(_defaultNum(d)));
      final n = v as num? ?? 0;
      if (!n.isFinite) return rever(_numLiteral(_defaultNum(d)));
      return _numLiteral(n);
    case PType.boolean:
      return v == true ? 'true' : 'false';
    case PType.color:
      final s = v is String ? (v.isEmpty ? 'clDefault' : v) : (v == null ? 'clDefault' : null);
      if (s != null && radColorValues.containsKey(s)) return s;
      final theme = s == null ? null : parseThemeAlpha(s);
      if (theme != null) return '${theme.name}.withAlpha(${theme.alpha})';
      if (s != null && _corHex.hasMatch(s)) {
        final hex = s.startsWith('#') ? s.substring(1) : s;
        return 'const Color(0x${(hex.length == 6 ? 'FF$hex' : hex).toUpperCase()})';
      }
      final def = d.def;
      return rever(def is String && radColorValues.containsKey(def) ? def : 'clDefault');
    case PType.icon:
      if (v == null || v == '') return 'null';
      if (v is String && _nomeSimples.hasMatch(v)) return 'Icons.$v';
      return rever('null');
    case PType.enumeration:
      final nomes = radEnumNames[d.enumType] ?? const <String>[];
      if (v is String && nomes.contains(v)) return '${d.enumType}.$v';
      final def = d.def;
      final por = def is String && nomes.contains(def) ? def : (nomes.isEmpty ? null : nomes.first);
      return por == null ? rever('null') : rever('${d.enumType}.$por');
    case PType.anchors:
      final l = v is List ? v : const [];
      if (l.every((e) => e is String && _anchorKinds.contains(e))) {
        return '{${l.map((s) => 'TAnchorKind.$s').join(', ')}}';
      }
      final def = d.def;
      final por = def is List ? def.whereType<String>().where(_anchorKinds.contains) : const <String>[];
      return rever('{${por.map((s) => 'TAnchorKind.$s').join(', ')}}');
    case PType.strings:
      if (v == null) return '[]';
      if (v is List && v.every((e) => e is String)) return '[${v.map((e) => dartQuote(e as String)).join(', ')}]';
      return rever('[]');
    case PType.component:
      if (v == null || v == '') return 'null';
      return v is String && _nomeSimples.hasMatch(v) ? fieldName(v) : rever('null');
    case PType.icons:
      if (v == null) return '[]';
      if (v is List && v.every((e) => e is String)) return '[${v.map((e) => _iconeDeLista(e as String)).join(', ')}]';
      return rever('[]');
  }
}

// Um inteiro até 10^15 escreve-se como inteiro; um número maior (ou com casas) escreve-se como o Dart o imprime (1e+19 é um
// literal double válido): o toInt() de um double enorme dava 9223372036854775807 sem aviso.
String _numLiteral(num n) {
  // Um inteiro de JSON acima de 2^53 não cabe exato num double (o setter é double): o literal em dígitos não compilava.
  final d = n.toDouble();
  return d == d.roundToDouble() && d.abs() < 1e15 ? '${d.toInt()}' : '$d';
}

num _defaultNum(PropDesc d) {
  final def = d.def;
  return def is num && def.isFinite ? def : 0;
}

String _iconeDeLista(String n) {
  final t = n.trim();
  if (t.isEmpty) return 'null';
  return _nomeSimples.hasMatch(t) ? 'Icons.$t' : 'null$_reverNota';
}

String _assign(PropDesc d, Object? v) =>
    d.type == PType.strings ? '.assign(${dartLiteral(d, v)})' : ' = ${dartLiteral(d, v)}';

Iterable<MapEntry<PropDesc, Object?>> _changedProps(CompModel c, {bool m3Metrics = false}) sync* {
  for (final d in c.meta.props) {
    if (d.designOnly || d.type == PType.component) continue;
    // Preserva o Dart das faixas antigas até o utilizador editar LabelType.
    if (c.type == 'TNavigationRail' && d.key == 'LabelType' &&
        c.props['LabelType'] == null && c.props['RailLabels'] == true) {
      yield const MapEntry(PropDesc('RailLabels', PType.boolean, def: false), true);
    }
    if (!c.props.containsKey(d.key)) continue;
    final v = c.props[d.key];
    // Omitir a atribuição conserva o valor do componente. Um zero ou false
    // explícito continua a ser escrito quando difere da omissão.
    if (v == null) continue;
    if (d.type == PType.picture && v is String && usablePicture(v).isEmpty) continue;
    if (d.key == 'TextScaleFactor' && !validLabelTextScale(v)) continue;
    // (a altura de um rótulo escreve-se sempre que o modelo a tem, mesmo a de omissão: sem altura
    // dada, o runtime dá-lhe a do texto, que é o que o importador quer de um SizedBox(width) à volta
    // de um Text; um rótulo do designer com Height 25 e sem AutoSize ficava com a do texto, MEDIUM 1
    // da revisão da fidelidade de 11/12)
    final labelHeight = d.key == 'Height' && (c.type == 'TLabel' || c.type == 'TDBText');
    // No TListTile sem altura dada o mínimo depende do número de linhas.
    final tileHeight = d.key == 'Height' && c.type == 'TListTile';
    // Nestes controlos, 75 por 25 explícito distingue-se do tamanho natural.
    final naturalSize = (d.key == 'Height' || d.key == 'Width') &&
        (c.type == 'TIconButton' || (m3Metrics && c.type == 'TButton'));
    // Sem Width a faixa acompanha Extended, mas uma largura explícita fica fixa.
    final railWidth = c.type == 'TNavigationRail' && d.key == 'Width';
    // Os 25 e 28 explícitos passam a ser diferentes da omissão apenas com a opção.
    final m3Height = m3Metrics &&
        ((d.key == 'Height' && (c.type == 'TComboBox' || c.type == 'TTrackBar' || c.type == 'TSwitch')) || d.key == 'TabBarHeight');
    // Os tamanhos M3 dos grupos só existem com a opção; o círculo da barra (Circular) é opt-in.
    final progressSize = (c.type == 'TProgressBar' &&
            ((m3Metrics && d.key == 'Height') || (d.key == 'Width' && c.props['Circular'] == true))) ||
        (m3Metrics && c.type == 'TActivityIndicator' && const {'Width', 'Height', 'Size'}.contains(d.key));
    final cardSize = c.type == 'TFlowPanel' && c.props['MaterialCard'] == true &&
        const {'Margin', 'Elevation', 'BorderRadius', 'Padding'}.contains(d.key);
    final dividerSize = m3Metrics && c.type == 'TItemList' && d.key == 'SeparatorSize';
    final lineSize = m3Metrics && c.type == 'TDivider' && (d.key == 'Height' || d.key == 'Width');
    // Preservar também Width 75 e Height 25 explícitos com as medidas do Flutter.
    final optionHeight = m3Metrics && (d.key == 'Height' || d.key == 'Width') &&
        (c.type == 'TCheckBox' || c.type == 'TRadioButton');
    // O TEdit distingue a altura explícita de 25 da altura natural.
    final naturalHeight = d.key == 'Height' && c.type == 'TEdit' && c.props['FlutterMetrics'] == true;
    final barHeight = m3Metrics && ((d.key == 'Height' && c.type == 'TNavigationBar') ||
        (d.key == 'TitleBarHeight' && c.isRoot));
    if (deepEquals(v, d.def) &&
        !labelHeight && !tileHeight && !naturalSize && !railWidth &&
        !m3Height && !cardSize && !dividerSize && !lineSize && !progressSize &&
        !optionHeight && !naturalHeight && !barHeight) {
      continue;
    }
    yield MapEntry(d, v);
  }
}

/// As versões por língua dos textos de [c] ("Caption@en": "Customers" no .rform), como chamadas
/// `translate('caption', 'en', 'Customers')`. Só os textos (isTranslatable) e línguas bem escritas.
Iterable<String> _translations(CompModel c) sync* {
  for (final e in c.props.entries) {
    final at = e.key.indexOf('@');
    if (at <= 0) continue;
    final d = c.meta.prop(e.key.substring(0, at));
    final lang = e.key.substring(at + 1);
    final text = e.value;
    if (d == null || d.type != PType.string || !isTranslatable(d.key)) continue;
    if (!kLangCode.hasMatch(lang) || text is! String) continue;
    yield "translate('${d.dart}', '$lang', ${dartQuote(text)})";
  }
}

/// As ligações entre componentes (dbEdit1.dataSource = dataSource1): só depois de criados
/// todos, porque o outro pode vir mais abaixo. Ligações a nomes que já não existem saltam-se.
List<String> _componentLinks(Iterable<CompModel> comps) {
  final names = {for (final c in comps) c.name.toLowerCase()};
  return [
    for (final c in comps)
      for (final d in c.meta.props)
        if (d.type == PType.component && !d.designOnly)
          if (c.props[d.key] case final String n when n.isNotEmpty && names.contains(n.toLowerCase()))
            '${fieldName(c.name)}.${d.dart} = ${fieldName(n)};',
  ];
}

/// Código que cria em tempo de execução a árvore de componentes de [root] (para os
/// "cartões em código" do importador): uma variável local por componente, com as
/// propriedades alteradas, e cada filho posto no pai. Devolve as linhas (sem indentação).
List<String> componentConstructionCode(CompModel root, {bool m3Metrics = false}) {
  _exigeNomesSeguros(root, raizFormulario: false);
  final out = <String>[];
  void make(CompModel c, String? parent) {
    final v = fieldName(c.name);
    final b = StringBuffer('final $v = ${c.type}()');
    for (final e in _changedProps(c, m3Metrics: m3Metrics)) {
      b.write('..${e.key.dart}${_assign(e.key, e.value)}');
    }
    for (final t in _translations(c)) {
      b.write('..$t');
    }
    out.add('${b.toString()};');
    if (parent != null) out.add('$parent.add($v);');
    for (final k in c.children) {
      make(k, v);
    }
  }

  make(root, null);
  out.addAll(_componentLinks([root, ...root.descendants]));
  return out;
}

/// Os componentes cujos filhos são o modelo de um item (o TItemList e a grelha TItemGrid): os filhos não
/// são campos da forma, nascem na função `template`, uma vez por item.
const itemTemplateTypes = {'TItemList', 'TItemGrid'};

/// O corpo da função `template` de um TItemList [list]: cria os filhos do modelo dentro de `item`
/// (com o nome, para `item['Nome']`), as ligações (a outros do modelo ou a campos da forma, em
/// [formNames]) e os eventos, que juntam o procedimento a [handlers].
List<String> _templateCode(CompModel list, Set<String> formNames, List<String> handlers, bool m3Metrics) {
  final out = <String>[];
  final members = list.descendants.toList();
  void make(CompModel c, String parent) {
    final v = fieldName(c.name);
    final b = StringBuffer('final $v = ${c.type}()..name = ${dartQuote(c.name)}');
    for (final e in _changedProps(c, m3Metrics: m3Metrics)) {
      b.write('..${e.key.dart}${_assign(e.key, e.value)}');
    }
    for (final t in _translations(c)) {
      b.write('..$t');
    }
    out
      ..add('$b;')
      ..add('$parent.add($v);');
    for (final k in c.children) {
      make(k, v);
    }
  }

  for (final c in list.children) {
    make(c, 'item');
  }
  final names = {...formNames, for (final m in members) m.name.toLowerCase()};
  for (final m in members) {
    for (final d in m.meta.props) {
      if (d.type != PType.component || d.designOnly) continue;
      if (m.props[d.key] case final String n when n.isNotEmpty && names.contains(n.toLowerCase())) {
        out.add('${fieldName(m.name)}.${d.dart} = ${fieldName(n)};');
      }
    }
    for (final e in m.events.entries) {
      if (!m.meta.events.contains(e.key) || !isIdentifier(e.value)) continue;
      out.add('${fieldName(m.name)}.${lowerFirst(e.key)} = ${e.value};');
      if (!handlers.contains(e.value)) handlers.add(e.value);
    }
  }
  return out;
}

/// Gera a unidade <form>.g.dart (classe base com os componentes).
String generateFormBase(CompModel form, {bool m3Metrics = false}) {
  _exigeNomesSeguros(form);
  final b = StringBuffer();
  final unit = unitName(form.name);
  final cls = '${formClassName(form.name)}Base';
  final line = '// ${'=' * 76}';
  b
    ..writeln(line)
    ..writeln('// GERADO pelo DartRAD IDE a partir de $unit.rform.')
    ..writeln('// NÃO EDITAR: é refeito sempre que o formulário é gravado.')
    ..writeln('// O teu código vai em $unit.dart.')
    ..writeln(line)
    ..writeln('// ignore_for_file: unused_import, prefer_const_constructors')
    ..writeln()
    ..writeln("import 'package:flutter/material.dart';")
    ..writeln("import '$runtimeImport';");
  // Unidades opcionais (áudio…) usadas por este formulário.
  for (final u in unitsUsedBy(form.descendants.map((c) => c.type))) {
    b.writeln("import '../rad/${radUnits[u]!.file}';");
  }
  // Imports pedidos pelos TWidgetHost (os widgets de fora do DartRAD que mostram).
  final extra = <String>{};
  var ignoredImport = false;
  for (final c in form.descendants) {
    if (c.type != 'TWidgetHost') continue;
    for (final l in (c.prop('Imports') as List? ?? const []).cast<String>()) {
      if (l.trim().isEmpty) continue;
      final imp = widgetHostImport(l);
      if (imp == null) {
        ignoredImport = true;
      } else {
        extra.add(imp);
      }
    }
  }
  for (final l in extra) {
    b.writeln(l);
  }
  if (ignoredImport) {
    b.writeln("// Imports ignorado: só se aceita um import de uma linha (import '…';) ou um caminho simples.");
  }
  // Formulários abertos pelos fluxogramas.
  for (final f in formsOpenedByFlows(form)) {
    b.writeln("import '${unitName(f)}.dart';");
  }
  b
    ..writeln()
    ..writeln('abstract class $cls extends TForm {');

  // Os filhos de um TItemList são o modelo de um item: não são campos da forma, nascem na função
  // `template` da lista, uma vez por item.
  final inTemplate = <CompModel>{
    for (final c in form.descendants)
      if (itemTemplateTypes.contains(c.type)) ...c.descendants,
  };
  final comps = [
    for (final c in form.descendants)
      if (!inTemplate.contains(c)) c,
  ];
  final handlers = <String>[];
  for (final c in comps) {
    b.writeln('  late final ${c.type} ${fieldName(c.name)};');
  }
  if (comps.isNotEmpty) b.writeln();

  b
    ..writeln('  $cls() {')
    ..writeln('    name = ${dartQuote(form.name)};');
  // Também funciona em projetos adotados, cujo main.dart pertence ao utilizador.
  if (m3Metrics) b.writeln('    super.m3Metrics = true;');
  for (final e in _changedProps(form, m3Metrics: m3Metrics)) {
    b.writeln('    ${e.key.dart}${_assign(e.key, e.value)};');
  }
  for (final t in _translations(form)) {
    b.writeln('    $t;');
  }

  for (final c in comps) {
    final f = fieldName(c.name);
    b
      ..writeln()
      ..writeln('    $f = ${c.type}()')
      ..write('      ..name = ${dartQuote(c.name)}');
    for (final e in _changedProps(c, m3Metrics: m3Metrics)) {
      b.write('\n      ..${e.key.dart}${_assign(e.key, e.value)}');
    }
    for (final t in _translations(c)) {
      b.write('\n      ..$t');
    }
    b.writeln(';');
    // TWidgetHost com WidgetCode: o builder mostra esse widget.
    final code = c.type == 'TWidgetHost' ? (c.prop('WidgetCode') as String? ?? '').trim() : '';
    // Um host estruturado com problemas (um ramo que o código não usa, um filho num ramo que o host
    // não tem): o código gerado não compila e diz porquê. Nunca se gera código que cala um filho.
    if (c.type == 'TWidgetHost') {
      for (final p in hostSlotProblems(c)) {
        b.writeln('    const <Never>[${dartQuote('ERRO DO DARTRAD: $p')}];');
      }
    }
    if (code.isNotEmpty) {
      // Com filhos, o código recebe-os em `child` (todos, em coluna) e `children` (a lista);
      // só se declara o que o código usa, para não ficarem variáveis por usar. Cada ramo (Slots)
      // que o código usa vem antes, pela ordem dos Slots; o WidgetCode vai tal como foi escrito.
      final slots = [
        for (final s in _hostSlots(c))
          if (_slotName.hasMatch(_slotVar(s)) && hostCodeUses(code, _slotVar(s))) s,
      ];
      final taken = {for (final s in slots) _slotVar(s)};
      final kids = c.children.any((k) => ((k.prop('Slot') as String?) ?? '').isEmpty);
      final child = kids && !taken.contains('child') && hostCodeUses(code, 'child');
      final children = kids && !taken.contains('children') && hostCodeUses(code, 'children');
      if (child || children || slots.isNotEmpty) {
        b.writeln('    $f.builder = (context) {');
        if (child) b.writeln('      final child = $f.buildChild(context);');
        if (children) b.writeln('      final children = $f.buildChildren(context);');
        for (final s in slots) {
          final v = _slotVar(s);
          final call = s.endsWith('[]') ? 'buildSlotList' : 'buildSlot';
          b.writeln('      final $v = $f.$call(context, ${dartQuote(v)});');
        }
        b
          ..writeln('      return $code;')
          ..writeln('    };');
      } else {
        b.writeln('    $f.builder = (context) => $code;');
      }
    }
    final parent = c.parent;
    final into = (parent == null || parent.isRoot) ? 'add' : '${fieldName(parent.name)}.add';
    b.writeln('    $into($f);');
    if (itemTemplateTypes.contains(c.type) && c.children.isNotEmpty) {
      b.writeln('    $f.template = (item) {');
      for (final l in _templateCode(c, {for (final x in comps) x.name.toLowerCase()}, handlers, m3Metrics)) {
        b.writeln('      $l');
      }
      b.writeln('    };');
    }
  }

  final links = _componentLinks(comps);
  if (links.isNotEmpty) {
    b
      ..writeln()
      ..writeln('    // Ligações entre componentes')
      ..writeAll(links.map((l) => '    $l\n'));
  }

  final wiring = <String>[];
  for (final c in [form, ...comps]) {
    for (final e in c.events.entries) {
      if (!c.meta.events.contains(e.key) || !isIdentifier(e.value)) continue;
      final target = c.isRoot ? '' : '${fieldName(c.name)}.';
      wiring.add('    $target${lowerFirst(e.key)} = ${e.value};');
      if (!handlers.contains(e.value)) handlers.add(e.value);
    }
  }
  if (wiring.isNotEmpty) {
    b
      ..writeln()
      ..writeln('    // Eventos')
      ..writeAll(wiring.map((w) => '$w\n'));
  }
  b.writeln('  }');

  // Eventos desenhados em fluxograma: o procedimento é gerado aqui.
  final flows = <String, (CompModel, String, EventFlow)>{};
  for (final c in [form, ...comps]) {
    for (final e in c.flows.entries) {
      final h = c.events[e.key];
      if (h == null || !isIdentifier(h) || flows.containsKey(h)) continue;
      flows[h] = (c, e.key, EventFlow.fromJson(e.value));
    }
  }
  final coded = [
    for (final h in handlers)
      if (!flows.containsKey(h)) h,
  ];
  if (coded.isNotEmpty) {
    b
      ..writeln()
      ..writeln('  // Procedimentos de evento: implementa-os em $unit.dart');
    for (final h in coded) {
      b.writeln('  void $h(TComponent sender);');
    }
  }
  final procs = <String>{for (final f in flows.values) ...flowProcs(f.$3)}..removeAll(handlers);
  if (procs.isNotEmpty) {
    b
      ..writeln()
      ..writeln('  // Procedimentos chamados pelos fluxogramas: implementa-os em $unit.dart');
    for (final pr in procs) {
      b.writeln('  Future<void> $pr(TComponent sender);');
    }
  }
  for (final e in flows.entries) {
    final (c, ev, f) = e.value;
    b
      ..writeln()
      ..writeln('  // Fluxograma de ${c.isRoot ? form.name : c.name}.${noComentario(ev)} (muda-se no editor de fluxogramas).')
      ..writeln('  Future<void> ${e.key}(TComponent sender) async {')
      ..write(flowToDart(f, form))
      ..writeln('  }');
  }
  b.writeln('}');
  return b.toString();
}

/// Os formulários abertos pelos fluxogramas de [form] (fora o próprio), para os imports.
Set<String> formsOpenedByFlows(CompModel form) => {
  for (final c in [form, ...form.descendants])
    for (final f in c.flows.values) ...flowForms(EventFlow.fromJson(f)),
}..removeWhere((n) => n.toLowerCase() == form.name.toLowerCase());

/// Se o [code] de um WidgetCode usa a variável [name] (`child` ou `children`): a palavra solta,
/// sem ser o nome de um argumento (`child:`) nem um membro (`.child`). Igual ao
/// TWidgetHost.codeUses do runtime, que o designer usa para avisar.
/// Os ramos de um TWidgetHost estruturado (a propriedade Slots: 'title', 'actions[]'…), sem vazios.
List<String> _hostSlots(CompModel host) => [
  for (final s in (host.prop('Slots') as List? ?? const []).cast<String>())
    if (s.trim().isNotEmpty) s.trim(),
];

/// O nome da variável de um ramo: 'actions[]' → 'actions'.
String _slotVar(String slot) => slot.endsWith('[]') ? slot.substring(0, slot.length - 2) : slot;

final _slotName = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');

/// O que impede um TWidgetHost estruturado de gerar código fiel, numa frase por problema: um ramo
/// que não é um nome de variável, um ramo com filhos que o WidgetCode não usa (os filhos ficavam
/// calados) e um filho num ramo que o host não tem. Vazio num host de hoje (sem Slots nem Slot).
/// O codegen escreve cada um como um erro de compilação; o designer mostra-os como aviso.
List<String> hostSlotProblems(CompModel host) {
  final code = (host.prop('WidgetCode') as String? ?? '').trim();
  final slots = _hostSlots(host);
  final out = <String>[];
  for (final s in slots) {
    final v = _slotVar(s);
    if (!_slotName.hasMatch(v)) {
      out.add("O ramo '$s' do ${host.name} não é um nome de variável (só letras, algarismos e _).");
      continue;
    }
    final kids = host.children.where((k) => k.prop('Slot') == s).length;
    if (kids > 0 && code.isNotEmpty && !hostCodeUses(code, v)) {
      out.add("O ramo '$s' do ${host.name} tem $kids filho(s) mas o WidgetCode não usa '$v': ficavam calados.");
    }
  }
  for (final k in host.children) {
    final s = (k.prop('Slot') as String?) ?? '';
    if (s.isNotEmpty && !slots.contains(s)) {
      out.add("O ${k.name} está no ramo '$s', que o ${host.name} não tem (Slots: ${slots.join(', ')}).");
    }
  }
  return out;
}

/// Os níveis da medida da conversão: um componente nativo (fora de um host, ou convertido dentro de
/// um), um host estruturado (um TWidgetHost com componentes convertidos lá dentro), um host opaco (um
/// TWidgetHost só com código) e um componente do projeto (um TWidgetHost com um widget da app, com a
/// ProjectClass: conta à parte e não como nativo, até o Líder decidir o que é "nativo").
enum HostLevel { native, structured, opaque, project }

/// O nível de [c]: um widget do projeto conta como tal; um TWidgetHost com filhos é estruturado, sem
/// filhos é opaco; qualquer outro componente (também os convertidos dentro de um host) é nativo.
HostLevel hostLevel(CompModel c) {
  final cls = c.props[projectClassKey];
  if (c.type == 'TWidgetHost' && cls is String && cls.isNotEmpty) return HostLevel.project;
  // Um TLayoutBox (o LayoutBuilder) só é nativo quando os ramos o são: com um host num ramo, conta
  // como estruturado (os ramos nativos dele contam à parte, como nativos).
  if (c.type == 'TLayoutBox') {
    return c.children.any((k) => k.type == 'TWidgetHost') ? HostLevel.structured : HostLevel.native;
  }
  if (c.type != 'TWidgetHost') return HostLevel.native;
  return c.children.isEmpty ? HostLevel.opaque : HostLevel.structured;
}

/// Quantos componentes de [form] (sem contar o formulário) há em cada nível, para o portão e os
/// relatórios.
({int native, int structured, int opaque, int project}) hostLevels(CompModel form) {
  var native = 0, structured = 0, opaque = 0, project = 0;
  for (final c in form.descendants) {
    switch (hostLevel(c)) {
      case HostLevel.native:
        native++;
      case HostLevel.structured:
        structured++;
      case HostLevel.opaque:
        opaque++;
      case HostLevel.project:
        project++;
    }
  }
  return (native: native, structured: structured, opaque: opaque, project: project);
}

/// Os ramos que o inspetor oferece no Slot de [child]: '' (o child/children do host), os Slots do
/// TWidgetHost pai e, se não estiver entre eles, o valor atual (para não se perder ao abrir a
/// lista). Vazio fora de um TWidgetHost.
List<String> hostSlotChoices(CompModel child) {
  final host = child.parent;
  if (host == null || host.type != 'TWidgetHost') return const [];
  final cur = (child.prop('Slot') as String?) ?? '';
  final slots = _hostSlots(host);
  return ['', ...slots, if (cur.isNotEmpty && !slots.contains(cur)) cur];
}

bool hostCodeUses(String code, String name) {
  for (final m in RegExp('(?<![\\w\$])$name(?![\\w\$])').allMatches(code)) {
    final before = code.substring(0, m.start).trimRight();
    final after = code.substring(m.end).trimLeft();
    final member = before.endsWith('.') && !before.endsWith('...'); // `...children` é a lista
    final label = after.startsWith(':') && (before.endsWith('(') || before.endsWith(','));
    if (!member && !label) return true;
  }
  return false;
}

final _importUri = RegExp(r'^[A-Za-z0-9_:/.~%+@-]+$');
final _importLine = RegExp(
  r'''^import\s+(['"])([A-Za-z0-9_:/.~%+@-]+)\1((?:\s+(?:deferred\s+as\s+\w+|as\s+\w+|(?:show|hide)\s+\w+(?:\s*,\s*\w+)*))*)\s*;?$''',
);

final _exportLine = RegExp(
  r'''^export\s+(['"])([A-Za-z0-9_:/.~%+@-]+)\1((?:\s+(?:show|hide)\s+\w+(?:\s*,\s*\w+)*)*)\s*;?$''',
);

/// Uma linha de Imports do TWidgetHost → diretiva import, ou null se não for de confiança. Aceita um
/// caminho simples ('package:x/y.dart', '../screens/home.dart', com ou sem aspas e ';') ou um import de uma
/// linha (`import '…';`, com as, deferred as, show ou hide). O que levar mais alguma coisa atrás (código
/// Dart, outra linha, um comentário) fica de fora: a linha entra tal e qual no ficheiro gerado, que corre.
String? widgetHostImport(String line) {
  final l = line.trim();
  if (l.isEmpty) return null;
  if (l.startsWith('import ')) {
    final m = _importLine.firstMatch(l);
    if (m == null) return null;
    final rest = m[3]!.trim().replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r'\s*,\s*'), ', ');
    return "import '${m[2]}'${rest.isEmpty ? '' : ' $rest'};";
  }
  if (l.startsWith('export ')) {
    final m = _exportLine.firstMatch(l);
    if (m == null) return null;
    final rest = m[3]!.trim().replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r'\s*,\s*'), ', ');
    return "export '${m[2]}'${rest.isEmpty ? '' : ' $rest'};";
  }
  // Tira aspas e ';' que alguém tenha escrito à volta do caminho.
  final uri = l.replaceAll(RegExp(r'''^['"]|['"];?$'''), '').replaceAll(RegExp(r';$'), '');
  return _importUri.hasMatch(uri) ? "import '$uri';" : null;
}

/// Unidade inicial do programador (<form>.dart).
String initialUserUnit(String form) {
  final unit = unitName(form);
  final cls = formClassName(form);
  return '''// Unidade do formulário $form.
// O desenho está em $unit.rform e o código gerado em $unit.g.dart.
// Escreve aqui os procedimentos de evento: duplo clique num componente no
// designer cria o método e traz-te para aqui.
// ignore_for_file: unused_import, annotate_overrides

import 'package:flutter/material.dart';
import '$runtimeImport';
import '$unit.g.dart';

class $cls extends ${cls}Base {
}
''';
}

/// As atribuições do tema do projeto à Application (no main.dart gerado e no tema.dart exportado). Sem o
/// bloco "tema", as mesmas linhas de sempre.
List<String> themeStatements(RadProject proj) {
  String? color(String s) {
    if (s.trim().isEmpty) return null;
    return dartLiteral(const PropDesc('Color', PType.color), s.trim());
  }

  final lines = <String>[
    if (color(proj.seedColor) case final c?) '  Application.seedColor = $c;',
    if (color(proj.secondaryColor) case final c?) '  Application.secondaryColor = $c;',
    if (color(proj.tertiaryColor) case final c?) '  Application.tertiaryColor = $c;',
    if (color(proj.errorColor) case final c?) '  Application.errorColor = $c;',
    if (proj.fontFamily.trim().isNotEmpty) '  Application.fontFamily = ${dartQuote(proj.fontFamily.trim())};',
    if (proj.themeMode == 'light') '  Application.themeMode = TThemeMode.tmLight;',
    if (proj.themeMode == 'dark') '  Application.themeMode = TThemeMode.tmDark;',
  ];
  final t = proj.theme;
  if (t == null || t.readOnly) return lines;
  for (final (mode, roles) in [('lightColors', t.light), ('darkColors', t.dark)]) {
    final args = [
      for (final e in roles.entries)
        // Só cores fixas: um nome do tema (clPrimary) não pode definir o próprio tema, e um nome que não
        // existe não compilava.
        if (!e.value.startsWith('cl') || radColorValues[e.value] != null) '        ${e.key}: ${color(e.value)},',
    ];
    if (args.isNotEmpty) lines.add('  Application.$mode = (c) => c.copyWith(\n${args.join('\n')}\n      );');
  }
  String number(double v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';
  for (final (name, radius) in [
    ('controlRadius', t.controlRadius),
    ('cardRadius', t.cardRadius),
    ('dialogRadius', t.dialogRadius),
  ]) {
    if (radius != null) lines.add('  Application.$name = ${number(radius)};');
  }
  if (kThemeDensities[t.density] case final d?) lines.add('  Application.density = VisualDensity.$d;');
  lines.addAll(themeExtraStatements(t, textFamily: proj.fontFamily.trim()));
  return lines;
}

/// Os estilos de texto dos títulos (os que levam a letra dos títulos): os display e os headline. Os
/// title (de cartões, listas e diálogos) ficam na letra do texto.
const kTitleTextStyles = [
  'displayLarge', 'displayMedium', 'displaySmall', //
  'headlineLarge', 'headlineMedium', 'headlineSmall',
];

/// O tema de cada parte das barras: o construtor e o argumento de cada lugar de [kThemeBarSlots].
const kThemeBarArgs = {
  'topo.fundo': ('AppBarTheme', 'backgroundColor'),
  'topo.texto': ('AppBarTheme', 'foregroundColor'),
  'navegacao.fundo': ('NavigationBarThemeData', 'backgroundColor'),
  'navegacao.indicador': ('NavigationBarThemeData', 'indicatorColor'),
};

/// A letra dos títulos e as barras do bloco [t] (versão 2): o radTheme de cada modo, já com o resto do
/// tema aplicado, mais o textTheme dos títulos e o appBarTheme/navigationBarTheme, posto no
/// Application.lightTheme/darkTheme. A família em falta não dá erro: os títulos caem na letra do texto
/// ([textFamily], o fontFamilyFallback). Sem nada disto, nenhuma linha (o main.dart fica como sempre).
List<String> themeExtraStatements(ProjectTheme t, {String textFamily = ''}) {
  if (t.readOnly) return const [];
  final family = t.titleFontFamily;
  final bars = t.bars;
  if (family == null && bars.isEmpty) return const [];
  final out = <String>[
    '  // A letra dos títulos e as barras (bloco "tema"): sobre o tema de cada modo',
    '  Application.lightTheme = null;',
    '  Application.darkTheme = null;',
    '  ThemeData temaExtra(ThemeData t) {',
  ];
  final args = <String>[];
  if (family != null) {
    final fallback = textFamily.isEmpty || textFamily == family ? '' : ', fontFamilyFallback: const [${dartQuote(textFamily)}]';
    out
      ..add('    TextStyle? titulo(TextStyle? s) => s?.copyWith(fontFamily: ${dartQuote(family)}$fallback);')
      ..add('    final x = t.textTheme;');
    args.add('      textTheme: x.copyWith(${[for (final k in kTitleTextStyles) '$k: titulo(x.$k)'].join(', ')}),');
  }
  for (final (ctor, name) in [('AppBarTheme', 'appBarTheme'), ('NavigationBarThemeData', 'navigationBarTheme')]) {
    final parts = [
      for (final e in kThemeBarArgs.entries)
        if (e.value.$1 == ctor && bars[e.key] != null) '${e.value.$2}: t.colorScheme.${bars[e.key]}',
    ];
    if (parts.isNotEmpty) args.add('      $name: $ctor(${parts.join(', ')}),');
  }
  out
    ..add('    return t.copyWith(')
    ..addAll(args)
    ..add('    );')
    ..add('  }')
    ..add('  Application.lightTheme = temaExtra(radTheme());')
    ..add('  Application.darkTheme = temaExtra(radTheme(brightness: Brightness.dark));');
  return out;
}

/// lib/main.dart do projeto. Com [routes] (o projeto tem um mapa de rotas, o rotas.json), importa o
/// lib/rad/rotas.g.dart e liga-o ao Application.routes antes de arrancar; sem ele, fica como sempre.
String generateMain(RadProject proj, {bool routes = false}) {
  final startup = proj.startupParts;
  final b = StringBuffer()
    ..writeln('// GERADO pelo DartRAD IDE a partir de ${proj.name}.radproj.')
    ..writeln('// NÃO EDITAR: é refeito sempre que o projeto é gravado.')
    ..writeln('// O tema e o arranque mudam-se em Projeto ▸ Opções do projeto.')
    ..writeln('// ignore_for_file: unused_import')
    ..writeln()
    ..writeln("import 'package:flutter/material.dart';")
    ..writeln("import 'rad/dartrad.dart';");
  for (final f in proj.forms) {
    b.writeln("import 'forms/${unitName(f)}.dart';");
  }
  if (startup != null) b.writeln("import '${startup.$1}' as startup;");
  if (routes) b.writeln("import 'rad/rotas.g.dart';");

  final theme = themeStatements(proj);
  b
    ..writeln()
    ..writeln('Future<void> main(List<String> args) async {')
    ..writeln('  WidgetsFlutterBinding.ensureInitialized();');
  if (theme.isNotEmpty) {
    b
      ..writeln('  // Tema do projeto')
      ..writeAll(theme.map((l) => '$l\n'));
  }
  if (startup != null) {
    b
      ..writeln('  // Arranque: corre antes do primeiro formulário (${startup.$1})')
      ..writeln('  await startup.${startup.$2}();');
  }
  if (routes) {
    b
      ..writeln('  // O mapa de rotas do projeto (rotas.json): os caminhos que abrem cada formulário')
      ..writeln('  Application.routes = radRoutes;');
  }
  final declare = assetsDeclareSource(proj.assets);
  if (declare != null) {
    b
      ..writeln('  // Os ficheiros da app (áudio, dados, documentos, fontes): a lista fechada do projeto')
      ..writeln('  $declare');
  }
  b
    ..writeln('  Application.run(')
    ..writeln('    title: ${dartQuote(proj.title)},')
    ..write(proj.classic ? '    style: TRadStyle.rsClassic,\n' : '')
    ..writeln('    mainForm: () => ${formClassName(proj.mainForm)}(),')
    // Os argumentos da linha de comandos: fora de release, --dartrad-drive corre um guião.
    ..writeln('    args: args,')
    ..writeln('  );')
    ..writeln('}');
  return b.toString();
}

// -----------------------------------------------------------------------------
// Procedimentos de evento na unidade do programador
// -----------------------------------------------------------------------------

/// O tipo devolvido por um procedimento de evento: `void`, ou `Future<void>` nos que são async.
const _handlerType = r'(?:\bvoid|\bFuture<void>)\s+';

final _handlerRe = RegExp('$_handlerType([A-Za-z_]\\w*)\\s*\\(\\s*TComponent\\s+\\w+\\s*\\)');

/// Nomes dos procedimentos (`void x(TComponent sender)`, ou `Future<void> x(...) async`) já escritos.
Set<String> listHandlers(String code) => {for (final m in _handlerRe.allMatches(_stripComments(code))) m[1]!};

String _stripComments(String code) => code
    .replaceAllMapped(RegExp(r'/\*[\s\S]*?\*/'), (m) => ' ' * m[0]!.length)
    .replaceAllMapped(RegExp(r'//[^\n]*'), (m) => ' ' * m[0]!.length);

/// Posição do cursor dentro do corpo do procedimento [handler], ou null.
int? findHandler(String code, String handler) {
  final re = RegExp('$_handlerType${RegExp.escape(handler)}\\s*\\([^)]*\\)\\s*(?:async\\s*)?\\{');
  final m = re.firstMatch(_stripComments(code));
  if (m == null) return null;
  var pos = m.end;
  if (pos < code.length && code[pos] == '\n') {
    pos++;
    while (pos < code.length && code[pos] == ' ') {
      pos++;
    }
  }
  return pos;
}

/// Substitui o corpo do procedimento [handler] (null se não o encontrar).
String? replaceHandlerBody(String code, String handler, String body) {
  final m = RegExp('$_handlerType${RegExp.escape(handler)}\\s*\\([^)]*\\)\\s*(?:async\\s*)?\\{')
      .firstMatch(_stripComments(code));
  if (m == null) return null;
  final open = m.end - 1;
  final close = _matchBrace(code, open);
  if (close < 0) return null;
  final lines = body.replaceAll('\r', '').trimRight().split('\n');
  // Indentação de 4 espaços, mantendo a indentação relativa do corpo.
  final minIndent =
      lines
          .where((l) => l.trim().isNotEmpty)
          .map((l) => l.length - l.trimLeft().length)
          .fold<int?>(null, (a, b) => a == null || b < a ? b : a) ??
      0;
  final inner = lines.map((l) => l.trim().isEmpty ? '' : '    ${l.substring(minIndent)}').join('\n');
  return '${code.substring(0, open + 1)}\n$inner\n  ${code.substring(close)}';
}

int _matchBrace(String code, int open) {
  var depth = 0;
  var i = open;
  while (i < code.length) {
    final ch = code[i];
    if (ch == '/' && i + 1 < code.length && code[i + 1] == '/') {
      final nl = code.indexOf('\n', i);
      i = nl < 0 ? code.length : nl;
      continue;
    }
    if (ch == '/' && i + 1 < code.length && code[i + 1] == '*') {
      final e = code.indexOf('*/', i + 2);
      i = e < 0 ? code.length : e + 2;
      continue;
    }
    if (ch == "'" || ch == '"') {
      final triple = code.startsWith(ch * 3, i);
      final q = triple ? ch * 3 : ch;
      var j = i + q.length;
      while (j < code.length) {
        if (code[j] == r'\') {
          j += 2;
          continue;
        }
        if (code.startsWith(q, j)) break;
        if (!triple && code[j] == '\n') break;
        j++;
      }
      i = j + q.length;
      continue;
    }
    if (ch == '{') depth++;
    if (ch == '}') {
      depth--;
      if (depth == 0) return i;
    }
    i++;
  }
  return -1;
}

/// Índice da chaveta que fecha a classe [className], ou -1.
int classCloseBrace(String code, String className) {
  final m = RegExp('class\\s+${RegExp.escape(className)}\\b[^{]*\\{').firstMatch(_stripComments(code));
  if (m == null) return -1;
  var depth = 0;
  var i = m.end - 1;
  while (i < code.length) {
    final ch = code[i];
    if (ch == '/' && i + 1 < code.length && code[i + 1] == '/') {
      final nl = code.indexOf('\n', i);
      i = nl < 0 ? code.length : nl;
      continue;
    }
    if (ch == '/' && i + 1 < code.length && code[i + 1] == '*') {
      final e = code.indexOf('*/', i + 2);
      i = e < 0 ? code.length : e + 2;
      continue;
    }
    if (ch == "'" || ch == '"') {
      final triple = code.startsWith(ch * 3, i);
      final q = triple ? ch * 3 : ch;
      var j = i + q.length;
      while (j < code.length) {
        if (code[j] == r'\') {
          j += 2;
          continue;
        }
        if (code.startsWith(q, j)) break;
        if (!triple && code[j] == '\n') break;
        j++;
      }
      i = j + q.length;
      continue;
    }
    if (ch == '{') depth++;
    if (ch == '}') {
      depth--;
      if (depth == 0) return i;
    }
    i++;
  }
  return -1;
}

/// Garante que o procedimento [handler] existe na classe [className].
/// Devolve o código (possivelmente alterado) e a posição do cursor.
({String code, int caret}) ensureHandler(String code, String className, String handler) {
  final existing = findHandler(code, handler);
  if (existing != null) return (code: code, caret: existing);
  var close = classCloseBrace(code, className);
  var src = code;
  if (close < 0) {
    src = '${code.trimRight()}\n\nclass $className extends ${className}Base {\n}\n';
    close = classCloseBrace(src, className);
  }
  var before = src.substring(0, close);
  final after = src.substring(close);
  if (!before.endsWith('\n')) before += '\n';
  final blank = before.trimRight().endsWith('{') ? '' : '\n';
  final stub = '$blank  void $handler(TComponent sender) {\n    \n  }\n';
  final caret = before.length + stub.indexOf('    \n') + 4;
  return (code: before + stub + after, caret: caret);
}
