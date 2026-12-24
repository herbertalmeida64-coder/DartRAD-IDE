// A regra do fl_chart para o TChart (m4-importador-1-1-26; desenho d2a4321c;
// DECISÕES do Líder de 13/12 e 14/12, com as condições a) a f) do parecer da Consultora e a e) por equivalência).
//
// Um BarChart, LineChart ou PieChart cujos dados são uma lista escrita ou um só ciclo (`for (var i = 0; …)` ou
// `for (final x in …)`) passa a um TChart. Os valores, as cores por ponto, os limites calculados e as linhas de
// referência calculam-se juntos, numa só passagem, num bloco do _updateTexts (condição a): abrem com os dados e
// mudam com eles, como no build. O que o TChart não representa sem mentir fica no host, com a nota que diz
// porquê (os casos TC03 a TC10 de test/importador_tchart_test.dart).
part of 'flutter_import.dart';

const _chartNoteGap = 'A linha tem uma lacuna que o formato de destino não representa.';
const _chartNoteGrid = 'As séries usam grelhas X distintas.';
const _chartNoteSibling = 'O outro painel do mesmo cartão fica num host; separados, os dois desalinhavam.';
const _chartNoteAlign =
    'Os pontos estão alinhados com outro painel (minX/maxX a meio passo); o TChart não reproduz esse alinhamento.';
const _chartNoteStack = 'A barra empilhada exige preservar os intervalos de cada segmento.';
const _chartNoteRods = 'O número de barras por grupo varia em execução.';
const _chartNoteBadge = 'A fatia contém um título e um marcador com informação própria.';
const _chartNoteTouch = 'O gráfico tem uma dica personalizada e executa uma ação ao tocar no ponto.';
const _chartNoteLabel = 'O rótulo não pode ser serializado sem perda.';
const _chartNoteTip =
    'A dica do gráfico mostra mais do que o rótulo do X, o nome da série e o valor: o TChart não a reproduz.';

/// Os gráficos que já levaram a nota de porque ficam no host (a guarda do case corre mais de uma vez).
final _chartNoted = Expando<bool>();

/// O plano de cada gráfico, feito uma vez.
final _chartPlans = Expando<_ChartPlan>();

/// O plano de cada gráfico só por ele, sem a guarda dos vizinhos ([_ChartRule.chartPlan]).
final _chartOwnPlans = Expando<_ChartPlan>();

/// O que a regra sabe de um gráfico: converte ([ok]) ou fica no host ([note] = o porquê, null = sem nota).
class _ChartPlan {
  _ChartPlan.fail(this.note) : ok = false;
  _ChartPlan(this.kind) : ok = true, note = null;

  final bool ok;
  final String? note;
  String kind = 'ckBar';

  /// O cabeçalho do ciclo dos dados (`for (var i = 0; i < l.length; i++)`), ou vazio numa lista escrita.
  String loop = '';
  ({String index, String bound})? tipDomain;

  /// Uma linha de dados por elemento (com ciclo, uma só): o rótulo (código de uma String), os valores e a cor.
  final rows = <({String label, List<String> values, String? color})>[];

  final series = <String>[];
  final props = <String, Object?>{};

  /// As linhas de referência (código Dart de uma String cada uma).
  final refs = <String>[];

  /// Propriedades calculadas: o setter e o código (`yAxisMax`, `'${…}'`).
  final live = <String, String>{};

  /// As séries com o nome calculado no original (`'\${data.yearA};kind=ckLine'`): vão para o bloco.
  final liveSeries = <String>[];

  final notes = <String>[];

  /// O código de que o bloco precisa, para achar as variáveis do build.
  String get code =>
      [loop, for (final r in rows) ...[r.label, ...r.values, ?r.color], ...refs, ...live.values, ...liveSeries].join('\n');
}

extension _ChartRule on _Converter {
  /// [x] é um gráfico que a regra converte: pode ir num ramo de um host estruturado (o `chart:` do
  /// ChartCard de um projeto real, TC11; 2.ª entrega da m4-importador-1-1-26).
  bool chartSlot(Expression x) =>
      const {'BarChart', 'LineChart', 'PieChart'}.contains(_call(x)?.$1) && _call(x)!.$2 == null && chartPlan(x).ok;

  /// O plano do gráfico [e] (um `BarChart(…)`, `LineChart(…)` ou `PieChart(…)`), feito uma vez; a nota do
  /// host vai uma vez para as notas.
  _ChartPlan chartPlan(Expression e) {
    final cached = _chartPlans[e];
    if (cached != null) return cached;
    var plan = _chartOwn(e);
    // (DECISÃO A do Líder, 14/12: dois painéis de um cartão ficam juntos; o CountAndTicketChart de um projeto real,
    // em que a linha fica no host pelo alinhamento e as barras, com os títulos da app, converteriam sozinhas)
    if (plan.ok && _chartSiblings(e).any((x) => !_chartOwn(x).ok)) plan = _ChartPlan.fail(_chartNoteSibling);
    _chartPlans[e] = plan;
    if (!plan.ok && plan.note != null && _chartNoted[e] != true) {
      _chartNoted[e] = true;
      todos.add('O ${_call(e)!.$1} ficou num host: ${plan.note}');
    }
    return plan;
  }

  /// O plano do gráfico [e] só por ele (sem olhar para os vizinhos), feito uma vez.
  _ChartPlan _chartOwn(Expression e) => _chartOwnPlans[e] ??= _chartPlanOf(e);

  /// Os outros gráficos da mesma Column, Row ou Stack que [e] (através dos embrulhos de um filho).
  List<Expression> _chartSiblings(Expression e) {
    // (LOW 1 da Segurança no 49aae826: também os outros embrulhos de um filho e o Stack)
    const wraps = {
      'Expanded', 'Flexible', 'SizedBox', 'Padding', 'Center', 'Container', 'AspectRatio', 'ConstrainedBox',
      'LimitedBox', 'Align', 'Card', 'DecoratedBox',
    };
    AstNode node = e;
    while (true) {
      final arg = node.parent;
      final call = arg is NamedArgument && arg.name.lexeme == 'child' ? arg.parent?.parent : null;
      if (call is! Expression || !wraps.contains(_call(call)?.$1)) break;
      node = call;
    }
    final list = node.parent;
    final arg = list?.parent;
    final owner = arg is NamedArgument && arg.name.lexeme == 'children' ? arg.parent?.parent : null;
    if (list is! ListLiteral || owner is! Expression || !const {'Column', 'Row', 'Stack'}.contains(_call(owner)?.$1)) {
      return const [];
    }
    Expression? chartIn(Expression x) {
      var cur = x;
      while (wraps.contains(_call(cur)?.$1)) {
        final child = _named(_call(cur)!.$3, 'child');
        if (child == null) return null;
        cur = child;
      }
      final c = _call(cur);
      return c != null && c.$2 == null && const {'BarChart', 'LineChart', 'PieChart'}.contains(c.$1) ? cur : null;
    }

    return [
      for (final x in list.elements.whereType<Expression>())
        if (!identical(x, node)) ?chartIn(x),
    ];
  }

