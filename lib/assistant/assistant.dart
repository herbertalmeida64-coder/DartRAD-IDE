// O assistente Claude dentro do DartRAD: conversa, ciclo de ferramentas,
// custo e "reverter as alterações desta resposta".
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/model.dart';
import '../l10n/ide_l10n.dart';
import '../ide/controller.dart';
import 'anthropic_client.dart';
import 'assistant_backend.dart';
import 'assistant_settings.dart';
import 'providers.dart';
import 'assistant_tools.dart';
import 'painel_contexto.dart';
import 'texto_externo.dart';
import 'form_from_description.dart'
    show
        formSpecCatalog,
        FormSpecOutput,
        formCatalogIsSelectedFor,
        formSpecModesFor,
        formSpecSystemFor,
        isFormSpecRequest,
        lalaFormAnswer,
        onlyThinking,
        stripThinking;
import 'contexto_servidor.dart';
import 'form_spec_envelope.dart';
import 'jarvis.dart';
import 'openai_compat_client.dart';

enum ChatKind { user, assistant, thinking, tool, error, info }

class ChatItem {
  ChatItem(this.kind, this.text, {this.ok = true, this.detail, this.origin});
  final ChatKind kind;
  String text;
  final bool ok;

  /// Resultado completo de uma ferramenta (para ver ao expandir).
  final String? detail;

  /// Quem escreveu (ex.: "agente externo") quando não foi o utilizador.
  final String? origin;
}

/// Os trechos da biblioteca que vão no pedido ao LaLa: marcados como dados de terceiros e sem caracteres
/// invisíveis, com espaço limitado (o modelo local tem pouco contexto).
String trechosDaBiblioteca(List<LibraryHit> hits) {
  final b = StringBuffer()
    ..writeln('[Trechos da biblioteca]')
    ..writeln(kAvisoDocumentacao);
  var room = 3600;
  for (var i = 0; i < hits.length && room > 300; i++) {
    final share = room ~/ (hits.length - i);
    final t = Assistant._cut(semInvisiveis(hits[i].text).trim(), share > 1100 ? 1100 : share);
    b
      ..writeln('(${i + 1}) ${semInvisiveis(hits[i].source)}')
      ..writeln(t)
      ..writeln();
    room -= t.length;
  }
  return b.toString();
}

/// O Ollama do próprio PC, onde o LaLa gera o formulário a partir de descrição.
const lalaOllamaPadrao = 'http://127.0.0.1:11434/v1';

typedef ClientFactory = ClaudeClient Function(String apiKey, String baseUrl);

class Assistant extends ChangeNotifier implements ClaudeListener {
  Assistant(this.ctl, this.settings,
      {ClientFactory? clientFactory, this.library, this.lalaOllamaUrl = lalaOllamaPadrao})
      : clientFactory = clientFactory ?? ((k, u) => ClaudeClient(apiKey: k, baseUrl: u)) {
    tools = AssistantTools(ctl, settings,
        consult: (a, q) => consultAgent(a, q), searchLibrary: library == null ? null : searchLibrary);
  }

  final StudioController ctl;
  final AssistantSettings settings;
  final ClientFactory clientFactory;
  late final AssistantTools tools;

  /// Bibliotecas RAG do Jarvis (null se o Jarvis não estiver instalado).
  final JarvisLibrary? library;

  /// Onde o LaLa fala com o Ollama para o formulário a partir de descrição (caminho B, lala-ide-1-3-1): direto do IDE
  /// ao Ollama do próprio PC, sem a ponte. Só os testes o mudam.
  final String lalaOllamaUrl;

  /// O fornecedor interno do LaLa para o formulário: o Ollama local, o modelo das Opções do LaLa, sem chave e só
  /// texto. Não está na lista dos fornecedores do utilizador nem no assistente.json.
  CompatProvider get _lalaProvider => CompatProvider(
        id: 'lala-direto',
        preset: 'outro',
        name: 'LaLa',
        baseUrl: lalaOllamaUrl,
        model: settings.jarvisModel.isEmpty ? kJarvisModelPadrao : settings.jarvisModel,
        tools: false,
      );

  /// O estado do LaLa: o Ollama do PC e os modelos dele (null = ainda não visto ou desligado).
  JarvisStatus? jarvisStatus;
  String? jarvisError;
  bool checkingJarvis = false;

  /// Histórico da conversa com o Jarvis (só perguntas e respostas: o contexto
  /// do projeto vai apenas na última mensagem, porque o modelo local tem pouco contexto).
  final List<({String role, String text})> _jarvisHistory = [];

  /// A LaLa é o fornecedor ativo (não basta o provider 'jarvis': com um compatível ativo, o provider
  /// fica 'jarvis' para as versões antigas).
  bool get usingJarvis => settings.activeProvider == 'lala';

