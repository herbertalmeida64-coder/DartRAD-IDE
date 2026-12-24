// Lógica em fluxograma: um evento pode ser desenhado como uma sequência de ações (com ramos
// Sim/Não), em vez de código. Fica no .rform (CompModel.flows, por evento) e o gerador
// escreve o procedimento inteiro no .g.dart. Aqui estão o modelo, as ações e o gerador.
import 'codegen.dart';
import 'meta.dart';
import 'model.dart';

/// Uma ação do fluxograma. Os parâmetros ficam em [p] (JSON simples) e as ações com ramos
/// têm [yes] (Sim / Verdadeiro / OK) e [no] (Não / Falso / Erro).
class FlowStep {
  FlowStep(this.action, [Map<String, Object?>? p, List<FlowStep>? yes, List<FlowStep>? no])
    : p = p ?? {},
      yes = yes ?? [],
      no = no ?? [];

  String action;
  final Map<String, Object?> p;
  final List<FlowStep> yes;
  final List<FlowStep> no;

  FlowAction get def => flowActions[action] ?? flowActions['code']!;
  bool get branches => def.branches != null;

  Map<String, Object?> toJson() => {
    'a': action,
    ...p,
    if (branches) 'then': [for (final s in yes) s.toJson()],
    if (branches) 'else': [for (final s in no) s.toJson()],
  };

  factory FlowStep.fromJson(Map j) => FlowStep(
    '${j['a'] ?? 'code'}',
    {
      for (final e in j.entries)
        if (e.key != 'a' && e.key != 'then' && e.key != 'else') '${e.key}': e.value,
    },
    [for (final s in (j['then'] as List? ?? const [])) FlowStep.fromJson(s as Map)],
    [for (final s in (j['else'] as List? ?? const [])) FlowStep.fromJson(s as Map)],
  );

  FlowStep copy() => FlowStep.fromJson(toJson());
}

/// O fluxograma de um evento.
class EventFlow {
  EventFlow([List<FlowStep>? steps]) : steps = steps ?? [];
  final List<FlowStep> steps;

  Map<String, Object?> toJson() => {
    'steps': [for (final s in steps) s.toJson()],
  };

  factory EventFlow.fromJson(Object? j) => EventFlow([
    if (j is Map)
      for (final s in (j['steps'] as List? ?? const []))
        if (s is Map) FlowStep.fromJson(s),
  ]);

  /// Todas as ações, pela ordem (incluindo as que estão dentro de ramos).
  Iterable<FlowStep> get all sync* {
    Iterable<FlowStep> walk(List<FlowStep> l) sync* {
      for (final s in l) {
        yield s;
        yield* walk(s.yes);
        yield* walk(s.no);
      }
    }

    yield* walk(steps);
  }

  /// A lista onde [s] está (para mover ou apagar), ou null.
  List<FlowStep>? listOf(FlowStep s) {
    List<FlowStep>? find(List<FlowStep> l) {
      if (l.any((x) => identical(x, s))) return l;
      for (final x in l) {
        final r = find(x.yes) ?? find(x.no);
        if (r != null) return r;
      }
      return null;
    }

    return find(steps);
  }
}

/// Uma ação que se pode pôr no fluxograma.
class FlowAction {
  const FlowAction(this.id, this.label, this.group, {this.branches});
  final String id;
  final String label;
  final String group;

  /// Nomes dos ramos (Sim/Não…), ou null para uma ação sem ramos.
  final (String, String)? branches;
}

const flowActionList = [
  FlowAction('message', 'Mostrar mensagem', 'Interface'),
  FlowAction('snackbar', 'Aviso em baixo (SnackBar)', 'Interface'),
  FlowAction('confirm', 'Perguntar (Sim/Não)', 'Interface', branches: ('Sim', 'Não')),
  FlowAction('pick', 'Escolher numa lista', 'Interface', branches: ('Escolheu', 'Cancelou')),
  FlowAction('set', 'Mudar propriedade', 'Interface'),
  FlowAction('validate', 'Validar campo', 'Interface'),
  FlowAction('if', 'Condição (Se…)', 'Lógica', branches: ('Verdadeiro', 'Falso')),
  FlowAction('wait', 'Esperar', 'Lógica'),
  FlowAction('stop', 'Parar aqui', 'Lógica'),
  FlowAction('form', 'Abrir formulário', 'Navegação'),
  FlowAction('close', 'Fechar este formulário', 'Navegação'),
  FlowAction('dataset', 'Dados (TDataSet)', 'Dados'),
  FlowAction('rest', 'Pedido REST', 'Dados', branches: ('OK', 'Erro')),
  FlowAction('proc', 'Chamar procedimento', 'Código'),
  FlowAction('code', 'Código Dart', 'Código'),
];

