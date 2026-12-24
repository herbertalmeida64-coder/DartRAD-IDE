// Ferramentas ▸ Assistente ▸ Fornecedor (m5-ide-1-2-8): a lista dos fornecedores do assistente, com um
// só ativo. O modelo e as funções são do Produto (lib/assistant/providers.dart e AssistantSettings);
// aqui só o ecrã. Regras (decisões do Líder): o aviso de que o código sai do PC fica sempre à vista
// com um ativo de fora; ativar um compatível pede a confirmação no 1.º uso e quando o URL base muda;
// a chave só se escreve (nunca se mostra de volta).
import 'package:flutter/material.dart';

import '../assistant/assistant_settings.dart';
import '../assistant/openai_compat_client.dart' show testCompatProvider;
import '../assistant/providers.dart';
import '../assistant/secret_store.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// O resultado do «Testar a ligação»: se respondeu, se as ferramentas servem, os modelos do
/// GET /models e o erro.
typedef ProviderTestResult = ({bool ok, bool toolsOk, List<String> models, String? error});

/// Testa um fornecedor compatível (o [testCompatProvider] do Produto); os testes trocam-no por um falso.
Future<ProviderTestResult> Function(CompatProvider p) providerTester = defaultProviderTester;

/// O testador verdadeiro: liga ao fornecedor com a chave cifrada dele, e nunca a manda para um URL
/// de fora por confirmar.
const Future<ProviderTestResult> Function(CompatProvider p) defaultProviderTester = testCompatProvider;

/// Pergunta se o código pode sair do PC para o host de [p] (o 1.º uso, ou outro URL base).
Future<bool> askLeavesPc(BuildContext context, CompatProvider p) async {
  final yes = await showIdeDialog<bool>(
    context,
    (ctx) => AlertDialog(
      key: const ValueKey('fornecedor-confirmar'),
      title: Text(trf('Usar {0}?', [p.name])),
      content: SizedBox(width: 460, child: Text(leavesPcWarning(hostOf(p.baseUrl)))),
      actions: [
        TextButton(
          key: const ValueKey('fornecedor-confirmar-nao'),
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(tr('Não')),
        ),
        FilledButton(
          key: const ValueKey('fornecedor-confirmar-sim'),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(tr('Sim, usar')),
        ),
      ],
    ),
  );
  return yes ?? false;
}

/// O aviso (e a pergunta da confirmação, com o mesmo texto).
String leavesPcWarning(String host) => trf(
  'Com este fornecedor, o código e as descrições que envias saem deste PC para {0}. Com a LaLa ficam aqui.',
  [host],
);

String _testMessage(ProviderTestResult r) => !r.ok
    ? trf('A ligação falhou: {0}', [r.error ?? ''])
    : r.toolsOk
    ? trf('Ligação OK, com ferramentas ({0} modelos).', [r.models.length])
    : trf('Ligação OK, mas sem ferramentas ({0} modelos): o assistente só responde em texto.', [r.models.length]);

class ProvidersTab extends StatefulWidget {
  const ProvidersTab({super.key, required this.settings});
  final AssistantSettings settings;

  @override
  State<ProvidersTab> createState() => _ProvidersTabState();
}

class _ProvidersTabState extends State<ProvidersTab> {
  AssistantSettings get s => widget.settings;
  String? _status;
  bool _statusOk = true;
  String? _testing;

  void _say(String msg, {bool ok = true}) => setState(() {
    _status = msg;
    _statusOk = ok;
  });

  Future<bool> _confirm(CompatProvider p) => askLeavesPc(context, p);

  /// Torna [id] o ativo; um compatível que sai do PC e ainda não foi confirmado (ou mudou de URL)
  /// pergunta primeiro. Recusar deixa a LaLa.
  Future<void> _activate(String id) async {
    final p = s.compatById(id);
    if (p != null && p.needsConfirmation) {
      if (!await _confirm(p)) {
        if (s.activeProvider == id) s.activeProvider = 'lala';
        s.save();
        if (mounted) setState(() {});
        return;
      }
      p.confirm();
    }
    try {
      s.activeProvider = id;
    } on ArgumentError catch (e) {
      return _say(tr(e.message.toString()), ok: false);
    }
    s.save();
    if (mounted) setState(() {});
  }

