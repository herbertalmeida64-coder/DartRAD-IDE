// Opções do assistente: chave da API, modelo, agentes externos e API local.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart' as ul;

import '../assistant/agent_bridge.dart';
import '../assistant/anthropic_client.dart';
import '../assistant/assistant_settings.dart';
import '../assistant/biblioteca_info.dart';
import '../assistant/jarvis.dart';
import '../assistant/providers.dart' show providerKeyProblem;
import '../ide/controller.dart' show MsgKind;
import '../assistant/secret_store.dart';
import '../l10n/ide_l10n.dart';
import 'assistant_providers_tab.dart';
import 'theme.dart';

/// Abre uma página no navegador (as Opções do LaLa); os testes trocam-no.
Future<void> Function(Uri) openLalaPage = (u) async {
  await ul.launchUrl(u, mode: ul.LaunchMode.externalApplication);
};

/// A página do LaLa completo, na língua do IDE (lala-ide-1-4-6).
Uri lalaCompletoUri() => Uri.parse(ideLanguage.value == 'en' ? 'https://lala.vbcsoftsuite.com/' : 'https://lala.vbcsoftsuite.com/pt/');

/// «O LaLa completo, com voz, instala-se à parte»: uma ligação que só abre a página ao clicar.
class LalaCompletoLink extends StatelessWidget {
  const LalaCompletoLink({super.key});

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return ValueListenableBuilder<String>(
      valueListenable: ideLanguage,
      builder: (_, _, _) => InkWell(
        onTap: () => openLalaPage(lalaCompletoUri()),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            tr('O LaLa completo, com voz, instala-se à parte. Ver a página do LaLa'),
            style: TextStyle(fontSize: IdeDims.font, color: c.accent, decoration: TextDecoration.underline),
          ),
        ),
      ),
    );
  }
}

Future<void> showAssistantOptions(BuildContext context, AssistantServices services) =>
    showIdeDialog<void>(context, (_) => _AssistantOptions(services: services));

Map<String, String> _efforts() => {
      'low': tr('low — rápido e barato, para perguntas simples'),
      'medium': tr('medium — equilíbrio'),
      'high': tr('high — recomendado para desenhar e programar'),
      'xhigh': tr('xhigh — mais cuidadoso, gasta mais'),
      'max': tr('max — o máximo (lento e caro)'),
    };

class _AssistantOptions extends StatefulWidget {
  const _AssistantOptions({required this.services});
  final AssistantServices services;

  @override
  State<_AssistantOptions> createState() => _AssistantOptionsState();
}

class _AssistantOptionsState extends State<_AssistantOptions> {
  AssistantSettings get s => widget.services.settings;
  final _key = TextEditingController();
  late final _baseUrl = TextEditingController(text: s.baseUrl);
  late final _port = TextEditingController(text: '${s.serverPort}');
  late final _jarvisRoot = TextEditingController(text: s.jarvisRoot);
  List<({String name, bool indexed})>? _libs;
  bool _reindexing = false;
  String? _status;
  bool _statusOk = true;
  bool _busy = false;
  String? _token;
  bool _showToken = false;

  @override
  void initState() {
    super.initState();
    s.serverToken().then((t) {
      if (mounted) setState(() => _token = t);
    });
    _loadLibs();
  }

  @override
  void dispose() {
    _jarvisRoot.dispose();
    _key.dispose();
    _baseUrl.dispose();
    _port.dispose();
    super.dispose();
  }

  void _say(String msg, {bool ok = true}) => setState(() {
        _status = msg;
        _statusOk = ok;
      });

  Future<void> _saveKey() async {
    final k = _key.text.trim();
    if (k.isEmpty) return;
    final bad = providerKeyProblem(k);
    if (bad != null) return _say(tr(bad), ok: false);
    setState(() => _busy = true);
    await s.setApiKey(k);
    _key.clear();
    setState(() => _busy = false);
    _say(tr('Chave guardada (encriptada nesta conta do Windows).'));
  }

