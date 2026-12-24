// Copyright (c) 2026 VBC SoftSuite. Licensed under the MIT License (see LICENSE). DartRAD Runtime.
// SPDX-License-Identifier: MIT
// Licença MIT, também nas aplicações feitas com o DartRAD IDE (antes DartRAD Studio); ver LICENSE-RUNTIME.txt.
// =============================================================================
// Unidade opcional do DartRAD: CAIXAS E FOLHAS (TDialog, TBottomSheet).
// Só entra nos projetos que usam um destes componentes: ao gravar, o DartRAD copia
// este ficheiro para lib/rad/. Não precisa de nenhum pacote.
//
// São contentores que não ocupam lugar no corpo do formulário: os filhos (um TLabel, um TEdit…) são o
// conteúdo da caixa ou da folha. Criam-se uma vez e vivem no formulário (o que se escreve num TEdit fica
// depois de fechar); o showModal() mostra-os por cima.
// =============================================================================
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dartrad.dart';

/// Quanto ao tamanho: um número finito entre [lo] e [hi]; o resto (NaN, infinitos) vale [def].
double _safe(double v, double lo, double hi, double def) => v.isFinite ? v.clamp(lo, hi) : def;

/// Se a árvore deste contexto já se está a desmontar (fechar a aplicação ou o formulário): procurar o Navigator
/// num elemento desativado lança, e a saída é concluir sem navegar.
bool _treeUnmounting(BuildContext c) {
  try {
    Navigator.of(c);
    return false;
  } on Object {
    return true;
  }
}

/// Os caracteres de controlo, de direção e invisíveis (que enganam quem lê um título ou um botão).
final _hidden = RegExp(
  r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F\x85\xAD\u061C\u180E\u200B\u200E\u200F\u2028\u2029\u202A-\u202E\u2060-\u2064\u2066-\u206F\uFEFF\uFFF9-\uFFFB]|[\u{E0000}-\u{E007F}]',
  unicode: true,
);

String _visible(String s) => s.replaceAll(_hidden, '');

/// Espera que a animação de saída de [route] acabe (os filhos só voltam a poder abrir-se depois: o mesmo TEdit
/// não pode estar em duas rotas ao mesmo tempo).
Future<void> _waitGone(ModalRoute<Object?> route) {
  final a = route.animation;
  if (a == null || a.status == AnimationStatus.dismissed) return Future.value();
  final c = Completer<void>();
  void listener(AnimationStatus s) {
    if (s == AnimationStatus.dismissed && !c.isCompleted) c.complete();
  }

  a.addStatusListener(listener);
  return c.future.whenComplete(() => a.removeStatusListener(listener));
}

// ---------------------------------------------------------------------------
// TDialog
// ---------------------------------------------------------------------------

/// O tipo de caixa: o alerta (título, conteúdo e botões), a simples (lista de opções) e a de ecrã inteiro.
enum TDialogKind { dkAlert, dkSimple, dkFullScreen }

/// Uma caixa de diálogo. Os filhos são o conteúdo. [buttons] tem um botão por linha: a primeira é a recusa e
/// a última o botão principal (por omissão «Cancelar» e «OK»). O [showModal] devolve o índice do botão, ou
/// null se se fechou sem escolher (tocar fora ou Esc, com [dismissible]).
class TDialog extends TFlowContainer {
  @override
  String get className => 'TDialog';

  /// O título.
  String get caption => _visible(translated(getProp('caption', '')));
  set caption(String v) => putProp('caption', v);

  TDialogKind get kind => getProp('kind', TDialogKind.dkAlert);
  set kind(TDialogKind v) => putProp('kind', v);

  /// Um botão por linha; vazio = «Cancelar» e «OK» (na língua da app).
  TStrings get buttons => getStrings('buttons');