final flowActions = {for (final a in flowActionList) a.id: a};

const flowDataSetOps = [
  'first',
  'prior',
  'next',
  'last',
  'insert',
  'edit',
  'post',
  'cancel',
  'delete',
  'open',
  'refresh',
];
const _asyncDataSetOps = {'post', 'delete', 'open', 'refresh'};
const flowCompareOps = ['==', '!=', '<', '<=', '>', '>=', 'vazio', 'preenchido', 'contém', 'verdadeiro', 'falso'];
const flowValidateRules = ['obrigatório', 'email', 'número'];
const flowFormModes = ['show', 'modal', 'replace'];

/// Um valor de um parâmetro: texto (com `{expressão}` lá dentro, por ex. "Olá, {editNome.text}")
/// ou uma expressão Dart.
({bool expr, String v}) flowValue(Object? raw) {
  if (raw is Map) return (expr: raw['t'] == 'expr', v: '${raw['v'] ?? ''}');
  return (expr: false, v: '${raw ?? ''}');
}

Map<String, Object?> flowText(String v) => {'t': 'text', 'v': v};
Map<String, Object?> flowExpr(String v) => {'t': 'expr', 'v': v};

/// Um texto com `{expressão}` → literal Dart com interpolação.
String flowTextLiteral(String s) {
  final b = StringBuffer("'");
  var i = 0;
  for (final m in RegExp(r'\{([^{}]+)\}').allMatches(s)) {
    b.write(_esc(s.substring(i, m.start)));
    b.write('\${${m[1]!.trim()}}');
    i = m.end;
  }
  b
    ..write(_esc(s.substring(i)))
    ..write("'");
  return b.toString();
}