  Future<void> _test() async {
    final k = await s.apiKey();
    if (k == null) return _say(tr('Falta a chave.'), ok: false);
    setState(() => _busy = true);
    try {
      final r = await ClaudeClient(apiKey: k, baseUrl: s.baseUrl).create({
        'model': s.model,
        'max_tokens': 256,
        'output_config': {'effort': 'low'},
        'messages': [
          {'role': 'user', 'content': 'Responde só com: ligado'}, // sem-tr
        ],
      });
      _say(trf('Ligação OK: respondeu {0} (custo de uma fração de cêntimo).', [r['model']]));
    } on ClaudeApiError catch (e) {
      _say(e.friendly, ok: false);
    } catch (e) {
      _say('$e', ok: false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return DefaultTabController(
      length: 5,
      child: AlertDialog(
        title: Text(tr('Assistente')),
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        content: SizedBox(
          width: 640,
          height: 470,
          child: Column(children: [
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: tr('Fornecedor')),
                const Tab(text: 'LaLa'), // sem-tr
                const Tab(text: 'Claude'), // sem-tr
                Tab(text: tr('Agentes externos')),
                Tab(text: tr('API local')),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(child: TabBarView(children: [ProvidersTab(settings: s), _jarvisTab(c), _claudeTab(c), _agentsTab(c), _serverTab(c)])),
            if (_status != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(_status!,
                    style: TextStyle(fontSize: IdeDims.font, color: _statusOk ? c.success : c.error)),
              ),
          ]),
        ),
        actions: [
          FilledButton(
            onPressed: () {
              s.baseUrl = _baseUrl.text.trim().isEmpty ? 'https://api.anthropic.com' : _baseUrl.text.trim();
              s.save();
              Navigator.pop(context);
            },
            child: Text(tr('Fechar')),
          ),
        ],
      ),
    );
  }

  Widget _label(String t, IdeColors c) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(t, style: TextStyle(fontSize: IdeDims.font, fontWeight: FontWeight.w600, color: c.text)),
      );

  Widget _help(String t, IdeColors c) =>
      Text(t, style: TextStyle(fontSize: IdeDims.fontSmall, color: c.textMuted));

  Future<void> _loadLibs() async {
    final lib = widget.services.assistant.library;
    if (lib == null || !lib.available) return;
    try {
      final l = await lib.list();
      if (mounted) setState(() => _libs = l);
    } on JarvisError catch (e) {
      _say(e.message, ok: false);
    }
  }

  Future<void> _reindex() async {
    final a = widget.services.assistant;
    final lib = a.library;
    if (lib == null || _reindexing) return;
    setState(() => _reindexing = true);
    a.ctl.log(trf('LaLa: a atualizar os índices de {0}…', [s.libraries.map(rotuloBiblioteca).join(', ')]), MsgKind.cmd);
    _say(tr('A atualizar os índices; o progresso aparece no painel Mensagens.'));
    try {
      final code = await lib.reindex(s.libraries, (l) => a.ctl.log('LaLa: $l')); // sem-tr
      a.ctl.log(
          code == 0
              ? tr('LaLa: índices atualizados.')
              : trf('LaLa: a indexação terminou com o código {0}.', [code]),
          code == 0 ? MsgKind.success : MsgKind.error);
    } on JarvisError catch (e) {
      a.ctl.log('LaLa: ${e.message}', MsgKind.error); // sem-tr
    } finally {
      if (mounted) setState(() => _reindexing = false);
      await _loadLibs();
    }
  }

  /// lala-1-1-3: a versão de cada biblioteca do DartRAD (do BIBLIOTECA.json) e o aviso quando o
  /// setup substituiu o índice e guardou o antigo em .anterior.
  List<Widget> _versoesBibliotecas(IdeColors c) {
    final infos = BibliotecaInfo.doPerfil();
    if (infos.isEmpty) return const [];
    return [
      _label(tr('Versão das bibliotecas do DartRAD'), c),
      for (final b in infos) ...[
        _help(trf('{0}: versão {1}, fontes de {2}', [b.nome, b.versao, dataCurta(b.fontesData)]), c),
        if (b.indiceAnterior != null)
          Text(
            trf('O setup substituiu o índice por um mais novo; o anterior ficou em {0}.', [b.indiceAnterior!]),
            style: TextStyle(fontSize: IdeDims.fontSmall, color: c.warning),
          ),
      ],
    ];
  }