  /// Os botões de verdade: os de [buttons] (até 8) ou os de omissão.
  List<String> get effectiveButtons {
    final b = [
      for (final s in buttons.items)
        if (_visible(s).trim().isNotEmpty) _visible(s),
    ];
    if (b.isEmpty) {
      final en = Application.locale?.languageCode.toLowerCase() == 'en';
      return [en ? 'Cancel' : 'Cancelar', 'OK'];
    }
    return b.length > 8 ? b.sublist(0, 8) : b;
  }

  /// Tocar fora, Esc e o botão Voltar fecham a caixa (com null).
  bool get dismissible => getProp('dismissible', true);
  set dismissible(bool v) => putProp('dismissible', v);

  /// A largura máxima, em píxeis (de 200 a 2000).
  double get maxWidth => _safe(getNum('maxWidth', 560), 200, 2000, 560);
  set maxWidth(num v) => putProp('maxWidth', v.toDouble());

  /// O conteúdo desliza quando não cabe.
  bool get scrollContent => getProp('scrollContent', true);
  set scrollContent(bool v) => putProp('scrollContent', v);

  /// O botão em que se tocou (dentro do [onButtonClick]) e como a caixa fechou (dentro do [onClose]; null = sem escolher).
  int buttonIndex = -1;
  int? result;

  TNotifyEvent? onShow;
  TNotifyEvent? onClose;
  TNotifyEvent? onButtonClick;

  @override
  @protected
  bool get hideInApp => true;

  Completer<int?>? _open;
  BuildContext? _dialogContext;
  ModalRoute<Object?>? _route;
  bool _closing = false;
  bool _removed = false; // saiu pelo removeRoute: não anima a saída, não há nada a esperar
  Future<void>? _gone;

  /// Se a caixa está aberta.
  bool get isOpen => _open != null;

  /// Abre a caixa sem esperar pelo resultado (e não faz o que o show() dos controlos faz: mostrar).
  @override
  void show() => unawaited(showModal());

  /// Fecha a caixa aberta (o par do [show]).
  @override
  void hide() => close();

  /// Abre a caixa e devolve o índice do botão em que se tocou (ou null). Com ela já aberta, devolve o mesmo
  /// resultado, sem abrir outra; se está a fechar, abre outra depois de fechar.
  Future<int?> showModal() async {
    final open = _open;
    if (open != null) {
      return _closing ? open.future.then((_) => showModal()) : open.future;
    }
    final gone = _gone;
    if (gone != null) return gone.then((_) => showModal());
    final ctx = radNavigatorKey.currentContext;
    if (ctx == null) return null;
    onShow?.call(this); // antes de marcar como aberta: se lançar, nada fica preso
    final done = _open = Completer<int?>();
    _closing = false;
    unawaited(
      showDialog<int>(
        context: ctx,
        barrierDismissible: dismissible,
        useSafeArea: kind != TDialogKind.dkFullScreen,
        builder: (c) {
          _dialogContext = c;
          _route = ModalRoute.of(c);
          return _TDialogBody(dialog: this);
        },
      ).then((r) {
        final route = _route;
        _dialogContext = null;
        _route = null;
        _open = null;
        _closing = false;
        if (route != null && !_removed) _gone = _waitGone(route).then((_) => _gone = null);
        _removed = false;
        buttonIndex = r ?? -1;
        result = r;
        try {
          onClose?.call(this);
        } on Object catch (e, st) {
          done.completeError(e, st);
          return;
        }
        done.complete(r);
      }),
    );
    return done.future;
  }

  /// Fecha a caixa com este resultado (null = sem escolher). Só fecha esta caixa, e uma vez: um segundo
  /// close() (um duplo toque, o Esc a repetir) não faz nada.
  void close([int? result]) {
    final c = _dialogContext;
    final route = _route;
    if (c == null || route == null || _closing || !c.mounted) return;
    _closing = true;
    if (route.isCurrent) {
      Navigator.of(c).pop(result);
    } else {
      _removed = true;
      route.navigator?.removeRoute(route); // há outra rota por cima: sai-se sem resultado
    }
  }

