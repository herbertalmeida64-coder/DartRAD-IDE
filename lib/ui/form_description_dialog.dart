// Ficheiro ▸ Novo formulário a partir de descrição…: escreve-se o que o ecrã deve ter, o
// LaLa (ou o Claude) devolve o desenho em JSON, e mostra-se o resultado validado antes de
// o criar. O trabalho de ler a resposta está em lib/assistant/form_from_description.dart.
//
// O botão principal acompanha o passo: primeiro "Gerar" (Ctrl+Enter na descrição), depois
// "Criar formulário" (e "Gerar de novo" passa a secundário).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../assistant/anthropic_client.dart' show CancelToken;
import '../assistant/form_from_description.dart';
import '../core/meta.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

typedef GenerateOnce = Future<String> Function(
  String system,
  String user, {
  void Function(String fullText)? onText,
  CancelToken? cancel,
});

/// O aviso a mostrar antes de gerar (o pedido não cabe no contexto do servidor local), ou null (m5-ide-1-3-69).
typedef RequestWarning = Future<String?> Function(String system, String user);

Future<FormSpecResult?> showFormFromDescriptionDialog(
  BuildContext context, {
  required String defaultName,
  required List<String> existing,
  required String engine,
  required GenerateOnce generate,
  String initialDescription = '',
  bool generateNow = false,
  bool selectedCatalog = false,
  bool localCatalog = true,
  RequestWarning? requestWarning,
}) => showIdeDialog<FormSpecResult>(
  context,
  (c) => FormFromDescriptionDialog(
    defaultName: defaultName,
    existing: existing,
    engine: engine,
    generate: generate,
    initialDescription: initialDescription,
    generateNow: generateNow,
    selectedCatalog: selectedCatalog,
    localCatalog: localCatalog,
    requestWarning: requestWarning,
  ),
);

class FormFromDescriptionDialog extends StatefulWidget {
  const FormFromDescriptionDialog({
    super.key,
    required this.defaultName,
    required this.existing,
    required this.engine,
    required this.generate,
    this.initialDescription = '',
    this.generateNow = false,
    this.selectedCatalog = false,
    this.localCatalog = true,
    this.requestWarning,
  });

  /// Pergunta, antes de cada geração, se o pedido cabe no contexto do servidor; o aviso mostra-se e gera-se na mesma.
  final RequestWarning? requestWarning;

  /// Se o motor é local (a seleção mais curta) ou da nuvem (a seleção com mais folga): os tipos enviados diferem.
  final bool localCatalog;

  /// Se o motor é local e leva só os tipos que a descrição pede (a seleção do catálogo): um tipo que existe e
  /// não foi enviado aceita-se, com um aviso.
  final bool selectedCatalog;
  final String defaultName;
  final List<String> existing;
  final String engine;
  final GenerateOnce generate;

  /// A descrição já escrita e, com [generateNow], gerada ao abrir (o modo de captura usa-os).
  final String initialDescription;
  final bool generateNow;

  @override
  State<FormFromDescriptionDialog> createState() => _FormFromDescriptionDialogState();
}

