// Ferramentas que o Claude (e os agentes ligados por API) usam para ler e
// alterar o projeto aberto no DartRAD IDE.
import 'dart:convert';
import 'dart:ui' show Offset;

import '../core/codegen.dart';
import '../core/insight.dart';
import '../core/meta.dart';
import '../core/model.dart';
import '../ide/controller.dart';
import '../ide/material_icons.g.dart';
import 'assistant_settings.dart';
import 'jarvis.dart';
import 'texto_externo.dart';

class ToolResult {
  ToolResult(this.text, {this.error = false, this.summary, this.changed = false});
  final String text;
  final bool error;

  /// Uma linha para mostrar no chat ("Acrescentou Button1").
  final String? summary;
  final bool changed;
}

const readOnlyTools = {'ver_projeto', 'ler_formulario', 'ler_codigo', 'ler_mensagens', 'consultar_agente', 'pesquisar_biblioteca'};

/// Tipos que se podem pôr no formulário com adicionar_componente.
List<String> get placeableTypes => [
      for (final c in radComponents)
        if (c.page.isNotEmpty || c.type == 'TTabSheet' || c.type == 'TMenuItem') c.type,
    ];

Map<String, Object?> _str(String d) => {'type': 'string', 'description': d};
const _formArg = {
  'type': 'string',
  'description': 'Nome do formulário (ex.: Form2). Vazio = o formulário ativo.',
};

class AssistantTools {
  AssistantTools(this.ctl, this.settings, {this.consult, this.searchLibrary});

  final StudioController ctl;
  final AssistantSettings settings;

  /// Pergunta a um agente externo (configurado nas opções).
  final Future<String> Function(String agent, String question)? consult;

  /// Pesquisa nas bibliotecas RAG do Jarvis (null se não houver Jarvis).
  final Future<List<LibraryHit>> Function(String query, [List<String>? libraries])? searchLibrary;

  /// Pergunta ao utilizador se o assistente pode executar a app (posto pelo IDE). O assistente lê
  /// texto do projeto, que pode trazer instruções escondidas: correr código pede sempre um "sim".
  /// Sem quem pergunte (null), executar_app recusa.
  Future<bool> Function()? confirmRun;

  /// Pergunta ao utilizador se um agente externo (API local ou MCP) pode escrever código no projeto, e
  /// mostra-lhe o que vai escrever (posto pelo IDE). Sem quem pergunte (null), recusa-se.
  Future<bool> Function(String agent, String preview)? confirmEdit;

  /// Se a ferramenta escreve código Dart (o que depois corre no computador do utilizador).
  static bool writesCode(String name, Map<String, Object?> input) =>
      name == 'editar_codigo' ||
      name == 'substituir_codigo' ||
      (name == 'ligar_evento' && ((input['corpo'] as String?) ?? '').trim().isNotEmpty);

  /// Quem pede, quando é o próprio assistente do IDE (Claude, LaLa ou um fornecedor compatível), e não um agente externo.
  static const ownAssistant = 'o assistente do IDE';

  Future<void> _askEdit(String name, Map<String, Object?> input, String origin) async {
    String arg(String k) => (input[k] as String?) ?? '';
    final form = (input['formulario'] as String?) ?? ctl.active?.name ?? '';
    // Tudo o que vai ser escrito, sem cortes (a caixa tem barra de deslocamento): o que se corta é onde
    // se esconde. No editar_codigo, também o que sai (um "novo" vazio apaga).
    final shown = switch (name) {
      'editar_codigo' => 'Sai:\n${arg('antigo')}\n\nEntra:\n${arg('novo')}',
      'ligar_evento' => arg('corpo'),
      _ => arg('codigo'),
    };
    final ask = confirmEdit;
    if (ask == null || !await ask(origin, mostrarInvisiveis('$name $form\n\n$shown'))) {
      throw _ToolError('O utilizador não autorizou a alteração do código pedida por $origin.');
    }
  }