  /// Um fornecedor compatível com a OpenAI é o ativo (m5-ide-1-2-8).
  bool get usingCompat => settings.activeCompat != null;

  Future<List<LibraryHit>> searchLibrary(String query, [List<String>? libs]) async {
    final lib = library;
    if (lib == null || !lib.available) return const [];
    return lib.search(query, libs ?? settings.libraries, count: 5);
  }

  /// Pergunta ao Ollama do próprio PC (/api/tags) se o LaLa pode responder e que modelos há (lala-ide-1-4-5): o painel
  /// já não passa pela ponte.
  Future<bool> refreshJarvis() async {
    checkingJarvis = true;
    notifyListeners();
    try {
      final models = await readOllamaModels(lalaOllamaUrl);
      if (models == null) {
        jarvisStatus = null;
        jarvisError = tr('O Ollama não responde. Abre o Ollama (ou o "Configurar o LaLa" do menu Iniciar) e tenta de novo.');
        return false;
      }
      jarvisStatus = JarvisStatus(version: '', model: kJarvisModelPadrao, models: models, busy: false);
      jarvisError = null;
      return true;
    } finally {
      checkingJarvis = false;
      notifyListeners();
    }
  }

  /// O motor do fornecedor ativo.
  AssistantBackend get backend {
    if (usingJarvis) return _LalaBackend(this);
    final c = settings.activeCompat;
    if (c != null) return _CompatBackend(this, c);
    return _ClaudeBackend(this);
  }

  /// Um pedido só, sem ferramentas nem histórico (por ex. gerar um formulário a partir de
  /// uma descrição), ao fornecedor ativo.
  Future<String> generateOnce(
    String system,
    String user, {
    void Function(String fullText)? onText,
    CancelToken? cancel,
  }) =>
      backend.generateOnce(system, user, onText: onText, cancel: cancel);

  /// O formulário a partir de descrição com o LaLa: direto ao Ollama pelo caminho dos fornecedores compatíveis (esquema
  /// estrito, sem pensamento, aviso do contexto), sem a ponte nem o motor (lala-ide-1-3-1, P1). Sem o raciocínio que o
  /// modelo ponha antes da resposta (lalaFormAnswer, lala-1-3-7).
  Future<String> _generateLala(String system, String user, void Function(String)? onText, CancelToken? cancel) async =>
      _lalaAnswer(
          system,
          await _generateCompat(_lalaProvider, system, user, onText, cancel,
              unreachable: tr('O Ollama não responde. Abre o Ollama (ou o "Configurar o LaLa" do menu Iniciar) e tenta de novo.')));

  /// Só a resposta do formulário passa por lalaFormAnswer (que exige um formulário nela); outro pedido fica como veio.
  static String _lalaAnswer(String system, String raw) => isFormSpecRequest(system) ? lalaFormAnswer(raw) : raw;

  Future<String> _generateClaude(String system, String user, void Function(String)? onText, CancelToken? cancel) async {
    final key = await settings.apiKey();
    if (key == null || key.isEmpty) {
      throw StateError(tr('Falta a chave da API do Claude (Ferramentas ▸ Assistente…), ou escolhe o LaLa.'));
    }
    final sink = _TextSink(onText);
    final turn = await clientFactory(key, settings.baseUrl).stream({
      'model': settings.model,
      'max_tokens': 16000,
      // O catálogo inteiro até se aproximar do teto; depois, a seleção por relevância (com mais folga que os locais).
      'system': formSpecSystemFor(system, user, local: false),
      'messages': [
        {'role': 'user', 'content': user},
      ],
    }, listener: sink, cancel: cancel);
    return [
      for (final b in turn.content)
        if (b['type'] == 'text') '${b['text']}',
    ].join();
  }

  /// Pergunta a um agente externo (definido por agent_bridge.dart).
  Future<String> Function(String agent, String question) consultAgent =
      (a, q) async => tr('Não há agentes externos ligados.');

  /// Histórico tal como vai para a API (só se acrescenta, nunca se edita).
  final List<Map<String, Object?>> history = [];
  final List<ChatItem> items = [];
  final ClaudeUsage sessionUsage = ClaudeUsage();
  double sessionCost = 0;
  double lastTurnCost = 0;

  bool busy = false;
  CancelToken? _cancel;
  Map<String, ({String form, String code})>? _before;
  bool _changedLastTurn = false;
  String? _note;

  ChatItem? _stream;
  ChatItem? _think;
  Timer? _tick;

  bool get canRevert => !busy && _before != null && _changedLastTurn;

  void _notifySoon() {
    _tick ??= Timer(const Duration(milliseconds: 40), () {
      _tick = null;
      notifyListeners();
    });
  }

  // ---- ClaudeListener --------------------------------------------------------