  _ChartPlan _chartPlanOf(Expression e) {
    final c = _call(e)!;
    final data = _positional(c.$3, 0);
    final dc = data == null ? null : _call(data);
    if (dc == null || c.$3.arguments.whereType<NamedArgument>().any((a) => a.name.lexeme != 'key')) {
      return _ChartPlan.fail(null);
    }
    final a = dc.$3;
    // (os títulos dos eixos feitos por uma função da app, `_titles(context, …)`: não se sabe que rótulos dá)
    final titles = _named(a, 'titlesData');
    final tcall = titles == null ? null : _call(titles);
    if (titles != null && (tcall == null || tcall.$1 != 'FlTitlesData') && _chartAppBottom(titles) == null) {
      return _ChartPlan.fail('os títulos dos eixos vêm de ${_Fonte._notaSegura(tcall?.$1 ?? _chartOneLine(text(titles)))}, que o TChart não reproduz.');
    }
    final touch = _named(a, 'barTouchData') ?? _named(a, 'lineTouchData') ?? _named(a, 'pieTouchData');
    final touchNote = _chartTouch(touch);
    if (touchNote != null) return _ChartPlan.fail(touchNote);
    final plan = switch (c.$1) {
      'BarChart' => _barPlan(a),
      'LineChart' => _linePlan(a),
      _ => _piePlan(a),
    };
    if (!plan.ok) return plan;
    // (a dica vê-se com o plano: quantas séries, empilhadas ou não, e os nomes delas no original)
    final tipNote = touch == null ? null : _chartTip(touch, a, plan);
    if (tipNote != null) return _ChartPlan.fail(tipNote);
    // As variáveis do build de que o bloco precisa têm de se poder repetir no _updateTexts.
    if (_chartLocals(plan.code) == null) return _ChartPlan.fail(null);
    // (o fl_chart não escreve os valores por cima das barras e das linhas; numa tarte com as percentagens nos
    // títulos, o TChart escreve as dele: _piePlan)
    plan.props.putIfAbsent('ShowValues', () => false);
    // (a largura dos rótulos da esquerda do original: m4-importador-1-2-15, flutter_import_chart_eixo.dart)
    if (c.$1 != 'PieChart') {
      if (chartYAxisWidth(titles) case final w?) plan.props['YAxisWidth'] = w == w.roundToDouble() ? w.toInt() : w;
    }
    final tc = touch == null ? null : _call(touch);
    final enabled = tc == null ? null : _named(tc.$3, 'enabled');
    plan.props['ShowTooltips'] = !(enabled is BooleanLiteral && !enabled.value);
    if (touch != null && _chartHasTip(touch) && !plan.props.containsKey('TooltipFormat')) {
      plan.notes.add('A dica do gráfico passou à do TChart («Série · rótulo: valor»): a forma muda, a informação é a mesma.');
    }
    // (os títulos de uma função da app: o rótulo do X vem dela; o formato do Y, se ela o recebe, não)
    if (titles is MethodInvocation && _chartAppBottom(titles) != null) {
      final bottom = _chartAppBottom(titles);
      final left = titles.argumentList.arguments
          .whereType<NamedArgument>()
          .where((a) => !identical(a.argumentExpression, bottom))
          .where((a) => a.argumentExpression is FunctionExpression || a.argumentExpression is SimpleIdentifier)
          // (só o nome, ou a função escrita numa linha e curta: o texto inteiro partia a lista do relatório;
          // LOW da Segurança no tchart2)
          .map((a) => a.argumentExpression is SimpleIdentifier ? text(a.argumentExpression) : _chartOneLine(text(a.argumentExpression)))
          .firstOrNull;
      if (left != null) {
        // (DECISÃO do Líder, 14/12: a nota diz exatamente o que muda no ecrã; o _euroShort escrevia 1.2k)
        final fn = (_buildClass?.root as CompilationUnit?)?.declarations
            .whereType<FunctionDeclaration>()
            .where((f) => f.name.lexeme == left)
            .firstOrNull;
        final thousands = fn != null && RegExp(r"\}k'").hasMatch(text(fn));
        plan.notes.add(thousands
            ? 'Rótulos do eixo em valor completo em vez de 1.2k (o eixo Y era escrito por ${_Fonte._notaSegura(left)}; muda-se no YAxisFormat).'
            : 'Os números do eixo Y eram escritos por ${_Fonte._notaSegura(left)}; o TChart escreve-os no formato automático '
                '(muda-se no YAxisFormat).');
      }
    }
    return plan;
  }

  /// A nota de uma ação ao tocar, que o TChart não reproduz, ou null. (A dica vê-se depois, com o plano: [_chartTip].)
  String? _chartTouch(Expression? touch) {
    final t = touch == null ? null : _call(touch);
    if (t == null) return null;
    if (_named(t.$3, 'touchCallback') != null) return _chartNoteTouch;
    return null;
  }