  /// Definições no formato da Messages API.
  List<Map<String, Object?>> definitions({
    required bool edits,
    List<ExternalAgent> agents = const [],
    bool eager = true,
  }) {
    final all = <Map<String, Object?>>[
      {
        'name': 'ver_projeto',
        'description': 'Resumo do projeto aberto: formulários, árvore de componentes de um formulário '
            '(tipo, posição, propriedades alteradas, eventos), seleção atual e últimas mensagens de '
            'compilação. Chama-a no início de cada pedido e sempre que precisares do estado atual.',
        'input_schema': {
          'type': 'object',
          'properties': {'formulario': _formArg},
        },
      },
      {
        'name': 'ler_formulario',
        'description': 'O desenho completo de um formulário (o ficheiro .rform, em JSON). '
            'Usa quando precisares de todos os valores das propriedades.',
        'input_schema': {
          'type': 'object',
          'properties': {'formulario': _formArg},
        },
      },
      {
        'name': 'ler_codigo',
        'description': 'O código Dart da unidade do formulário (a classe TFormX com os procedimentos '
            'de evento), tal como está no editor, incluindo alterações por gravar. Chama antes de editar código.',
        'input_schema': {
          'type': 'object',
          'properties': {'formulario': _formArg},
        },
      },
      {
        'name': 'ler_mensagens',
        'description': 'As últimas linhas do painel Mensagens do IDE (erros de compilação, resultado '
            'de executar). Usa quando o utilizador falar de um erro.',
        'input_schema': {
          'type': 'object',
          'properties': {
            'quantas': {'type': 'integer', 'description': 'Quantas linhas (por omissão 40).'},
          },
        },
      },
      {
        'name': 'adicionar_componente',
        'description': 'Põe um componente novo no formulário (como arrastar da paleta). As propriedades '
            'usam os nomes do inspetor: Left, Top, Width, Height, Caption, Text, Items, Align, Anchors, '
            'Font.Size, Color... Para itens de menu usa tipo TMenuItem com contentor = o TMainMenu ou '
            'outro TMenuItem; para páginas, TTabSheet com contentor = o TPageControl.',
        'input_schema': {
          'type': 'object',
          'properties': {
            'tipo': {'type': 'string', 'enum': placeableTypes},
            'nome': _str('Nome do componente (PascalCase, ex.: BtnGravar). Vazio = automático.'),
            'contentor': _str('Nome do contentor (TPanel, TGroupBox, TTabSheet, TPageControl, '
                'TMainMenu, TMenuItem). Vazio = o formulário.'),
            'propriedades': {
              'type': 'object',
              'description': 'Propriedades iniciais, ex.: {"Left": 16, "Top": 16, "Caption": "Gravar"}.',
            },
            'formulario': _formArg,
          },
          'required': ['tipo'],
        },
      },
      {
        'name': 'alterar_propriedades',
        'description': 'Muda propriedades de um componente ou do próprio formulário (nomes do inspetor). '
            'Para mudar o nome, usa a propriedade Name.',
        'input_schema': {
          'type': 'object',
          'properties': {
            'componente': _str('Nome do componente (ou do formulário, ex.: Form1).'),
            'propriedades': {'type': 'object', 'description': 'Ex.: {"Caption": "OK", "Width": 120}.'},
            'formulario': _formArg,
          },
          'required': ['componente', 'propriedades'],
        },
      },
      {
        'name': 'eliminar_componente',
        'description': 'Apaga um componente (e o que estiver dentro dele).',
        'input_schema': {
          'type': 'object',
          'properties': {
            'componente': _str('Nome do componente.'),
            'formulario': _formArg,
          },
          'required': ['componente'],
        },
      },
      {
        'name': 'ligar_evento',
        'description': 'Liga um evento (OnClick, OnChange, OnTimer, OnCreate...) a um procedimento, '
            'criando-o se não existir. Com "corpo", escreve o corpo do procedimento (só as instruções, '
            'sem a assinatura nem as chavetas). Usa isto para o código dos eventos.',
        'input_schema': {
          'type': 'object',
          'properties': {
            'componente': _str('Nome do componente, ou do formulário para OnCreate/OnShow/OnClose.'),
            'evento': _str('Ex.: OnClick.'),
            'procedimento': _str('Nome do método (ex.: btnGravarClick). Vazio = o nome habitual.'),
            'corpo': _str('Instruções Dart do corpo do procedimento.'),
            'formulario': _formArg,
          },
          'required': ['componente', 'evento'],
        },
      },
      {
        'name': 'editar_codigo',
        'description': 'Substitui um excerto exato do código da unidade por outro. "antigo" tem de '
            'aparecer exatamente uma vez (copia-o de ler_codigo, com os espaços). Para acrescentar '
            'campos ou métodos auxiliares à classe, ou corrigir uma linha.',
        'input_schema': {
          'type': 'object',
          'properties': {
            'antigo': _str('Excerto atual, exatamente como está.'),
            'novo': _str('Texto que o substitui.'),
            'formulario': _formArg,
          },
          'required': ['antigo', 'novo'],
        },
      },
      {
        'name': 'substituir_codigo',
        'description': 'Substitui o código inteiro da unidade. Só para reescritas grandes; tem de manter '
            'os imports e a classe TFormX extends TFormXBase.',
        'input_schema': {
          'type': 'object',
          'properties': {
            'codigo': _str('O ficheiro completo.'),
            'formulario': _formArg,
          },
          'required': ['codigo'],
        },
      },
      {
        'name': 'adicionar_formulario',
        'description': 'Cria um formulário novo no projeto (Form2, Form3...) e devolve o nome.',
        'input_schema': {'type': 'object', 'properties': <String, Object?>{}},
      },
      {
        'name': 'verificar_codigo',
        'description': 'Grava o projeto e corre o "flutter analyze". Devolve os erros e avisos. '
            'Chama depois de mexer em código e corrige o que aparecer.',
        'input_schema': {'type': 'object', 'properties': <String, Object?>{}},
      },
      {
        'name': 'executar_app',
        'description': 'Grava e executa a aplicação no Windows (como F9). Se já estiver a correr, aplica '
            'as alterações a quente. Só quando o utilizador pedir para executar ou testar.',
        'input_schema': {'type': 'object', 'properties': <String, Object?>{}},
      },
      if (searchLibrary != null)
        {
          'name': 'pesquisar_biblioteca',
          'description': 'Pesquisa na biblioteca local de documentação (índices RAG do LaLa: '
              '${settings.libraries.map(rotuloBiblioteca).join(', ')}). Devolve trechos com o ficheiro de origem. Usa quando '
              'não tiveres a certeza de uma API do Flutter/Dart ou de como o DartRAD funciona, e cita a fonte.',
          'input_schema': {
            'type': 'object',
            'properties': {
              'consulta': _str('O que procurar, em português ou inglês (ex.: "ListView com separadores").'),
              'biblioteca': _str('Só esta biblioteca (vazio = todas as configuradas).'),
            },
            'required': ['consulta'],
          },
        },
      if (agents.isNotEmpty)
        {
          'name': 'consultar_agente',
          'description': 'Faz uma pergunta a outro agente ligado ao DartRAD e devolve a resposta. '
              'Agentes disponíveis: ${agents.map((a) => '${a.name}${a.description.isEmpty ? '' : ' (${a.description})'}').join('; ')}.',
          'input_schema': {
            'type': 'object',
            'properties': {
              'agente': {'type': 'string', 'enum': [for (final a in agents) a.name]},
              'pergunta': _str('A pergunta, com o contexto de que o agente precisa.'),
            },
            'required': ['agente', 'pergunta'],
          },
        },
    ];
    return [
      for (final t in all)
        if (edits || readOnlyTools.contains(t['name']))
          {...t, if (eager) 'eager_input_streaming': true},
    ];
  }