  Future<void> _test(CompatProvider p) async {
    // A chave só vai para um host de fora depois da confirmação (a mesma da ativação).
    if (p.needsConfirmation) {
      if (!await _confirm(p)) return;
      p.confirm();
      s.save();
    }
    if (!mounted) return;
    setState(() => _testing = p.id);
    try {
      final r = await providerTester(p);
      _say(_testMessage(r), ok: r.ok);
    } finally {
      if (mounted) setState(() => _testing = null);
    }
  }

  void _remove(CompatProvider p) => setState(() {
    s.removeProvider(p.id);
    s.save();
  });

  Future<void> _edit(CompatProvider? p) async {
    final wasActive = p != null && s.activeProvider == p.id;
    final saved = await showIdeDialog<CompatProvider>(context, (_) => _ProviderEditor(settings: s, provider: p));
    if (saved == null || !mounted) return;
    setState(() {});
    if (wasActive && saved.needsConfirmation) await _activate(saved.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final entries = s.allProviders;
    final active = s.activeProvider;
    final current = entries.where((e) => e.id == active).firstOrNull;
    final compat = s.activeCompat;
    return ListView(
      children: [
        if (current != null && current.leavesPc)
          _banner(c, const ValueKey('fornecedor-aviso'), Icons.public, leavesPcWarning(current.host), c.error),
        if (compat != null && !compat.tools)
          _banner(
            c,
            const ValueKey('fornecedor-sem-ferramentas'),
            Icons.build_circle_outlined,
            trf('{0} está sem ferramentas: o assistente só responde em texto e não altera o projeto.', [compat.name]),
            c.textMuted,
          ),
        RadioGroup<String>(
          groupValue: active,
          onChanged: (v) {
            if (v != null) _activate(v);
          },
          child: Column(children: [for (final e in entries) _row(c, e)]),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            key: const ValueKey('fornecedor-acrescentar'),
            onPressed: () => _edit(null),
            icon: Icon(Icons.add, size: IdeDims.icon),
            label: Text(tr('Acrescentar fornecedor')),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          tr(
            'ChatGPT, DeepSeek, Gemini, Mistral, Groq, OpenRouter ou outro compatível com a API da OpenAI '
            '(o Ollama e o LM Studio, neste PC). A chave fica encriptada nesta conta do Windows.',
          ),
          style: TextStyle(fontSize: IdeDims.fontSmall, color: c.textMuted),
        ),
        if (_status != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _status!,
              key: ValueKey(_statusOk ? 'fornecedor-estado-ok' : 'fornecedor-estado-erro'),
              style: TextStyle(fontSize: IdeDims.font, color: _statusOk ? c.success : c.error),
            ),
          ),
      ],
    );
  }

  Widget _banner(IdeColors c, Key key, IconData icon, String text, Color color) => Container(
    key: key,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      border: Border.all(color: color),
      borderRadius: BorderRadius.circular(IdeDims.radius),
    ),
    child: Row(
      children: [
        Icon(icon, size: IdeDims.icon, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: IdeDims.font, color: c.text),
          ),
        ),
      ],
    ),
  );

  Widget _row(IdeColors c, ProviderEntry e) {
    final p = e.kind == ProviderKind.compat ? s.compatById(e.id) : null;
    final subtitle = switch (e.kind) {
      ProviderKind.lala => tr('Neste PC, grátis.'),
      ProviderKind.claude => tr('Anthropic. A chave e o modelo estão no separador Claude.'),
      ProviderKind.compat => [
        p!.presetInfo.label,
        if (p.model.isNotEmpty) p.model,
        e.host,
        if (!p.hasKey && p.presetInfo.keyRequired) tr('sem chave'),
        if (!p.tools) tr('sem ferramentas'),
      ].join(' · '),
    };
    return RadioListTile<String>(
      key: ValueKey('fornecedor-${e.id}'),
      value: e.id,
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(e.label),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: IdeDims.fontSmall, color: c.textMuted),
      ),
      secondary: p == null
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _testing == p.id
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : IconButton(
                        key: ValueKey('fornecedor-testar-${p.id}'),
                        tooltip: tr('Testar a ligação'),
                        icon: const Icon(Icons.wifi_tethering, size: 18),
                        onPressed: _testing != null ? null : () => _test(p),
                      ),
                IconButton(
                  key: ValueKey('fornecedor-editar-${p.id}'),
                  tooltip: tr('Editar'),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  onPressed: () => _edit(p),
                ),
                IconButton(
                  key: ValueKey('fornecedor-apagar-${p.id}'),
                  tooltip: tr('Apagar'),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  onPressed: () => _remove(p),
                ),
              ],
            ),
    );
  }
}

