// Painel do assistente Claude (à direita da área de trabalho).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../assistant/agent_bridge.dart';
import '../assistant/anthropic_client.dart';
import '../assistant/assistant.dart';
import '../assistant/providers.dart';
import '../ide/controller.dart';
import '../l10n/ide_l10n.dart';
import 'assistant_options.dart';
import 'assistant_providers_tab.dart';
import 'assistant_sugestoes.dart';
import 'theme.dart';

/// Pergunta a pôr na caixa do assistente (por ex. vinda da Ajuda: "Perguntar ao
/// assistente"). O painel copia-a para a caixa, foca-a e limpa o valor.
final assistantPrefill = ValueNotifier<String?>(null);

class AssistantPanel extends StatefulWidget {
  const AssistantPanel({super.key, required this.services, this.onFormFromDescription});
  final AssistantServices services;

  /// Abre Ficheiro ▸ Novo formulário a partir de descrição com o texto (a ligação do LaLa, m5-ide-1-4-32).
  final void Function(String description)? onFormFromDescription;

  @override
  State<AssistantPanel> createState() => _AssistantPanelState();
}

class _AssistantPanelState extends State<AssistantPanel> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();

  /// O último pedido de formulário feito ao LaLa: o painel só conversa e oferece a ligação.
  String? _pedidoFormulario;
  int _count = 0;
  int _lastLen = 0;

  Assistant get a => widget.services.assistant;

  @override
  void initState() {
    super.initState();
    if (a.usingJarvis) a.refreshJarvis();
    assistantPrefill.addListener(_prefill);
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefill());
  }

  void _prefill() {
    final q = assistantPrefill.value;
    if (q == null || !mounted) return;
    assistantPrefill.value = null;
    _input.text = q;
    _input.selection = TextSelection.collapsed(offset: q.length);
    _focus.requestFocus();
  }

  void _setProvider(String p) {
    // Com um compatível ativo o provider fica 'jarvis': compara-se o fornecedor ativo.
    if (a.busy || a.settings.activeProvider == (p == 'jarvis' ? 'lala' : p)) return;
    a.settings.provider = p;
    a.settings.save();
    if (p == 'jarvis') a.refreshJarvis();
    setState(() {});
  }

  Widget _jarvisOff(IdeColors c) {
    return Padding(
      padding: const EdgeInsets.all(IdeDims.gap16),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.memory, size: 32, color: c.textMuted),
        const SizedBox(height: IdeDims.gap8),
        Text(
          a.checkingJarvis
              ? tr('A procurar o Ollama…')
              : (a.jarvisError ?? tr('O LaLa não está ligado.')),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: IdeDims.font, color: c.textMuted),
        ),
        const SizedBox(height: IdeDims.gap12),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
          OutlinedButton(
            onPressed: a.checkingJarvis ? null : () => a.refreshJarvis(),
            child: Text(tr('Tentar de novo')),
          ),
        ]),
        const SizedBox(height: IdeDims.gap12),
        Text(
          tr('O LaLa do IDE fala direto com o Ollama deste PC (127.0.0.1). Instala o Ollama e abre-o; os modelos '
              'aparecem aqui.'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: IdeDims.fontSmall, color: c.textFaint),
        ),
      ]),
    );
  }
  @override
  void dispose() {
    assistantPrefill.removeListener(_prefill);
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final t = _input.text;
    if (t.trim().isEmpty || a.busy) return;
    _input.clear();
    setState(() => _pedidoFormulario = a.usingJarvis && pedeFormulario(t) ? t.trim() : null);
    a.send(t);
  }

  KeyEventResult _key(FocusNode n, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final enter = e.logicalKey == LogicalKeyboardKey.enter || e.logicalKey == LogicalKeyboardKey.numpadEnter;
    if (enter && !HardwareKeyboard.instance.isShiftPressed) {
      _send();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _autoScroll() {
    final len = a.items.isEmpty ? 0 : a.items.last.text.length;
    if (a.items.length != _count || len != _lastLen) {
      _count = a.items.length;
      _lastLen = len;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return ListenableBuilder(
      listenable: a,
      builder: (context, _) {
        _autoScroll();
        final s = a.settings;
        final model = modelById(s.model);
        final jarvis = a.usingJarvis;
        final compat = s.activeCompat;
        final jModels = a.jarvisStatus?.models ?? const <String>[];
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Motor (Jarvis local ou Claude), modelo e custo
          Container(
            height: IdeDims.header,
            padding: const EdgeInsets.only(right: IdeDims.gap8),
            decoration: BoxDecoration(color: c.surfaceAlt, border: Border(bottom: BorderSide(color: c.line))),
            child: Row(children: [
              IdeTab(
                label: 'LaLa', // sem-tr
                icon: Icons.memory,
                tooltip: tr('LaLa local (OpenJarvis modificado, com Ollama): gratuito, nada sai do PC'),
                selected: jarvis,
                onTap: () => _setProvider('jarvis'),
              ),
              IdeTab(
                // Um compatível ativo aparece aqui com o nome dele (escolhe-se em Ferramentas ▸ Assistente).
                label: compat?.name ?? 'Claude', // sem-tr
                icon: compat == null ? Icons.auto_awesome_outlined : Icons.hub_outlined,
                tooltip: compat == null
                    ? tr('Claude pela API: altera o projeto sozinho; usa os teus créditos')
                    : leavesPcWarning(hostOf(compat.baseUrl)),
                selected: !jarvis,
                onTap: () => _setProvider('claude'),
              ),
              const SizedBox(width: IdeDims.gap8),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: compat != null
                      ? Text(compat.model,
                          overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: IdeDims.font, color: c.text))
                      : jarvis
                      ? DropdownButton<String>(
                          isDense: true,
                          isExpanded: true,
                          value: jModels.contains(s.jarvisModel) ? s.jarvisModel : '',
                          style: TextStyle(fontSize: IdeDims.font, color: c.text),
                          items: [
                            DropdownMenuItem(
                              value: '',
                              child: Text(
                                  a.jarvisStatus == null
                                      ? tr('(modelo por omissão)')
                                      : trf('{0} (por omissão)', [a.jarvisStatus!.model]),
                                  overflow: TextOverflow.ellipsis),
                            ),
                            for (final m in jModels)
                              if (m != a.jarvisStatus?.model)
                                DropdownMenuItem(value: m, child: Text(m, overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: a.busy
                              ? null
                              : (v) {
                                  s.jarvisModel = v ?? '';
                                  s.save();
                                  setState(() {});
                                },
                        )
                      : DropdownButton<String>(
                          isDense: true,
                          isExpanded: true,
                          value: model.id,
                          style: TextStyle(fontSize: IdeDims.font, color: c.text),
                          items: [
                            for (final m in claudeModels)
                              DropdownMenuItem(value: m.id, child: Text(tr(m.label), overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: a.busy
                              ? null
                              : (v) {
                                  s.model = v ?? s.model;
                                  s.save();
                                  setState(() {});
                                },
                        ),
                ),
              ),
              if (compat != null)
                Tooltip(
                  message: leavesPcWarning(hostOf(compat.baseUrl)),
                  child: Text(
                      compat.tools
                          ? '  ${hostOf(compat.baseUrl)}'
                          : '  ${hostOf(compat.baseUrl)} · ${tr('sem ferramentas')}',
                      style: TextStyle(fontSize: IdeDims.fontSmall, color: c.textMuted)),
                )
              else if (jarvis)
                Tooltip(
                  message: tr('Corre no teu PC: sem custos de API.'),
                  child: Text(tr('  local · grátis'), style: TextStyle(fontSize: IdeDims.fontSmall, color: c.success)),
                )
              else
              Tooltip(
                message: [
                  tr('Custo estimado: última resposta / toda a sessão.'),
                  trf('{0} tokens de entrada ({1} da cache), {2} de saída.', [
                    a.sessionUsage.input + a.sessionUsage.cacheRead + a.sessionUsage.cacheWrite,
                    a.sessionUsage.cacheRead,
                    a.sessionUsage.output,
                  ]),
                ].join('\n'),
                child: Text(
                  '  ≈ \$${a.lastTurnCost.toStringAsFixed(3)} · \$${a.sessionCost.toStringAsFixed(2)}',
                  style: TextStyle(fontSize: IdeDims.fontSmall, color: c.textMuted),
                ),
              ),
            ]),
          ),
          Expanded(
            child: jarvis
                ? (a.jarvisStatus == null && a.items.isEmpty ? _jarvisOff(c) : _list(c))
                : (s.hasKey ? _list(c) : _noKey(c)),
          ),
          if (a.canRevert)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: OutlinedButton.icon(
                onPressed: a.revertLastTurn,
                icon: Icon(Icons.undo, size: IdeDims.icon),
                label: Text(tr('Reverter as alterações desta resposta')),
              ),
            ),
          if (jarvis && _pedidoFormulario != null && widget.onFormFromDescription != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: OutlinedButton.icon(
                onPressed: () {
                  final d = _pedidoFormulario!;
                  setState(() => _pedidoFormulario = null);
                  widget.onFormFromDescription!(d);
                },
                icon: Icon(Icons.dashboard_customize_outlined, size: IdeDims.icon),
                label: Text(tr(ligacaoFormularioTexto)),
              ),
            ),
          _inputBox(c),
        ]);
      },
    );
  }

  Widget _noKey(IdeColors c) => Padding(
        padding: const EdgeInsets.all(IdeDims.gap16),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.key_outlined, size: 32, color: c.textMuted),
          const SizedBox(height: IdeDims.gap8),
          Text(
            tr('Para usar o assistente, cola a tua chave da API do Claude (console.anthropic.com). '
                'Fica encriptada nesta conta do Windows e os custos vão para os teus créditos de API.'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: IdeDims.font, color: c.textMuted),
          ),
          const SizedBox(height: IdeDims.gap12),
          FilledButton.icon(
            onPressed: () async {
              await showAssistantOptions(context, widget.services);
              setState(() {});
            },
            icon: Icon(Icons.settings_outlined, size: IdeDims.icon),
            label: Text(tr('Configurar')),
          ),
        ]),
      );

  Widget _list(IdeColors c) {
    if (a.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(IdeDims.gap16),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.auto_awesome_outlined, size: 28, color: c.accent),
          const SizedBox(height: IdeDims.gap8),
          Text(a.usingJarvis
                  ? tr('Pergunta ao LaLa sobre Flutter, Dart ou o teu formulário: ele consulta a biblioteca e sugere código que inseres com um clique.')
                  : tr('Pede ao Claude para desenhar formulários, escrever eventos ou explicar erros.'),
              textAlign: TextAlign.center, style: TextStyle(fontSize: IdeDims.font, color: c.textMuted)),
          const SizedBox(height: IdeDims.gap12),
          for (final ex in sugestoesDoPainel(lala: a.usingJarvis))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: IdeHover(
                builder: (context, h) => InkWell(
                  onTap: () {
                    _input.text = ex;
                    _focus.requestFocus();
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(IdeDims.gap8),
                    decoration: BoxDecoration(
                      color: h ? c.hover : c.surfaceAlt,
                      borderRadius: BorderRadius.circular(IdeDims.radius),
                      border: Border.all(color: c.line),
                    ),
                    child: Text(ex, style: TextStyle(fontSize: IdeDims.font, color: c.text)),
                  ),
                ),
              ),
            ),
        ]),
      );
    }
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.all(IdeDims.gap8),
      itemCount: a.items.length + (a.busy ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == a.items.length) {
          return Padding(
            padding: const EdgeInsets.all(IdeDims.gap8),
            child: Row(children: [
              const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: IdeDims.gap8),
              Text(tr('A trabalhar…'), style: TextStyle(fontSize: IdeDims.font, color: c.textMuted)),
            ]),
          );
        }
        return _ChatTile(item: a.items[i], ctl: a.ctl);
      },
    );
  }

  Widget _inputBox(IdeColors c) => Container(
        margin: const EdgeInsets.all(IdeDims.gap8),
        padding: const EdgeInsets.only(left: IdeDims.gap8),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(IdeDims.radius),
          border: Border.all(color: c.border),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Focus(
              onKeyEvent: _key,
              child: TextField(
                controller: _input,
                focusNode: _focus,
                minLines: 1,
                maxLines: 6,
                style: TextStyle(fontSize: IdeDims.fontLarge, color: c.text),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: a.usingJarvis
                      ? tr('Pergunta ao LaLa… (Enter envia, Shift+Enter muda de linha)')
                      : tr('Pede ao Claude… (Enter envia, Shift+Enter muda de linha)'),
                  hintStyle: TextStyle(fontSize: IdeDims.font, color: c.textFaint),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
          SmallIconButton(
            icon: Icons.add_comment_outlined,
            tooltip: tr('Nova conversa'),
            onPressed: a.busy ? null : a.newConversation,
          ),
          a.busy
              ? SmallIconButton(icon: Icons.stop_circle_outlined, tooltip: tr('Parar'), color: c.error, onPressed: a.stop)
              : SmallIconButton(icon: Icons.send, tooltip: tr('Enviar (Enter)'), color: c.accent, onPressed: _send),
        ]),
      );
}