class _FormFromDescriptionDialogState extends State<FormFromDescriptionDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.defaultName);
  late final TextEditingController _desc = TextEditingController(text: widget.initialDescription);
  CancelToken? _cancel;
  String _raw = '';
  String? _error;
  String? _contextWarning;

  /// A perguntar ao servidor local pelo contexto (até uns 4 s antes de gerar): diz-se no diálogo.
  bool _checkingContext = false;

  /// Há quanto tempo o pedido corre (um modelo local pode levar vários minutos): conta-se de segundo a segundo.
  int _seconds = 0;
  Timer? _tick;
  FormSpecResult? _result;

  /// Errado à primeira e à segunda (parecer C2): o resultado é um rascunho, que só se cria se o utilizador quiser.
  bool _draft = false;

  /// A segunda tentativa (a repetição com os erros) está a correr.
  bool _retrying = false;

  bool get _busy => _cancel != null;

  @override
  void initState() {
    super.initState();
    if (!widget.generateNow) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _go();
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _cancel?.cancel();
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  String? get _nameError {
    final n = _name.text.trim();
    if (!isIdentifier(n)) return tr('Nome inválido');
    if (widget.existing.any((f) => f.toLowerCase() == n.toLowerCase())) return tr('Já existe');
    return null;
  }

  bool get _canGenerate => !_busy && _desc.text.trim().isNotEmpty && _nameError == null;

  Future<void> _go() async {
    if (!_canGenerate) return;
    final cancel = CancelToken();
    setState(() {
      _cancel = cancel;
      _raw = '';
      _error = null;
      _contextWarning = null;
      _result = null;
      _draft = false;
      _retrying = false;
    });
    _seconds = 0;
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
    try {
      final first = formSpecUserPrompt(_desc.text, _name.text.trim());
      final warn = widget.requestWarning;
      if (warn != null) {
        // Uma ajuda, nunca um obstáculo: se falhar, gera-se sem aviso.
        setState(() => _checkingContext = true);
        final w = await warn(formSpecSystemPrompt(), first).catchError((Object _) => null);
        if (!mounted || cancel.cancelled) return;
        setState(() => _checkingContext = false);
        if (w != null) setState(() => _contextWarning = w);
      }
      final sent = widget.selectedCatalog ? formSpecTypesFor(_desc.text, local: widget.localCatalog).toSet() : null;
      var user = first;
      // Uma repetição, no máximo, com os erros localizados; se falhar outra vez, fica o rascunho (ou o erro).
      for (var attempt = 0; ; attempt++) {
        final text = await widget.generate(
          formSpecSystemPrompt(),
          user,
          onText: (t) {
            if (mounted) setState(() => _raw = t);
          },
          cancel: cancel,
        );
        if (!mounted || cancel.cancelled) return;
        FormSpecResult? r;
        List<String> errors;
        try {
          r = parseFormSpec(text, formName: _name.text.trim(), sentTypes: sent);
          errors = r.errors;
        } on FormSpecError catch (e) {
          if (attempt >= 1) rethrow;
          errors = [e.message];
        }
        if (errors.isEmpty || attempt >= 1) {
          setState(() {
            _result = r;
            _draft = errors.isNotEmpty;
            _retrying = false;
          });
          return;
        }
        setState(() {
          _retrying = true;
          _raw = '';
        });
        user = formSpecRetryPrompt(first, text, errors);
      }
    } catch (e) {
      if (mounted && !cancel.cancelled) setState(() => _error = '$e');
    } finally {
      _tick?.cancel();
      if (mounted) {
        setState(() {
          _cancel = null;
          _checkingContext = false;
          // O botão nunca volta a «Gerar» em silêncio (m5-ide-1-3-d8): sem formulário nem erro, diz-se porquê.
          if (_result == null && _error == null) {
            _error = cancel.cancelled
                ? tr('Interrompido.')
                : trf('O {0} terminou sem devolver o formulário. Tenta de novo.', [widget.engine]);
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final r = _result;
    return AlertDialog(
      title: Text(tr('Novo formulário a partir de descrição')),
      content: SizedBox(
        width: 620,
        child: CallbackShortcuts(
          bindings: {const SingleActivator(LogicalKeyboardKey.enter, control: true): _go},
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  trf('Descreve o ecrã: o {0} desenha-o e tu revês antes de o criar.', [widget.engine]),
                  style: TextStyle(color: c.textMuted),
                ),
                const SizedBox(height: IdeDims.gap16),
                TextField(
                  controller: _name,
                  enabled: !_busy,
                  decoration: InputDecoration(labelText: tr('Nome do formulário'), errorText: _nameError),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: IdeDims.gap12),
                TextField(
                  key: const ValueKey('descricao'),
                  controller: _desc,
                  enabled: !_busy,
                  autofocus: true,
                  minLines: 4,
                  maxLines: 8,
                  decoration: InputDecoration(
                    labelText: tr('Descrição'),
                    hintText: tr(
                      'Ex.: ecrã de inscrição num evento com nome, email, telefone, número de pessoas, '
                      'um interruptor "preciso de transporte" e um botão Inscrever que valida o email.',
                    ),
                    hintMaxLines: 4,
                    helperText: tr('Diz os campos, os botões e o que cada botão faz. Ctrl+Enter gera.'),
                    alignLabelWithHint: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                if (_retrying && _busy)
                  Padding(
                    padding: const EdgeInsets.only(top: IdeDims.gap12),
                    child: Text(
                      trf('O {0} errou: segunda tentativa, com os erros.', [widget.engine]),
                      style: TextStyle(color: c.textMuted),
                    ),
                  ),
                if (_checkingContext)
                  Padding(
                    padding: const EdgeInsets.only(top: IdeDims.gap12),
                    child: Text(
                      tr('A verificar o contexto do servidor…'),
                      key: const ValueKey('a-verificar-contexto'),
                      style: TextStyle(color: c.textMuted),
                    ),
                  ),
                if (_contextWarning != null)
                  IdeErrorText(_contextWarning!, key: const ValueKey('aviso-contexto'), warning: true),
                if (_busy || (_raw.isNotEmpty && r == null)) ..._progress(),
                if (_error != null) IdeErrorText(_error!),
                if (r != null) ..._summary(c, r),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        if (_busy)
          OutlinedButton(onPressed: () => _cancel?.cancel(), child: Text(tr('Parar')))
        else if (r == null)
          FilledButton(onPressed: _canGenerate ? _go : null, child: Text(tr('Gerar')))
        else ...[
          OutlinedButton(onPressed: _canGenerate ? _go : null, child: Text(tr('Gerar de novo'))),
          FilledButton(
            onPressed: _nameError != null ? null : () => Navigator.pop(context, r),
            child: Text(_draft ? tr('Criar o rascunho') : tr('Criar formulário')),
          ),
        ],
      ],
    );
  }

  /// A resposta a chegar (ou a que ficou, se não deu um formulário).
  List<Widget> _progress() => [
    const SizedBox(height: IdeDims.gap12),
    if (_busy) const Padding(padding: EdgeInsets.only(bottom: 6), child: LinearProgressIndicator(minHeight: 3)),
    if (_busy)
      Padding(
        key: const ValueKey('tempo-decorrido'),
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(trf('A gerar há {0} — o modelo local pode demorar vários minutos.', [_elapsed()])),
      ),
    SizedBox(height: 140, child: IdeCodeBox(text: _raw, reverse: true)),
  ];

  String _elapsed() {
    return '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}';
  }

  /// O que vai ser criado: contagens, a árvore dos componentes e os avisos.
  List<Widget> _summary(IdeColors c, FormSpecResult r) {
    final events = r.root.descendants.fold<int>(r.root.events.length, (a, k) => a + k.events.length);
    final counts = [
      r.componentCount == 1 ? tr('1 componente') : trf('{0} componentes', [r.componentCount]),
      events == 1 ? tr('1 procedimento de evento') : trf('{0} procedimentos de evento', [events]),
    ].join(', ');
    return [
      if (_draft) ...[
        const SizedBox(height: IdeDims.gap16),
        IdeErrorText(
          key: const ValueKey('rascunho-com-erros'),
          trf('O {0} errou duas vezes: isto é um rascunho. Revê os avisos antes de o criar.', [widget.engine]),
          warning: true,
        ),
      ],
      const SizedBox(height: IdeDims.gap16),
      Row(
        children: [
          Icon(Icons.check_circle_outline, size: IdeDims.icon, color: c.success),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$counts.',
              style: TextStyle(fontWeight: FontWeight.w600, color: c.text),
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 220),
        child: IdeCodeBox(text: formSpecOutline(r.root)),
      ),
      if (r.warnings.isNotEmpty) ...[
        IdeErrorText(
          r.warnings.length == 1
              ? tr('1 aviso (vai também para as Mensagens):')
              : trf('{0} avisos (vão também para as Mensagens):', ['${r.warnings.length}']),
          warning: true,
        ),
        const SizedBox(height: IdeDims.gap4),
        for (final w in r.warnings.take(8))
          Padding(
            padding: const EdgeInsets.only(left: 22, bottom: 2),
            child: Text(
              '• $w',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: IdeDims.font, color: c.textMuted),
            ),
          ),
        if (r.warnings.length > 8)
          Padding(
            padding: const EdgeInsets.only(left: 22),
            child: Text(
              trf('… e mais {0}.', [r.warnings.length - 8]),
              style: TextStyle(fontSize: IdeDims.font, color: c.textMuted),
            ),
          ),
      ],
    ];
  }
}