  /// A nota de uma dica com mais informação do que a do TChart, ou null (DECISÃO B do Líder, 14/12, condição e,
  /// por equivalência: o rótulo do X, o nome da série e o valor, com uma unidade; numa barra empilhada, um valor
  /// por série e o total). Com mais de uma série, os nomes das séries do TChart passam a ser os do original
  /// (de uma lista escrita indexada na dica, de `barIndex == 0 ? a : b`, ou das palavras da dica empilhada); sem
  /// eles a dica dizia «Série 1» onde o original diz o nome: não é equivalente.
  String? _chartTip(Expression touch, ArgumentList data, _ChartPlan plan) {
    final t = _call(touch);
    final tip = t == null ? null : _named(t.$3, 'touchTooltipData');
    final tc = tip == null ? null : _call(tip);
    final fn = tc == null ? null : _chartTipCallback(tc.$3);
    if (fn == null) return null;
    final exact = _exactChartTip(fn, data, plan);
    if (exact != null) {
      plan.props['TooltipFormat'] = exact.format;
      if (exact.currency != null) plan.props['TooltipValueFormat'] = exact.currency;
      if (exact.names != null) _setChartTipNames(plan, exact.names!);
      return null;
    }
    final strings = <StringInterpolation>[];
    var other = false;
    fn.accept(_ChartStrings(strings, () => other = true));
    if (other || strings.isEmpty) return _chartNoteTip;
    final n = plan.series.isEmpty ? 1 : plan.series.length;
    final stacked = plan.props['Stacked'] == true;
    final maxValues = stacked ? n + 2 : 3, maxWords = stacked ? n + 1 : 3;
    final words = <String>[];
    for (final s in strings) {
      final lits = s.elements.whereType<InterpolationString>().map((x) => x.value).join(' ');
      if (RegExp(r'[\d=;]').hasMatch(lits)) return _chartNoteTip;
      words.addAll(lits.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty));
      if (s.elements.whereType<InterpolationExpression>().length > maxValues) return _chartNoteTip;
    }
    if (words.length > maxWords) return _chartNoteTip;
    if (n == 1) return null;
    final names = _chartSeriesNames(fn, n, stacked ? words : const []);
    if (names == null) return _chartNoteTip;
    _setChartTipNames(plan, names);
    if (plan.liveSeries.isNotEmpty && plan.liveSeries.length != n) return _chartNoteTip;
    return null;
  }

  void _setChartTipNames(_ChartPlan plan, List<(String, bool)> names) {
    for (var k = 0; k < names.length; k++) {
      final rest = plan.series[k].substring(plan.series[k].indexOf(';'));
      final (code, literal) = names[k];
      if (literal) {
        plan.series[k] = '$code$rest';
      } else {
        plan.liveSeries.add("'\${($code).toString().replaceAll(RegExp(r'[=;\\r\\n]'), ' ')}$rest'");
      }
    }
  }

  /// Os [n] nomes das séries na dica [fn]: (código, é texto escrito). null quando não se encontram.
  List<(String, bool)>? _chartSeriesNames(Expression fn, int n, List<String> stackedWords) {
    final found = <List<(String, bool)>>[];
    fn.accept(_ChartSeriesNames(n, found));
    if (found.isNotEmpty) return found.first;
    if (stackedWords.length >= n) {
      final ws = stackedWords.take(n).toList();
      if (ws.any((w) => RegExp(r"[=;'\\$]").hasMatch(w))) return null;
      return [for (final w in ws) (w, true)];
    }
    return null;
  }

  bool _chartHasTip(Expression touch) {
    final tip = _named(_call(touch)!.$3, 'touchTooltipData');
    final tc = tip == null ? null : _call(tip);
    return tc != null && _chartTipCallback(tc.$3) != null;
  }

  /// A lista de dados [l] (`[for (…) X(…)]` ou `[X(…), X(…)]`): o cabeçalho do ciclo e os elementos; null se
  /// tiver outra forma (um `if`, um ciclo dentro de outro, um `...`). [onIf] diz que havia um `if`.
  (String, List<Expression>)? _chartItems(Expression? l, {void Function()? onIf}) {
    if (l is! ListLiteral) return null;
    if (l.elements.length == 1 && l.elements.single is ForElement) {
      final f = l.elements.single as ForElement;
      if (f.body is IfElement) {
        onIf?.call();
        return null;
      }
      final body = f.body;
      if (body is! Expression) return null;
      final loop = f.forLoopParts;
      final head = loop is ForPartsWithDeclarations || loop is ForEachPartsWithDeclaration ? text(loop) : null;
      return head == null ? null : ('for ($head)', [body]);
    }
    if (l.elements.any((x) => x is IfElement)) {
      onIf?.call();
      return null;
    }
    if (l.elements.every((x) => x is Expression)) return ('', l.elements.cast<Expression>());
    return null;
  }

  /// O rótulo do eixo X dos títulos de baixo ([titles], o `titlesData:`) para o valor [x]: o código de uma
  /// String Dart. Sem título escrito, o próprio valor. [bad] diz que o rótulo não se lê de volta (TC10).
  String? _chartLabel(Expression? titles, String x, {required void Function() bad}) {
    final app = titles == null ? null : _chartAppBottom(titles);
    if (app != null) return _chartAppLabel(app, x, bad: bad);
    final fn = _chartTitleFn(titles);
    if (fn == null) return "'\${$x}'";
    final ps = fn.parameters?.parameters ?? const <FormalParameter>[];
    final body = fn.body;
    if (ps.isEmpty || body is! ExpressionFunctionBody) return null;
    final call = _call(body.expression);
    final arg = call == null || call.$1 != 'Text' ? null : _positional(call.$3, 0);
    if (arg == null) return null;
    final v = ps.first.name?.lexeme ?? '';
    final m = ps.length > 1 ? ps[1].name?.lexeme : null;
    final code = text(arg);
    if (m != null && RegExp('(?<![\\w.])${RegExp.escape(m)}(?!\\w)').hasMatch(code)) return null;
    // (TC10: um rótulo escrito com =, ; ou uma quebra de linha não se lê de volta dos Values)
    final lits = arg is StringInterpolation
        ? arg.elements.whereType<InterpolationString>().map((x) => x.value).join()
        : (arg is SimpleStringLiteral ? arg.value : '');
    if (RegExp(r'[=;\n]').hasMatch(lits)) {
      bad();
      return null;
    }
    final sub = code
        .replaceAllMapped(RegExp('(?<![\\w.])${RegExp.escape(v)}\\.(?:toInt|round)\\(\\)'), (_) => '($x)')
        .replaceAllMapped(RegExp('(?<![\\w.])${RegExp.escape(v)}(?![\\w(])'), (_) => '($x)');
    return arg is SimpleStringLiteral || arg is StringInterpolation ? sub : "'\${$sub}'";
  }

  /// [code] numa só linha, com no máximo 40 caracteres (o resto em «…»).
  String _chartOneLine(String code) {
    final one = code.replaceAll(RegExp(r'\s+'), ' ').replaceAll('`', "'");
    return one.length <= 40 ? one : '${one.substring(0, 39)}…';
  }

  /// Os títulos feitos por uma função da app da mesma biblioteca (um projeto real: `_titles(context,
  /// bottom: (i) => …, left: _euroShort)`), quando ela só passa o rótulo do X por um parâmetro: o seu
  /// `getTitlesWidget` de baixo mostra `Text(p(v.toInt()), …)`, com `p` um parâmetro nomeado. Devolve a
  /// função `(i) => rótulo` da chamada (com o corpo numa expressão), ou null.
  FunctionExpression? _chartAppBottom(Expression titles) {
    if (titles is! MethodInvocation || titles.target != null) return null;
    final unit = _buildClass?.root;
    if (unit is! CompilationUnit) return null;
    final fd = unit.declarations
        .whereType<FunctionDeclaration>()
        .where((f) => f.name.lexeme == titles.methodName.name)
        .firstOrNull;
    final body = fd?.functionExpression.body;
    if (body is! ExpressionFunctionBody) return null;
    final inner = _chartTitleFn(body.expression);
    final ib = inner?.body;
    final v = inner?.parameters?.parameters.firstOrNull?.name?.lexeme;
    if (ib is! ExpressionFunctionBody || v == null) return null;
    for (final a in titles.argumentList.arguments.whereType<NamedArgument>()) {
      final p = a.name.lexeme;
      final lambda = a.argumentExpression;
      if (lambda is! FunctionExpression || lambda.body is! ExpressionFunctionBody) continue;
      if ((lambda.parameters?.parameters.length ?? 0) != 1) continue;
      final shows = RegExp('(?<![\\w.])${RegExp.escape(p)}\\(\\s*${RegExp.escape(v)}\\.toInt\\(\\)\\s*\\)');
      if (shows.hasMatch(text(ib.expression))) return lambda;
    }
    return null;
  }

  /// O rótulo do X do [_chartAppBottom] para o valor [x]: o corpo da função da chamada com o parâmetro
  /// trocado por `(x)`. Um rótulo escrito com =, ; ou uma quebra de linha não se lê de volta (TC10).
  String? _chartAppLabel(FunctionExpression lambda, String x, {required void Function() bad}) {
    final i = lambda.parameters!.parameters.single.name?.lexeme;
    final e = (lambda.body as ExpressionFunctionBody).expression;
    if (i == null) return null;
    final lits = <String>[];
    e.accept(_ChartLiterals(lits));
    if (lits.any((l) => RegExp(r'[=;\n]').hasMatch(l))) {
      bad();
      return null;
    }
    final sub = text(e).replaceAllMapped(RegExp('(?<![\\w.\$])${RegExp.escape(i)}(?!\\w)'), (_) => '($x)');
    return "'\${$sub}'";
  }

  FunctionExpression? _chartTitleFn(Expression? titles) {
    final t = titles == null ? null : _call(titles);
    final bottom = t == null ? null : _named(t.$3, 'bottomTitles');
    final at = bottom == null ? null : _call(bottom);
    final side = at == null ? null : _named(at.$3, 'sideTitles');
    final sc = side == null ? null : _call(side);
    final fn = sc == null ? null : _named(sc.$3, 'getTitlesWidget');
    return fn is FunctionExpression ? fn : null;
  }

  _ChartPlan _barPlan(ArgumentList a) {
    var rodsIf = false;
    final groups = _chartItems(_named(a, 'barGroups'), onIf: () => rodsIf = true);
    if (groups == null) return _ChartPlan.fail(rodsIf ? _chartNoteRods : null);
    final plan = _ChartPlan('ckBar')..loop = groups.$1;
    int? n;
    for (final g in groups.$2) {
      final gc = _call(g);
      final x = gc == null || gc.$1 != 'BarChartGroupData' ? null : _named(gc.$3, 'x');
      final rods = gc == null ? null : _named(gc.$3, 'barRods');
      if (x == null || rods is! ListLiteral) return _ChartPlan.fail(null);
      plan.tipDomain = _chartTipDomain(plan.loop, [x.toSource()]);
      if (rods.elements.any((r) => r is IfElement)) return _ChartPlan.fail(_chartNoteRods);
      final list = _chartRods(rods);
      if (list == null) return _ChartPlan.fail(null);
      final values = <String>[];
      String? color;
      for (final (r, names) in list) {
        final rc = _call(r);
        if (rc == null || rc.$1 != 'BarChartRodData') return _ChartPlan.fail(null);
        if (_named(rc.$3, 'rodStackItems') case final items?) {
          // (uma barra empilhada por grupo, de segmentos contíguos a partir de zero: Stacked, uma série por
          // segmento com a altura dele; o RevenueByAreaChart de um projeto real)
          final seg = list.length == 1 ? _chartStack(items, names) : null;
          if (seg == null) return _ChartPlan.fail(_chartNoteStack);
          values.addAll(seg);
          plan.props['Stacked'] = true;
          continue;
        }
        // (condição c: só barras a partir de zero)
        final from = _named(rc.$3, 'fromY');
        if (from != null && !(from is IntegerLiteral && from.value == 0)) return _ChartPlan.fail(null);
        final y = _named(rc.$3, 'toY');
        if (y == null) return _ChartPlan.fail(null);
        values.add(_chartSub(y, names));
        final col = _named(rc.$3, 'color');
        if (col != null && list.length == 1) color = _chartSub(col, names);
      }
      if (n != null && n != values.length) return _ChartPlan.fail(_chartNoteRods);
      n = values.length;
      var badLabel = false;
      final label = _chartLabel(_named(a, 'titlesData'), text(x), bad: () => badLabel = true);
      if (label == null) return _ChartPlan.fail(badLabel ? _chartNoteLabel : null);
      plan.rows.add((label: label, values: values, color: color));
    }
    if ((n ?? 0) == 0) return _ChartPlan.fail(null);
    if (n! > 1) {
      for (var k = 0; k < n; k++) {
        plan.series.add('Série ${k + 1};kind=ckBar');
      }
    }
    _chartY(a, plan);
    return plan;
  }

  /// As barras de um grupo: os elementos escritos da lista, ou um `for (final (v, c) in [(a, b), …]) Barra(…)` sobre
  /// uma lista escrita de registos (o ProfitChart de um projeto real), uma barra por registo com os nomes do padrão
  /// trocados pelos campos. null noutra forma.
  List<(Expression, Map<String, String>)>? _chartRods(ListLiteral rods) {
    if (rods.elements.every((r) => r is Expression)) {
      return [for (final r in rods.elements.cast<Expression>()) (r, const <String, String>{})];
    }
    if (rods.elements.length != 1) return null;
    final f = rods.elements.single;
    if (f is! ForElement || f.body is! Expression) return null;
    final parts = f.forLoopParts;
    if (parts is! ForEachPartsWithPattern) return null;
    final pattern = parts.pattern;
    final iterable = parts.iterable;
    if (pattern is! RecordPattern || iterable is! ListLiteral) return null;
    final names = <String>[];
    for (final field in pattern.fields) {
      final v = field.pattern;
      if (field.name != null || v is! DeclaredVariablePattern) return null;
      names.add(v.name.lexeme);
    }
    final out = <(Expression, Map<String, String>)>[];
    for (final el in iterable.elements) {
      if (el is! RecordLiteral || el.fields.length != names.length || el.fields.any((x) => x is NamedArgument)) {
        return null;
      }
      out.add((f.body as Expression, {for (var k = 0; k < names.length; k++) names[k]: text(el.fields[k])}));
    }
    return out.isEmpty ? null : out;
  }

  /// Os valores de cada segmento de `rodStackItems: [BarChartRodStackItem(0, a, c1), BarChartRodStackItem(a, b, c2), …]`
  /// (cada um começa onde o anterior acaba): `a`, `(b) - (a)`, …; null noutra forma.
  List<String>? _chartStack(Expression items, Map<String, String> names) {
    if (items is! ListLiteral || items.elements.length < 2) return null;
    final out = <String>[];
    String? prev;
    for (final el in items.elements) {
      final c = el is Expression ? _call(el) : null;
      if (c == null || c.$1 != 'BarChartRodStackItem') return null;
      final from = _positional(c.$3, 0), to = _positional(c.$3, 1);
      if (from == null || to == null) return null;
      final f = _chartSub(from, names), t = _chartSub(to, names);
      final zero = (from is IntegerLiteral && from.value == 0) || (from is DoubleLiteral && from.value == 0);
      if (prev == null ? !zero : f != prev) return null;
      out.add(prev == null ? t : '($t) - ($f)');
      prev = t;
    }
    return out;
  }

  /// O texto de [e] com os nomes de [names] trocados pelo seu valor, entre parênteses, numa só passagem pelos
  /// identificadores do AST (MEDIUM da Segurança no dec666c8: em série, `linha(b, a)` trocava `a` por `(b)` e
  /// depois esse `b` por `(a)`). Não troca membros (`x.a`), nomes que uma closure declara de novo, nem texto de
  /// strings; um `$a` numa string passa a `${(valor)}`.
  String _chartSub(Expression e, Map<String, String> names) {
    if (names.isEmpty) return text(e);
    final edits = <(int, int, String)>[];
    e.accept(_ChartNames(names, edits));
    edits.sort((x, y) => y.$1.compareTo(x.$1));
    var code = text(e);
    for (final (start, end, value) in edits) {
      code = code.replaceRange(start - e.offset, end - e.offset, value);
    }
    return code;
  }

  _ChartPlan _linePlan(ArgumentList a) {
    final bars = _named(a, 'lineBarsData');
    if (bars is! ListLiteral || bars.elements.isEmpty || bars.elements.any((b) => b is! Expression)) {
      return _ChartPlan.fail(null);
    }
    // (o CountAndTicketChart de um projeto real: a linha de baixo alinha-se com as barras de cima pelo minX −0,5;
    // só converte quando o TChart põe os pontos no mesmo sítio: chartHalfStepOk, m4-importador-1-2-15)
    final halfStep = const ['minX', 'maxX'].any((k) {
      final v = _named(a, k);
      return v != null && RegExp(r'(?<![\w.])\d*\.5\b').hasMatch(text(v));
    });
    final plan = _ChartPlan('ckLine');
    String? loop;
    List<String>? xs;
    final ys = <List<String>>[];
    for (final b0 in bars.elements.cast<Expression>()) {
      final (b, names) = _chartLineBar(b0) ?? (b0, const <String, String>{});
      final bc = _call(b);
      if (bc == null || bc.$1 != 'LineChartBarData') return _ChartPlan.fail(null);
      final spots = _named(bc.$3, 'spots');
      if (spots != null && text(spots).contains('nullSpot')) return _ChartPlan.fail(_chartNoteGap);
      // (m4-importador-1-1-51: `for (…) if (c) FlSpot(x, y)` é uma lacuna onde c é falso: campo vazio, EmptyAsGap)
      final gap = _chartGapItems(spots);
      var filtered = false;
      final items = gap == null ? _chartItems(spots, onIf: () => filtered = true) : (gap.$1, [gap.$2]);
      if (items == null) return _ChartPlan.fail(filtered ? _chartNoteGap : null);
      if (gap != null) plan.props['EmptyAsGap'] = true;
      final sx = <String>[], sy = <String>[];
      for (final s in items.$2) {
        final sc = _call(s);
        final x = sc == null || sc.$1 != 'FlSpot' ? null : _positional(sc.$3, 0);
        final y = sc == null ? null : _positional(sc.$3, 1);
        if (x == null || y == null) return _ChartPlan.fail(null);
        sx.add(_chartSub(x, names));
        sy.add(gap == null ? _chartSub(y, names) : "(${_chartSub(gap.$3, names)}) ? (${_chartSub(y, names)}) : ''");
      }
      // (condição b: as séries têm de ter a mesma grelha X: o mesmo ciclo e o mesmo X)
      if (loop != null && (loop != items.$1 || xs!.join('\n') != sx.join('\n'))) {
        return _ChartPlan.fail(_chartNoteGrid);
      }
      loop = items.$1;
      xs = sx;
      ys.add(sy);
      final area = _named(bc.$3, 'belowBarData');
      final areaOn = area != null && text(area).contains('show: true');
      final dashE = _named(bc.$3, 'dashArray');
      final dashT = dashE == null ? 'null' : _chartSub(dashE, names);
      // (`dashed ? [6, 4] : null` com o parâmetro já trocado pelo valor escrito da chamada)
      final pick = RegExp(r'^\((true|false)\) \? (.+) : (.+)$').firstMatch(dashT);
      final dash = (pick == null ? dashT : (pick[1] == 'true' ? pick[2]! : pick[3]!)).trim() != 'null';
      final col = color(_named(bc.$3, 'color'), quiet: true);
      plan.series.add([
        'Série ${plan.series.length + 1}',
        'kind=${areaOn ? 'ckArea' : 'ckLine'}',
        if (dash) 'dash',
        if (col != null) 'color=$col',
      ].join(';'));
    }
    plan.loop = loop!;
    plan.tipDomain = _chartTipDomain(plan.loop, xs!);
    // (com os rótulos do X de uma função da app, o YearComparisonChart: categorias com esses rótulos)
    final titles = _named(a, 'titlesData');
    final app = titles == null ? null : _chartAppBottom(titles);
    if (halfStep && !chartHalfStepOk(a, plan.loop, xs, app)) return _ChartPlan.fail(_chartNoteAlign);
    for (var i = 0; i < xs.length; i++) {
      var badLabel = false;
      final label = app == null ? "'\${${xs[i]}}'" : _chartAppLabel(app, '(${xs[i]}).toInt()', bad: () => badLabel = true);
      if (label == null) return _ChartPlan.fail(badLabel ? _chartNoteLabel : null);
      plan.rows.add((label: label, values: [for (final s in ys) s[i]], color: null));
    }
    if (app == null) plan.props['XAxisKind'] = 'akNumber';
    if (plan.series.length == 1) {
      final only = plan.series.single;
      plan.series.clear();
      if (only.contains('kind=ckArea')) plan.kind = 'ckArea';
      if (only.contains(';dash') || only.contains(';color=')) plan.series.add(only);
    }
    _chartY(a, plan);
    final refNote = _chartRefs(_named(a, 'extraLinesData'), plan);
    if (refNote != null) return _ChartPlan.fail(refNote);
    return plan;
  }

  /// Uma chamada a uma função local do build que devolve um `LineChartBarData(…)` (o `line(data.a, cA)` do
  /// YearComparisonChart de um projeto real): o corpo e os parâmetros trocados pelos argumentos (os nomeados
  /// em falta, pelo valor por omissão). null noutra forma.
  (Expression, Map<String, String>)? _chartLineBar(Expression b) {
    if (b is! MethodInvocation || b.target != null) return null;
    final build = _buildClass?.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build').firstOrNull;
    final block = build?.body;
    if (block is! BlockFunctionBody) return null;
    final fd = block.block.statements
        .whereType<FunctionDeclarationStatement>()
        .map((s) => s.functionDeclaration)
        .where((f) => f.name.lexeme == b.methodName.name)
        .firstOrNull;
    final body = fd?.functionExpression.body;
    final ps = fd?.functionExpression.parameters?.parameters;
    if (body is! ExpressionFunctionBody || ps == null) return null;
    final args = b.argumentList.arguments;
    final positional = args.where((x) => x is! NamedArgument).toList();
    final names = <String, String>{};
    var k = 0;
    for (final p in ps) {
      final n = p.name?.lexeme;
      if (n == null) return null;
      if (p.isNamed) {
        final given = args.whereType<NamedArgument>().where((x) => x.name.lexeme == n).firstOrNull;
        final def = p.defaultClause?.value;
        final v = given?.argumentExpression ?? def;
        names[n] = v == null ? 'null' : text(v);
      } else {
        if (k >= positional.length) return null;
        names[n] = text(positional[k++]);
      }
    }
    return (body.expression, names);
  }

  /// `[for (…) if (c) FlSpot(x, y)]`: o cabeçalho do ciclo, o FlSpot e a condição; null noutra forma.
  (String, Expression, Expression)? _chartGapItems(Expression? l) {
    if (l is! ListLiteral || l.elements.length != 1) return null;
    final f = l.elements.single;
    if (f is! ForElement) return null;
    final body = f.body;
    if (body is! IfElement || body.elseElement != null || body.thenElement is! Expression) return null;
    final parts = f.forLoopParts;
    final head = parts is ForPartsWithDeclarations || parts is ForEachPartsWithDeclaration ? text(parts) : null;
    if (head == null) return null;
    return ('for ($head)', body.thenElement as Expression, body.expression);
  }

  _ChartPlan _piePlan(ArgumentList a) {
    final items = _chartItems(_named(a, 'sections'));
    if (items == null) return _ChartPlan.fail(null);
    final hole = _named(a, 'centerSpaceRadius');
    final plan = _ChartPlan(hole == null || (hole is IntegerLiteral && hole.value == 0) ? 'ckPie' : 'ckDonut')
      ..loop = items.$1;
    // (uma fatia com a percentagem simples ao lado de outra com limiar: o limiar é do gráfico e
    // esconderia também os rótulos da primeira; LOW da Segurança no 4cb67f15)
    var plain = false;
    for (final s in items.$2) {
      final sc = _call(s);
      if (sc == null || sc.$1 != 'PieChartSectionData') return _ChartPlan.fail(null);
      final title = _named(sc.$3, 'title');
      // (condição d: um título com texto próprio ou um marcador ficam no host; a percentagem é a do TChart)
      if (_named(sc.$3, 'badgeWidget') != null) return _ChartPlan.fail(_chartNoteBadge);
      final v = _named(sc.$3, 'value');
      if (v == null) return _ChartPlan.fail(null);
      // (o título vazio abaixo de um limiar, o ServiceMixChart de um projeto real: o MinValueLabelPercent)
      final limit = title is ConditionalExpression ? _pieLimit(title, v) : null;
      if (title is ConditionalExpression) {
        final before = plan.props['MinValueLabelPercent'];
        if (limit == null || (before != null && before != limit)) return _ChartPlan.fail(_chartNoteBadge);
        plan.props['MinValueLabelPercent'] = limit;
      } else if (title != null && !(title is StringInterpolation && text(title).endsWith("%'"))) {
        return _ChartPlan.fail(_chartNoteBadge);
      } else if (title != null) {
        plain = true;
      }
      if (plain && plan.props.containsKey('MinValueLabelPercent')) return _ChartPlan.fail(_chartNoteBadge);
      final col = _named(sc.$3, 'color');
      plan.rows.add((label: "''", values: [text(v)], color: col == null ? null : text(col)));
      if (title != null) plan.props['ShowValues'] = true;
    }
    plan.props['ShowLegend'] = false;
    return plan;
  }

  /// O limiar de um título `p < N ? '' : '${(p).round()}%'` de uma fatia com o valor [value], em que p é
  /// `v * 100 / total` ou `v / total * 100` e v é o valor da fatia (sem o `.toDouble()`); à frente do
  /// limiar só pode vir `total == 0 ||`, com o divisor de p. Devolve o N (de 0 a 100), que vai para o
  /// MinValueLabelPercent, ou null se o título não for assim. (O total não se confere: a regra já toma a
  /// percentagem do título pela do TChart.)
  num? _pieLimit(ConditionalExpression title, Expression value) {
    final empty = title.thenExpression.unParenthesized;
    final shown = title.elseExpression.unParenthesized;
    if (empty is! SimpleStringLiteral || empty.value.isNotEmpty || shown is! StringInterpolation) return null;
    final parts = shown.elements;
    if (parts.length != 3) return null;
    final (head, mid, tail) = (parts[0], parts[1], parts[2]);
    if (head is! InterpolationString || head.value.isNotEmpty) return null;
    if (tail is! InterpolationString || tail.value != '%') return null;
    final round = mid is InterpolationExpression ? mid.expression : null;
    if (round is! MethodInvocation || round.methodName.name != 'round') return null;
    if (round.argumentList.arguments.isNotEmpty) return null;
    final p = round.target?.unParenthesized;
    if (p is! BinaryExpression) return null;
    final total = _piePercentOf(p, value);
    if (total == null) return null;
    final conds = <Expression>[];
    void split(Expression e) {
      final u = e.unParenthesized;
      if (u is BinaryExpression && u.operator.lexeme == '||') {
        split(u.leftOperand);
        split(u.rightOperand);
      } else {
        conds.add(u);
      }
    }

    split(title.condition);
    num? limit;
    for (final c in conds) {
      if (c is! BinaryExpression) return null;
      final right = c.rightOperand.unParenthesized;
      if (c.operator.lexeme == '==' && text(c.leftOperand) == total && right is IntegerLiteral && right.value == 0) {
        continue;
      }
      if (c.operator.lexeme != '<' || limit != null || text(c.leftOperand.unParenthesized) != text(p)) return null;
      final n = right is IntegerLiteral ? right.value : (right is DoubleLiteral ? right.value : null);
      if (n == null || n < 0 || n > 100) return null;
      limit = n;
    }
    return limit;
  }

  /// O divisor (texto) de [p] quando é `v * 100 / total` ou `v / total * 100`, com v o valor [value] da
  /// fatia (sem o `.toDouble()`); null de outro modo.
  String? _piePercentOf(BinaryExpression p, Expression value) {
    var v = value.unParenthesized;
    if (v is MethodInvocation && v.methodName.name == 'toDouble' && v.argumentList.arguments.isEmpty) {
      v = v.target?.unParenthesized ?? v;
    }
    bool hundred(Expression e) => e is IntegerLiteral && e.value == 100;
    final l = p.leftOperand.unParenthesized;
    if (p.operator.lexeme == '/' && l is BinaryExpression && l.operator.lexeme == '*') {
      final a = l.leftOperand.unParenthesized;
      return hundred(l.rightOperand) && text(a) == text(v) ? text(p.rightOperand) : null;
    }
    if (p.operator.lexeme == '*' && hundred(p.rightOperand) && l is BinaryExpression && l.operator.lexeme == '/') {
      return text(l.leftOperand.unParenthesized) == text(v) ? text(l.rightOperand) : null;
    }
    return null;
  }

  /// O minY e o maxY: escritos vão para o .rform; calculados, para o bloco.
  void _chartY(ArgumentList a, _ChartPlan plan) {
    for (final (k, prop, setter) in const [('minY', 'YAxisMin', 'yAxisMin'), ('maxY', 'YAxisMax', 'yAxisMax')]) {
      final v = _named(a, k);
      if (v == null) continue;
      if (v is IntegerLiteral || v is DoubleLiteral) {
        plan.props[prop] = text(v);
      } else {
        plan.live[setter] = "'\${${text(v)}}'";
      }
    }
  }

  /// As linhas de referência do `extraLinesData:` (h= e v=), com o rótulo escrito do labelResolver. Devolve a
  /// nota quando um rótulo não se pode escrever no código (MEDIUM 3 da Segurança no 62f94fd3: uma aspa, um
  /// \$ ou uma barra partiam o literal; um =, um ; ou uma quebra de linha partiam o formato das linhas).
  String? _chartRefs(Expression? extra, _ChartPlan plan) {
    final ec = extra == null ? null : _call(extra);
    if (ec == null) return null;
    for (final (k, ctor, axis, key) in const [
      ('horizontalLines', 'HorizontalLine', 'y', 'h'),
      ('verticalLines', 'VerticalLine', 'x', 'v'),
    ]) {
      final l = _named(ec.$3, k);
      if (l is! ListLiteral) continue;
      for (final el in l.elements) {
        final lc = el is Expression ? _call(el) : null;
        final at = lc == null || lc.$1 != ctor ? null : _named(lc.$3, axis);
        if (at == null) continue;
        final label = _named(lc!.$3, 'label');
        final lcall = label == null ? null : _call(label);
        final resolver = lcall == null ? null : _named(lcall.$3, 'labelResolver');
        final body = resolver is FunctionExpression ? resolver.body : null;
        final name = body is ExpressionFunctionBody ? _string(body.expression) : null;
        if (name != null && RegExp(r"[=;\r\n'\\$]").hasMatch(name)) {
          return 'o rótulo de uma linha de referência tem um carácter que o TChart não guarda nas linhas '
              'de referência (=, ;, aspas, \$, \\ ou uma quebra de linha).';
        }
        final dash = _named(lc.$3, 'dashArray') != null;
        final at2 = text(at);
        final value = RegExp(r'^\w+$').hasMatch(at2) ? '\$$at2' : '\${$at2}';
        plan.refs.add("'$key=$value${name == null ? '' : ';$name'}${dash ? ';dash' : ''}'");
      }
    }
    return null;
  }

  /// As declarações das variáveis do build que o [code] usa (pela ordem do build, com as de que elas
  /// precisam) e, a seguir, as funções locais do build que ele chama (o `colorOf` do ServiceMixChart de
  /// uma app real, repetido tal como está), ou null se alguma não se puder repetir (uma variável sem
  /// valor, uma variável que precisa de uma dessas funções).
  List<String>? _chartLocals(String code) {
    final fns = _chartBuildFns();
    final need = <String>{}, needFns = <String>{};
    var missing = false;
    bool uses(String c, String n) => RegExp('(?<![\\w.\$])${RegExp.escape(n)}(?!\\w)').hasMatch(c);
    void visit(String c, {bool fromVar = false}) {
      for (final MapEntry(key: n, value: decl) in fns.entries) {
        if (!uses(c, n)) continue;
        if (fromVar) missing = true;
        if (needFns.add(n)) visit(decl);
      }
      for (final n in buildLocals) {
        if (need.contains(n) || !uses(c, n)) continue;
        final init = buildLocalInits[n];
        if (init == null) {
          missing = true;
          return;
        }
        need.add(n);
        visit(init, fromVar: true);
      }
    }

    visit(code);
    if (missing) return null;
    return [
      for (final n in buildLocals)
        if (need.contains(n)) 'final $n = ${buildLocalInits[n]};',
      for (final MapEntry(key: n, value: decl) in fns.entries)
        if (needFns.contains(n)) decl,
    ];
  }

  /// As funções locais do build (`Color colorOf(int i) => …;`), pelo nome, com o texto da declaração.
  Map<String, String> _chartBuildFns() {
    final build = _buildClass?.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build').firstOrNull;
    final body = build?.body;
    if (body is! BlockFunctionBody) return const {};
    return {
      for (final st in body.block.statements.whereType<FunctionDeclarationStatement>())
        st.functionDeclaration.name.lexeme: text(st),
    };
  }

  /// Se o texto do bloco do TChart passa a barreira do texto-fonte ([_Fonte.fonte]): o próprio gráfico [e] (os
  /// valores, os rótulos, as cores, o ciclo e a função dos títulos saem dele) e as variáveis e funções do build
  /// que o bloco repete ([locais], de [_chartLocals]). Uma função local leva também o tipo que devolve: só um
  /// tipo escrito com nomes, sem um nome recusado.
  bool _chartFonte(Expression e, List<String> locais, String onde) {
    if (fonte(e, _Grau.escopo, onde: onde) == null) return false;
    final build = _buildClass?.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build').firstOrNull;
    final body = build?.body;
    if (body is! BlockFunctionBody) return true;
    for (final st in body.block.statements) {
      if (st is VariableDeclarationStatement) {
        for (final v in st.variables.variables) {
          final init = v.initializer;
          if (init == null || !locais.contains('final ${v.name.lexeme} = ${buildLocalInits[v.name.lexeme]};')) continue;
          if (fonte(init, _Grau.escopo, onde: onde) == null) return false;
        }
      } else if (st is FunctionDeclarationStatement && locais.contains(text(st))) {
        final fd = st.functionDeclaration;
        final tipo = fd.returnType == null ? '' : text(fd.returnType!);
        final nomes = RegExp(r'\w+').allMatches(tipo).map((m) => m[0]!);
        if (!RegExp(r'^[\w<>?, ]*$').hasMatch(tipo) || nomes.any(_nomesRecusados.contains)) return false;
        if (fonte(fd.functionExpression, _Grau.escopo, onde: onde) == null) return false;
      }
    }
    return true;
  }

  /// O TChart de [e] (o [chartPlan] deu ok): as propriedades fixas no .rform e o bloco do _updateTexts que
  /// calcula os valores, as cores, os limites e as referências numa só passagem.
  Map<String, Object?> chartComponent(Expression e) {
    final plan = chartPlan(e);
    final name = unique('Grafico', bare: true);
    final n = lowerFirst(name);
    final b = StringBuffer('{ // o ${_call(e)!.$1} do original (m4-importador-1-1-26): os dados numa só passagem\n');
    for (final l in _chartLocals(plan.code)!) {
      b.writeln('    $l');
    }
    final colors = plan.rows.any((r) => r.color != null);
    b.writeln('    final linhas = <String>[]${colors ? ', cores = <String>[]' : ''};');
    final rows = StringBuffer();
    final pad = plan.loop.isEmpty ? '    ' : '      ';
    for (final r in plan.rows) {
      final vals = r.values.map((v) => '\${$v}').join(';');
      // (o rótulo pode vir dos dados: um =, um ; ou uma quebra de linha mudava os valores de série ou de
      // posição sem erro; MEDIUM 4 da Segurança no 62f94fd3)
      rows.writeln("${pad}linhas.add('\${(${r.label}).replaceAll(RegExp(r'[=;\\r\\n]'), ' ')}=$vals');");
      // (a cor por ponto no formato que o PointColors lê: #AARRGGBB, a partir da Color do original)
      if (colors) {
        rows.writeln(r.color == null
            ? "${pad}cores.add('');"
            : "${pad}cores.add('#\${(${r.color}).toARGB32().toRadixString(16).padLeft(8, '0')}');");
      }
    }
    if (plan.loop.isEmpty) {
      b.write(rows);
    } else {
      b.writeln('    ${plan.loop} {');
      b.write(rows);
      b.writeln('    }');
    }
    b.writeln('    $n.values.assign(linhas);');
    if (colors) b.writeln('    $n.pointColors.assign(cores);');
    for (final MapEntry(:key, :value) in plan.live.entries) {
      b.writeln('    $n.$key = $value;');
    }
    if (plan.liveSeries.isNotEmpty) b.writeln('    $n.series.assign([${plan.liveSeries.join(', ')}]);');
    if (plan.refs.isNotEmpty) b.writeln('    $n.referenceLines.assign([${plan.refs.join(', ')}]);');
    b.write('  }');
    // (o bloco vai para o _updateTexts: tudo o que copia sai do gráfico [e] ou das variáveis e funções do
    // build que ele repete, e passa pela barreira do texto-fonte; recusado, o TChart fica como no desenho)
    if (_chartFonte(e, _chartLocals(plan.code)!, '$n.values')) updates.add(b.toString());
    todos.addAll(plan.notes);
    converted++;
    return {
      'type': 'TChart',
      'name': name,
      'props': <String, Object?>{
        'Kind': plan.kind,
        if (plan.series.isNotEmpty) 'Series': plan.series,
        ...plan.props,
        'Width': 320,
        'Height': 200,
      },
    };
  }
}