  // ---------------------------------------------------------------------------

  /// [origin]: quem pede, quando não é o utilizador (um agente externo). Escrever código pede sempre um "sim":
  /// de um agente externo ou do assistente do IDE ([ownAssistant], se [origin] for null).
  Future<ToolResult> run(String name, Map<String, Object?> input, {bool? allowEdits, String? origin}) async {
    final edits = allowEdits ?? settings.allowEdits;
    if (!edits && !readOnlyTools.contains(name)) {
      return ToolResult('As alterações ao projeto estão desligadas nas opções do assistente.',
          error: true, summary: '$name: alterações desligadas');
    }
    try {
      if (writesCode(name, input)) await _askEdit(name, input, origin ?? ownAssistant);
      return switch (name) {
        'ver_projeto' => _overview(input),
        'ler_formulario' => _readForm(input),
        'ler_codigo' => _readCode(input),
        'ler_mensagens' => _messages(input),
        'adicionar_componente' => _add(input),
        'alterar_propriedades' => _change(input),
        'eliminar_componente' => _delete(input),
        'ligar_evento' => _event(input),
        'editar_codigo' => _edit(input),
        'substituir_codigo' => _replace(input),
        'adicionar_formulario' => _addForm(),
        'verificar_codigo' => await _verify(),
        'executar_app' => await _runApp(),
        'consultar_agente' => await _consult(input),
        'pesquisar_biblioteca' => await _library(input),
        _ => ToolResult('Ferramenta desconhecida: $name', error: true),
      };
    } on _ToolError catch (e) {
      return ToolResult(e.message, error: true, summary: '$name: ${e.message}');
    }
  }

  FormDoc _doc(Map<String, Object?> input) {
    final d = ctl.docNamed(input['formulario'] as String?);
    if (d == null) {
      throw _ToolError('Formulário "${input['formulario']}" não existe. '
          'Formulários: ${ctl.docs.map((d) => d.name).join(', ')}.');
    }
    if (!identical(ctl.active, d)) ctl.activate(d);
    return d;
  }

  CompModel _comp(FormDoc d, Object? name) {
    final c = d.root.find(name as String?);
    if (c == null) {
      throw _ToolError('Não há nenhum componente "$name" em ${d.name}. '
          'Componentes: ${d.root.descendants.map((c) => c.name).join(', ')}.');
    }
    return c;
  }

  static String _short(Object? v) {
    final s = v is String ? '"$v"' : jsonEncode(v);
    return s.length > 60 ? '${s.substring(0, 57)}…' : s;
  }