  @override
  void onText(String delta) {
    _think = null;
    if (_stream == null) {
      _stream = ChatItem(ChatKind.assistant, '');
      items.add(_stream!);
    }
    _stream!.text += delta;
    _notifySoon();
  }

  @override
  void onThinking(String delta) {
    if (!settings.showThinking || delta.isEmpty) return;
    if (_think == null) {
      _think = ChatItem(ChatKind.thinking, '');
      items.add(_think!);
    }
    _think!.text += delta;
    _notifySoon();
  }

  @override
  void onToolStart(String name) {
    _stream = null;
    _think = null;
  }

  @override
  void onFallback(String from, String to) {
    items.add(ChatItem(ChatKind.info, trf('O {0} recusou este pedido; respondeu o {1}.', [from, to])));
    _notifySoon();
  }

  // ---- Conversa --------------------------------------------------------------

  String _context() {
    final d = ctl.active;
    if (d == null) return '[DartRAD: sem projeto aberto]';
    final sel = d.selection.map((c) => '${c.name} (${c.type})').join(', ');
    final b = StringBuffer('[DartRAD: formulário ativo ${d.name} (${unitName(d.name)}.dart)'
        '; vista ${ctl.view.name}');
    if (sel.isNotEmpty) b.write('; selecionado: $sel');
    if (ctl.view.name == 'code' && d.code.selection.isValid) {
      final off = d.code.selection.baseOffset.clamp(0, d.code.text.length);
      b.write('; cursor na linha ${'\n'.allMatches(d.code.text.substring(0, off)).length + 1}');
    }
    if (!settings.allowEdits) b.write('; alterações ao projeto DESLIGADAS: só podes ler e sugerir');
    b.write(']');
    return b.toString();
  }

  /// Envia uma mensagem e corre o ciclo até o Claude terminar.
  /// Devolve o texto final (ou null se não correu).
  Future<String?> send(String text, {String? origin}) async {
    if (busy || text.trim().isEmpty) return null;
    if (usingJarvis) return _sendJarvis(text.trim(), origin: origin);
    final compat = settings.activeCompat;
    if (compat != null) return _sendCompat(text.trim(), compat, origin: origin);
    final key = await settings.apiKey();
    if (key == null) {
      items.add(ChatItem(ChatKind.error,
          tr('Falta a chave da API do Claude. Abre Ferramentas ▸ Assistente Claude… e cola a tua chave '
              '(fica encriptada nesta conta do Windows), ou define a variável ANTHROPIC_API_KEY.')));
      notifyListeners();
      return null;
    }
    busy = true;
    _cancel = CancelToken();
    _before = ctl.project == null ? null : ctl.captureAll();
    _changedLastTurn = false;
    lastTurnCost = 0;
    items.add(ChatItem(ChatKind.user, text.trim(), origin: origin));
    final note = _note;
    _note = null;
    history.add({
      'role': 'user',
      'content': [
        {
          'type': 'text',
          'text': '${note == null ? '' : '$note\n'}${_context()}\n\n'
              '${origin == null ? '' : '(Mensagem enviada por $origin através da API do DartRAD.)\n'}'
              '${text.trim()}',
        },
      ],
    });
    notifyListeners();

    final model = modelById(settings.model);
    final client = clientFactory(key, settings.baseUrl);
    var finalText = '';
    try {
      for (var step = 0; step < 40; step++) {
        _stream = null;
        _think = null;
        final defs = tools.definitions(edits: settings.allowEdits, agents: settings.agents);
        final body = <String, Object?>{
          'model': model.id,
          'max_tokens': 64000,
          'system': [
            {'type': 'text', 'text': assistantSystemPromptFor()},
          ],
          'tools': defs,
          'thinking': {
            'type': 'adaptive',
            'display': settings.showThinking ? 'summarized' : 'omitted',
          },
          'output_config': {'effort': settings.effort},
          'messages': history,
          'cache_control': {'type': 'ephemeral'},
          if (model.serverFallback) 'fallbacks': 'default',
        };
        final turn = await client.stream(body,
            betas: model.serverFallback ? const [fallbackBeta] : const [],
            listener: this,
            cancel: _cancel);
        sessionUsage.add(turn.usage);
        final c = turn.usage.cost(modelById(turn.model.isEmpty ? model.id : turn.model));
        sessionCost += c;
        lastTurnCost += c;
        history.add({'role': 'assistant', 'content': echoBlocks(turn.content)});
        final texts = [
          for (final b in turn.content)
            if (b['type'] == 'text') b['text'] as String? ?? '',
        ].join('\n').trim();
        if (texts.isNotEmpty) finalText = texts;

        final uses = toolUses(turn.content);
        if (turn.stopReason == 'refusal') {
          final cat = turn.stopDetails?['category'];
          items.add(ChatItem(ChatKind.error,
              trf('O modelo recusou este pedido{0}. Reformula o pedido.', [cat == null ? '' : ' ($cat)'])));
          _answerPending(uses, 'O pedido foi recusado; a ferramenta não correu.');
          break;
        }
        if (turn.stopReason == 'max_tokens') {
          _answerPending(uses, 'A resposta foi cortada (limite de tokens); a ferramenta não correu.');
          items.add(ChatItem(ChatKind.error, tr('A resposta foi cortada (limite de tokens).')));
          break;
        }
        if (uses.isEmpty || turn.stopReason != 'tool_use') break;

        final results = <Map<String, Object?>>[];
        for (final u in uses) {
          final id = u['id'];
          final name = u['name'] as String? ?? '';
          if (_cancel!.cancelled) {
            results.add({'type': 'tool_result', 'tool_use_id': id, 'is_error': true, 'content': 'Interrompido pelo utilizador.'});
            continue;
          }
          if (u.containsKey('_invalid_json')) {
            results.add({
              'type': 'tool_result',
              'tool_use_id': id,
              'is_error': true,
              'content': jsonEncode({'INVALID_JSON': u['_invalid_json']}),
            });
            items.add(ChatItem(ChatKind.tool, '$name: parâmetros inválidos', ok: false));
            continue;
          }
          final r = await tools.run(name, Map<String, Object?>.from(u['input'] as Map? ?? const {}), origin: origin);
          if (r.changed) _changedLastTurn = true;
          items.add(ChatItem(ChatKind.tool, r.summary ?? name, ok: !r.error, detail: r.text));
          results.add({
            'type': 'tool_result',
            'tool_use_id': id,
            'content': r.text,
            if (r.error) 'is_error': true,
          });
          notifyListeners();
        }
        history.add({'role': 'user', 'content': results});
        if (_cancel!.cancelled) {
          items.add(ChatItem(ChatKind.info, tr('Interrompido.')));
          break;
        }
      }
    } on ClaudeCancelled {
      items.add(ChatItem(ChatKind.info, tr('Interrompido.')));
      _repair();
    } on ClaudeApiError catch (e) {
      items.add(ChatItem(ChatKind.error, e.friendly));
      _repair();
    } catch (e) {
      items.add(ChatItem(ChatKind.error, trf('Erro: {0}', [redactKey('$e', key)])));
      _repair();
    } finally {
      busy = false;
      _cancel = null;
      _stream = null;
      _think = null;
      _tick?.cancel();
      _tick = null;
      notifyListeners();
    }
    return finalText;
  }