/// As Strings dos itens de uma dica (`BarTooltipItem('…', …)`, `LineTooltipItem(…)`); [onOther] quando um item
/// não é uma String escrita (uma variável, uma chamada): aí não se sabe o que mostra.
class _ChartStrings extends RecursiveAstVisitor<void> {
  _ChartStrings(this.found, this.onOther);

  final List<StringInterpolation> found;
  final void Function() onOther;

  void _item(ArgumentList a) {
    final first = a.arguments.isEmpty ? null : a.arguments.first;
    if (first is StringInterpolation) {
      found.add(first);
    } else if (first is! SimpleStringLiteral) {
      onOther();
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.target == null && const {'BarTooltipItem', 'LineTooltipItem'}.contains(node.methodName.name)) {
      _item(node.argumentList);
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (const {'BarTooltipItem', 'LineTooltipItem'}.contains(node.constructorName.type.name.lexeme)) {
      _item(node.argumentList);
    }
    super.visitInstanceCreationExpression(node);
  }
}

/// Os pedaços escritos dos literais de texto de uma expressão (para o TC10).
class _ChartLiterals extends RecursiveAstVisitor<void> {
  _ChartLiterals(this.found);

  final List<String> found;

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) => found.add(node.value);

  @override
  void visitInterpolationString(InterpolationString node) => found.add(node.value);
}