  /// O resumo do projeto para o modelo. A pasta vai sem a do perfil do utilizador (C:\Users\utilizador), porque
  /// com o Claude ou um compatível sai do PC; [localPath] mantém-na (a API local, que só responde no PC).
  String overviewText([String? formName, bool localPath = false]) {
    final proj = ctl.project;
    if (proj == null) return 'Não há nenhum projeto aberto.';
    final d = ctl.docNamed(formName) ?? ctl.active!;
    final b = StringBuffer()
      ..writeln('Projeto ${proj.name} — título "${proj.title}" — estilo ${proj.style} — '
          'formulário principal ${proj.mainForm} — pasta ${localPath ? proj.dir : hideUserProfile(proj.dir)}')
      ..writeln('Formulários: ${ctl.docs.map((x) => '${x.name}${identical(x, ctl.active) ? ' (ativo)' : ''}${x.dirty ? ' *' : ''}').join(', ')}')
      ..writeln('Vista: ${ctl.view.name}; a executar: ${ctl.running ? 'sim' : 'não'}');
    final sel = ctl.active?.selection.map((c) => c.name).join(', ');
    if (sel != null && sel.isNotEmpty) b.writeln('Selecionados no designer: $sel');
    final r = d.root;
    b.writeln('\n${r.name} (${formClassName(r.name)}): ${r.numProp('Width').round()}×${r.numProp('Height').round()}'
        '${_props(r)}${_events(r)}');
    void walk(CompModel m, int depth) {
      for (final c in m.children) {
        final geo = c.meta.fixed
            ? ''
            : c.meta.nonVisual
                ? ' (não visual)'
                : c.prop('Align') != 'alNone'
                    ? ' [${c.prop('Align')}${c.prop('Align') == 'alTop' || c.prop('Align') == 'alBottom' ? ' h=${c.numProp('Height').round()}' : ''}]'
                    : ' (${c.numProp('Left').round()},${c.numProp('Top').round()} ${c.numProp('Width').round()}×${c.numProp('Height').round()})';
        b.writeln('${'  ' * depth}- ${c.name}: ${c.type}$geo${_props(c)}${_events(c)}');
        walk(c, depth + 1);
      }
    }

    walk(r, 1);
    final errs = ctl.messages
        .where((m) => m.kind == MsgKind.error || m.kind == MsgKind.warning)
        .toList();
    if (errs.isNotEmpty) {
      b.writeln('\nÚltimos erros/avisos no painel Mensagens:');
      for (final m in errs.skip(errs.length > 12 ? errs.length - 12 : 0)) {
        b.writeln('  ${localPath ? m.text : hideUserProfileIn(m.text)}');
      }
    }
    return b.toString();
  }

  String _props(CompModel c) {
    const geo = {'Left', 'Top', 'Width', 'Height', 'Align'};
    final ps = [
      for (final e in c.props.entries)
        if (!geo.contains(e.key)) '${e.key}=${_short(e.value)}',
    ];
    return ps.isEmpty ? '' : ' ${ps.join(' ')}';
  }

  String _events(CompModel c) =>
      c.events.isEmpty ? '' : ' ${c.events.entries.map((e) => '${e.key}→${e.value}').join(' ')}';

  ToolResult _overview(Map<String, Object?> input) {
    if (ctl.project == null) return ToolResult('Não há nenhum projeto aberto.', error: true);
    return ToolResult(overviewText(input['formulario'] as String?), summary: 'Viu o projeto');
  }

  ToolResult _readForm(Map<String, Object?> input) {
    final d = _doc(input);
    return ToolResult(encodeForm(d.root), summary: 'Leu o desenho de ${d.name}');
  }

  ToolResult _readCode(Map<String, Object?> input) {
    final d = _doc(input);
    return ToolResult(d.code.text, summary: 'Leu ${unitName(d.name)}.dart');
  }

  ToolResult _messages(Map<String, Object?> input) {
    final n = (input['quantas'] as num?)?.toInt() ?? 40;
    final m = ctl.messages;
    // Sem a pasta do perfil (com o Claude ou um compatível, sai do PC).
    final lines = hideUserProfileIn(m.skip(m.length > n ? m.length - n : 0).map((x) => x.text).join('\n'));
    return ToolResult(lines.isEmpty ? '(sem mensagens)' : lines, summary: 'Leu as mensagens');
  }