  Widget _jarvisTab(IdeColors c) {
    final a = widget.services.assistant;
    final st = a.jarvisStatus;
    final found = a.library?.available ?? false;
    return ListenableBuilder(
      listenable: a,
      builder: (context, _) => ListView(children: [
        const SizedBox(height: 4),
        _help(
            tr('O LaLa (o padrão) responde com o contexto do formulário e a biblioteca local, e sugere código que '
                'inseres com um clique; não altera o projeto sozinho. O fornecedor escolhe-se no separador Fornecedor.'),
            c),
        _label(tr('Estado'), c),
        Row(children: [
          Icon(st != null ? Icons.check_circle_outline : Icons.power_off_outlined,
              size: IdeDims.icon, color: st != null ? c.success : c.textMuted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              st != null
                  ? trf('Ligado: LaLa {0}, modelo {1}{2}', [st.version, st.model, st.busy ? tr(' (ocupado)') : ''])
                  : (a.checkingJarvis ? tr('A verificar…') : (a.jarvisError ?? tr('Desligado'))),
              style: TextStyle(fontSize: IdeDims.font, color: c.text),
            ),
          ),
          TextButton(onPressed: a.checkingJarvis ? null : a.refreshJarvis, child: Text(tr('Verificar'))),
        ]),
        if (lalaPonteUrlWarning(s.jarvisUrl) case final aviso?) ...[
          const SizedBox(height: 4),
          Text(aviso, style: TextStyle(fontSize: IdeDims.fontSmall, color: c.warning)),
        ],
        const SizedBox(height: 8),
        const LalaCompletoLink(),
        _label(tr('Pasta do LaLa (para a biblioteca)'), c),
        TextField(
          controller: _jarvisRoot,
          decoration: InputDecoration(
            isDense: true,
            helperText: found
                ? tr('Encontrado: rag.py e o ambiente Python do LaLa.')
                : trf('Não encontrei {0} e {1} aqui.', [r'gui\rag.py', r'OpenJarvis\.venv']),
          ),
          onChanged: (v) {
            s.jarvisRoot = v.trim();
            a.library?.root = v.trim();
            s.save();
            setState(() {});
          },
        ),
        _label(tr('Bibliotecas onde pesquisar'), c),
        if (!found)
          _help(tr('Sem a pasta do LaLa não há biblioteca.'), c)
        else if (_libs == null)
          _help(tr('A ler as bibliotecas do LaLa…'), c)
        else
          for (final l in _libs!)
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(l.indexed ? rotuloBiblioteca(l.name) : trf('{0}  (sem índice)', [rotuloBiblioteca(l.name)])),
              value: s.libraries.contains(l.name),
              onChanged: (v) => setState(() {
                v == true ? s.libraries.add(l.name) : s.libraries.remove(l.name);
                s.save();
              }),
            ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: !found || _reindexing || s.libraries.isEmpty ? null : _reindex,
            icon: _reindexing
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(Icons.sync, size: IdeDims.icon),
            label: Text(tr('Atualizar os índices das bibliotecas escolhidas')),
          ),
        ),
        const SizedBox(height: 4),
        _help(
            tr('Só reprocessa o que mudou. Usa o rag.py do LaLa e o modelo de embeddings do Ollama, tudo neste PC.'),
            c),
        ..._versoesBibliotecas(c),
      ]),
    );
  }

  Widget _claudeTab(IdeColors c) => ListView(children: [
        _label(tr('Chave da API (os custos vão para os teus créditos de API)'), c),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _key,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(
                isDense: true,
                hintText: s.hasKey
                    ? trf('Chave: {0}. Cola outra para a substituir.', [tr(s.keySource)])
                    : tr('Cola aqui a chave (sk-ant-…)'),
              ),
              onSubmitted: (_) => _saveKey(),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(onPressed: _busy ? null : _saveKey, child: Text(tr('Guardar'))),
          const SizedBox(width: 4),
          TextButton(
            onPressed: s.apiKeyEnc == null || _busy
                ? null
                : () async {
                    await s.setApiKey(null);
                    _say(tr('Chave apagada.'));
                  },
            child: Text(tr('Apagar')),
          ),
        ]),
        const SizedBox(height: 4),
        _help(
            trf(
                'Crias a chave em console.anthropic.com ▸ API Keys. Fica encriptada com a proteção de dados '
                'do Windows (só a tua conta a lê) em {0}. Se a variável de '
                'ambiente ANTHROPIC_API_KEY existir, é essa que se usa.',
                [r'%APPDATA%\DartRAD\assistente.json']),
            c),
        _label(tr('Modelo'), c),
        DropdownButton<String>(
          isExpanded: true,
          value: modelById(s.model).id,
          items: [
            for (final m in claudeModels)
              DropdownMenuItem(
                value: m.id,
                child: Text(trf('{0} — {1} / {2} por milhão de tokens',
                    [tr(m.label), '\$${m.inPrice}', '\$${m.outPrice}'])),
              ),
          ],
          onChanged: (v) => setState(() {
            s.model = v ?? s.model;
            s.save();
          }),
        ),
        _label(tr('Esforço (quanto pensa antes de responder)'), c),
        DropdownButton<String>(
          isExpanded: true,
          value: _efforts().containsKey(s.effort) ? s.effort : 'high',
          items: [for (final e in _efforts().entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => setState(() {
            s.effort = v ?? s.effort;
            s.save();
          }),
        ),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(tr('Pode alterar o projeto (desenho e código)')),
          subtitle: Text(tr('Desligado: só lê e sugere. Tudo o que faz desfaz-se com Ctrl+Z ou "Reverter".')),
          value: s.allowEdits,
          onChanged: (v) => setState(() {
            s.allowEdits = v;
            s.save();
          }),
        ),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(tr('Mostrar o resumo do raciocínio')),
          value: s.showThinking,
          onChanged: (v) => setState(() {
            s.showThinking = v;
            s.save();
          }),
        ),
        _label(tr('Endereço da API (avançado)'), c),
        TextField(controller: _baseUrl, decoration: const InputDecoration(isDense: true)),
        const SizedBox(height: 4),
        _help(tr('Normalmente https://api.anthropic.com. Muda só para um serviço compatível com a API do Claude.'), c),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _busy || !s.hasKey ? null : _test,
            icon: Icon(Icons.wifi_tethering, size: IdeDims.icon),
            label: Text(tr('Testar a ligação')),
          ),
        ),
      ]);

  Widget _agentsTab(IdeColors c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _help(
            tr('Outros agentes que o assistente pode consultar (ferramenta consultar_agente). "API do Claude": '
                'outro Claude, com outra chave, outro modelo ou instruções próprias. "Webhook JSON": qualquer '
                'serviço que receba POST {"pergunta": "..."} e responda {"resposta": "..."}.'),
            c),
        const SizedBox(height: 8),
        Expanded(
          child: s.agents.isEmpty
              ? Center(child: _help(tr('Ainda não há agentes externos.'), c))
              : ListView(children: [
                  for (final a in s.agents)
                    ListTile(
                      dense: true,
                      leading: Icon(a.kind == 'anthropic' ? Icons.auto_awesome_outlined : Icons.webhook, size: 20),
                      title: Text(a.name),
                      subtitle: Text([
                        a.kind == 'anthropic' ? trf('API do Claude · {0}', [a.model]) : 'Webhook', // sem-tr
                        ' · ${a.url}',
                        if (a.description.isNotEmpty) '\n${a.description}',
                      ].join()),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                          tooltip: tr('Editar'),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () async {
                            await _editAgent(a);
                            setState(() {});
                          },
                        ),
                        IconButton(
                          tooltip: tr('Remover'),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => setState(() {
                            s.agents.remove(a);
                            s.save();
                          }),
                        ),
                      ]),
                    ),
                ]),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () async {
              await _editAgent(null);
              setState(() {});
            },
            icon: Icon(Icons.add, size: IdeDims.icon),
            label: Text(tr('Ligar outro agente')),
          ),
        ),
      ]);

  Future<void> _editAgent(ExternalAgent? a) async {
    final name = TextEditingController(text: a?.name ?? '');
    final url = TextEditingController(text: a?.url ?? '');
    final model = TextEditingController(text: a?.model ?? 'claude-opus-5-5');
    final desc = TextEditingController(text: a?.description ?? '');
    final key = TextEditingController();
    var kind = a?.kind ?? 'webhook';
    String? err;
    await showIdeDialog<void>(
      context,
      (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(a == null ? tr('Ligar outro agente') : trf('Agente {0}', [a.name])),
          content: SizedBox(
            width: 480,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, decoration: InputDecoration(labelText: tr('Nome (sem espaços)'))),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: kind,
                decoration: InputDecoration(labelText: tr('Tipo')),
                items: [
                  DropdownMenuItem(value: 'webhook', child: Text(tr('Webhook JSON (qualquer serviço)'))),
                  DropdownMenuItem(value: 'anthropic', child: Text(tr('API do Claude (outra chave ou modelo)'))),
                ],
                onChanged: (v) => set(() => kind = v ?? kind),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: url,
                decoration: InputDecoration(
                  labelText:
                      kind == 'anthropic' ? tr('Endereço (vazio = https://api.anthropic.com)') : tr('URL do webhook'),
                ),
              ),
              if (kind == 'anthropic') ...[
                const SizedBox(height: 8),
                TextField(controller: model, decoration: InputDecoration(labelText: tr('Modelo'))),
              ],
              const SizedBox(height: 8),
              TextField(
                controller: desc,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: kind == 'anthropic'
                      ? tr('Para que serve (vai também como instruções de sistema)')
                      : tr('Para que serve (o assistente lê isto)'),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: key,
                obscureText: true,
                decoration: InputDecoration(
                  labelText:
                      a?.keyEnc != null ? tr('Chave / token (vazio = manter a atual)') : tr('Chave / token (opcional)'),
                ),
              ),
              if (err != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(err!, style: TextStyle(color: IdeColors.of(ctx).error)),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Cancelar'))),
            FilledButton(
              onPressed: () async {
                final n = name.text.trim();
                if (!RegExp(r'^[A-Za-z0-9_-]{1,40}$').hasMatch(n)) {
                  return set(() => err = tr('Nome: letras, números, _ ou -.'));
                }
                if (s.agents.any((x) => !identical(x, a) && x.name == n)) {
                  return set(() => err = tr('Já há um agente com esse nome.'));
                }
                if (kind == 'webhook' && !(Uri.tryParse(url.text.trim())?.hasScheme ?? false)) {
                  return set(() => err = tr('URL inválido.'));
                }
                final badKey = providerKeyProblem(key.text.trim());
                if (badKey != null) return set(() => err = tr(badKey));
                final ag = a ?? ExternalAgent(name: n, url: '');
                ag
                  ..name = n
                  ..kind = kind
                  ..url = url.text.trim()
                  ..model = model.text.trim().isEmpty ? 'claude-opus-5-5' : model.text.trim()
                  ..description = desc.text.trim();
                if (key.text.trim().isNotEmpty) ag.keyEnc = await SecretStore.protect(key.text.trim());
                if (a == null) s.agents.add(ag);
                s.save();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(tr('Guardar')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _serverTab(IdeColors c) {
    final server = widget.services.server;
    final port = server.port ?? s.serverPort;
    final tok = _token ?? '…';
    final shown = _showToken ? tok : '•' * 16;
    final mcp = 'claude mcp add --transport http dartrad http://127.0.0.1:$port/mcp ' // sem-tr
        '--header "Authorization: Bearer $tok"'; // sem-tr
    final curl = 'curl -H "Authorization: Bearer $tok" http://127.0.0.1:$port/api/estado'; // sem-tr
    Widget snippet(String title, String text) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: TextStyle(fontSize: IdeDims.font, color: c.textMuted)),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(IdeDims.radius)),
              child: Row(children: [
                Expanded(
                  child: Text(_showToken ? text : text.replaceAll(tok, '<token>'),
                      style: TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.fontSmall, color: c.text)),
                ),
                SmallIconButton(
                  icon: Icons.copy,
                  size: IdeDims.iconSmall,
                  tooltip: tr('Copiar (com o token)'),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: text));
                    _say(tr('Copiado.'));
                  },
                ),
              ]),
            ),
          ]),
        );
    return ListView(children: [
      _help(
          tr('Deixa outros agentes (Claude Code, Claude Desktop, scripts, outros programas) ligarem-se a este '
              'DartRAD: veem o projeto, usam as mesmas ferramentas do assistente e podem falar com ele. '
              'Só aceita ligações deste computador (127.0.0.1) e com o token.'),
          c),
      SwitchListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        title: Text(server.running ? trf('Ligada em {0}', ['http://127.0.0.1:${server.port}']) : tr('Desligada')),
        value: s.serverEnabled,
        onChanged: (v) async {
          s.serverEnabled = v;
          s.serverPort = int.tryParse(_port.text.trim()) ?? s.serverPort;
          s.save();
          final err = await widget.services.applyServer();
          if (err != null) _say(err, ok: false);
          setState(() {});
        },
      ),
      Row(children: [
        SizedBox(
          width: 120,
          child: TextField(
            controller: _port,
            enabled: !server.running,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: tr('Porta'), isDense: true),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text('Token: $shown', // sem-tr
              style: TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.font, color: c.text)),
        ),
        IconButton(
          tooltip: _showToken ? tr('Esconder') : tr('Mostrar'),
          icon: Icon(_showToken ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
          onPressed: () => setState(() => _showToken = !_showToken),
        ),
        TextButton(
          onPressed: () async {
            final t = await s.newServerToken();
            setState(() => _token = t);
            if (server.running) await widget.services.applyServer();
            _say(tr('Token novo. Os agentes ligados precisam do novo token.'));
          },
          child: Text(tr('Novo token')),
        ),
      ]),
      snippet(tr('Ligar o Claude Code a este DartRAD (MCP):'), mcp),
      snippet(tr('Ver o estado do projeto (REST):'), curl),
      const SizedBox(height: 8),
      _help(
          tr('Pontos de entrada: POST /mcp (protocolo MCP), GET /api, GET /api/estado, '
              'POST /api/assistente {"mensagem": "..."}, POST /api/ferramentas/<nome>. '
              'Pedidos ao assistente gastam os teus créditos de API, como os teus.'),
          c),
    ]);
  }
}