  void _pick(int i) {
    if (_closing) return;
    buttonIndex = i;
    onButtonClick?.call(this);
    close(i);
  }

  /// Com o formulário a desfazer-se, a caixa aberta fecha-se e o showModal completa (com null).
  @override
  void destroying() {
    final c = _dialogContext;
    if (_open != null) {
      if (c != null && c.mounted && (_route?.isActive ?? false) && !_treeUnmounting(c)) {
        close();
      } else {
        final done = _open!;
        _open = null;
        _dialogContext = null;
        _route = null;
        _closing = false;
        if (!done.isCompleted) done.complete(null);
      }
    }
    super.destroying();
  }

  @override
  Widget createWidget(BuildContext context) => boxed(context, RadFlow(container: this));

  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) =>
      radFlowColumn(context, ctrls, this, bounded: false);
}

class _TDialogBody extends StatelessWidget {
  const _TDialogBody({required this.dialog});
  final TDialog dialog;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: dialog,
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final d = dialog;
    final content = RadFlow(container: d, insets: false);
    final body = d.scrollContent ? SingleChildScrollView(child: content) : content;
    final labels = d.effectiveButtons;
    final last = labels.length - 1;
    final actions = [
      for (final (i, t) in labels.indexed)
        i == last
            ? FilledButton(onPressed: () => d._pick(i), child: Text(t, maxLines: 2, overflow: TextOverflow.ellipsis))
            : TextButton(onPressed: () => d._pick(i), child: Text(t, maxLines: 2, overflow: TextOverflow.ellipsis)),
    ];
    final Widget box = switch (d.kind) {
      TDialogKind.dkAlert => AlertDialog(
        title: d.caption.isEmpty ? null : Text(d.caption, maxLines: 3, overflow: TextOverflow.ellipsis),
        content: body,
        actions: actions,
        scrollable: false,
        constraints: BoxConstraints(minWidth: 280 < d.maxWidth ? 280 : d.maxWidth, maxWidth: d.maxWidth),
      ),
      TDialogKind.dkSimple => SimpleDialog(
        title: d.caption.isEmpty ? null : Text(d.caption, maxLines: 3, overflow: TextOverflow.ellipsis),
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: d.maxWidth),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: body),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Wrap(alignment: WrapAlignment.end, children: actions),
          ),
        ],
      ),
      TDialogKind.dkFullScreen => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: d.caption.isEmpty ? null : Text(d.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
            leading: IconButton(icon: const Icon(Icons.close), onPressed: () => d.close()),
          ),
          body: SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: body)),
          bottomNavigationBar: Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(alignment: WrapAlignment.end, spacing: 8, children: actions),
          ),
        ),
      ),
    };
    // Esc e o botão Voltar fecham (com null) só se a caixa se pode dispensar.
    return PopScope(
      canPop: d.dismissible,
      child: CallbackShortcuts(
        bindings: {if (d.dismissible) const SingleActivator(LogicalKeyboardKey.escape): () => d.close()},
        child: Focus(autofocus: true, child: box),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// TBottomSheet
// ---------------------------------------------------------------------------

/// Uma folha que sobe do fundo do ecrã. Os filhos são o conteúdo. O [showModal] devolve o que se passou ao
/// [close].
class TBottomSheet extends TFlowContainer {
  @override
  String get className => 'TBottomSheet';

  /// Um título (opcional) por cima do conteúdo.
  String get caption => _visible(translated(getProp('caption', '')));
  set caption(String v) => putProp('caption', v);

  /// Com fundo escurecido (a folha modal); sem ele, a folha deixa o resto do ecrã livre.
  bool get modal => getProp('modal', true);
  set modal(bool v) => putProp('modal', v);

  /// Tocar fora, arrastar para baixo e o botão Voltar fecham a folha (com null).
  bool get dismissible => getProp('dismissible', true);
  set dismissible(bool v) => putProp('dismissible', v);

  /// A barra de pega, no alto da folha.
  bool get dragHandle => getProp('dragHandle', true);
  set dragHandle(bool v) => putProp('dragHandle', v);

  /// A fração do ecrã que a folha ocupa (0 a 1; 0 = a altura do conteúdo). Tem chave própria: o heightFactor
  /// dos controlos é a fração que um filho pede ao contentor de fluxo.
  double get sheetHeightFactor {
    final f = _safe(getNum('sheetHeightFactor', 0), 0, 1, 0);
    return f > 0 && f < 0.1 ? 0.1 : f; // uma folha de 1 px ficava fora do ecrã e sem saída
  }
  set sheetHeightFactor(num v) => putProp('sheetHeightFactor', v.toDouble());

  /// Arrasta-se para crescer (com [sheetHeightFactor]).
  bool get draggable => getProp('draggable', true);
  set draggable(bool v) => putProp('draggable', v);

  /// Respeita as zonas do ecrã onde nada se vê (o entalhe, a barra do sistema).
  bool get useSafeArea => getProp('useSafeArea', true);
  set useSafeArea(bool v) => putProp('useSafeArea', v);

  /// O que se passou ao [close] (dentro do [onClose]).
  Object? result;

  TNotifyEvent? onShow;
  TNotifyEvent? onClose;

  @override
  @protected
  bool get hideInApp => true;

  Completer<Object?>? _open;
  BuildContext? _sheetContext;
  ModalRoute<Object?>? _route;
  PersistentBottomSheetController? _persistent;
  Object? _pendingResult;
  bool _closing = false;
  bool _removed = false;
  Future<void>? _gone;

  bool get isOpen => _open != null;

  /// Abre a folha sem esperar pelo resultado (e não faz o que o show() dos controlos faz: mostrar).
  @override
  void show() => unawaited(showModal());

  /// Fecha a folha aberta (o par do [show]).
  @override
  void hide() => close();

  /// Abre a folha e devolve o que se passou ao [close] (null se se dispensou). Com ela aberta, devolve o mesmo.
  Future<Object?> showModal() async {
    final open = _open;
    if (open != null) {
      return _closing ? open.future.then((_) => showModal()) : open.future;
    }
    final gone = _gone;
    if (gone != null) return gone.then((_) => showModal());
    final ctx = radNavigatorKey.currentContext;
    if (ctx == null) return null;
    ScaffoldState? scaffold;
    if (!modal) {
      scaffold = _scaffoldOf(ctx);
      if (scaffold == null) return null; // sem Scaffold não há folha persistente (e nada abriu: sem OnShow)
    }
    onShow?.call(this); // antes de marcar como aberta: se lançar, nada fica preso
    final done = _open = Completer<Object?>();
    _closing = false;
    _pendingResult = null;
    void finished(Object? r) {
      final route = _route;
      _sheetContext = null;
      _route = null;
      _persistent = null;
      _open = null;
      _closing = false;
      if (route != null && !_removed) _gone = _waitGone(route).then((_) => _gone = null);
      _removed = false;
      result = r;
      try {
        onClose?.call(this);
      } on Object catch (e, st) {
        done.completeError(e, st);
        return;
      }
      done.complete(r);
    }

    if (scaffold == null) {
      unawaited(
        showModalBottomSheet<Object?>(
          context: ctx,
          isScrollControlled: true,
          isDismissible: dismissible,
          enableDrag: dismissible,
          useSafeArea: useSafeArea,
          showDragHandle: false,
          builder: (c) {
            _sheetContext = c;
            _route = ModalRoute.of(c);
            return _TSheetBody(sheet: this);
          },
        ).then(finished),
      );
    } else {
      _persistent = scaffold.showBottomSheet(
        (c) {
          _sheetContext = c;
          return _TSheetBody(sheet: this);
        },
        enableDrag: dismissible,
      );
      unawaited(
        _persistent!.closed.then((_) {
          final r = _pendingResult;
          _pendingResult = null;
          finished(r);
        }),
      );
    }
    return done.future;
  }

  /// O Scaffold do formulário da frente: o último que se encontra (as rotas mais recentes ficam depois).
  ScaffoldState? _scaffoldOf(BuildContext ctx) {
    ScaffoldState? found;
    void visit(Element e) {
      if (e is StatefulElement && e.state is ScaffoldState) found = e.state as ScaffoldState;
      e.visitChildren(visit);
    }

    (ctx as Element).visitChildren(visit);
    return found;
  }

  /// Fecha a folha com este resultado. Só fecha esta folha, e uma vez.
  void close([Object? result]) {
    if (_closing || _open == null) return;
    final c = _sheetContext;
    if (_persistent != null) {
      _closing = true;
      _pendingResult = result;
      _persistent!.close();
      return;
    }
    final route = _route;
    if (c == null || route == null || !c.mounted) return;
    _closing = true;
    if (route.isCurrent) {
      Navigator.of(c).pop(result);
    } else {
      _removed = true;
      route.navigator?.removeRoute(route);
    }
  }

  /// Com o formulário a desfazer-se, a folha aberta fecha-se e o showModal completa (com null).
  @override
  void destroying() {
    final c = _sheetContext;
    if (_open != null) {
      if (_persistent != null || (c != null && c.mounted && (_route?.isActive ?? false) && !_treeUnmounting(c))) {
        close();
      } else {
        final done = _open!;
        _open = null;
        _sheetContext = null;
        _route = null;
        _persistent = null;
        _closing = false;
        if (!done.isCompleted) done.complete(null);
      }
    }
    super.destroying();
  }

  @override
  Widget createWidget(BuildContext context) => boxed(context, RadFlow(container: this));

  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) =>
      radFlowColumn(context, ctrls, this, bounded: false);
}

class _TSheetBody extends StatelessWidget {
  const _TSheetBody({required this.sheet});
  final TBottomSheet sheet;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: sheet,
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final s = sheet;
    final scheme = Theme.of(context).colorScheme;
    final content = RadFlow(container: s);
    Widget header() => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (s.dragHandle)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Container(
              key: const ValueKey('rad-sheet-handle'),
              width: 32,
              height: 4,
              decoration: BoxDecoration(color: scheme.onSurfaceVariant.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(2)),
            ),
          ),
        if (s.caption.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(s.caption, maxLines: 3, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
      ],
    );
    final factor = s.sheetHeightFactor;
    final Widget sheetBody;
    if (factor > 0 && s.draggable) {
      sheetBody = DraggableScrollableSheet(
        expand: false,
        initialChildSize: factor,
        minChildSize: math.min(factor, math.max(0.1, factor / 2)),
        maxChildSize: 1,
        builder: (context, scroll) => Container(
          key: const ValueKey('rad-sheet'),
          color: scheme.surface,
          child: Column(
            children: [
              header(),
              Expanded(child: SingleChildScrollView(controller: scroll, child: content)),
            ],
          ),
        ),
      );
    } else if (factor > 0) {
      sheetBody = SizedBox(
        key: const ValueKey('rad-sheet'),
        height: MediaQuery.sizeOf(context).height * factor,
        child: Column(children: [header(), Expanded(child: SingleChildScrollView(child: content))]),
      );
    } else {
      sheetBody = Column(
        key: const ValueKey('rad-sheet'),
        mainAxisSize: MainAxisSize.min,
        children: [header(), Flexible(child: SingleChildScrollView(child: content))],
      );
    }
    // O teclado não tapa os campos da folha (o Dialog do Flutter já compensa; a folha não).
    return PopScope(
      canPop: s.dismissible,
      child: Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom), child: sheetBody),
    );
  }
}