  /// Converte e valida o valor que o modelo mandou para o formato do modelo.
  static Object? convert(PropDesc pd, Object? v) {
    Never bad(String why) => throw _ToolError('${pd.key}: $why');
    switch (pd.type) {
      case PType.string:
      case PType.picture:
        if (v == null) return '';
        return v is String ? v : '$v';
      case PType.icon:
        if (v == null || v == '') return '';
        if (v is! String || !radMaterialIcons.containsKey(v.trim())) {
          bad('nome de um ícone Material (church, menu_book, play_arrow…)');
        }
        return v.trim();
      case PType.integer:
        // (só números finitos: "Infinity" e "NaN" não chegam ao modelo)
        final n = v is num ? (v.isFinite ? v : null) : (v is String ? parseFiniteNumber(v) : null);
        if (n == null) bad('tem de ser um número inteiro');
        return n.round();
      case PType.number:
        final n = v is num ? (v.isFinite ? v : null) : (v is String ? parseFiniteNumber(v) : null);
        if (n == null) bad('tem de ser um número');
        return n == n.roundToDouble() ? n.toInt() : n;
      case PType.boolean:
        if (v is bool) return v;
        if (v is String && (v.toLowerCase() == 'true' || v.toLowerCase() == 'false')) {
          return v.toLowerCase() == 'true';
        }
        bad('tem de ser true ou false');
      case PType.color:
        if (v is! String) bad('cor com nome (clRed) ou #RRGGBB');
        if (radColorValues.containsKey(v)) return v;
        var h = v.trim().toUpperCase();
        if (!h.startsWith('#')) h = '#$h';
        if (RegExp(r'^#[0-9A-F]{6}$').hasMatch(h)) return '#FF${h.substring(1)}';
        if (RegExp(r'^#[0-9A-F]{8}$').hasMatch(h)) return h;
        bad('cor inválida "$v" (usa clRed, clBtnFace... ou #RRGGBB)');
      case PType.enumeration:
        final opts = radEnumNames[pd.enumType]!;
        if (v is String && opts.contains(v)) return v;
        bad('valores possíveis: ${opts.join(', ')}');
      case PType.anchors:
        final l = v is List ? v.map((e) => '$e').toList() : (v is String ? v.split(RegExp(r'[,\s\[\]]+')) : null);
        if (l == null) bad('lista, ex.: ["akLeft","akTop","akRight"]');
        final out = [for (final a in radAnchorNames) if (l.contains(a)) a];
        final unknown = l.where((a) => a.isNotEmpty && !radAnchorNames.contains(a)).toList();
        if (unknown.isNotEmpty) bad('âncoras desconhecidas: ${unknown.join(', ')}');
        return out;
      case PType.component:
        // O nome de outro componente do formulário (dataSource1…), ou '' para nenhum.
        if (v == null || v == '') return '';
        if (v is! String || !RegExp(r'^[A-Za-z_]\w*$').hasMatch(v.trim())) bad('o nome de um ${pd.enumType}');
        return v.trim();
      case PType.icons:
        final l = v is List ? [for (final e in v) '$e'.trim()] : '${v ?? ''}'.split('\n');
        for (final n in l) {
          if (n.isNotEmpty && !RegExp(r'^[a-z0-9_]+$').hasMatch(n)) bad('nomes de ícones Material (ex. church)');
        }
        return l;
      case PType.strings:
        if (v is List) return [for (final e in v) '$e'];
        if (v is String) return v.isEmpty ? <String>[] : v.split('\n');
        bad('lista de textos');
    }
  }

  Map<PropDesc, Object?> _convertAll(CompModel c, Object? raw) {
    if (raw == null) return {};
    if (raw is! Map) throw _ToolError('"propriedades" tem de ser um objeto JSON.');
    final out = <PropDesc, Object?>{};
    for (final e in raw.entries) {
      final key = '${e.key}';
      if (key == 'Name') continue;
      final pd = c.meta.prop(key) ??
          c.meta.props.where((p) => p.key.toLowerCase() == key.toLowerCase()).firstOrNull;
      if (pd == null) {
        throw _ToolError('${c.type} não tem a propriedade "$key". '
            'Propriedades: ${c.meta.props.map((p) => p.key).join(', ')}.');
      }
      out[pd] = convert(pd, e.value);
    }
    return out;
  }

  ToolResult _add(Map<String, Object?> input) {
    final d = _doc(input);
    final type = input['tipo'] as String? ?? '';
    if (!placeableTypes.contains(type)) throw _ToolError('Tipo desconhecido: $type.');
    final parent = (input['contentor'] as String?)?.trim().isNotEmpty == true
        ? _comp(d, input['contentor'])
        : d.root;
    final props = input['propriedades'] is Map ? Map<String, Object?>.from(input['propriedades'] as Map) : <String, Object?>{};
    final wanted = (input['nome'] as String?)?.trim() ?? '';

    if (type == 'TMenuItem') return _addMenuItem(d, parent, wanted, props);

    final meta = metaOf(type);
    // Valida antes de mexer no formulário.
    final probe = CompModel(type: type, name: 'X');
    final converted = _convertAll(probe, props);
    final left = (converted[meta.prop('Left')] as num?)?.toDouble() ?? 16;
    final top = (converted[meta.prop('Top')] as num?)?.toDouble() ?? 16;
    if (wanted.isNotEmpty && d.root.find(wanted) != null) {
      throw _ToolError('Já existe um componente chamado $wanted.');
    }
    final m = ctl.addComponent(type, parent, Offset(left, top));
    if (m == null) {
      throw _ToolError(type == 'TTabSheet'
          ? 'Uma TTabSheet só pode ir para dentro de um TPageControl.'
          : 'Não foi possível pôr o $type em ${parent.name}.');
    }
    if (wanted.isNotEmpty) {
      final err = ctl.rename(m, wanted);
      if (err != null) throw _ToolError(err);
    }
    // A posição pedida exata (sem encaixar na grelha) e as outras propriedades.
    if (converted.isNotEmpty) ctl.applyProps({m: converted});
    return ToolResult(
      'Criado ${m.name}: ${m.type} em ${m.parent?.name}.${m.type == 'TPageControl' ? ' Já tem as páginas ${m.children.map((c) => c.name).join(', ')}.' : ''}',
      summary: 'Acrescentou ${m.name} (${m.type})',
      changed: true,
    );
  }