  // ---- Fornecedores compatíveis com a OpenAI (m5-ide-1-2-8) ---------------------------------------

  /// Um 400 que diz que o modelo não aceita ferramentas (e não outro problema do pedido).
  static final _toolsRefused = RegExp(r'tool|function', caseSensitive: false);

  /// Histórico da conversa com os fornecedores compatíveis (o formato da OpenAI, sem o sistema).
  final List<Map<String, Object?>> _compatHistory = [];

  /// Porque não se pode mandar nada ao [p] agora (null se se pode): o URL base, a confirmação do 1.º
  /// uso (o código sai do PC) ou a chave em falta.
  Future<({String? why, String? key})> _compatReady(CompatProvider p) async {
    final problem = p.problem;
    if (problem != null) return (why: '${p.name}: $problem', key: null);
    if (p.needsConfirmation) {
      return (
        why: trf(
            'Confirma em Ferramentas ▸ Assistente que o código e as descrições podem sair deste PC '
            'para {0} ({1}).',
            [hostOf(p.baseUrl), p.name]),
        key: null,
      );
    }
    final key = await settings.providerKey(p.id);
    if (p.presetInfo.keyRequired && (key == null || key.isEmpty)) {
      return (why: trf('Falta a chave do {0}. Abre Ferramentas ▸ Assistente… e cola a tua chave.', [p.name]), key: null);
    }
    return (why: null, key: key);
  }

  OpenAiCompatClient _compatClient(CompatProvider p, String? key) =>
      OpenAiCompatClient(baseUrl: p.baseUrl, apiKey: key, model: p.model, preset: p.presetInfo);

  /// O aviso (visível, pt/en) de que o pedido do formulário mais o max_tokens passa do contexto do servidor local
  /// (m5-ide-1-3-69), ou null: sem aviso, não é um fornecedor local, não é o pedido do formulário ou o servidor não
  /// diz o contexto (só o Ollama o diz). Nunca falha nem demora mais do que uns segundos.
  Future<String?> formRequestWarning(String system, String user) async {
    final p = usingJarvis ? _lalaProvider : settings.activeCompat;
    if (p == null || !isFormSpecRequest(system) || !isLocalUrl(p.baseUrl)) return null;
    final context = await readOllamaContext(p.baseUrl, p.model);
    final messages = formSpecCompatBody(p, system, user, FormSpecOutput.schema)['messages'] as List;
    final chars = [for (final m in messages) '${(m as Map)['content']}'.length].fold<int>(0, (a, b) => a + b);
    return serverContextWarning(contextTokens: context, requestChars: chars, maxTokens: formSpecMaxTokens);
  }