/// Os identificadores de [names] numa expressão, para o [_ChartRule._chartSub]: o sítio e o valor que fica.
class _ChartNames extends RecursiveAstVisitor<void> {
  _ChartNames(this.names, this.edits);

  final Map<String, String> names;
  final List<(int, int, String)> edits;

  /// Os nomes que uma closure de dentro declara de novo (escondem o parâmetro de fora).
  final _shadowed = <String>[];

  @override
  void visitFunctionExpression(FunctionExpression node) {
    final own = [
      for (final p in node.parameters?.parameters ?? const <FormalParameter>[])
        ?p.name?.lexeme,
    ];
    _shadowed.addAll(own);
    super.visitFunctionExpression(node);
    _shadowed.length -= own.length;
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final value = names[node.name];
    if (value == null || _shadowed.contains(node.name)) return;
    final p = node.parent;
    if (p is PrefixedIdentifier && identical(p.identifier, node)) return;
    if (p is PropertyAccess && identical(p.propertyName, node)) return;
    if (p is MethodInvocation && identical(p.methodName, node) && p.target != null) return;
    if (p is Label) return;
    if (p is InterpolationExpression && p.rightBracket == null) {
      edits.add((p.offset, p.end, '\${($value)}'));
      return;
    }
    edits.add((node.offset, node.end, '($value)'));
  }
}

