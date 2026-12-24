// Editor de fluxogramas (lógica de um evento desenhada como ações, em vez de código): a
// paleta de ações à esquerda, o fluxograma ao centro (com os ramos Sim/Não lado a lado),
// as propriedades da ação escolhida à direita e, por baixo, o código Dart que vai ser gerado.
// O modelo e o gerador estão em lib/core/flow.dart.
//
// Teclado (com o foco no fluxograma): ↑/↓ escolhem a ação anterior/seguinte, Alt+↑/↓
// movem-na, Ctrl+D duplica, Del apaga, Esc tira a escolha. Fechar com alterações por
// guardar pede confirmação.
import 'dart:convert';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/flow.dart';
import '../core/meta.dart';
import '../core/model.dart';
import '../ide/code_highlight.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

Future<FlowEditorResult?> showFlowEditor(
  BuildContext context, {
  required CompModel form,
  required CompModel comp,
  required String event,
  required EventFlow flow,
  required List<String> forms,
  required String handler,
}) => showIdeDialog<FlowEditorResult>(
  context,
  (c) => Dialog(
    insetPadding: const EdgeInsets.all(24),
    clipBehavior: Clip.antiAlias,
    child: SizedBox(
      width: 1180,
      height: 760,
      child: FlowEditor(form: form, comp: comp, event: event, flow: flow, forms: forms, handler: handler),
    ),
  ),
);

IconData flowActionIcon(String id) => switch (id) {
  'message' => Icons.chat_bubble_outline,
  'snackbar' => Icons.notifications_none,
  'confirm' => Icons.help_outline,
  'pick' => Icons.checklist,
  'set' => Icons.tune,
  'validate' => Icons.rule,
  'if' => Icons.call_split,
  'wait' => Icons.hourglass_empty,
  'stop' => Icons.stop_circle_outlined,
  'form' => Icons.open_in_new,
  'close' => Icons.close,
  'dataset' => Icons.table_rows_outlined,
  'rest' => Icons.cloud_sync_outlined,
  'proc' => Icons.functions,
  _ => Icons.code,
};

/// Parâmetros iniciais de uma ação nova (os textos saem na língua do IDE).
Map<String, Object?> _defaults(String a) => switch (a) {
  'message' || 'snackbar' => {'text': flowText('')},
  'confirm' => {'title': flowText(tr('Confirmar')), 'text': flowText(tr('Tem a certeza?'))},
  'pick' => {'title': flowText(tr('Escolher')), 'items': '', 'prop': 'Text'},
  'if' => {'left': '', 'op': '==', 'right': flowText('')},
  'set' => {'value': flowText('')},
  'validate' => {'rule': 'obrigatório', 'message': flowText(tr('Campo obrigatório'))},
  'wait' => {'ms': 500},
  'form' => {'mode': 'show'},
  'dataset' => {'op': 'first'},
  'code' => {'code': ''},
  _ => {},
};

// Os valores guardados no .rform (==, vazio, first…) não mudam com a língua; o que se
// mostra nas listas, sim.

Map<String, String> _compareLabels() => {
  '==': tr('é igual a'),
  '!=': tr('é diferente de'),
  '<': tr('é menor que'),
  '<=': tr('é menor ou igual a'),
  '>': tr('é maior que'),
  '>=': tr('é maior ou igual a'),
  'vazio': tr('está vazio'),
  'preenchido': tr('está preenchido'),
  'contém': tr('contém'),
  'verdadeiro': tr('é verdadeiro'),
  'falso': tr('é falso'),
};

Map<String, String> _ruleLabels() => {
  'obrigatório': tr('Obrigatório (não pode ficar vazio)'),
  'email': tr('Email válido'),
  'número': tr('Número'),
};

Map<String, String> _dataSetLabels() => {
  'first': tr('Ir para o primeiro registo (first)'),
  'prior': tr('Registo anterior (prior)'),
  'next': tr('Registo seguinte (next)'),
  'last': tr('Ir para o último registo (last)'),
  'insert': tr('Novo registo (insert)'),
  'edit': tr('Editar o registo (edit)'),
  'post': tr('Gravar o registo (post)'),
  'cancel': tr('Cancelar a edição (cancel)'),
  'delete': tr('Apagar o registo (delete)'),
  'open': tr('Abrir (open)'),
  'refresh': tr('Atualizar (refresh)'),
};

/// O aviso de uma ação por completar, em palavras (a regra é [flowStepProblem], em
/// lib/core/flow.dart, a mesma do gerador); null se a ação está completa.
String? flowProblemText(FlowStep s, CompModel form) => switch (flowStepProblem(s, form)) {
  null => null,
  FlowProblem.component => tr('Falta escolher o componente.'),
  FlowProblem.property => tr('Falta escolher a propriedade.'),
  FlowProblem.field => tr('Falta escolher o campo a validar.'),
  FlowProblem.form => tr('Falta escolher o formulário.'),
  FlowProblem.dataSet => tr('Falta escolher o conjunto de dados.'),
  FlowProblem.dataSetOp => tr('Falta escolher a operação.'),
  FlowProblem.restRequest => tr('Falta escolher o TRESTRequest.'),
  FlowProblem.procName => tr('Falta o nome do procedimento.'),
  FlowProblem.condition => tr('Falta o valor a comparar (sem ele, a condição é sempre verdadeira).'),
  FlowProblem.items => tr('Faltam as opções da lista.'),
};

class FlowEditor extends StatefulWidget {
  const FlowEditor({
    super.key,
    required this.form,
    required this.comp,
    required this.event,
    required this.flow,
    required this.forms,
    required this.handler,
  });
  final CompModel form;
  final CompModel comp;
  final String event;
  final EventFlow flow;
  final List<String> forms;
  final String handler;