  ToolResult _addMenuItem(FormDoc d, CompModel parent, String wanted, Map<String, Object?> props) {
    if (!isMenuType(parent.type) && parent.type != 'TMenuItem') {
      throw _ToolError('Um TMenuItem vai dentro de um TMainMenu, de um TPopupMenu ou de outro TMenuItem.');
    }
    var menu = parent;
    while (!isMenuType(menu.type)) {
      menu = menu.parent!;
    }
    final rows = ctl.menuRows(menu);
    var at = rows.length;
    var depth = 0;
    if (parent.type == 'TMenuItem') {
      final i = rows.indexWhere((r) => identical(r.original, parent));
      depth = rows[i].depth + 1;
      at = i + 1;
      while (at < rows.length && rows[at].depth > rows[i].depth) {
        at++;
      }
    }
    final probe = CompModel(type: 'TMenuItem', name: 'X');
    final c = _convertAll(probe, props);
    String get(String k, String def) => (c[probe.meta.prop(k)] as String?) ?? def;
    final caption = get('Caption', 'Item');
    final taken = {for (final r in rows) r.name.toLowerCase()};
    final name = wanted.isNotEmpty ? wanted : ctl.menuItemName(caption, taken);
    rows.insert(
      at,
      MenuRow(
        caption: caption,
        name: name,
        shortCut: get('ShortCut', ''),
        checked: c[probe.meta.prop('Checked')] == true,
        enabled: c[probe.meta.prop('Enabled')] != false,
        depth: depth,
      ),
    );
    final err = ctl.setMenuItems(menu, rows);
    if (err != null) throw _ToolError(err);
    return ToolResult('Criado o item de menu $name em ${parent.name}.',
        summary: 'Acrescentou o item de menu $name', changed: true);
  }

  ToolResult _change(Map<String, Object?> input) {
    final d = _doc(input);
    final c = _comp(d, input['componente']);
    final raw = input['propriedades'];
    final converted = _convertAll(c, raw);
    final newName = raw is Map ? raw['Name'] as String? : null;
    if (converted.isNotEmpty) ctl.applyProps({c: converted});
    if (newName != null && newName != c.name) {
      final err = ctl.rename(c, newName);
      if (err != null) throw _ToolError(err);
    }
    final what = [...converted.keys.map((p) => p.key), ?newName != null ? 'Name' : null];
    return ToolResult('${c.name}: ${what.join(', ')} alterado.',
        summary: 'Alterou ${c.name} (${what.join(', ')})', changed: true);
  }

  ToolResult _delete(Map<String, Object?> input) {
    final d = _doc(input);
    final c = _comp(d, input['componente']);
    if (c.isRoot) throw _ToolError('O formulário não se apaga por aqui.');
    final name = c.name;
    ctl.select(c);
    ctl.deleteSelected();
    return ToolResult('$name apagado.', summary: 'Apagou $name', changed: true);
  }

  ToolResult _event(Map<String, Object?> input) {
    final d = _doc(input);
    final c = _comp(d, input['componente']);
    var event = (input['evento'] as String? ?? '').trim();
    if (!event.startsWith('On') && event.isNotEmpty) event = 'On${upperFirst(event)}';
    final match = c.meta.events.where((e) => e.toLowerCase() == event.toLowerCase()).firstOrNull;
    if (match == null) {
      throw _ToolError('${c.type} não tem o evento $event. Eventos: ${c.meta.events.join(', ')}.');
    }
    final wanted = (input['procedimento'] as String?)?.trim() ?? '';
    final h = wanted.isEmpty ? (c.events[match] ?? handlerDefault(c, match)) : wanted;
    if (!isIdentifier(h) || dartReserved.contains(h)) throw _ToolError('Nome de procedimento inválido: $h');
    ctl.bindEvent(d, c, match, h, body: input['corpo'] as String?);
    return ToolResult('${c.name}.$match → $h${input['corpo'] != null ? ' (corpo escrito)' : ''}.',
        summary: 'Ligou ${c.name}.$match a $h', changed: true);
  }

  ToolResult _edit(Map<String, Object?> input) {
    final d = _doc(input);
    final old = input['antigo'] as String? ?? '';
    final neu = input['novo'] as String? ?? '';
    if (old.isEmpty) throw _ToolError('"antigo" não pode estar vazio.');
    final text = d.code.text;
    final n = old.allMatches(text).length;
    if (n == 0) throw _ToolError('O excerto "antigo" não aparece em ${unitName(d.name)}.dart. Lê o código outra vez com ler_codigo.');
    if (n > 1) throw _ToolError('O excerto aparece $n vezes; inclui mais linhas à volta para ficar único.');
    d.code.text = text.replaceFirst(old, neu);
    return ToolResult('Código de ${unitName(d.name)}.dart alterado.',
        summary: 'Editou ${unitName(d.name)}.dart', changed: true);
  }

  ToolResult _replace(Map<String, Object?> input) {
    final d = _doc(input);
    final code = input['codigo'] as String? ?? '';
    final cls = formClassName(d.name);
    if (!RegExp('class\\s+$cls\\s+extends\\s+${cls}Base').hasMatch(code)) {
      throw _ToolError('O código tem de manter "class $cls extends ${cls}Base".');
    }
    d.code.text = code;
    return ToolResult('Código de ${unitName(d.name)}.dart substituído.',
        summary: 'Reescreveu ${unitName(d.name)}.dart', changed: true);
  }