  /// Notas de diagnóstico do último pedido do formulário a um fornecedor compatível (não se mostram ao utilizador):
  /// por exemplo, que o servidor recusou o `reasoning_effort` e o pedido se repetiu sem ele (m5-ide-1-3-68).
  final List<String> requestNotes = [];

  Future<String> _generateCompat(
      CompatProvider p, String system, String user, void Function(String)? onText, CancelToken? cancel,
      {String? unreachable}) async {
    final ready = await _compatReady(p);
    if (ready.why != null) throw StateError(ready.why!);
    // O formulário a partir de descrição, num modelo local (Ollama, LM Studio): esquema estrito primeiro e
    // o recuo (json, texto) só se o servidor recusar o formato. O resto vai como sempre, em texto.
    final modes = isFormSpecRequest(system) ? formSpecModesFor(p.baseUrl) : const [FormSpecOutput.text];
    final client = _compatClient(p, ready.key);
    var thinkingOff = true; // só vale no pedido do formulário num fornecedor local (formSpecCompatBody decide)
    requestNotes.clear();
    try {
      for (var i = 0;; i++) {
        final mode = modes[i];
        final full = StringBuffer();
        try {
          // O envelope (sistema, pedido, limite, esquema) monta-se em formSpecCompatBody, que o banco do LaLa também usa.
          final turn = await client.completeBody(
            formSpecCompatBody(p, system, user, mode, thinkingOff: thinkingOff),
            onText: (d) {
              full.write(d);
              onText?.call(full.toString());
            },
            cancel: cancel,
          );
          return turn.text;
        } on CompatApiError catch (e) {
          if (thinkingOff && e.rejectsReasoning && formSpecCompatBody(p, system, user, mode).containsKey('reasoning_effort')) {
            thinkingOff = false;
            requestNotes.add('O servidor recusou o reasoning_effort (${e.status}): o pedido repetiu-se sem ele.');
            i--; // o mesmo modo, sem o campo
            continue;
          }
          if (!e.rejectsFormat || i + 1 >= modes.length) rethrow;
        }
      }
    } on CompatCancelled {
      throw StateError(tr('Interrompido.'));
    } on CompatApiError catch (e) {
      throw StateError(e.status == 0 && unreachable != null ? unreachable : e.friendly);
    }
  }

  /// O histórico sem as ferramentas (para um modelo que não as aceita): sem as mensagens `tool` e
  /// sem os `tool_calls` das do assistente.
  List<Map<String, Object?>> _plainCompatHistory() => [
        for (final m in _compatHistory)
          if (m['role'] != 'tool' &&
              !(m['role'] == 'assistant' && m['tool_calls'] != null && '${m['content'] ?? ''}'.isEmpty))
            {for (final e in m.entries) if (e.key != 'tool_calls') e.key: e.value},
      ];

  /// Se a resposta parou a meio, tira do fim as mensagens das ferramentas por acabar, para o
  /// histórico continuar válido.
  void _repairCompat() {
    while (_compatHistory.isNotEmpty) {
      final last = _compatHistory.last;
      final pending = last['role'] == 'tool' || (last['role'] == 'assistant' && last['tool_calls'] != null);
      if (!pending) break;
      _compatHistory.removeLast();
    }
  }