class _ChatTile extends StatefulWidget {
  const _ChatTile({required this.item, required this.ctl});
  final ChatItem item;
  final StudioController ctl;

  @override
  State<_ChatTile> createState() => _ChatTileState();
}

class _ChatTileState extends State<_ChatTile> {
  bool open = false;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final it = widget.item;
    final small = TextStyle(fontSize: IdeDims.fontSmall, color: c.textMuted);
    switch (it.kind) {
      case ChatKind.user:
        return Align(
          alignment: Alignment.centerRight,
          child: Container(
            margin: const EdgeInsets.only(left: 32, top: 6, bottom: 6),
            padding: const EdgeInsets.all(IdeDims.gap8),
            decoration: BoxDecoration(
              color: c.selection,
              borderRadius: BorderRadius.circular(IdeDims.radiusLarge),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              if (it.origin != null) Text(it.origin!, style: small),
              SelectableText(it.text, style: TextStyle(fontSize: IdeDims.fontLarge, color: c.text)),
            ]),
          ),
        );
      case ChatKind.assistant:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: _Markdownish(text: it.text, ctl: widget.ctl),
        );
      case ChatKind.thinking:
        final first = it.text.trim().split('\n').first;
        return InkWell(
          onTap: () => setState(() => open = !open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(open ? Icons.expand_more : Icons.chevron_right, size: IdeDims.icon, color: c.textFaint),
              Expanded(
                child: Text(
                  open ? it.text.trim() : trf('Raciocínio: {0}', [first]),
                  maxLines: open ? null : 1,
                  overflow: open ? null : TextOverflow.ellipsis,
                  style: small.copyWith(fontStyle: FontStyle.italic),
                ),
              ),
            ]),
          ),
        );
      case ChatKind.tool:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            InkWell(
              onTap: it.detail == null ? null : () => setState(() => open = !open),
              child: Row(children: [
                Icon(it.ok ? Icons.check_circle_outline : Icons.error_outline,
                    size: IdeDims.iconSmall, color: it.ok ? c.success : c.error),
                const SizedBox(width: 6),
                Expanded(child: Text(it.text, style: TextStyle(fontSize: IdeDims.font, color: c.text))),
                if (it.detail != null)
                  Icon(open ? Icons.expand_less : Icons.expand_more, size: IdeDims.iconSmall, color: c.textFaint),
              ]),
            ),
            if (open && it.detail != null)
              Container(
                margin: const EdgeInsets.only(left: 20, top: 2, bottom: 4),
                padding: const EdgeInsets.all(6),
                constraints: const BoxConstraints(maxHeight: 220),
                decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(IdeDims.radius)),
                child: SingleChildScrollView(
                  child: SelectableText(
                    it.detail!.length > 6000 ? '${it.detail!.substring(0, 6000)}\n…' : it.detail!,
                    style: TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.fontSmall, color: c.text),
                  ),
                ),
              ),
          ]),
        );
      case ChatKind.error:
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(IdeDims.gap8),
          decoration: BoxDecoration(
            color: c.error.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(IdeDims.radius),
            border: Border.all(color: c.error.withValues(alpha: 0.4)),
          ),
          child: SelectableText(it.text, style: TextStyle(fontSize: IdeDims.font, color: c.error)),
        );
      case ChatKind.info:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Text(it.text, style: small),
        );
    }
  }
}