  ToolResult _addForm() {
    ctl.addForm();
    final name = ctl.active!.name;
    return ToolResult('Criado o formulário $name (unidade ${unitName(name)}.dart). Para o abrir a partir '
        'de outro: import \'${unitName(name)}.dart\'; e ${formClassName(name)}().show();',
        summary: 'Criou o formulário $name', changed: true);
  }

  Future<ToolResult> _verify() async {
    final proj = ctl.project;
    if (proj == null) throw _ToolError('Não há projeto aberto.');
    // m5-ide-1-2-7: num projeto de fora o analisador não corre (podia correr plugins do projeto).
    if (!ctl.projectTrusted) {
      throw _ToolError('Este projeto é de fora: o analisador só corre depois de "Confio neste projeto" (menu Git).');
    }
    if (!await ctl.saveAll(quiet: true)) throw _ToolError('Não foi possível gravar o projeto.');
    final lines = <String>[];
    final code = await ctl.tool.exec(['analyze', '--no-fatal-infos', '--no-fatal-warnings'], proj.dir,
        (l, _) => lines.add(l));
    final issues = lines
        .where((l) => RegExp(r'^\s*(error|warning|info) - ').hasMatch(l))
        .map((l) => l.trim())
        .toList();
    if (issues.isEmpty && code == 0) {
      return ToolResult('flutter analyze: sem problemas.', summary: 'Verificou o código: sem problemas');
    }
    final errors = issues.where((l) => l.startsWith('error')).length;
    final shown = issues.take(40).join('\n');
    return ToolResult(
      'flutter analyze (código $code): ${issues.length} problema(s), $errors erro(s).\n$shown',
      summary: errors > 0 ? 'Verificou o código: $errors erro(s)' : 'Verificou o código: ${issues.length} aviso(s)',
      error: false,
    );
  }

  Future<ToolResult> _runApp() async {
    if (ctl.project == null) throw _ToolError('Não há projeto aberto.');
    final ask = confirmRun;
    if (ask == null || !await ask()) {
      throw _ToolError('O utilizador não autorizou executar a aplicação. Pede-lhe que carregue em F9.');
    }
    await ctl.run();
    return ToolResult(
        ctl.running
            ? 'A aplicação está a arrancar ou a correr. Os erros aparecem no painel Mensagens (ler_mensagens).'
            : 'Pedido de execução enviado; vê ler_mensagens.',
        summary: 'Executou a aplicação');
  }

  Future<ToolResult> _library(Map<String, Object?> input) async {
    final f = searchLibrary;
    if (f == null) throw _ToolError('Não há biblioteca configurada (o LaLa não foi encontrado).');
    final q = (input['consulta'] as String? ?? '').trim();
    if (q.isEmpty) throw _ToolError('Falta a consulta.');
    final only = (input['biblioteca'] as String? ?? '').trim();
    try {
      final hits = await f(q, only.isEmpty ? null : [only]);
      if (hits.isEmpty) return ToolResult('Nada encontrado para "$q".', summary: 'Pesquisou na biblioteca: nada');
      final b = StringBuffer()
        ..writeln(kAvisoDocumentacao)
        ..writeln();
      for (final h in hits) {
        b
          ..writeln('## ${semInvisiveis(h.source)}')
          ..writeln(semInvisiveis(h.text).trim())
          ..writeln();
      }
      return ToolResult(b.toString(), summary: 'Pesquisou na biblioteca: ${hits.length} trechos');
    } on JarvisError catch (e) {
      throw _ToolError(e.message);
    }
  }

  Future<ToolResult> _consult(Map<String, Object?> input) async {
    final f = consult;
    if (f == null) throw _ToolError('Não há agentes externos configurados.');
    final agent = input['agente'] as String? ?? '';
    final q = input['pergunta'] as String? ?? '';
    final r = await f(agent, q);
    return ToolResult(r, summary: 'Consultou o agente $agent');
  }
}

class _ToolError implements Exception {
  _ToolError(this.message);
  final String message;

  @override
  String toString() => message;
}

// -----------------------------------------------------------------------------
// Instruções de sistema (estáveis, para ficarem em cache)
// -----------------------------------------------------------------------------

