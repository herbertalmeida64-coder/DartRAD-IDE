// Estrutura (árvore de componentes), paleta de componentes e mensagens.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/help_reference.dart';
import '../core/meta.dart';
import '../core/meta_hints_en.dart';
import '../core/model.dart';
import '../core/project_widgets.dart' show ProjectWidget, projectPaletteName;
import '../ide/camadas_editor.dart' show layerLabel, layerPanelType, layerStructureOrder;
import '../ide/controller.dart';
import '../ide/ide_drive.dart';
import '../ide/component_icons.dart';
import '../l10n/ide_l10n.dart';
import 'menu_designer.dart';
import 'debug_view.dart';
import 'problems_view.dart';
import 'theme.dart';

class StructureView extends StatelessWidget {
  const StructureView({super.key, required this.ctl});
  final StudioController ctl;

  static const _indent = 14.0;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final doc = ctl.active;
    if (doc == null) return const SizedBox();
    final rows = <(CompModel, int)>[];
    // As camadas de um TLayerPanel (m4-importador-1-1-23): a de cima primeiro, com o rótulo.
    final layerLabels = <CompModel, String>{};
    void walk(CompModel m, int depth) {
      rows.add((m, depth));
      final layers = m.type == layerPanelType;
      final kids = layers ? layerStructureOrder(m.children) : m.children;
      for (var i = 0; i < kids.length; i++) {
        if (layers) layerLabels[kids[i]] = layerLabel(i, kids.length);
        walk(kids[i], depth + 1);
      }
    }