/// Acrescentar ou editar um compatível. Devolve o fornecedor gravado (null: cancelado).
class _ProviderEditor extends StatefulWidget {
  const _ProviderEditor({required this.settings, this.provider});
  final AssistantSettings settings;
  final CompatProvider? provider;

  @override
  State<_ProviderEditor> createState() => _ProviderEditorState();
}

class _ProviderEditorState extends State<_ProviderEditor> {
  AssistantSettings get s => widget.settings;
  CompatProvider? get p => widget.provider;
  late String _preset = p?.preset ?? providerPresets.first.id;
  late final _name = TextEditingController(text: p?.name ?? _info.name);
  late final _url = TextEditingController(text: p?.baseUrl ?? _info.baseUrl);
  late final _model = TextEditingController(text: p?.model ?? '');
  final _key = TextEditingController();
  late bool _tools = p?.tools ?? true;
  List<String> _models = const [];
  String? _testMsg;
  bool _testOk = true;
  bool _busy = false;

  ProviderPreset get _info => presetById(_preset) ?? presetById('outro')!;
  bool get _urlEditable => _info.baseUrl.isEmpty;

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    _model.dispose();
    _key.dispose();
    super.dispose();
  }

  void _choosePreset(String id) => setState(() {
    final old = _info;
    _preset = id;
    if (_name.text.trim().isEmpty || _name.text == old.name) _name.text = _info.name;
    _url.text = _info.baseUrl;
  });

  /// O id novo: a predefinição e o primeiro número livre (deepseek-1, deepseek-2…).
  String _newId() {
    for (var n = 1; ; n++) {
      if (s.compatById('$_preset-$n') == null) return '$_preset-$n';
    }
  }

  CompatProvider _draft() => CompatProvider(
    id: p?.id ?? _newId(),
    preset: _preset,
    name: _name.text.trim(),
    baseUrl: _url.text.trim(),
    model: _model.text.trim(),
    keyEnc: p?.keyEnc,
    tools: _tools,
    confirmedBaseUrl: p?.confirmedBaseUrl,
  );

  /// O URL base que se confirmou neste editor (para o Testar): ao gravar com o mesmo URL, fica
  /// confirmado.
  String? _confirmedUrl;

  /// A chave escrita não serve (quebra de linha, espaços no meio…): diz porquê e não segue. A frase é
  /// fixa, nunca leva a chave.
  bool _keyRefused() {
    final bad = providerKeyProblem(_key.text.trim());
    if (bad == null) return false;
    setState(() {
      _testOk = false;
      _testMsg = bad;
    });
    return true;
  }

  Future<void> _test() async {
    final d = _draft();
    if (d.problem != null) return setState(() {});
    if (_keyRefused()) return;
    if (d.leavesPc && d.confirmedBaseUrl != d.baseUrl && _confirmedUrl != d.baseUrl) {
      if (!await askLeavesPc(context, d) || !mounted) return;
      _confirmedUrl = d.baseUrl;
    }
    if (_confirmedUrl == d.baseUrl) d.confirm();
    setState(() => _busy = true);
    try {
      // A chave escrita e ainda por gravar vai no rascunho, cifrada como ficaria gravada.
      final typed = _key.text.trim();
      if (typed.isNotEmpty) d.keyEnc = await SecretStore.protect(typed);
      final r = await providerTester(d);
      if (!mounted) return; // o editor fechou durante o teste
      setState(() {
        _models = r.models;
        _testOk = r.ok;
        _testMsg = _testMessage(r);
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final url = _url.text.trim();
    if (baseUrlProblem(url) != null || _name.text.trim().isEmpty) return setState(() {});
    if (_keyRefused()) return;
    final target = p ?? _draft();
    if (p == null) {
      s.providers.add(target);
    } else {
      target
        ..preset = _preset
        ..name = _name.text.trim()
        ..baseUrl = url
        ..model = _model.text.trim()
        ..tools = _tools;
    }
    // Confirmado no Testar deste editor, com o mesmo URL: fica confirmado.
    if (_confirmedUrl == target.baseUrl) target.confirm();
    final key = _key.text.trim();
    setState(() => _busy = true);
    if (key.isNotEmpty) {
      await s.setProviderKey(target.id, key); // cifra e grava
    } else {
      s.save();
    }
    if (mounted) Navigator.pop(context, target);
  }

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final urlProblem = _url.text.trim().isEmpty && _urlEditable ? null : baseUrlProblem(_url.text);
    return AlertDialog(
      title: Text(p == null ? tr('Acrescentar fornecedor') : trf('Fornecedor {0}', [p!.name])),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                key: const ValueKey('fornecedor-predefinicao'),
                initialValue: _info.id,
                decoration: InputDecoration(labelText: tr('Serviço')),
                items: [for (final pr in providerPresets) DropdownMenuItem(value: pr.id, child: Text(pr.label))],
                onChanged: (v) {
                  if (v != null) _choosePreset(v);
                },
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('fornecedor-nome'),
                controller: _name,
                decoration: InputDecoration(
                  labelText: tr('Nome'),
                  errorText: _name.text.trim().isEmpty ? tr('Falta o nome.') : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('fornecedor-url'),
                controller: _url,
                enabled: _urlEditable,
                decoration: InputDecoration(
                  labelText: tr('URL base'),
                  hintText: 'http://localhost:11434/v1', // sem-tr
                  errorText: urlProblem == null ? null : tr(urlProblem),
                  errorMaxLines: 3,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('fornecedor-modelo'),
                      controller: _model,
                      decoration: InputDecoration(labelText: tr('Modelo')),
                    ),
                  ),
                  if (_models.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      key: const ValueKey('fornecedor-modelos'),
                      tooltip: tr('Escolher da lista do fornecedor'),
                      icon: const Icon(Icons.arrow_drop_down_circle_outlined),
                      itemBuilder: (_) => [for (final m in _models) PopupMenuItem(value: m, child: Text(m))],
                      onSelected: (m) => setState(() => _model.text = m),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('fornecedor-chave'),
                controller: _key,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: p?.hasKey ?? false
                      ? tr('Chave (guardada; vazio = manter a atual)')
                      : _info.keyRequired
                      ? tr('Chave da API')
                      : tr('Chave da API (opcional)'),
                ),
              ),
              SwitchListTile(
                key: const ValueKey('fornecedor-tools'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(tr('Usar ferramentas')),
                subtitle: Text(tr('Desligado: só responde em texto, como a LaLa, e não altera o projeto.')),
                value: _tools,
                onChanged: (v) => setState(() => _tools = v),
              ),
              if (_info.beta)
                Text(
                  tr('O modo compatível deste serviço ainda está em beta.'),
                  style: TextStyle(fontSize: IdeDims.fontSmall, color: c.textMuted),
                ),
              if (_testMsg != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _testMsg!,
                    style: TextStyle(fontSize: IdeDims.font, color: _testOk ? c.success : c.error),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('fornecedor-editor-testar'),
          onPressed: _busy || baseUrlProblem(_url.text) != null ? null : _test,
          child: Text(tr('Testar a ligação')),
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        FilledButton(
          key: const ValueKey('fornecedor-guardar'),
          onPressed: _busy ? null : _save,
          child: Text(tr('Guardar')),
        ),
      ],
    );
  }
}