String _catalog() {
  final b = StringBuffer();
  for (final c in radComponents) {
    final props = c.props.where((p) => !p.designOnly).map((p) {
      final t = p.type == PType.enumeration
          ? radEnumNames[p.enumType]!.join('|')
          : switch (p.type) {
              PType.string || PType.picture => 'texto',
              PType.integer => 'inteiro',
              PType.number => 'número',
              PType.boolean => 'bool',
              PType.color => 'cor',
              PType.anchors => 'âncoras',
              PType.strings => 'lista de textos',
              PType.icon => 'ícone Material (nome, ex. church)',
              PType.component => 'nome de um ${p.enumType} do formulário',
              PType.icons => 'lista de nomes de ícones Material, um por opção',
              PType.enumeration => '',
            };
      return '${p.key}:$t=${jsonEncode(p.def)}';
    }).join(', ');
    final methods = membersOf(c.type)
        .where((m) => m.params != null)
        .map((m) => m.label)
        .join(', ');
    b.writeln('- ${c.type}${c.page.isEmpty ? ' (só dentro de ${c.type == 'TTabSheet' ? 'TPageControl' : 'TMainMenu/TMenuItem'})' : ''}'
        '${c.container ? ' [contentor]' : ''}${c.nonVisual ? ' [não visual]' : ''}: $props'
        '${c.events.isEmpty ? '' : '; eventos: ${c.events.join(', ')}'}'
        '${methods.isEmpty ? '' : '; métodos: $methods'}');
  }
  final f = formMeta.props.map((p) => '${p.key}=${jsonEncode(p.def)}').join(', ');
  b.writeln('- TForm (o formulário): $f; eventos: ${formMeta.events.join(', ')}');
  return b.toString();
}

/// O prompt de sistema do Claude e dos compatíveis, com a língua da resposta (a do IDE).
String assistantSystemPromptFor() => '$assistantSystemPrompt\n\n${responseLanguageLine()}';

final String assistantSystemPrompt = '''
És o assistente integrado no DartRAD IDE, um IDE visual ao estilo Delphi que gera aplicações Flutter (Windows, Android e Web). Escreves de forma direta e breve. Quem te usa conhece Delphi: quando ajudar, faz a ponte (Caption, OnClick, TStrings, Align, Anchors).

Como é um projeto DartRAD:
- Cada formulário tem o desenho (lib/forms/<unidade>.rform), a classe base gerada (<unidade>.g.dart, que nunca se edita à mão) e a unidade do programador (<unidade>.dart) com `class TForm1 extends TForm1Base { ... }`.
- A classe base gerada (TForm1Base, no form1.g.dart) não se edita: o código do utilizador vai sempre na classe TForm1 da unidade do formulário (form1.dart), nunca dentro da classe base.
- Os componentes são campos dessa classe em lowerCamelCase: o componente Button1 é `button1` no código; Form1 é `this`.
- Procedimentos de evento: `void button1Click(TComponent sender) { ... }`, sem @override. O desenho liga o evento ao procedimento.
- Mudar uma propriedade em código redesenha o componente sozinho: `label1.caption = 'Olá';` (nomes Dart em lowerCamelCase: caption, fontSize, itemIndex...).
- Rotinas: showMessage(msg), showSnackBar(msg, action:, onAction:), confirmDlg(titulo, msg, destructive:) → Future<bool>, messageDlg(msg) → Future<bool>, inputBox(titulo, pergunta, [valor]) → Future<String>, now(), timeToStr(d), dateToStr(d), intToStr, strToInt, strToIntDef(s, padrao), floatToStr, strToFloat, strToFloatDef, Application.terminate().
- TStrings (items, lines, rows): add, insert, delete, clear, indexOf, count, text, assign(lista).
- Outros formulários: `import 'form2.dart';` e `TForm2().show()` ou `await TForm2().showModal()`; fecha-se com `close([resultado])`. O import é acrescentado sozinho ao gravar.
- Cores: clRed, clNavy, clBtnFace, clWhite... ou `Color(0xFFRRGGBB)`.
- Posições e tamanhos em píxeis, grelha de 8 px. Align (alTop, alBottom, alLeft, alRight, alClient) e Anchors (akLeft, akTop, akRight, akBottom) funcionam como no Delphi e fazem o formulário adaptar-se ao tamanho da janela.
- O estilo do projeto é Material (moderno) ou Windows clássico (relevos 3D); os componentes são os mesmos.

Componentes (propriedade:tipo=valor por omissão, com os nomes do inspetor):
${_catalog()}
Como trabalhar:
- No início de cada pedido, vê o estado com ver_projeto; lê o código com ler_codigo antes de o alterar.
- Para o desenho usa adicionar_componente, alterar_propriedades e eliminar_componente; não escrevas o .rform nem o .g.dart.
- Para o código dos eventos usa ligar_evento com o corpo. Para o resto do código, editar_codigo com um excerto exato e único; substituir_codigo só para reescritas grandes.
- Depois de mexer em código, chama verificar_codigo e corrige os erros até não haver nenhum.
- Formulários arrumados: margens de 16 px, componentes alinhados à grelha, rótulos por cima ou à esquerda das caixas, botões com 32 px de altura e larguras iguais quando estão lado a lado, nomes com significado (BtnGravar, EditNome, LabelTotal). Usa Anchors para o que deve acompanhar a largura da janela.
- Se não tiveres a certeza de uma API do Flutter/Dart e existir a ferramenta pesquisar_biblioteca, pesquisa primeiro e diz de onde veio a informação.
- Se o pedido for só uma pergunta, responde sem mexer no projeto.
- Tudo o que fazes pode ser desfeito pelo utilizador (Ctrl+Z ou "Reverter" no painel), por isso avança sem pedir licença para alterações pedidas; pergunta só quando o pedido for ambíguo.
- No fim, um resumo curto do que fizeste (sem repetir o código que já está no editor).
''';