    walk(doc.root, 0);
    return IdeAlwaysScrollbar(
      child: ListView.builder(
        itemCount: rows.length,
        itemExtent: IdeDims.treeRow,
        padding: const EdgeInsets.symmetric(vertical: IdeDims.gap2),
        itemBuilder: (context, i) {
          final (m, depth) = rows[i];
          final sel = doc.isSelected(m);
          return IdeHover(
            builder: (context, hovered) => InkWell(
              hoverColor: Colors.transparent,
              onTap: () {
                final kb = HardwareKeyboard.instance;
                (kb.isShiftPressed || kb.isControlPressed) ? ctl.toggleSelect(m) : ctl.select(m);
              },
              onDoubleTap: () => isMenuType(m.type) ? showMenuDesigner(context, ctl, m) : ctl.editDefaultEvent(m),
              child: Container(
                color: sel ? c.selection : (hovered ? c.hover : null),
                padding: const EdgeInsets.only(left: 6, right: 6),
                child: Row(
                  children: [
                    // Guias de nível: uma linha vertical por cada antepassado.
                    for (var g = 0; g < depth; g++)
                      SizedBox(
                        width: _indent,
                        height: IdeDims.treeRow,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(width: 1, margin: const EdgeInsets.only(left: 7), color: c.border),
                        ),
                      ),
                  RadComponentIcon(m.type, size: IdeDims.icon, color: sel ? c.accent : c.icon, accent: c.accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: m.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        TextSpan(text: ': ${m.type}', style: TextStyle(color: c.textMuted)),
                        if (layerLabels[m] case final l?) TextSpan(text: '  · $l', style: TextStyle(color: c.textMuted)),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: IdeDims.font, color: c.text),
                    ),
                  ),
                  // A camada selecionada sobe ou desce um lugar (a ordem do TLayerPanel).
                  if (sel && layerLabels.containsKey(m)) ...[
                    for (final (key, icon, up, tip) in [
                      ('layer-up', Icons.arrow_upward, true, tr('Subir a camada')),
                      ('layer-down', Icons.arrow_downward, false, tr('Descer a camada')),
                    ])
                      Tooltip(
                        message: tip,
                        child: InkWell(
                          key: ValueKey(key),
                          onTap: () => ctl.moveLayer(m, up: up),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Icon(icon, size: IdeDims.icon, color: c.icon),
                          ),
                        ),
                      ),
                  ],
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}

class ComponentPalette extends StatefulWidget {
  const ComponentPalette({super.key, required this.ctl, this.searchFocus});
  final StudioController ctl;

  /// O foco da caixa de pesquisa (no IDE, Ctrl+Alt+P leva-o para lá).
  final FocusNode? searchFocus;

  @override
  State<ComponentPalette> createState() => _ComponentPaletteState();
}

class _ComponentPaletteState extends State<ComponentPalette> {
  String page = radPages.first;
  String? _lastTap;
  DateTime _lastTapAt = DateTime(0);
  final _search = TextEditingController();
  FocusNode? _ownFocus;

  FocusNode get _focus => widget.searchFocus ?? (_ownFocus ??= FocusNode(debugLabel: 'palette-search'));

  @override
  void initState() {
    super.initState();
    // O guião do IDE (--dartrad-drive) muda a página da paleta, para as capturas ("paleta:Data").
    for (final pg in [...radPages, projectPaletteName]) {
      ideDriveMenu['paleta:$pg'] = () async {
        if (mounted) setState(() => page = pg);
      };
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _clearSearch() {
    if (_search.text.isEmpty) return;
    setState(_search.clear);
  }

  /// Enter na pesquisa: põe já no formulário o primeiro resultado.
  void _placeFirst() {
    final ctl = widget.ctl;
    final found = paletteSearch(_search.text, lang: ideLanguage.value);
    if (found.isEmpty || ctl.active == null) return;
    ctl.setTool(null);
    ctl.addAtDefault(found.first.type);
    _clearSearch();
  }

  /// Um widget da app (página Projeto): o duplo clique põe-no (não há ferramenta para o pôr com um
  /// clique no formulário, porque não é um componente do meta).
  void _tapProject(ProjectWidget w) {
    final key = 'project:${w.id}';
    final now = clock.now();
    if (_lastTap == key && now.difference(_lastTapAt) < const Duration(milliseconds: 420)) {
      _lastTap = null;
      widget.ctl.setTool(null);
      widget.ctl.addProjectWidget(w);
      return;
    }
    _lastTap = key;
    _lastTapAt = now;
  }

  void _tap(String type) {
    final ctl = widget.ctl;
    final now = clock.now();
    if (_lastTap == type && now.difference(_lastTapAt) < const Duration(milliseconds: 420)) {
      _lastTap = null;
      ctl.setTool(null);
      ctl.addAtDefault(type);
      return;
    }
    _lastTap = type;
    _lastTapAt = now;
    ctl.setTool(ctl.paletteTool == type ? null : type);
  }

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final ctl = widget.ctl;
    final enabled = ctl.active != null;
    final query = _search.text.trim();
    final searching = query.isNotEmpty;
    // A página "Projeto" (os widgets da app) só aparece quando a app tem widgets que se podem pôr.
    final project = ctl.projectPaletteWidgets;
    final pages = [...radPages, if (project.isNotEmpty) projectPaletteName];
    if (page == projectPaletteName && project.isEmpty) page = radPages.first;
    final onProject = !searching && page == projectPaletteName && project.isNotEmpty;
    // Com texto na pesquisa mostram-se os componentes de todas as páginas que lhe respondem.
    final comps = searching
        ? paletteSearch(query, lang: ideLanguage.value)
        : onProject
        ? const <CompMeta>[]
        : radComponents.where((c) => c.page == page).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 23,
          child: Row(
            children: [
              Expanded(
                // Desliza se as páginas não couberem (janela estreita), em vez de transbordar.
                child: IdeOverflowRow(
                  children: [
                    for (final pg in pages)
                      IdeTab(
                        label: pg == projectPaletteName ? tr(projectPaletteName) : pg,
                        selected: !searching && pg == page,
                        onTap: () => setState(() {
                          page = pg;
                          _search.clear();
                        }),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: IdeDims.gap8),
              SizedBox(
                // Encolhe numa janela estreita, para os separadores das páginas continuarem a caber.
                width: (MediaQuery.sizeOf(context).width - 700).clamp(120.0, 250.0),
                height: 21,
                child: CallbackShortcuts(
                  bindings: {const SingleActivator(LogicalKeyboardKey.escape): _clearSearch},
                  child: TextField(
                    key: const ValueKey('palette-search'),
                    controller: _search,
                    focusNode: _focus,
                    style: TextStyle(fontSize: IdeDims.font, color: c.text),
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                      prefixIcon: Icon(Icons.search, size: IdeDims.iconSmall, color: c.textMuted),
                      prefixIconConstraints: const BoxConstraints(minWidth: 22, minHeight: 0),
                      hintText: tr('Procurar componente (Ctrl+Alt+P)'),
                      hintStyle: TextStyle(fontSize: IdeDims.font, color: c.textFaint),
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _placeFirst(),
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          height: 36,
          width: double.infinity,
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.only(
              topRight: Radius.circular(IdeDims.radius),
              bottomLeft: Radius.circular(IdeDims.radius),
              bottomRight: Radius.circular(IdeDims.radius),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap4),
          child: IdeOverflowRow(
            children: [
              _toolButton(
                c,
                icon: (col) => Icon(Icons.near_me_outlined, size: IdeDims.iconLarge, color: col),
                tooltip: tr('Seta (sem componente)'),
                selected: ctl.paletteTool == null && enabled,
                onTap: enabled ? () => ctl.setTool(null) : null,
              ),
              const IdeToolSeparator(height: 20),
              if (searching && comps.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8),
                  child: Text(
                    trf('Nenhum componente com "{0}"', [query]),
                    style: TextStyle(fontSize: IdeDims.font, color: c.textMuted),
                  ),
                ),
              if (onProject)
                for (final w in project)
                  // O nome da classe para o leitor de ecrã, e a ação dele põe o widget (sem o duplo clique).
                  Semantics(
                    button: true,
                    enabled: enabled,
                    label: '${w.className}, ${w.importUri}',
                    onTap: enabled ? () => widget.ctl.addProjectWidget(w) : null,
                    excludeSemantics: true,
                    child: _toolButton(
                      c,
                      key: ValueKey('palette-project-${w.id}'),
                      icon: (col) =>
                          RadComponentIcon('TWidgetHost', size: IdeDims.iconLarge, color: col, accent: c.accent),
                      tooltip: [
                        w.className,
                        w.importUri,
                        tr('(duplo clique para pôr no formulário; o código fica na app)'),
                      ].join('\n'),
                      selected: false,
                      onTap: enabled ? () => _tapProject(w) : null,
                    ),
                  ),
              for (final comp in comps)
                _toolButton(
                  c,
                  key: ValueKey('palette-${comp.type}'),
                  icon: (col) => RadComponentIcon(comp.type, size: IdeDims.iconLarge, color: col, accent: c.accent),
                  tooltip: [
                    searching ? '${comp.type} (${comp.page})' : comp.type,
                    paletteHint(comp, lang: ideLanguage.value),
                    tr('(clique e depois clique no formulário; duplo clique para pôr já)'),
                  ].join('\n'),
                  selected: ctl.paletteTool == comp.type,
                  onTap: enabled ? () => _tap(comp.type) : null,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _toolButton(
    IdeColors c, {
    Key? key,
    required Widget Function(Color color) icon,
    required String tooltip,
    required bool selected,
    VoidCallback? onTap,
  }) => Tooltip(
    key: key,
    message: tooltip,
    child: IdeHover(
      enabled: onTap != null,
      builder: (context, hovered) => InkWell(
        onTap: onTap,
        hoverColor: Colors.transparent,
        borderRadius: BorderRadius.circular(IdeDims.radius),
        child: Container(
          width: 30,
          height: 30,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: selected ? c.selection : (hovered ? c.hover : null),
            border: Border.all(color: selected ? c.accent : Colors.transparent),
            borderRadius: BorderRadius.circular(IdeDims.radius),
          ),
          // O ícone recebe a cor do botão (cinzento quando desligado).
          child: Center(child: icon(onTap == null ? c.textFaint : c.icon)),
        ),
      ),
    ),
  );
}

class MessagesView extends StatefulWidget {
  const MessagesView({super.key, required this.ctl});
  final StudioController ctl;

  static void copyAll(StudioController ctl) => Clipboard.setData(ClipboardData(text: ctl.messagesForCopy()));

  /// O botão que liga e desliga o «Copiar sem nomes» (ao lado do «Copiar tudo»).
  static String copyNamesHint(StudioController ctl) => ctl.settings.copiarSemNomes
      ? tr('Copiar sem nomes: ligado (o texto copiado sai sem a conta nem caminhos completos). Clique para desligar.')
      : tr('Copiar sem nomes: desligado (copia as linhas como estão). Clique para ligar.');

  @override
  State<MessagesView> createState() => _MessagesViewState();
}

class _MessagesViewState extends State<MessagesView> {
  final _sc = ScrollController();
  int _count = 0;

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  static Color _color(IdeColors c, MsgKind k) => switch (k) {
    MsgKind.error => c.error,
    MsgKind.warning => c.warning,
    MsgKind.success => c.success,
    MsgKind.cmd => c.command,
    MsgKind.info => c.text,
  };

  static IconData? _icon(MsgKind k) => switch (k) {
    MsgKind.error => Icons.error_outline,
    MsgKind.warning => Icons.warning_amber_outlined,
    MsgKind.success => Icons.check_circle_outline,
    MsgKind.cmd => Icons.chevron_right,
    MsgKind.info => null,
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // O depurador encolhe com o painel (não transborda); as mensagens ficam com o resto.
      Flexible(child: DebugView(ctl: widget.ctl)),
      ProblemsView(ctl: widget.ctl),
      Expanded(child: _messages(context)),
    ],
  );

  Widget _messages(BuildContext context) {
    final c = IdeColors.of(context);
    final msgs = widget.ctl.messages;
    if (msgs.length != _count) {
      _count = msgs.length;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_sc.hasClients) _sc.jumpTo(_sc.position.maxScrollExtent);
      });
    }
    if (msgs.isEmpty) {
      return Align(
        alignment: Alignment.topLeft,
        child: IdeHint(
          tr('Sem mensagens. O resultado de executar e compilar aparece aqui.'),
          padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8, vertical: 6),
        ),
      );
    }
    return IdeAlwaysScrollbar(
      child: ListView.builder(
        controller: _sc,
        itemCount: msgs.length,
        itemExtent: 19,
        padding: const EdgeInsets.symmetric(vertical: IdeDims.gap2),
        itemBuilder: (context, i) {
          final m = msgs[i];
          final link = m.sourceLink;
          // Com linkText, só a ligação corre a ação (a linha não).
          VoidCallback? onTap = m.linkText == null ? m.action : null;
          if (link != null) {
            onTap = () => widget.ctl.gotoSource(link[1]!, link[2] != null, int.parse(link[3]!), int.parse(link[4]!));
          }
          final color = _color(c, m.kind);
          final icon = _icon(m.kind);
          return IdeHover(
            enabled: onTap != null,
            cursor: onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
            builder: (context, hovered) => InkWell(
              onTap: onTap,
              hoverColor: Colors.transparent,
              child: Container(
                color: hovered ? c.hover : null,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    SizedBox(width: 18, child: icon == null ? null : Icon(icon, size: 13, color: color)),
                    Expanded(
                      child: Text(
                        m.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: IdeDims.monoFont,
                          fontSize: IdeDims.font,
                          color: color,
                          decoration: onTap != null ? TextDecoration.underline : null,
                          decorationColor: color.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                    if (m.linkText != null)
                      InkWell(
                        key: const ValueKey('message-link'),
                        onTap: m.action,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            m.linkText!,
                            style: TextStyle(
                              fontFamily: IdeDims.monoFont,
                              fontSize: IdeDims.font,
                              color: c.accent,
                              decoration: TextDecoration.underline,
                              decorationColor: c.accent.withValues(alpha: 0.5),
                            ),
                          ),
                        ),
                      ),
                    if (m.onClose != null)
                      Tooltip(
                        message: m.closeHint ?? '',
                        child: InkWell(
                          key: const ValueKey('message-close'),
                          onTap: m.onClose,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(Icons.close, size: 13, color: c.textMuted),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
