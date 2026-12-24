// A faixa dos separadores do editor (formulários e ficheiros abertos), nos dois estilos: desliza com a roda, mantém o
// separador ativo à vista e tem um botão com a lista dos abertos.
import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../core/model.dart' show unitName;
import '../ide/controller.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// Os [tabs] são os separadores pela ordem dos abertos: primeiro os formulários ([StudioController.docs]), depois os
/// ficheiros ([StudioController.files]). O [trailing] vem a seguir ao último e desliza com eles.
class DocTabStrip extends StatefulWidget {
  const DocTabStrip({super.key, required this.ctl, required this.tabs, this.trailing});
  final StudioController ctl;
  final List<Widget> tabs;
  final Widget? trailing;

  @override
  State<DocTabStrip> createState() => _DocTabStripState();
}

class _DocTabStripState extends State<DocTabStrip> {
  final _scroll = ScrollController();
  final _rowKey = GlobalKey();

  /// O separador que a faixa já trouxe à vista. Só se volta a trazer quando ele muda (ou a largura da faixa), para a
  /// roda poder afastar-se dele. A marca «por gravar» conta: alarga o separador.
  (Object?, int, bool)? _shown;
  double? _width;

  StudioController get ctl => widget.ctl;

  (Object?, int, bool) get _active {
    final file = ctl.activeFile;
    if (file != null) return (file, ctl.docs.length + ctl.files.indexOf(file), file.dirty);
    final doc = ctl.active;
    return doc == null ? (null, -1, false) : (doc, ctl.docs.indexOf(doc), doc.dirty);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _revealAfterLayout() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _reveal();
  });

  /// Desliza o mínimo para o separador ativo ficar inteiro à vista (ou o princípio dele, se for maior do que a faixa).
  void _reveal() {
    final row = _rowKey.currentContext?.findRenderObject();
    final (_, index, _) = _active;
    if (row is! RenderFlex || !_scroll.hasClients || index < 0) return;
    final tabs = row.getChildrenAsList();
    if (index >= tabs.length) return;
    for (final policy in const [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      unawaited(_scroll.position.ensureVisible(tabs[index], alignmentPolicy: policy));
    }
  }

  /// A roda simples desliza a faixa. Com Shift, ou num painel tátil que já dá o movimento para o lado, trata o Scrollable.
  void _onSignal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent || e.scrollDelta.dx != 0 || !_scroll.hasClients) return;
    final at = _scroll.position;
    final to = (at.pixels + e.scrollDelta.dy).clamp(at.minScrollExtent, at.maxScrollExtent);
    if (to == at.pixels) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (_) => _scroll.jumpTo(to));
  }

  @override
  Widget build(BuildContext context) {
    final active = _active;
    final moved = active != _shown;
    _shown = active;
    if (moved) _revealAfterLayout();
    return Row(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth != _width) {
                _width = box.maxWidth;
                _revealAfterLayout();
              }
              return Listener(
                onPointerSignal: _onSignal,
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                  child: SingleChildScrollView(
                    key: const ValueKey('doc-tabs'),
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    child: Row(key: _rowKey, mainAxisSize: MainAxisSize.min, children: [...widget.tabs, ?widget.trailing]),
                  ),
                ),
              );
            },
          ),
        ),
        if (widget.tabs.length > 1) _OpenTabsButton(ctl: ctl, onChosen: _revealAfterLayout),
      ],
    );
  }
}

/// O botão com a lista dos formulários e ficheiros abertos. Abre com o foco no ativo: as setas percorrem-na, Enter
/// escolhe e Esc fecha.
class _OpenTabsButton extends StatefulWidget {
  const _OpenTabsButton({required this.ctl, required this.onChosen});
  final StudioController ctl;

  /// Depois de cada escolha, também a do separador que já estava ativo.
  final VoidCallback onChosen;

  @override
  State<_OpenTabsButton> createState() => _OpenTabsButtonState();
}

class _OpenTabsButtonState extends State<_OpenTabsButton> {
  final _activeItem = FocusNode(debugLabel: 'separador ativo na lista');

  @override
  void dispose() {
    _activeItem.dispose();
    super.dispose();
  }

  void _focusActive() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final item = _activeItem.context;
    if (!mounted || item == null) return;
    _activeItem.requestFocus();
    unawaited(Scrollable.ensureVisible(item, alignment: 0.5));
  });

  Widget _item({
    required Key key,
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback activate,
  }) => MenuItemButton(
    key: key,
    focusNode: active ? _activeItem : null,
    onPressed: () {
      activate();
      widget.onChosen();
    },
    leadingIcon: Icon(icon, size: IdeDims.icon),
    trailingIcon: active ? Icon(Icons.check, size: IdeDims.icon) : null,
    child: Text(label),
  );

  @override
  Widget build(BuildContext context) {
    final ctl = widget.ctl;
    final main = ctl.project?.mainForm;
    return MenuAnchor(
      onOpen: _focusActive,
      menuChildren: [
        for (final d in ctl.docs)
          _item(
            key: ValueKey('doc-tabs-item-${unitName(d.name)}.dart'),
            icon: d.name == main ? Icons.star_outline : Icons.description_outlined,
            label: '${unitName(d.name)}.dart',
            active: ctl.activeFile == null && identical(d, ctl.active),
            activate: () => ctl.activate(d),
          ),
        if (ctl.files.isNotEmpty) const Divider(height: 9),
        // O caminho todo: dois ficheiros abertos podem ter o mesmo nome.
        for (final f in ctl.files)
          _item(
            key: ValueKey('doc-tabs-file-${ctl.relPath(f.path)}'),
            icon: f.readOnly ? Icons.lock_outline : Icons.article_outlined,
            label: ctl.relPath(f.path),
            active: identical(f, ctl.activeFile),
            activate: () => ctl.activateFile(f),
          ),
      ],
      builder: (context, menu, _) => SmallIconButton(
        key: const ValueKey('doc-tabs-list'),
        icon: Icons.expand_more,
        size: IdeDims.icon,
        extent: 24,
        tooltip: trf('Separadores abertos ({0})', [ctl.docs.length + ctl.files.length]),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}