/// Texto com blocos de código (```), `código` e **negrito**.
class _Markdownish extends StatelessWidget {
  const _Markdownish({required this.text, required this.ctl});
  final String text;
  final StudioController ctl;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final parts = text.split('```');
    final widgets = <Widget>[];
    for (var i = 0; i < parts.length; i++) {
      final p = parts[i];
      if (i.isOdd) {
        final nl = p.indexOf('\n');
        final code = (nl >= 0 ? p.substring(nl + 1) : p).replaceAll(RegExp(r'\n$'), '');
        widgets.add(_CodeBlock(code: code, ctl: ctl));
      } else if (p.trim().isNotEmpty) {
        widgets.add(SelectableText.rich(
          TextSpan(children: _inline(p.trim(), c)),
          style: TextStyle(fontSize: IdeDims.fontLarge, color: c.text, height: 1.35),
        ));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widgets);
  }

  static List<InlineSpan> _inline(String s, IdeColors c) {
    final out = <InlineSpan>[];
    final re = RegExp(r'`([^`]+)`|\*\*([^*]+)\*\*');
    var last = 0;
    for (final m in re.allMatches(s)) {
      if (m.start > last) out.add(TextSpan(text: s.substring(last, m.start)));
      if (m[1] != null) {
        out.add(TextSpan(
          text: m[1],
          style: TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.font, backgroundColor: c.surfaceAlt),
        ));
      } else {
        out.add(TextSpan(text: m[2], style: const TextStyle(fontWeight: FontWeight.w600)));
      }
      last = m.end;
    }
    if (last < s.length) out.add(TextSpan(text: s.substring(last)));
    return out;
  }
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock({required this.code, required this.ctl});
  final String code;
  final StudioController ctl;

  void _insert() {
    final d = ctl.active;
    if (d == null) return;
    final sel = d.code.selection;
    final at = sel.isValid ? sel.start : d.code.text.length;
    final end = sel.isValid ? sel.end : at;
    final t = d.code.text.replaceRange(at, end, code);
    d.code.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset: at + code.length));
    ctl.showCodeAt(d, at + code.length);
  }

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(IdeDims.radius),
        border: Border.all(color: c.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          SmallIconButton(
            icon: Icons.copy,
            size: IdeDims.iconSmall,
            tooltip: tr('Copiar'),
            onPressed: () => Clipboard.setData(ClipboardData(text: code)),
          ),
          SmallIconButton(
            icon: Icons.input,
            size: IdeDims.iconSmall,
            tooltip: tr('Inserir no código (no cursor)'),
            onPressed: ctl.active == null ? null : _insert,
          ),
        ]),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: SelectableText(code,
              style: TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.font, color: c.text)),
        ),
      ]),
    );
  }
}