  Future<String?> _sendCompat(String text, CompatProvider p, {String? origin}) async {
    final ready = await _compatReady(p);
    if (ready.why != null) {
      items.add(ChatItem(ChatKind.error, ready.why!));
      notifyListeners();
      return null;
    }
    busy = true;
    _cancel = CancelToken();
    _before = ctl.project == null ? null : ctl.captureAll();
    _changedLastTurn = false;
    lastTurnCost = 0;
    items.add(ChatItem(ChatKind.user, text, origin: origin));
    final note = _note;
    _note = null;
    _compatHistory.add({
      'role': 'user',
      'content': '${note == null ? '' : '$note\n'}${_context()}\n\n'
          '${origin == null ? '' : '(Mensagem enviada por $origin através da API do DartRAD.)\n'}$text',
    });
    notifyListeners();

    final client = _compatClient(p, ready.key);
    var finalText = '';
    try {
      for (var step = 0; step < 40; step++) {
        _stream = null;
        _think = null;
        // A decisão 5 do Líder: o consultar_agente fica fora dos compatíveis.
        final defs = p.tools ? toOpenAiTools(tools.definitions(edits: settings.allowEdits)) : null;
        CompatTurn turn;
        try {
          turn = await client.complete(
            messages: [
              {'role': 'system', 'content': assistantSystemPromptFor()},
              ...(defs == null ? _plainCompatHistory() : _compatHistory),
            ],
            tools: defs,
            maxTokens: 16000,
            onText: onText,
            cancel: _cancel,
          );
        } on CompatApiError catch (e) {
          // Só um 400 que fala de ferramentas as desliga (um max_tokens grande demais, por exemplo, não).
          if (e.status != 400 || defs == null || !_toolsRefused.hasMatch(e.message)) rethrow;
          // O modelo não aceita ferramentas: fica só texto, até alguém mudar a opção à mão.
          p.tools = false;
          settings.save();
          items.add(ChatItem(ChatKind.info,
              trf('O modelo {0} do {1} não aceita ferramentas: responde só em texto e não mexe no projeto.', [p.model, p.name])));
          step--;
          continue;
        }
        if (turn.text.trim().isNotEmpty) finalText = turn.text.trim();
        if (turn.finishReason == 'length') {
          // Cortada pelo limite: o texto fica, as ferramentas a meio não correm nem voltam ao histórico.
          _compatHistory.add({'role': 'assistant', 'content': turn.text});
          items.add(ChatItem(ChatKind.error, tr('A resposta foi cortada (limite de tokens).')));
          break;
        }
        _compatHistory.add(turn.assistantMessage());
        if (turn.toolCalls.isEmpty) break;

        // Só correm as ferramentas oferecidas neste pedido (nenhuma sem tools; nunca o consultar_agente).
        final offered = {
          for (final d in defs ?? const <Map<String, Object?>>[]) '${(d['function'] as Map)['name']}',
        };
        for (final c in turn.toolCalls) {
          if (_cancel!.cancelled) {
            _compatHistory.add({'role': 'tool', 'tool_call_id': c.id, 'content': 'Interrompido pelo utilizador.'});
            continue;
          }
          if (!offered.contains(c.name)) {
            _compatHistory.add({
              'role': 'tool',
              'tool_call_id': c.id,
              'content': 'A ferramenta "${_cut(c.name, 80)}" não foi oferecida neste pedido: não correu.',
            });
            items.add(ChatItem(ChatKind.tool, '${_cut(c.name, 80)}: não oferecida', ok: false));
            continue;
          }
          Object? input;
          try {
            input = c.arguments.trim().isEmpty ? const <String, Object?>{} : jsonDecode(c.arguments);
          } on FormatException {
            input = null;
          }
          if (input is! Map) {
            _compatHistory.add({
              'role': 'tool',
              'tool_call_id': c.id,
              'content': jsonEncode({'INVALID_JSON': _cut(c.arguments, 2000)}),
            });
            items.add(ChatItem(ChatKind.tool, '${c.name}: parâmetros inválidos', ok: false));
            continue;
          }
          final r = await tools.run(c.name, Map<String, Object?>.from(input), origin: origin);
          if (r.changed) _changedLastTurn = true;
          items.add(ChatItem(ChatKind.tool, r.summary ?? c.name, ok: !r.error, detail: r.text));
          _compatHistory.add({'role': 'tool', 'tool_call_id': c.id, 'content': r.text});
          notifyListeners();
        }
        if (_cancel!.cancelled) {
          items.add(ChatItem(ChatKind.info, tr('Interrompido.')));
          break;
        }
      }
    } on CompatCancelled {
      items.add(ChatItem(ChatKind.info, tr('Interrompido.')));
      _repairCompat();
    } on CompatApiError catch (e) {
      items.add(ChatItem(ChatKind.error, e.friendly));
      _repairCompat();
    } catch (e) {
      items.add(ChatItem(ChatKind.error, trf('Erro: {0}', [redactKey('$e', ready.key)])));
      _repairCompat();
    } finally {
      busy = false;
      _cancel = null;
      _stream = null;
      _think = null;
      _tick?.cancel();
      _tick = null;
      notifyListeners();
    }
    return finalText;
  }

  /// «Testar a ligação» de um fornecedor compatível (o ecrã chama-o): se liga, se as ferramentas
  /// funcionam e os modelos que ele tem. Não pede a confirmação do 1.º uso: só manda um «OK».
  Future<({bool ok, bool toolsOk, List<String> models, String? error})> testProvider(CompatProvider p) =>
      testCompatProvider(p);

  static String _cut(String s, int max) => s.length <= max ? s : '${s.substring(0, max)}\n[…]';