  @override
  State<FlowEditor> createState() => _FlowEditorState();
}

class _FlowEditorState extends State<FlowEditor> {
  late final EventFlow _flow = EventFlow([for (final s in widget.flow.steps) s.copy()]);
  late final bool _existed = widget.flow.steps.isNotEmpty;
  late final String _initial;
  FlowStep? _sel;

  /// Onde entra a próxima ação da paleta quando se tocou num "+" de um ramo.
  List<FlowStep>? _slot;

  final _canvasFocus = FocusNode(debugLabel: 'fluxograma');
  final _vScroll = ScrollController();
  final _hScroll = ScrollController();
  double _codeHeight = 170;

  static const _nodeWidth = 250.0;

  /// A chave do cartão de cada ação (para o trazer para a vista).
  final _nodeKeys = Expando<GlobalKey>();
  GlobalKey _nodeKey(FlowStep s) => _nodeKeys[s] ??= GlobalKey();

  @override
  void initState() {
    super.initState();
    _initial = jsonEncode(_flow.toJson()); // o estado à entrada, para saber se há alterações
    // Um fluxograma mais largo do que a área abre com o tronco ao centro, não com a margem.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _hScroll.hasClients) _hScroll.jumpTo(_hScroll.position.maxScrollExtent / 2);
    });
  }

  @override
  void dispose() {
    _canvasFocus.dispose();
    _vScroll.dispose();
    _hScroll.dispose();
    super.dispose();
  }

  bool get _dirty => jsonEncode(_flow.toJson()) != _initial;

  /// Traz a ação escolhida para a vista (depois de a pôr, mover ou escolher pelo teclado).
  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = _sel;
      final ctx = s == null ? null : _nodeKeys[s]?.currentContext;
      if (ctx == null) return;
      // Só desloca o que for preciso: uma vez para o fim ficar à vista, outra para o princípio.
      for (final policy in const [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        Scrollable.ensureVisible(ctx, alignmentPolicy: policy);
      }
    });
  }

  // ---------------------------------------------------------------- operações

  void _select(FlowStep? s) {
    _canvasFocus.requestFocus();
    setState(() {
      _sel = s;
      _slot = null;
    });
  }

  void _add(String action) {
    final s = FlowStep(action, _defaults(action));
    _canvasFocus.requestFocus(); // a seguir, as setas e o Del já são do fluxograma
    setState(() {
      final into = _slot;
      if (into != null) {
        into.add(s);
      } else if (_sel != null) {
        final l = _flow.listOf(_sel!)!;
        l.insert(l.indexWhere((x) => identical(x, _sel)) + 1, s);
      } else {
        _flow.steps.add(s);
      }
      _sel = s;
      _slot = null;
    });
    _reveal();
  }

  void _move(int delta) {
    final s = _sel;
    if (s == null) return;
    final l = _flow.listOf(s)!;
    final i = l.indexWhere((x) => identical(x, s));
    final j = i + delta;
    if (j < 0 || j >= l.length) return;
    setState(() {
      l
        ..removeAt(i)
        ..insert(j, s);
    });
    _reveal();
  }

  void _delete() {
    final s = _sel;
    if (s == null) return;
    final all = _flow.all.toList();
    final at = all.indexWhere((x) => identical(x, s));
    setState(() {
      _flow.listOf(s)!.removeWhere((x) => identical(x, s));
      // A escolha passa para a ação que ficou no mesmo sítio (ou para a anterior).
      final rest = _flow.all.toList();
      _sel = rest.isEmpty ? null : rest[at.clamp(0, rest.length - 1)];
    });
    _reveal();
  }

  void _duplicate() {
    final s = _sel;
    if (s == null) return;
    final l = _flow.listOf(s)!;
    final c = s.copy();
    setState(() {
      l.insert(l.indexWhere((x) => identical(x, s)) + 1, c);
      _sel = c;
    });
    _reveal();
  }

  /// ↑/↓: a ação anterior/seguinte, pela ordem em que correm.
  void _selectRelative(int delta) {
    final all = _flow.all.toList();
    if (all.isEmpty) return;
    final i = all.indexWhere((x) => identical(x, _sel));
    _select(all[i < 0 ? (delta > 0 ? 0 : all.length - 1) : (i + delta).clamp(0, all.length - 1)]);
    _reveal();
  }

  KeyEventResult _onCanvasKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    final kb = HardwareKeyboard.instance;
    if (k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.arrowUp) {
      final d = k == LogicalKeyboardKey.arrowDown ? 1 : -1;
      kb.isAltPressed ? _move(d) : _selectRelative(d);
      return KeyEventResult.handled;
    }
    if (_sel == null && _slot == null) return KeyEventResult.ignored;
    if (k == LogicalKeyboardKey.escape) {
      _select(null);
      return KeyEventResult.handled;
    }
    if (_sel == null) return KeyEventResult.ignored;
    if (k == LogicalKeyboardKey.delete || k == LogicalKeyboardKey.backspace) {
      _delete();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.keyD && kb.isControlPressed) {
      _duplicate();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Cancelar, Esc ou clicar fora: com alterações, pergunta antes de as deitar fora.
  Future<void> _cancel() async {
    if (_dirty) {
      final discard = await showIdeDialog<bool>(
        context,
        (c) => AlertDialog(
          icon: Icon(Icons.account_tree_outlined, size: 28, color: IdeColors.of(c).accent),
          title: Text(tr('Descartar as alterações?')),
          content: SizedBox(
            width: 340,
            child: Text(
              tr('O fluxograma foi alterado. Se saíres agora, as alterações perdem-se.'),
              textAlign: TextAlign.center,
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Descartar'))),
            FilledButton(
              autofocus: true,
              onPressed: () => Navigator.pop(c, false),
              child: Text(tr('Continuar a editar')),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
    }
    Navigator.pop(context);
  }

  // ---------------------------------------------------------------- construção

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    // O código é calculado uma vez por reconstrução: serve a pré-visualização e a verificação.
    final body = flowToDart(_flow, widget.form, indent: '  ');
    final code = 'Future<void> ${widget.handler}(TComponent sender) async {\n$body}';
    final errors = parseString(content: 'class X {\n$code\n}\n', throwIfDiagnostics: false).errors;
    final syntaxError = errors.isEmpty ? null : errors.first.message;
    final problems = [
      for (final s in _flow.all)
        if (flowStepProblem(s, widget.form) != null) s,
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: LayoutBuilder(
        builder: (context, cons) {
          // Em janelas pequenas os painéis laterais encolhem para o fluxograma caber.
          final narrow = cons.maxWidth < 1000;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(c),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: narrow ? 196 : 220, child: _palette(c)),
                    VerticalDivider(width: 1, color: c.border),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, mid) {
                          final codeHeight = _codeHeight.clamp(64.0, (mid.maxHeight - 140).clamp(64.0, 480.0));
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _canvas(c)),
                              ColoredBox(
                                color: c.workspace,
                                child: IdeSplitter(
                                  axis: Axis.vertical,
                                  onDrag: (d) => setState(() => _codeHeight = (codeHeight - d).clamp(64.0, 480.0)),
                                ),
                              ),
                              SizedBox(height: codeHeight, child: _codePanel(c, code, syntaxError)),
                            ],
                          );
                        },
                      ),
                    ),
                    VerticalDivider(width: 1, color: c.border),
                    SizedBox(width: narrow ? 264 : 320, child: _props(c)),
                  ],
                ),
              ),
              _footer(c, problems.length),
            ],
          );
        },
      ),
    );
  }

  Widget _header(IdeColors c) {
    final who = widget.comp.isRoot ? widget.form.name : widget.comp.name;
    return Container(
      decoration: BoxDecoration(
        color: c.header,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap16, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.account_tree_outlined, size: IdeDims.iconLarge, color: c.accent),
          const SizedBox(width: IdeDims.gap8),
          Text(
            trf('Fluxograma de {0}', ['$who.${widget.event}']),
            style: TextStyle(fontSize: IdeDims.fontLarge, fontWeight: FontWeight.w600, color: c.text),
          ),
          const SizedBox(width: IdeDims.gap12),
          Expanded(
            child: Text(
              '→ ${widget.handler}(sender)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: c.textMuted, fontFamily: IdeDims.monoFont, fontSize: IdeDims.font),
            ),
          ),
        ],
      ),
    );
  }

  Widget _footer(IdeColors c, int problems) {
    final empty = _flow.steps.isEmpty;
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap16, vertical: 10),
      child: Row(
        children: [
          // Numa janela estreita este lado desliza; Cancelar e OK ficam sempre à vista.
          Expanded(
            child: IdeOverflowRow(
              children: [
                if (_existed)
                  Tooltip(
                    message: tr('O evento fica sem procedimento. Ctrl+Z no IDE desfaz.'),
                    child: TextButton.icon(
                      onPressed: () => Navigator.pop(context, FlowEditorResult(_flow, remove: true)),
                      icon: Icon(Icons.delete_outline, size: IdeDims.icon),
                      label: Text(tr('Tirar o fluxograma')),
                    ),
                  ),
                Tooltip(
                  message: tr('Escreve este código na unidade: o evento deixa de ser um fluxograma.'),
                  child: TextButton.icon(
                    onPressed: empty ? null : () => Navigator.pop(context, FlowEditorResult(_flow, toCode: true)),
                    icon: Icon(Icons.code, size: IdeDims.icon),
                    label: Text(tr('Passar a código')),
                  ),
                ),
                if (problems > 0) ...[
                  const SizedBox(width: IdeDims.gap12),
                  Icon(Icons.warning_amber_outlined, size: IdeDims.icon, color: c.warning),
                  const SizedBox(width: 6),
                  Text(
                    problems == 1 ? tr('1 ação por completar') : trf('{0} ações por completar', [problems]),
                    style: TextStyle(fontSize: IdeDims.font, fontWeight: FontWeight.w600, color: c.warning),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: IdeDims.gap8),
          TextButton(onPressed: _cancel, child: Text(tr('Cancelar'))),
          const SizedBox(width: IdeDims.gap8),
          Tooltip(
            message: empty ? tr('Põe pelo menos uma ação no fluxograma.') : '',
            child: FilledButton(
              onPressed: empty ? null : () => Navigator.pop(context, FlowEditorResult(_flow)),
              child: Text(tr('OK')),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- paleta

  Widget _palette(IdeColors c) {
    final groups = <String, List<FlowAction>>{};
    for (final a in flowActionList) {
      (groups[a.group] ??= []).add(a);
    }
    final target = _slot != null
        ? tr('Clica numa ação para a pôr no ramo escolhido.')
        : _sel != null
        ? tr('Clica numa ação para a pôr a seguir à escolhida.')
        : tr('Clica numa ação para a pôr no fim.');
    return ColoredBox(
      color: c.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(IdeDims.gap12, IdeDims.gap8, IdeDims.gap12, IdeDims.gap8),
            decoration: BoxDecoration(
              color: _slot != null ? c.selection : c.surfaceAlt,
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    _slot != null ? Icons.subdirectory_arrow_right : Icons.info_outline,
                    size: IdeDims.iconSmall,
                    color: _slot != null ? c.accent : c.textMuted,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    target,
                    style: TextStyle(color: _slot != null ? c.text : c.textMuted, fontSize: IdeDims.font, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: IdeDims.gap8),
              children: [
                for (final g in groups.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(IdeDims.gap12, IdeDims.gap12, IdeDims.gap12, IdeDims.gap4),
                    child: Text(
                      tr(g.key).toUpperCase(),
                      style: TextStyle(
                        color: c.textMuted,
                        fontSize: IdeDims.fontSmall,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  for (final a in g.value)
                    _PaletteItem(key: ValueKey('acao-${a.id}'), action: a, onTap: () => _add(a.id)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- desenho

  Widget _canvas(IdeColors c) {
    final who = widget.comp.isRoot ? widget.form.name : widget.comp.name;
    return Focus(
      focusNode: _canvasFocus,
      onKeyEvent: _onCanvasKey,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _select(null), // clicar no fundo tira a escolha
        child: ColoredBox(
          color: c.workspace,
          child: LayoutBuilder(
            builder: (context, cons) => ScrollConfiguration(
              // As duas barras são postas à mão, para ficarem nas margens da área.
              behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
              child: Scrollbar(
                controller: _vScroll,
                thumbVisibility: true,
                child: Scrollbar(
                  controller: _hScroll,
                  thumbVisibility: true,
                  notificationPredicate: (n) => n.depth == 1,
                  child: SingleChildScrollView(
                    controller: _vScroll,
                    child: SingleChildScrollView(
                      controller: _hScroll,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.all(IdeDims.gap16),
                      child: ConstrainedBox(
                        // Mais estreito do que a área: fica centrado.
                        constraints: BoxConstraints(minWidth: (cons.maxWidth - 2 * IdeDims.gap16).clamp(0.0, 4000.0)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _pill(c, '$who.${widget.event}', Icons.play_arrow),
                            _connector(c),
                            _list(c, _flow.steps, root: true),
                            _pill(c, tr('Fim'), Icons.flag_outlined),
                            if (_flow.steps.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: IdeDims.gap24),
                                child: SizedBox(
                                  width: 300,
                                  child: IdeEmptyState(
                                    icon: Icons.account_tree_outlined,
                                    title: tr('Ainda não há ações'),
                                    text: tr(
                                      'Clica numa ação da lista à esquerda para começar. Depois, o "+" de cada ramo diz onde entra a seguinte.',
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(IdeColors c, String text, IconData icon) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    decoration: BoxDecoration(
      color: c.surfaceAlt,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: c.borderStrong),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: IdeDims.icon, color: c.textMuted),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(color: c.text)),
      ],
    ),
  );

  Widget _connector(IdeColors c, [double height = 16]) => Container(width: 2, height: height, color: c.borderStrong);

  /// As ações de uma lista (o fluxograma ou um ramo), com o "+" no fim.
  Widget _list(IdeColors c, List<FlowStep> steps, {bool root = false}) {
    final slotOn = identical(_slot, steps);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final s in steps) ...[_node(c, s), _connector(c)],
        Tooltip(
          message: tr('Pôr aqui a próxima ação da paleta'),
          child: InkWell(
            onTap: () {
              _canvasFocus.requestFocus();
              setState(() {
                _slot = slotOn ? null : steps;
                _sel = null;
              });
            },
            customBorder: const CircleBorder(),
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: slotOn ? c.accent : c.surface,
                border: Border.all(color: slotOn ? c.accent : c.borderStrong),
              ),
              child: Icon(Icons.add, size: IdeDims.iconSmall, color: slotOn ? c.onAccent : c.textMuted),
            ),
          ),
        ),
        if (root) _connector(c),
      ],
    );
  }

  Widget _node(IdeColors c, FlowStep s) {
    final card = _NodeCard(
      key: _nodeKey(s),
      step: s,
      width: _nodeWidth,
      selected: identical(s, _sel),
      problem: flowProblemText(s, widget.form),
      onTap: () => _select(s),
    );
    final br = s.def.branches;
    if (br == null) return card;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        card,
        _connector(c, 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap4),
          decoration: BoxDecoration(
            color: c.surface.withValues(alpha: 0.35),
            border: Border.all(color: c.borderStrong.withValues(alpha: 0.6)),
            borderRadius: BorderRadius.circular(IdeDims.radiusLarge),
          ),
          // Os dois ramos ficam da mesma altura: a linha de cada um desce até ao fundo da
          // caixa, onde voltam a juntar-se.
          child: IntrinsicHeight(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [_branch(c, br.$1, s.yes, c.success), _branch(c, br.$2, s.no, c.error)],
            ),
          ),
        ),
      ],
    );
  }

  Widget _branch(IdeColors c, String label, List<FlowStep> steps, Color color) {
    // Um ramo que acaba em "Parar aqui" ou "Fechar" não volta a juntar-se ao resto.
    final ends = steps.isNotEmpty && const {'stop', 'close'}.contains(steps.last.action);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8),
      child: Column(
        children: [
          _connector(c, 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8, vertical: 2),
            decoration: BoxDecoration(
              color: Color.alphaBlend(color.withValues(alpha: 0.16), c.surface),
              border: Border.all(color: color.withValues(alpha: 0.5)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              tr(label),
              style: TextStyle(color: color, fontSize: IdeDims.fontSmall, fontWeight: FontWeight.w600),
            ),
          ),
          _connector(c, 12),
          _list(c, steps),
          Expanded(
            child: ends
                ? const SizedBox(height: IdeDims.gap8)
                : ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: IdeDims.gap8),
                    child: Container(width: 2, color: c.borderStrong),
                  ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- código gerado

  Widget _codePanel(IdeColors c, String code, String? syntaxError) {
    final style = TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.font, height: 1.35, color: c.text);
    final span = DartCodeController(text: code).buildTextSpan(context: context, style: style, withComposing: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: IdeDims.row,
          padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8),
          decoration: BoxDecoration(
            color: c.surfaceAlt,
            border: Border(
              top: BorderSide(color: c.border),
              bottom: BorderSide(color: c.line),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.lock_outline, size: 13, color: c.textMuted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  tr('Código gerado (no .g.dart)'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: c.textMuted, fontSize: IdeDims.font),
                ),
              ),
              if (syntaxError != null) ...[
                const SizedBox(width: IdeDims.gap12),
                Icon(Icons.error_outline, size: IdeDims.iconSmall, color: c.error),
                const SizedBox(width: IdeDims.gap4),
                Expanded(
                  flex: 3,
                  child: Text(
                    trf('Erro de sintaxe: {0}', [syntaxError]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.error, fontSize: IdeDims.font, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: c.readOnlyBg,
            child: SingleChildScrollView(
              primary: false,
              child: SingleChildScrollView(
                primary: false,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(IdeDims.gap8),
                child: SelectableText.rich(span, style: style),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------- propriedades

  Iterable<CompModel> get _comps => widget.form.descendants;

  /// Expressões que se podem inserir (componente.propriedade).
  late final List<String> _exprs = [
    for (final m in _comps)
      if (!m.meta.nonVisual)
        for (final pd in m.meta.props)
          if (!pd.designOnly &&
              const {'Caption', 'Text', 'ItemIndex', 'Checked', 'Position', 'Value', 'Date'}.contains(pd.key))
            '${fieldName(m.name)}.${pd.dart}',
    for (final m in _comps)
      if (const {'TEdit', 'TMemo', 'TComboBox', 'TDBEdit'}.contains(m.type)) '${fieldName(m.name)}.text',
  ]..sort();

  void _set(String k, Object? v) => setState(() => _sel!.p[k] = v);

  Widget _props(IdeColors c) {
    final s = _sel;
    if (s == null) {
      return ColoredBox(
        color: c.surface,
        child: Align(
          alignment: const Alignment(0, -0.5),
          child: IdeEmptyState(
            icon: Icons.tune,
            title: tr('Nenhuma ação escolhida'),
            text: tr(
              'Escolhe uma ação no fluxograma para ver as propriedades. Os textos aceitam {expressão}, por ex. "Olá, {editNome.text}".',
            ),
          ),
        ),
      );
    }
    final problem = flowProblemText(s, widget.form);
    return ColoredBox(
      color: c.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _propsHeader(c, s),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(IdeDims.gap12),
              children: [
                if (problem != null)
                  IdeErrorText(problem, warning: true, padding: const EdgeInsets.only(bottom: IdeDims.gap12)),
                for (final f in _actionFields(s))
                  Padding(
                    padding: const EdgeInsets.only(bottom: IdeDims.gap12),
                    child: f,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// O nome da ação escolhida e os botões de a mover, duplicar e apagar.
  Widget _propsHeader(IdeColors c, FlowStep s) {
    final l = _flow.listOf(s)!;
    final i = l.indexWhere((x) => identical(x, s));
    return Container(
      height: 34,
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      padding: const EdgeInsets.only(left: IdeDims.gap12, right: IdeDims.gap4),
      child: Row(
        children: [
          Icon(flowActionIcon(s.action), size: IdeDims.icon, color: c.accent),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              tr(s.def.label),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w600, color: c.text),
            ),
          ),
          SmallIconButton(
            icon: Icons.arrow_upward,
            size: IdeDims.icon,
            tooltip: tr('Subir (Alt+↑)'),
            onPressed: i > 0 ? () => _move(-1) : null,
          ),
          SmallIconButton(
            icon: Icons.arrow_downward,
            size: IdeDims.icon,
            tooltip: tr('Descer (Alt+↓)'),
            onPressed: i < l.length - 1 ? () => _move(1) : null,
          ),
          SmallIconButton(
            icon: Icons.copy,
            size: IdeDims.icon,
            tooltip: tr('Duplicar (Ctrl+D)'),
            onPressed: _duplicate,
          ),
          SmallIconButton(
            key: const ValueKey('apagar-acao'),
            icon: Icons.delete_outline,
            size: IdeDims.icon,
            tooltip: tr('Apagar (Del)'),
            onPressed: _delete,
          ),
        ],
      ),
    );
  }

  // Pequenos construtores dos campos, para cada ação ficar em poucas linhas.

  Widget _value(FlowStep s, String key, String label) => _ValueField(
    key: ValueKey((key, s)),
    id: key,
    label: label,
    raw: s.p[key],
    exprs: _exprs,
    onChanged: (v) => _set(key, v),
  );

  Widget _drop(
    FlowStep s,
    String key,
    String label,
    List<String> options, {
    String fallback = '',
    Map<String, String>? labels,
  }) => _Drop(
    id: key,
    label: label,
    value: '${s.p[key] ?? fallback}',
    options: options,
    labels: labels,
    onChanged: (v) => _set(key, v),
  );

  /// Lista dos componentes do formulário que servem ([ok]); o atual fica mesmo que já não sirva.
  Widget _compPick(FlowStep s, String label, bool Function(CompModel) ok) {
    final opts = [
      for (final m in _comps)
        if (ok(m)) m.name,
    ];
    final cur = '${s.p['comp'] ?? ''}';
    return _drop(s, 'comp', label, ['', ...opts, if (cur.isNotEmpty && !opts.contains(cur)) cur]);
  }

  List<Widget> _actionFields(FlowStep s) {
    final p = s.p;
    return switch (s.action) {
      'message' || 'snackbar' => [_value(s, 'text', tr('Texto'))],
      'confirm' => [_value(s, 'title', tr('Título')), _value(s, 'text', tr('Pergunta'))],
      'pick' => _pickFields(s),
      'if' => _ifFields(s),
      'set' => _setFields(s),
      'validate' => [
        _compPick(s, tr('Campo'), (m) => const {'TEdit', 'TMemo', 'TDBEdit'}.contains(m.type)),
        _drop(s, 'rule', tr('Regra'), flowValidateRules, fallback: 'obrigatório', labels: _ruleLabels()),
        _value(s, 'message', tr('Mensagem de erro')),
      ],
      'wait' => [
        _TextBox(
          key: ValueKey(('ms', s)),
          id: 'ms',
          label: tr('Milissegundos'),
          text: '${p['ms'] ?? 500}',
          digitsOnly: true,
          onChanged: (v) => _set('ms', int.tryParse(v.trim()) ?? 0),
        ),
      ],
      'form' => [
        _drop(s, 'form', tr('Formulário'), ['', ...widget.forms]),
        _drop(
          s,
          'mode',
          tr('Como'),
          flowFormModes,
          fallback: 'show',
          labels: {'show': tr('Mostrar'), 'modal': tr('Modal (espera que feche)'), 'replace': tr('Substituir este')},
        ),
      ],
      'dataset' => [
        _compPick(s, tr('Conjunto de dados'), (m) => compIsA(m.type, 'TDataSet')),
        _drop(s, 'op', tr('Operação'), flowDataSetOps, fallback: 'first', labels: _dataSetLabels()),
      ],
      'rest' => [
        _compPick(s, 'TRESTRequest', (m) => m.type == 'TRESTRequest'),
        IdeNote(tr('No ramo Erro, restRequest.lastError diz o que falhou.')),
      ],
      'proc' => [
        _TextBox(
          key: ValueKey(('name', s)),
          id: 'name',
          label: tr('Nome do procedimento'),
          text: '${p['name'] ?? ''}',
          mono: true,
          onChanged: (v) => _set('name', v.trim()),
        ),
        IdeNote(
          tr('Ao gravar o fluxograma, o esqueleto Future<void> nome(TComponent sender) async aparece na unidade.'),
        ),
      ],
      'code' => [
        _TextBox(
          key: ValueKey(('code', s)),
          id: 'code',
          label: tr('Código Dart'),
          text: '${p['code'] ?? ''}',
          mono: true,
          lines: 12,
          onChanged: (v) => _set('code', v),
        ),
      ],
      _ => [IdeNote(tr('Esta ação não tem propriedades.'))],
    };
  }

  /// "Escolher numa lista": o título, as opções (uma por linha, sempre texto) e a propriedade de texto
  /// que recebe a escolha.
  List<Widget> _pickFields(FlowStep s) {
    final m = widget.form.find('${s.p['comp'] ?? ''}');
    final props = [
      if (m != null)
        for (final pd in m.meta.props)
          if (!pd.designOnly && pd.type == PType.string) pd.key,
    ];
    return [
      _value(s, 'title', tr('Título')),
      _TextBox(
        key: ValueKey(('items', s)),
        id: 'items',
        label: tr('Opções (uma por linha)'),
        text: '${s.p['items'] ?? ''}',
        lines: 5,
        onChanged: (v) => _set('items', v),
      ),
      _compPick(s, tr('Guardar a escolha em'), (m) => !m.meta.nonVisual),
      _drop(s, 'prop', tr('Propriedade de texto'), ['', ...props], fallback: 'Text'),
    ];
  }

  /// "Condição": [valor] [comparação] [com], ou a condição escrita em Dart.
  List<Widget> _ifFields(FlowStep s) {
    final p = s.p;
    final free = '${p['expr'] ?? ''}'.isNotEmpty;
    return [
      _CheckRow(
        label: tr('Escrever a condição em Dart'),
        value: free,
        onChanged: (v) => _set('expr', v ? flowCondition(p) : ''),
      ),
      if (free)
        _TextBox(
          key: ValueKey(('expr', s)),
          id: 'expr',
          label: tr('Condição'),
          text: '${p['expr']}',
          mono: true,
          exprs: _exprs,
          onChanged: (v) => _set('expr', v.isEmpty ? 'true' : v),
        )
      else ...[
        _TextBox(
          key: ValueKey(('left', s)),
          id: 'left',
          label: tr('Valor (expressão)'),
          text: '${p['left'] ?? ''}',
          mono: true,
          exprs: _exprs,
          onChanged: (v) => _set('left', v),
        ),
        _drop(s, 'op', tr('Comparação'), flowCompareOps, fallback: '==', labels: _compareLabels()),
        if (!const {'vazio', 'preenchido', 'verdadeiro', 'falso'}.contains(p['op']))
          _value(s, 'right', tr('Comparar com')),
      ],
    ];
  }

  /// "Mudar propriedade": componente, propriedade e o valor conforme o tipo dela.
  List<Widget> _setFields(FlowStep s) {
    final p = s.p;
    final m = widget.form.find('${p['comp'] ?? ''}');
    final props = [
      if (m != null)
        for (final pd in m.meta.props)
          if (!pd.designOnly && pd.type != PType.anchors && pd.type != PType.component && pd.type != PType.picture)
            pd.key,
    ];
    final pd = m?.meta.prop('${p['prop'] ?? ''}');
    return [
      _compPick(s, tr('Componente'), (m) => !m.meta.nonVisual),
      _drop(s, 'prop', tr('Propriedade'), ['', ...props]),
      if (pd != null) _propValue(s, pd),
    ];
  }

  /// O valor de "Mudar propriedade", conforme o tipo da propriedade.
  Widget _propValue(FlowStep s, PropDesc pd) {
    final raw = s.p['value'];
    final isExpr = raw is Map && raw['t'] == 'expr';
    final lit = raw is Map ? raw['v'] : raw;
    if (pd.type == PType.string || isExpr) {
      return _ValueField(
        key: ValueKey(('value', s, pd.key)),
        id: 'value',
        label: tr('Valor'),
        raw: raw,
        exprs: _exprs,
        onChanged: (v) => _set('value', v),
      );
    }
    final Widget editor = switch (pd.type) {
      PType.boolean => _Drop(
        id: 'value',
        label: tr('Valor'),
        value: lit == true ? 'True' : 'False',
        options: const ['False', 'True'],
        onChanged: (v) => _set('value', v == 'True'),
      ),
      PType.enumeration => _Drop(
        id: 'value',
        label: tr('Valor'),
        value: '${lit ?? pd.def}',
        options: radEnumNames[pd.enumType]!,
        onChanged: (v) => _set('value', v),
      ),
      PType.integer || PType.number => _TextBox(
        key: ValueKey(('value', s, pd.key)),
        id: 'value',
        label: tr('Valor'),
        text: '${lit ?? pd.def}',
        onChanged: (v) => _set('value', parseFiniteNumber(v) ?? 0),
      ),
      PType.strings => _TextBox(
        key: ValueKey(('value', s, pd.key)),
        id: 'value',
        label: tr('Valor (uma linha por item)'),
        text: (lit is List ? lit : const []).join('\n'),
        lines: 6,
        onChanged: (v) => _set('value', v.isEmpty ? <String>[] : v.split('\n')),
      ),
      _ => _TextBox(
        key: ValueKey(('value', s, pd.key)),
        id: 'value',
        label: pd.type == PType.color ? tr('Cor (clRed, clPrimary ou #RRGGBB)') : tr('Valor'),
        text: '${lit ?? ''}',
        onChanged: (v) => _set('value', v.trim()),
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        editor,
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _set('value', flowExpr('$lit')),
            icon: Icon(Icons.data_object, size: IdeDims.icon),
            label: Text(tr('Usar uma expressão')),
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Peças do desenho
// -----------------------------------------------------------------------------

/// Uma ação na lista da paleta.
class _PaletteItem extends StatelessWidget {
  const _PaletteItem({super.key, required this.action, required this.onTap});
  final FlowAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return IdeHover(
      cursor: SystemMouseCursors.click,
      builder: (context, hovered) => InkWell(
        onTap: onTap,
        hoverColor: Colors.transparent,
        child: Container(
          height: IdeDims.toolButton,
          color: hovered ? c.hover : null,
          padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap12),
          child: Row(
            children: [
              Icon(flowActionIcon(action.id), size: IdeDims.icon, color: c.icon),
              const SizedBox(width: IdeDims.gap8),
              Expanded(
                child: Text(
                  tr(action.label),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: IdeDims.fontLarge, color: c.text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// O cartão de uma ação no fluxograma: ícone, nome, resumo e o aviso do que lhe falta.
class _NodeCard extends StatelessWidget {
  const _NodeCard({
    super.key,
    required this.step,
    required this.width,
    required this.selected,
    required this.onTap,
    this.problem,
  });
  final FlowStep step;
  final double width;
  final bool selected;
  final String? problem;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final summary = flowSummary(step, lang: ideLanguage.value);
    return IdeHover(
      cursor: SystemMouseCursors.click,
      builder: (context, hovered) => InkWell(
        onTap: onTap,
        hoverColor: Colors.transparent,
        borderRadius: BorderRadius.circular(IdeDims.radiusLarge),
        child: Container(
          width: width,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: IdeDims.gap8),
          decoration: BoxDecoration(
            color: selected ? c.selection : c.surface,
            borderRadius: BorderRadius.circular(IdeDims.radiusLarge),
            border: Border.all(color: selected ? c.accent : (hovered ? c.borderStrong : c.border)),
            // O contorno do escolhido engrossa para fora: o conteúdo não se desloca.
            boxShadow: [if (selected) BoxShadow(color: c.accent, spreadRadius: 1)],
          ),
          child: Row(
            children: [
              Icon(flowActionIcon(step.action), size: IdeDims.iconLarge, color: selected ? c.accent : c.icon),
              const SizedBox(width: IdeDims.gap8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(step.def.label),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: IdeDims.fontLarge, fontWeight: FontWeight.w600, color: c.text),
                    ),
                    if (summary.isNotEmpty)
                      Text(
                        summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: c.textMuted, fontSize: IdeDims.fontSmall, fontFamily: IdeDims.monoFont),
                      ),
                  ],
                ),
              ),
              if (problem != null)
                Tooltip(
                  message: problem,
                  child: Padding(
                    padding: const EdgeInsets.only(left: IdeDims.gap4),
                    child: Icon(Icons.warning_amber_outlined, size: IdeDims.iconTool, color: c.warning),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Campos do painel de propriedades
// -----------------------------------------------------------------------------

/// Uma caixa de verificação com o texto ao lado (linha inteira clicável).
class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.label, required this.value, required this.onChanged});
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => onChanged(!value),
    borderRadius: BorderRadius.circular(IdeDims.radius),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: IdeDims.gap2),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Checkbox(value: value, onChanged: (v) => onChanged(v ?? false)),
          ),
          const SizedBox(width: IdeDims.gap8),
          Expanded(
            child: Text(label, style: TextStyle(color: IdeColors.of(context).text)),
          ),
        ],
      ),
    ),
  );
}

class _Drop extends StatelessWidget {
  const _Drop({
    required this.id,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.labels,
  });

  /// O parâmetro da ação (para as chaves dos testes: `campo-<id>`).
  final String id;
  final String label;
  final String value;
  final List<String> options;
  final Map<String, String>? labels;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return DropdownButtonFormField<String>(
      key: ValueKey(('campo-$id', label, value)),
      initialValue: options.contains(value) ? value : null,
      isExpanded: true,
      style: TextStyle(fontFamily: IdeDims.uiFont, fontSize: IdeDims.fontLarge, color: c.text),
      decoration: InputDecoration(labelText: label, isDense: true),
      items: [
        for (final o in options)
          DropdownMenuItem(
            value: o,
            child: Text(
              o.isEmpty ? tr('(escolher)') : (labels?[o] ?? o),
              overflow: TextOverflow.ellipsis,
              style: o.isEmpty ? TextStyle(color: c.textMuted) : null,
            ),
          ),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}

class _TextBox extends StatefulWidget {
  const _TextBox({
    super.key,
    required this.id,
    required this.text,
    required this.onChanged,
    this.label,
    this.hint,
    this.helper,
    this.mono = false,
    this.digitsOnly = false,
    this.lines = 1,
    this.exprs,
  });

  /// O parâmetro da ação: a caixa de texto fica com a chave `campo-<id>`.
  final String id;
  final String? label;
  final String? hint;
  final String? helper;
  final String text;
  final ValueChanged<String> onChanged;
  final bool mono;
  final bool digitsOnly;
  final int lines;

  /// Se vier, aparece um menu para inserir uma expressão (componente.propriedade).
  final List<String>? exprs;

  @override
  State<_TextBox> createState() => _TextBoxState();
}

class _TextBoxState extends State<_TextBox> {
  late final TextEditingController _tc = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  void _insert(String s) {
    final sel = _tc.selection;
    final at = sel.isValid ? sel.start : _tc.text.length;
    final end = sel.isValid ? sel.end : _tc.text.length;
    _tc.value = TextEditingValue(
      text: _tc.text.replaceRange(at, end, s),
      selection: TextSelection.collapsed(offset: at + s.length),
    );
    widget.onChanged(_tc.text);
  }

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final ex = widget.exprs;
    return TextField(
      key: ValueKey('campo-${widget.id}'),
      controller: _tc,
      minLines: widget.lines,
      maxLines: widget.lines == 1 ? 1 : widget.lines + 6,
      keyboardType: widget.digitsOnly ? TextInputType.number : null,
      inputFormatters: widget.digitsOnly ? [FilteringTextInputFormatter.digitsOnly] : null,
      style: TextStyle(
        fontFamily: widget.mono ? IdeDims.monoFont : IdeDims.uiFont,
        fontSize: IdeDims.fontLarge,
        color: c.text,
      ),
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        helperText: widget.helper,
        helperMaxLines: 2,
        alignLabelWithHint: widget.lines > 1,
        isDense: true,
        suffixIconConstraints: const BoxConstraints(minWidth: 34, maxHeight: 28),
        suffixIcon: ex == null || ex.isEmpty
            ? null
            : PopupMenuButton<String>(
                tooltip: tr('Inserir componente.propriedade'),
                padding: EdgeInsets.zero,
                icon: Icon(Icons.data_object, size: IdeDims.icon, color: c.icon),
                onSelected: _insert,
                itemBuilder: (_) => [for (final e in ex) PopupMenuItem(value: e, height: 28, child: Text(e))],
              ),
      ),
      onChanged: widget.onChanged,
    );
  }
}

/// Um valor que pode ser texto (com {expressão}) ou uma expressão Dart.
class _ValueField extends StatefulWidget {
  const _ValueField({
    super.key,
    required this.id,
    required this.label,
    required this.raw,
    required this.onChanged,
    this.exprs = const [],
  });
  final String id;
  final String label;
  final Object? raw;
  final List<String> exprs;
  final ValueChanged<Map<String, Object?>> onChanged;

  @override
  State<_ValueField> createState() => _ValueFieldState();
}

class _ValueFieldState extends State<_ValueField> {
  late bool _expr = flowValue(widget.raw).expr;
  late String _v = flowValue(widget.raw).v;

  void _emit() => widget.onChanged(_expr ? flowExpr(_v) : flowText(_v));

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final segText = TextStyle(fontFamily: IdeDims.uiFont, fontSize: IdeDims.fontSmall);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.label,
                style: TextStyle(color: c.textMuted, fontSize: IdeDims.font, fontWeight: FontWeight.w600),
              ),
            ),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              style: ButtonStyle(
                visualDensity: const VisualDensity(horizontal: -3, vertical: -3),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: WidgetStatePropertyAll(segText),
                padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: IdeDims.gap8)),
              ),
              segments: [
                ButtonSegment(value: false, label: Text(tr('Texto'))),
                ButtonSegment(value: true, label: Text(tr('Expressão'))),
              ],
              selected: {_expr},
              onSelectionChanged: (s) {
                setState(() => _expr = s.first);
                _emit();
              },
            ),
          ],
        ),
        const SizedBox(height: IdeDims.gap4),
        _TextBox(
          id: widget.id,
          hint: _expr ? 'editNome.text' : tr('Olá, {editNome.text}'),
          helper: _expr ? tr('Expressão Dart: o resultado é o valor.') : tr('Texto: aceita {expressão} lá dentro.'),
          text: _v,
          mono: _expr,
          exprs: widget.exprs.map((e) => _expr ? e : '{$e}').toList(),
          onChanged: (v) {
            _v = v;
            _emit();
          },
        ),
      ],
    );
  }
}