/// Os nomes das séries numa dica: uma lista escrita de [n] textos indexada (`['Faturamento', 'Despesas',
/// 'Lucro'][ri]`, o ProfitChart) ou, com duas séries, `x.barIndex == 0 ? a : b` (o YearComparisonChart).
class _ChartSeriesNames extends RecursiveAstVisitor<void> {
  _ChartSeriesNames(this.n, this.found);

  final int n;
  final List<List<(String, bool)>> found;

  @override
  void visitIndexExpression(IndexExpression node) {
    final t = node.target;
    if (t is ListLiteral && t.elements.length == n && t.elements.every((x) => x is SimpleStringLiteral)) {
      final names = [for (final x in t.elements.cast<SimpleStringLiteral>()) x.value];
      if (!names.any((w) => RegExp(r"[=;'\\$\r\n]").hasMatch(w))) found.add([for (final w in names) (w, true)]);
    }
    super.visitIndexExpression(node);
  }

  @override
  void visitConditionalExpression(ConditionalExpression node) {
    final c = node.condition;
    if (n == 2 &&
        c is BinaryExpression &&
        c.operator.lexeme == '==' &&
        c.rightOperand is IntegerLiteral &&
        (c.rightOperand as IntegerLiteral).value == 0 &&
        RegExp(r'\.barIndex$').hasMatch(c.leftOperand.toSource())) {
      found.add([(node.thenExpression.toSource(), false), (node.elseExpression.toSource(), false)]);
    }
    super.visitConditionalExpression(node);
  }
}