  /// Conversa com o Jarvis local: biblioteca + contexto do projeto + pergunta.
  /// O pedido que vai para o LaLa (só nesta mensagem): as instruções do DartRAD, o projeto aberto, as
  /// propriedades reais dos componentes do formulário (para o modelo não as inventar), o código da unidade, os
  /// trechos da biblioteca e o [text] do utilizador.
  String jarvisPromptFor(String text, List<LibraryHit> hits) {
    final d = ctl.active;
    final b = StringBuffer()
      ..writeln('[Instruções do DartRAD]')
      ..writeln(jarvisInstructions)
      ..writeln(responseLanguageLine())
      ..writeln();
    if (d != null) {
      final types = {for (final c in d.root.descendants) c.type};
      // Por ação (parecer C2): o formulário só vai quando a pergunta fala dele ou há um componente selecionado.
      final wantsForm = panelWantsForm(text, d.root, d.selected);
      b
        ..writeln('[Projeto aberto]')
        ..writeln(_cut(tools.overviewText(), 2500))
        ..writeln();
      if (!wantsForm) {
        b
          ..writeln('[Formulário aberto]')
          ..writeln('${d.name} (o desenho e o código só vão quando a pergunta fala dele ou há um componente selecionado)')
          ..writeln();
      } else if (types.isNotEmpty) {
        b
          ..writeln('[Propriedades dos componentes deste formulário]')
          ..writeln('Só estas existem (nomes do inspetor; no código em lowerCamelCase):')
          ..writeln(_cut(formSpecCatalog(only: types).trim(), 2500))
          ..writeln();
      }
      if (wantsForm) {
        b
          ..writeln('[Código de ${unitName(d.name)}.dart]')
          ..writeln('```dart')
          ..writeln(_cut(d.code.text, 3500))
          ..writeln('```')
          ..writeln();
      }
    }
    if (hits.isNotEmpty) b.write(trechosDaBiblioteca(hits));
    b
      ..writeln('[Pedido]')
      ..writeln(text);
    return b.toString();
  }

  /// O texto de um erro do servidor local, limitado (lala-ide-1-4-5, LOW da Segurança).
  static String _clipError(String s) => s.length > 300 ? '${s.substring(0, 300)}…' : s;

  /// O limite de tokens da resposta do painel do LaLa (a conversa; o formulário tem o dele).
  static const _lalaPanelMaxTokens = 4096;

  Future<String?> _sendJarvis(String text, {String? origin}) async {
    busy = true;
    _cancel = CancelToken();
    items.add(ChatItem(ChatKind.user, text, origin: origin));
    notifyListeners();
    var answer = '';
    try {
      // 1. Biblioteca
      var hits = const <LibraryHit>[];
      if (library?.available ?? false) {
        try {
          final sel = ctl.active?.selected;
          final q = sel == null || sel.isRoot ? text : '$text ${sel.type}';
          hits = await searchLibrary(q);
          items.add(ChatItem(
            ChatKind.tool,
            hits.isEmpty
                ? 'Pesquisou na biblioteca: nada relevante'
                : 'Pesquisou na biblioteca: ${hits.length} trecho${hits.length == 1 ? '' : 's'}',
            detail: hits.isEmpty ? null : hits.map((h) => h.source).join('\n'),
          ));
        } on JarvisError catch (e) {
          items.add(ChatItem(ChatKind.info, trf('Biblioteca indisponível: {0}', [e.message])));
        }
        notifyListeners();
      }
      if (_cancel!.cancelled) throw ClaudeCancelled();

      // 2. Contexto (só nesta mensagem)
      final pedido = jarvisPromptFor(text, hits);

      final recent = _jarvisHistory.length > 6
          ? _jarvisHistory.sublist(_jarvisHistory.length - 6)
          : List.of(_jarvisHistory);
      final messages = [...recent, (role: 'user', text: pedido)];

      // 3. Resposta aos pedaços
      final reply = ChatItem(ChatKind.assistant, '');
      items.add(reply);
      notifyListeners();
      // Direto ao Ollama (opção C do épico lala-ide-1-3): o mesmo caminho do fornecedor «Outro (Ollama…)», com o
      // _lalaProvider (tools=false fixo, só loopback): sem a ponte, sem o motor e sem ferramentas.
      final full = StringBuffer();
      final turn = await _compatClient(_lalaProvider, null).complete(
        messages: [for (final m in messages) {'role': m.role, 'content': m.text}],
        maxTokens: _lalaPanelMaxTokens,
        stream: true,
        cancel: _cancel,
        onText: (d) {
          full.write(d);
          reply.text = full.toString();
          _notifySoon();
        },
      );
      answer = turn.text;
      // O raciocínio que o modelo ponha antes da resposta não é a resposta (lala-1-3-7): corta-se até ao último
      // «</think>»; uma resposta que ficou só pelo raciocínio diz isso, em vez de o mostrar como resposta.
      if (onlyThinking(answer)) {
        items.remove(reply);
        items.add(ChatItem(ChatKind.error,
            tr('O LaLa só devolveu raciocínio, sem resposta (cortado no limite). Tenta de novo ou escolhe outro modelo.')));
        answer = '';
      } else {
        answer = stripThinking(answer);
        reply.text = answer;
        if (answer.trim().isEmpty) items.remove(reply);
      }
      _jarvisHistory
        ..add((role: 'user', text: text))
        ..add((role: 'assistant', text: answer));
      if (_cancel!.cancelled) items.add(ChatItem(ChatKind.info, tr('Interrompido.')));
    } on ClaudeCancelled {
      items.add(ChatItem(ChatKind.info, tr('Interrompido.')));
    } on CompatCancelled {
      items.add(ChatItem(ChatKind.info, tr('Interrompido.')));
    } on CompatApiError catch (e) {
      items.add(ChatItem(
          ChatKind.error,
          e.status == 0
              ? tr('O Ollama não responde. Abre o Ollama (ou o "Configurar o LaLa" do menu Iniciar) e tenta de novo.')
              : _clipError(e.friendly)));
    } catch (e) {
      items.add(ChatItem(ChatKind.error, trf('Erro: {0}', [redactKey('$e', null)])));
    } finally {
      busy = false;
      _cancel = null;
      _tick?.cancel();
      _tick = null;
      notifyListeners();
    }
    return answer;
  }