String _esc(String s) => s
    .replaceAll(r'\', r'\\')
    .replaceAll("'", r"\'")
    .replaceAll(r'$', r'\$')
    .replaceAll('\r', '')
    .replaceAll('\n', r'\n');

/// As opções da ação «Escolher numa lista»: uma por linha do texto [raw], sem espaços nas pontas e sem
/// linhas vazias. São sempre literais (nunca Dart livre).
List<String> flowPickItems(Object? raw) => [
  for (final l in '${raw ?? ''}'.split('\n'))
    if (l.trim().isNotEmpty) l.trim(),
];

String _value(Object? raw) {
  final v = flowValue(raw);
  return v.expr ? (v.v.trim().isEmpty ? "''" : v.v.trim()) : flowTextLiteral(v.v);
}

/// O que falta a uma ação do fluxograma. É a regra única: o editor avisa com ela
/// ([flowStepProblem]) e o gerador ([flowToDart]) segue-a.
enum FlowProblem {
  component,
  property,
  field,
  form,
  dataSet,
  dataSetOp,
  restRequest,
  procName,
  condition,
  items;

  /// Se o gerador não consegue escrever a ação: fica um comentário `// POR COMPLETAR` (e os
  /// ramos dela em comentário). Uma condição sem valor gera código na mesma: é sempre verdadeira.
  bool get blocksCode => this != FlowProblem.condition;
}

/// O componente [name] do formulário [form] ('Form' ou o nome do formulário é o próprio).
CompModel? _flowComp(CompModel form, Object? name) {
  final s = '${name ?? ''}'.trim();
  if (s.isEmpty) return null;
  if (s == form.name || s == 'Form') return form;
  return form.find(s);
}

/// O que falta à ação [s] para estar completa; null se não falta nada.
FlowProblem? flowStepProblem(FlowStep s, CompModel form) {
  final p = s.p;
  CompModel? comp() => _flowComp(form, p['comp']);
  switch (s.action) {
    case 'set':
      final c = comp();
      if (c == null) return FlowProblem.component;
      if (c.meta.prop('${p['prop'] ?? ''}') == null) return FlowProblem.property;
    case 'pick':
      final c = comp();
      if (c == null) return FlowProblem.component;
      if (c.meta.prop('${p['prop'] ?? ''}')?.type != PType.string) return FlowProblem.property;
      if (flowPickItems(p['items']).isEmpty) return FlowProblem.items;
    case 'validate':
      final c = comp();
      if (c == null || c.isRoot) return FlowProblem.field;
    case 'form':
      if (!isIdentifier('${p['form'] ?? ''}'.trim())) return FlowProblem.form;
    case 'dataset':
      final c = comp();
      if (c == null || !compIsA(c.type, 'TDataSet')) return FlowProblem.dataSet;
      if (!flowDataSetOps.contains('${p['op'] ?? 'first'}')) return FlowProblem.dataSetOp;
    case 'rest':
      final c = comp();
      if (c == null || c.type != 'TRESTRequest') return FlowProblem.restRequest;
    case 'proc':
      if (!isIdentifier('${p['name'] ?? ''}'.trim())) return FlowProblem.procName;
    case 'if':
      if ('${p['expr'] ?? ''}'.trim().isEmpty && '${p['left'] ?? ''}'.trim().isEmpty) return FlowProblem.condition;
  }
  return null;
}

/// A língua dos comentários que o gerador escreve no código ('pt' ou 'en'). O núcleo não depende
/// do Flutter nem do `tr()`: o IDE acerta isto ao arrancar e ao mudar de língua.
String flowCodeLanguage = 'pt';

/// O comentário que o gerador deixa no lugar de uma ação por completar, em [lang].
String _problemComment(FlowStep s, FlowProblem problem, String lang) {
  final p = {for (final e in s.p.entries) e.key: noComentario(e.value)};
  final pick = s.action == 'pick';
  if (lang == 'en') {
    return switch (problem) {
      FlowProblem.items => 'Pick from a list: there are no options.',
      FlowProblem.component || FlowProblem.property =>
        '${pick ? 'Pick from a list' : 'Change property'}: the component "${p['comp'] ?? ''}" or the ${pick ? 'text ' : ''}property "${p['prop'] ?? ''}" does not exist.',
      FlowProblem.field => 'Validate: the component "${p['comp'] ?? ''}" does not exist.',
      FlowProblem.form => 'Open form: no form chosen.',
      FlowProblem.dataSet => 'Data: the dataset "${p['comp'] ?? ''}" does not exist.',
      FlowProblem.dataSetOp => 'Data: the operation "${p['op'] ?? ''}" does not exist.',
      FlowProblem.restRequest => 'REST request: the TRESTRequest "${p['comp'] ?? ''}" does not exist.',
      FlowProblem.procName => 'Call procedure: the name is missing.',
      FlowProblem.condition => 'Condition: the value to compare is missing.',
    };
  }
  return switch (problem) {
    FlowProblem.items => 'Escolher numa lista: faltam as opções.',
    FlowProblem.component || FlowProblem.property =>
      '${pick ? 'Escolher numa lista' : 'Mudar propriedade'}: o componente "${p['comp'] ?? ''}" ou a propriedade ${pick ? 'de texto ' : ''}"${p['prop'] ?? ''}" não existe.',
    FlowProblem.field => 'Validar: o componente "${p['comp'] ?? ''}" não existe.',
    FlowProblem.form => 'Abrir formulário: falta escolher o formulário.',
    FlowProblem.dataSet => 'Dados: o conjunto de dados "${p['comp'] ?? ''}" não existe.',
    FlowProblem.dataSetOp => 'Dados: a operação "${p['op'] ?? ''}" não existe.',
    FlowProblem.restRequest => 'Pedido REST: o TRESTRequest "${p['comp'] ?? ''}" não existe.',
    FlowProblem.procName => 'Chamar procedimento: falta o nome.',
    FlowProblem.condition => 'Condição: falta o valor a comparar.',
  };
}

/// Escreve o corpo Dart do fluxograma (cada linha com [indent]). [form] serve para saber os
/// tipos e propriedades dos componentes. Uma ação por completar ([flowStepProblem]) fica como
/// comentário `// POR COMPLETAR` (em inglês `// TO BE COMPLETED`), com os ramos dela em
/// comentário por baixo: nada se perde. Os comentários saem em [lang] (por omissão
/// [flowCodeLanguage], a língua do IDE).
String flowToDart(EventFlow flow, CompModel form, {String indent = '    ', String? lang}) {
  final en = (lang ?? flowCodeLanguage) == 'en';
  final b = StringBuffer();
  var n = 0;
  // A indentação onde começou um troço em comentário (os ramos de uma ação por completar).
  String? commentAt;
  void line(String s, String ind) {
    final at = commentAt;
    b.writeln(at == null ? '$ind$s' : '$at// ${ind.substring(at.length)}$s');
  }

  const back = 'if (!mounted) return;';

  CompModel? comp(Object? name) => _flowComp(form, name);

  String field(CompModel c) => c.isRoot ? 'this' : fieldName(c.name);

  void block(List<FlowStep> steps, String ind) {
    for (final s in steps) {
      final p = s.p;
      final problem = flowStepProblem(s, form);
      if (problem != null && problem.blocksCode) {
        line('${en ? '// TO BE COMPLETED' : '// POR COMPLETAR'}: ${_problemComment(s, problem, en ? 'en' : 'pt')}', ind);
        if (s.branches) {
          line(en
              ? '// The branches stay commented out until the action is complete:'
              : '// Os ramos ficam em comentário até a ação estar completa:', ind);
          final outer = commentAt;
          commentAt ??= ind;
          line('if (ok) {', ind);
          block(s.yes, '$ind  ');
          line('} else {', ind);
          block(s.no, '$ind  ');
          line('}', ind);
          commentAt = outer;
        }
        continue;
      }
      switch (s.action) {
        case 'message':
          line('await showMessage(${_value(p['text'])});', ind);
          line(back, ind);
        case 'snackbar':
          line('showSnackBar(${_value(p['text'])});', ind);
        case 'confirm':
          line('if (await confirmDlg(${_value(p['title'])}, ${_value(p['text'])})) {', ind);
          line(back, '$ind  ');
          block(s.yes, '$ind  ');
          line('} else {', ind);
          line(back, '$ind  ');
          block(s.no, '$ind  ');
          line('}', ind);
        case 'pick':
          final c = comp(p['comp'])!;
          final pd = c.meta.prop('${p['prop'] ?? ''}')!;
          final v = 'pick${++n}';
          final items = [for (final it in flowPickItems(p['items'])) "'${_esc(it)}'"].join(', ');
          line('final $v = await pickDlg<String>(${_value(p['title'])}, const [$items]);', ind);
          line(back, ind);
          line('if ($v != null) {', ind);
          line('${c.isRoot ? '' : '${field(c)}.'}${pd.dart} = $v;', '$ind  ');
          block(s.yes, '$ind  ');
          if (s.no.isNotEmpty) {
            line('} else {', ind);
            block(s.no, '$ind  ');
          }
          line('}', ind);
        case 'if':
          line('if (${flowCondition(p)}) {', ind);
          block(s.yes, '$ind  ');
          if (s.no.isNotEmpty) {
            line('} else {', ind);
            block(s.no, '$ind  ');
          }
          line('}', ind);
        case 'set':
          final c = comp(p['comp'])!;
          final pd = c.meta.prop('${p['prop'] ?? ''}')!;
          final raw = p['value'];
          final String v;
          if (raw is Map && raw['t'] == 'expr') {
            v = _value(raw);
          } else if (pd.type == PType.string) {
            v = _value(raw);
          } else {
            v = dartLiteral(pd, raw is Map ? raw['v'] : raw);
          }
          final target = c.isRoot ? '' : '${field(c)}.';
          line(pd.type == PType.strings ? '$target${pd.dart}.assign($v);' : '$target${pd.dart} = $v;', ind);
        case 'validate':
          final f = field(comp(p['comp'])!);
          final t = '$f.text.trim()';
          final bad = switch ('${p['rule'] ?? 'obrigatório'}') {
            'email' =>
              r"!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch("
                  '$t)',
            'número' => "num.tryParse($t.replaceAll(',', '.')) == null",
            _ => '$t.isEmpty',
          };
          line('if ($bad) {', ind);
          line('$f.errorText = ${_value(p['message'] ?? 'Valor inválido')};', '$ind  ');
          line('return;', '$ind  ');
          line('}', ind);
          line("$f.errorText = '';", ind);
        case 'wait':
          final ms = int.tryParse('${p['ms'] ?? 500}') ?? 500;
          line('await Future<void>.delayed(const Duration(milliseconds: $ms));', ind);
          line(back, ind);
        case 'stop':
          line('return;', ind);
        case 'form':
          final f = '${p['form'] ?? ''}'.trim();
          final ctor = '${formClassName(f)}()';
          switch ('${p['mode'] ?? 'show'}') {
            case 'modal':
              line('await $ctor.showModal();', ind);
              line(back, ind);
            case 'replace':
              line('await replaceWith($ctor);', ind);
              line('return;', ind);
            default:
              line('$ctor.show();', ind);
          }
        case 'close':
          line('close();', ind);
          line('return;', ind);
        case 'dataset':
          final c = comp(p['comp'])!;
          final op = '${p['op'] ?? 'first'}';
          if (_asyncDataSetOps.contains(op)) {
            line('await ${field(c)}.$op();', ind);
            line(back, ind);
          } else {
            line('${field(c)}.$op();', ind);
          }
        case 'rest':
          final c = comp(p['comp'])!;
          final ok = 'ok${++n}';
          line('var $ok = true;', ind);
          line('try {', ind);
          line('await ${field(c)}.execute();', '$ind  ');
          line('} catch (_) {', ind);
          line('$ok = false;', '$ind  ');
          line('}', ind);
          line(back, ind);
          line('if ($ok) {', ind);
          block(s.yes, '$ind  ');
          line('} else {', ind);
          block(s.no, '$ind  ');
          line('}', ind);
        case 'proc':
          final name = '${p['name'] ?? ''}'.trim();
          line('await $name(sender);', ind);
          line(back, ind);
        case 'code':
          for (final l in '${p['code'] ?? ''}'.split('\n')) {
            if (l.trim().isEmpty) continue;
            line(l.trimRight(), ind);
          }
        default:
          line(en ? '// Unknown action: ${noComentario(s.action)}' : '// Ação desconhecida: ${noComentario(s.action)}', ind);
      }
    }
  }

  block(flow.steps, indent);
  return b.toString();
}

/// A condição de uma ação "if": expressão livre, ou [esquerda] [operador] [direita].
String flowCondition(Map<String, Object?> p) {
  final free = '${p['expr'] ?? ''}'.trim();
  if (free.isNotEmpty) return free;
  final l = '${p['left'] ?? ''}'.trim();
  if (l.isEmpty) return 'true';
  final rv = flowValue(p['right']);
  final r = _value(p['right']);
  final asText = _str(l);
  // O lado direito como texto: um literal já é texto; uma expressão passa por toString().
  final rText = rv.expr ? _str(r) : r;
  return switch ('${p['op'] ?? '=='}') {
    'vazio' => '$asText.trim().isEmpty',
    'preenchido' => '$asText.trim().isNotEmpty',
    'contém' => '$asText.contains($rText)',
    'verdadeiro' => '$l == true',
    'falso' => '$l != true',
    '!=' => rv.expr ? '$l != $r' : '$asText != $r',
    '<' || '<=' || '>' || '>=' =>
      "(num.tryParse($asText.replaceAll(',', '.')) ?? 0) ${p['op']} "
          "(num.tryParse($rText.replaceAll(',', '.')) ?? 0)",
    _ => rv.expr ? '$l == $r' : '$asText == $r',
  };
}

/// [e] como texto: `a.b.toString()`, ou `(a + b).toString()` se não for um nome simples.
String _str(String e) => RegExp(r'^[A-Za-z_]\w*(\.[A-Za-z_]\w*)*$').hasMatch(e) ? '$e.toString()' : '($e).toString()';

/// Os formulários que o fluxograma abre (para os imports do .g.dart).
Set<String> flowForms(EventFlow f) => {
  for (final s in f.all)
    if (s.action == 'form' && isIdentifier('${s.p['form'] ?? ''}'.trim())) '${s.p['form']}'.trim(),
};

/// Os procedimentos que o fluxograma chama (declarados na classe base, feitos na unidade).
Set<String> flowProcs(EventFlow f) => {
  for (final s in f.all)
    if (s.action == 'proc' && isIdentifier('${s.p['name'] ?? ''}'.trim())) '${s.p['name']}'.trim(),
};

/// Troca nomes de componentes no fluxograma: [map] devolve o nome novo ('' = apagado).
/// Também nas expressões (`editNome.text` → `editCliente.text`). Devolve se mudou algo.
bool relinkFlow(EventFlow f, String Function(String) map, {String? oldField, String? newField}) {
  var changed = false;
  for (final s in f.all) {
    final c = s.p['comp'];
    if (c is String && c.isNotEmpty) {
      final n = map(c);
      if (n != c) {
        if (n.isEmpty) {
          s.p.remove('comp');
        } else {
          s.p['comp'] = n;
        }
        changed = true;
      }
    }
    if (oldField != null && newField != null) {
      final re = RegExp('\\b${RegExp.escape(oldField)}\\b');
      for (final k in s.p.keys.toList()) {
        final v = s.p[k];
        if (v is String && k != 'comp' && k != 'a' && re.hasMatch(v) && (k == 'left' || k == 'expr' || k == 'code')) {
          s.p[k] = v.replaceAll(re, newField);
          changed = true;
        } else if (v is Map && v['v'] is String && re.hasMatch(v['v'] as String)) {
          final t = v['t'];
          final text = v['v'] as String;
          // Num texto só se troca o que está entre {…}.
          final nv = t == 'expr'
              ? text.replaceAll(re, newField)
              : text.replaceAllMapped(RegExp(r'\{([^{}]+)\}'), (m) => '{${m[1]!.replaceAll(re, newField)}}');
          if (nv != text) {
            s.p[k] = {...v, 'v': nv};
            changed = true;
          }
        }
      }
    }
  }
  return changed;
}

/// Uma linha curta a descrever a ação (para o desenho do fluxograma).
String flowSummary(FlowStep s, {String lang = 'pt'}) {
  final p = s.p;
  // As poucas palavras do resumo; o resto é código, igual em todas as línguas.
  String w(String pt) => lang == 'en' ? (_summaryEn[pt] ?? pt) : pt;
  String v(Object? x) {
    final f = flowValue(x);
    final t = f.v.length > 40 ? '${f.v.substring(0, 40)}…' : f.v;
    return f.expr ? t : '"$t"';
  }

  return switch (s.action) {
    'message' || 'snackbar' => v(p['text']),
    'confirm' => v(p['text']),
    'pick' => '${v(p['title'])} → ${p['comp'] ?? '?'}.${p['prop'] ?? '?'}',
    'if' => flowCondition(p),
    'set' => '${p['comp'] ?? '?'}.${p['prop'] ?? '?'} = ${v(p['value'])}',
    'validate' => '${p['comp'] ?? '?'}: ${w('${p['rule'] ?? 'obrigatório'}')}',
    'wait' => '${p['ms'] ?? 500} ms',
    'form' =>
      '${p['form'] ?? '?'} (${switch ('${p['mode'] ?? 'show'}') {
        'modal' => 'modal',
        'replace' => w('substitui este'),
        _ => w('mostra'),
      }})',
    'dataset' => '${p['comp'] ?? '?'}.${p['op'] ?? 'first'}()',
    'rest' => '${p['comp'] ?? '?'}.execute()',
    'proc' => '${p['name'] ?? '?'}(sender)',
    'code' => '${p['code'] ?? ''}'.split('\n').first,
    _ => '',
  };
}

/// Inglês das palavras de [flowSummary] (as regras são os valores guardados no .rform).
const _summaryEn = <String, String>{
  'obrigatório': 'required',
  'número': 'number',
  'substitui este': 'replaces this one',
  'mostra': 'shows',
};

/// O que o editor de fluxogramas devolve.
class FlowEditorResult {
  FlowEditorResult(this.flow, {this.remove = false, this.toCode = false});
  final EventFlow flow;

  /// Tirar o fluxograma (o evento fica sem procedimento).
  final bool remove;

  /// Passar o fluxograma a código Dart na unidade.
  final bool toCode;
}