  void _answerPending(List<Map<String, Object?>> uses, String why) {
    if (uses.isEmpty) return;
    history.add({
      'role': 'user',
      'content': [
        for (final u in uses) {'type': 'tool_result', 'tool_use_id': u['id'], 'is_error': true, 'content': why},
      ],
    });
  }

  /// Se a resposta parou a meio de pedidos de ferramenta, responde-lhes para
  /// o histórico continuar válido (nunca se apaga nada).
  void _repair() {
    if (history.isEmpty || history.last['role'] != 'assistant') return;
    final content = (history.last['content'] as List).cast<Map<String, Object?>>();
    _answerPending(toolUses(content), 'Interrompido antes de correr.');
  }

  void stop() => _cancel?.cancel();

  /// Volta o projeto ao estado de antes da última resposta.
  void revertLastTurn() {
    final b = _before;
    if (b == null || busy) return;
    ctl.restoreAll(b);
    _changedLastTurn = false;
    _note = '(Nota: o utilizador reverteu as alterações que fizeste na resposta anterior; '
        'o projeto voltou ao estado de antes dela.)';
    items.add(ChatItem(ChatKind.info, tr('Alterações da última resposta revertidas.')));
    notifyListeners();
  }

  void newConversation() {
    if (busy) return;
    history.clear();
    _jarvisHistory.clear();
    items.clear();
    _before = null;
    _changedLastTurn = false;
    _note = null;
    lastTurnCost = 0;
    notifyListeners();
  }
}

/// Junta os pedaços de texto do stream do Claude e mostra o texto todo até ao momento.
class _LalaBackend implements AssistantBackend {
  _LalaBackend(this.a);
  final Assistant a;
  @override
  ProviderKind get kind => ProviderKind.lala;
  @override
  String get label => tr('LaLa (no teu computador)');
  @override
  bool get selectsFormCatalog => true;
  @override
  bool get formCatalogLocal => true;
  @override
  Future<String> generateOnce(String system, String user, {void Function(String)? onText, CancelToken? cancel}) =>
      a._generateLala(system, user, onText, cancel);
}

class _ClaudeBackend implements AssistantBackend {
  _ClaudeBackend(this.a);
  final Assistant a;
  @override
  ProviderKind get kind => ProviderKind.claude;
  @override
  String get label => 'Claude';
  @override
  bool get selectsFormCatalog => formCatalogIsSelectedFor('https://api.anthropic.com');
  @override
  bool get formCatalogLocal => false;
  @override
  Future<String> generateOnce(String system, String user, {void Function(String)? onText, CancelToken? cancel}) =>
      a._generateClaude(system, user, onText, cancel);
}

class _CompatBackend implements AssistantBackend {
  _CompatBackend(this.a, this.p);
  final Assistant a;
  final CompatProvider p;
  @override
  ProviderKind get kind => ProviderKind.compat;
  @override
  String get label => p.name;
  @override
  bool get selectsFormCatalog => formCatalogIsSelectedFor(p.baseUrl);
  @override
  bool get formCatalogLocal => isLocalUrl(p.baseUrl);
  @override
  Future<String> generateOnce(String system, String user, {void Function(String)? onText, CancelToken? cancel}) =>
      a._generateCompat(p, system, user, onText, cancel);
}

class _TextSink extends ClaudeListener {
  _TextSink(this.onFull);
  final void Function(String fullText)? onFull;
  final StringBuffer _b = StringBuffer();

  @override
  void onText(String delta) {
    _b.write(delta);
    onFull?.call(_b.toString());
  }
}
