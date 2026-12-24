// A arrumação do estilo Moderno. É uma parte de studio_page.dart: usa o mesmo estado, os mesmos
// menus, atalhos e painéis (estrutura, inspetor, designer, editor, mensagens, assistente), só
// noutra disposição: barra de topo de uma linha, barra lateral, componentes e estrutura à esquerda,
// a tela ao centro com Desenho/Código/Gerado numa barra flutuante, as mensagens numa gaveta e o
// inspetor à direita. O Clássico não passa por aqui.
part of '../studio_page.dart';

/// Larguras de referência (ESPECIFICACAO.md): à direita delas, a 1366 × 768.
const _mRail = 52.0, _mGap = 8.0;

extension _ModernChrome on StudioPageState {
  bool get _small => MediaQuery.sizeOf(context).width < 1500;

  /// O que a barra de topo tem antes dos menus: o logótipo.
  List<Widget> _modernTopLeading() => [
    const SizedBox(width: 12),
    const DartRadLogo(size: 26),
    const SizedBox(width: 10),
  ];

  /// O que vem a seguir aos menus: projeto › ficheiro.
  List<Widget> _modernTopMiddle() {
    final proj = ctl.project, d = ctl.active;
    if (proj == null) return const [];
    return [
      const SizedBox(width: 12),
      Flexible(
        child: Tooltip(
          message: proj.file,
          child: Container(
            key: const ValueKey('modern-project-pill'),
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: c.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.folder_outlined, size: 16, color: c.textMuted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    proj.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: IdeDims.font, color: c.textMuted),
                  ),
                ),
                if (d != null) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(Icons.chevron_right_rounded, size: 16, color: c.textFaint),
                  ),
                  Flexible(
                    child: Text(
                      // (o ficheiro no editor, se não for um formulário)
                      ctl.activeFile?.name ?? '${unitName(d.name)}.dart',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: IdeDims.font, fontWeight: FontWeight.w600, color: c.text),
                    ),
                  ),
                  if (d.dirty) ...[
                    const SizedBox(width: 6),
                    Tooltip(
                      message: tr('por gravar'),
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(color: c.warning, shape: BoxShape.circle),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    ];
  }

  /// À direita: desfazer, refazer, gravar; as compilações; recarregar, parar, Executar; o tema.
  List<Widget> _modernTopTrailing() {
    final has = ctl.project != null, busy = ctl.busy, dark = ideDarkMode.value;
    Widget b(IconData icon, String tip, VoidCallback? on, {Color? color}) =>
        SmallIconButton(icon: icon, tooltip: tip, onPressed: on, color: color, size: 20, extent: 34);
    // Encostado à direita; numa janela que não chegue, desliza em vez de transbordar.
    return [
      Expanded(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: box.maxWidth),
              child: Row(mainAxisAlignment: MainAxisAlignment.end, children: _modernTopTools(b, has, busy, dark)),
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _modernTopTools(
    Widget Function(IconData, String, VoidCallback?, {Color? color}) b,
    bool has,
    bool busy,
    bool dark,
  ) {
    final d = ctl.active;
    return [
      // (numa janela estreita, desfazer e refazer ficam só no menu Editar e nos atalhos)
      if (!_small) ...[
        b(Icons.undo_rounded, tr('Desfazer (Ctrl+Z)'), (d?.undoStack.isNotEmpty ?? false) ? ctl.undo : null),
        b(Icons.redo_rounded, tr('Refazer (Ctrl+Y)'), (d?.redoStack.isNotEmpty ?? false) ? ctl.redo : null),
      ],
      b(Icons.save_outlined, tr('Gravar tudo (Ctrl+S)'), has ? ctl.saveAll : null),
      const SizedBox(width: 10),
      // O alvo do F9: Windows, a web (Chrome) ou um telemóvel/emulador ligado (as compilações
      // estão no menu Executar).
      _modernRunTarget(has),
      const SizedBox(width: 10),
      b(Icons.bolt_rounded, tr('Recarregar a quente (Ctrl+R)'), ctl.running ? ctl.hotReload : null, color: c.warning),
      b(Icons.stop_rounded, tr('Parar (Ctrl+F2)'), ctl.running ? ctl.stop : null, color: c.error),
      const SizedBox(width: 6),
      Tooltip(
        message: ctl.running ? tr('Aplicar alterações à app aberta (F9)') : tr('Executar (F9)'),
        child: FilledButton.icon(
          key: const ValueKey('modern-run'),
          onPressed: has && !busy ? ctl.run : null,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 34),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          icon: const Icon(Icons.play_arrow_rounded, size: 20),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(ctl.running ? tr('Aplicar') : tr('Executar')),
              const SizedBox(width: 8),
              Text(
                'F9',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: c.onAccent.withValues(alpha: 0.75)),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(width: 6),
      b(
        dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        dark ? tr('Mudar para o tema claro') : tr('Mudar para o tema escuro'),
        ideDarkMode.toggle,
      ),
      const SizedBox(width: 8),
    ];
  }

  /// O grupo do alvo na barra de topo: Windows | Web | Telemóvel (este abre a lista dos telemóveis e
  /// emuladores ligados, e mostra o nome do escolhido).
  Widget _modernRunTarget(bool has) {
    final t = ctl.runTarget;
    final mobile = t.mobile;
    return ModernSegmented(
      key: const ValueKey('modern-run-target'),
      children: [
        ModernSegment(
          key: const ValueKey('modern-target-windows'),
          icon: Icons.desktop_windows_outlined,
          label: _small ? null : 'Windows',
          tooltip: tr('Executar no Windows'),
          selected: t.id == kWindowsDevice.id,
          onTap: has ? () => ctl.setRunDevice(kWindowsDevice.id) : null,
        ),
        ModernSegment(
          key: const ValueKey('modern-target-web'),
          icon: Icons.language_rounded,
          label: _small ? null : 'Web',
          tooltip: tr('Executar no Chrome'),
          selected: t.id == kChromeDevice.id,
          onTap: has ? () => ctl.setRunDevice(kChromeDevice.id) : null,
        ),
        MenuAnchor(
          onOpen: () {
            if (ctl.runDevices.length <= kFixedDevices.length) ctl.refreshDevices();
          },
          menuChildren: runTargetMenuItems(ctl, only: (d) => d.mobile),
          builder: (context, menu, _) => ModernSegment(
            key: const ValueKey('modern-target-mobile'),
            icon: Icons.phone_android_rounded,
            label: _small ? null : (mobile ? runDeviceLabel(t) : tr('Telemóvel')),
            tooltip: tr('Executar num telemóvel ou emulador ligado'),
            selected: mobile,
            onTap: has ? () => menu.isOpen ? menu.close() : menu.open() : null,
          ),
        ),
      ],
    );
  }

  /// A barra de estado do Moderno: estado, o tema da app; à direita o estilo e a língua.
  Widget _modernStatusBar() {
    final d = ctl.active, proj = ctl.project;
    final selInfo = d == null ? null : _selectionInfo(d);
    final style = TextStyle(fontFamily: IdeDims.uiFont, fontSize: 12, color: c.textMuted);
    Widget sep() => const SizedBox(width: 18);
    return Container(
      height: IdeDims.statusBar,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      color: c.chrome,
      child: DefaultTextStyle(
        style: style,
        child: Row(
          children: [
            SizedBox(
              width: 12,
              height: 12,
              child: ctl.busy
                  ? const CircularProgressIndicator(strokeWidth: 2)
                  : Icon(Icons.check_circle_rounded, size: 12, color: ctl.running ? c.success : c.textFaint),
            ),
            const SizedBox(width: 6),
            Text(ctl.running ? tr('A executar') : ctl.status),
            if (proj != null) ...[sep(), Text(proj.classic ? tr('Windows clássico') : 'Material 3')],
            if (selInfo != null) ...[sep(), Text(selInfo)],
            if (ctl.paletteTool != null) ...[
              sep(),
              Text(
                trf('A colocar: {0}', [ctl.paletteTool]),
                style: TextStyle(color: c.accent, fontWeight: FontWeight.w600),
              ),
            ],
            const Spacer(),
            Text(trf('Estilo: {0}', [styleName(ideStyle.value)])),
            sep(),
            Text(ideLanguages[ideLanguage.value] ?? ideLanguage.value),
          ],
        ),
      ),
    );
  }
}

/// Um painel do Moderno: cartão arredondado solto sobre o fundo, com título opcional.
class _ModernCard extends StatelessWidget {
  const _ModernCard({required this.child, this.title, this.trailing, this.actions = const [], this.header});
  final Widget child;
  final String? title;
  final Widget? trailing;
  final List<Widget> actions;

  /// Um cabeçalho próprio, no lugar do título.
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?header,
          if (title != null)
            SizedBox(
              height: IdeDims.header,
              child: Padding(
                padding: const EdgeInsets.only(left: 14, right: 8),
                child: Row(
                  children: [
                    Text(
                      title!,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.text),
                    ),
                    if (trailing != null) ...[const SizedBox(width: 8), trailing!],
                    const Spacer(),
                    ...actions,
                  ],
                ),
              ),
            ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Divisória arrastável do Moderno: o próprio intervalo de 8 px entre os cartões.
class _ModernSplitter extends StatelessWidget {
  const _ModernSplitter({required this.axis, required this.onDrag});
  final Axis axis;
  final ValueChanged<double> onDrag;

  @override
  Widget build(BuildContext context) {
    final h = axis == Axis.horizontal;
    return MouseRegion(
      cursor: h ? SystemMouseCursors.resizeColumn : SystemMouseCursors.resizeRow,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: h ? (e) => onDrag(e.delta.dx) : null,
        onVerticalDragUpdate: h ? null : (e) => onDrag(e.delta.dy),
        child: SizedBox(width: h ? _mGap : null, height: h ? null : _mGap),
      ),
    );
  }
}

/// A área de trabalho do Moderno (com um projeto aberto).
class _ModernWorkArea extends StatefulWidget {
  const _ModernWorkArea({required this.page});
  final StudioPageState page;

  @override
  State<_ModernWorkArea> createState() => _ModernWorkAreaState();
}

class _ModernWorkAreaState extends State<_ModernWorkArea> {
  StudioPageState get page => widget.page;
  StudioController get ctl => page.ctl;
  StudioSettings get _s => ctl.settings;

  // Tamanhos dos painéis (lembrados nas definições, à parte dos do Clássico).
  late double leftW = _s.size('mLeftW', 284);
  late double paletteH = _s.size('mPaletteH', 360);
  late double inspectorW = _s.size('mInspectorW', 340);
  late double messagesH = _s.size('mMessagesH', 168);
  late bool messagesOpen = (_s.layout['mMessagesOpen'] ?? 1) > 0;

  void _save() {
    _s.layout
      ..['mLeftW'] = leftW
      ..['mPaletteH'] = paletteH
      ..['mInspectorW'] = inspectorW
      ..['mMessagesH'] = messagesH
      ..['mMessagesOpen'] = messagesOpen ? 1 : 0;
    _s.saveSoon();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final small = size.width < 1500;
    final c = IdeColors.of(context);
    // A 1366 × 768 as colunas encolhem (250 e 280), como na especificação.
    final lw = small ? math.min(leftW, 250.0) : leftW;
    final iw = small ? math.min(inspectorW, 280.0) : inspectorW;
    final assistant = page.widget.assistant != null && page.showAssistant;
    return Container(
      color: c.chrome,
      padding: const EdgeInsets.fromLTRB(0, 0, _mGap, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _rail(c),
          SizedBox(
            width: lw,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: page.showFiles
                  // Os ficheiros do projeto (pela barra lateral), no lugar dos componentes e da estrutura.
                  ? [
                      Expanded(
                        child: _ModernCard(title: tr('Ficheiros'), child: ProjectFilesView(ctl: ctl)),
                      ),
                      const SizedBox(height: _mGap),
                    ]
                  : [
                SizedBox(
                  height: paletteH,
                  child: _ModernCard(
                    title: tr('Componentes'),
                    child: ModernPalette(ctl: ctl, searchFocus: page._paletteSearchFocus, compact: small),
                  ),
                ),
                _ModernSplitter(
                  axis: Axis.vertical,
                  onDrag: (dy) {
                    setState(() => paletteH = (paletteH + dy).clamp(140, size.height - 300));
                    _save();
                  },
                ),
                Expanded(
                  child: _ModernCard(
                    title: tr('Estrutura'),
                    trailing: ctl.active == null
                        ? null
                        : Text(
                            ctl.active!.root.name,
                            style: TextStyle(fontSize: IdeDims.font, color: c.textMuted),
                          ),
                    child: StructureView(ctl: ctl),
                  ),
                ),
                const SizedBox(height: _mGap),
              ],
            ),
          ),
          _ModernSplitter(
            axis: Axis.horizontal,
            onDrag: (dx) {
              setState(() => leftW = (leftW + dx).clamp(220, 480));
              _save();
            },
          ),
          Expanded(child: _center(c, small)),
          _ModernSplitter(
            axis: Axis.horizontal,
            onDrag: (dx) {
              setState(() => inspectorW = (inspectorW - dx).clamp(260, 640));
              _save();
            },
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: _mGap),
            child: SizedBox(
              width: assistant ? page.assistantW.clamp(300, 520) : iw,
              child: assistant ? _assistant() : _inspector(c),
            ),
          ),
        ],
      ),
    );
  }

  /// A barra lateral: atalhos para vistas que já existem (Desenho, Código, Assistente) e, em
  /// baixo, Ajuda e Opções.
  Widget _rail(IdeColors c) {
    final has = ctl.active != null;
    Widget item(IconData icon, IconData activeIcon, String tip, bool active, VoidCallback? on, {Key? key}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Tooltip(
        message: tip,
        child: IdeHover(
          enabled: on != null,
          builder: (context, hovered) => InkWell(
            key: key,
            onTap: on,
            hoverColor: Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: active ? IdeModernColors.of(context).accentSoft : (hovered ? c.hover : null),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                active ? activeIcon : icon,
                size: 20,
                color: on == null ? c.textFaint : (active ? c.accent : c.icon),
              ),
            ),
          ),
        ),
      ),
    );
    final assistant = page.widget.assistant != null;
    return SizedBox(
      width: _mRail,
      child: Column(
        children: [
          const SizedBox(height: 4),
          item(
            Icons.dashboard_outlined,
            Icons.dashboard_rounded,
            tr('Desenho do formulário (F12 alterna)'),
            has && ctl.view == EditorView.design && !(assistant && page.showAssistant),
            has ? () => ctl.setView(EditorView.design) : null,
            key: const ValueKey('rail-design'),
          ),
          item(
            Icons.code_rounded,
            Icons.code_rounded,
            tr('O teu código Dart (F12 alterna)'),
            has && ctl.view == EditorView.code,
            has ? () => ctl.setView(EditorView.code) : null,
            key: const ValueKey('rail-code'),
          ),
          item(
            Icons.folder_outlined,
            Icons.folder_rounded,
            tr('Ficheiros do projeto'),
            page.showFiles,
            has ? () => page._setShowFiles(!page.showFiles) : null,
            key: const ValueKey('rail-files'),
          ),
          if (assistant)
            item(
              Icons.auto_awesome_outlined,
              Icons.auto_awesome,
              tr('Assistente: LaLa ou Claude (Ctrl+Shift+A)'),
              page.showAssistant,
              page.toggleAssistant,
              key: const ValueKey('rail-assistant'),
            ),
          const Spacer(),
          item(Icons.help_outline_rounded, Icons.help_rounded, tr('Ajuda (F1)'), false, () => page.openHelp()),
          item(Icons.settings_outlined, Icons.settings_rounded, tr('Opções…'), false, page.toolOptions),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  /// Largura da área do meio abaixo da qual a barra de vistas mostra só os ícones.
  static const _viewBarMinWidth = 460.0;

  Widget _center(IdeColors c, bool small) {
    final d = ctl.active!;
    final proj = ctl.project!;
    final canAlign = d.selected != null && !d.selected!.isRoot;
    final m = IdeModernColors.of(context);
    // O separador de um ficheiro aberto (não formulário), com × para fechar.
    Widget fileTab(FileDoc f) {
      final sel = identical(f, ctl.activeFile);
      return Tooltip(
        message: [ctl.relPath(f.path), if (f.dirty) tr('por gravar')].join(' · '),
        child: IdeHover(
          builder: (context, hovered) => InkWell(
            key: ValueKey('file-tab-${ctl.relPath(f.path)}'),
            onTap: () => ctl.activateFile(f),
            hoverColor: Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 32,
              margin: const EdgeInsets.only(right: 4),
              padding: const EdgeInsets.only(left: 12, right: 6),
              decoration: BoxDecoration(
                color: sel ? c.surface : (hovered ? c.hover : null),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: sel ? c.border : Colors.transparent),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(f.readOnly ? Icons.lock_outline_rounded : Icons.article_outlined, size: 16, color: c.textMuted),
                const SizedBox(width: 8),
                Text(f.name,
                    style: TextStyle(
                        fontSize: IdeDims.font,
                        fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
                        color: sel ? c.text : c.textMuted)),
                if (f.dirty) ...[
                  const SizedBox(width: 8),
                  Container(width: 7, height: 7, decoration: BoxDecoration(color: c.warning, shape: BoxShape.circle)),
                ],
                const SizedBox(width: 4),
                SmallIconButton(
                  key: ValueKey('file-tab-close-${ctl.relPath(f.path)}'),
                  icon: Icons.close_rounded,
                  size: 14,
                  extent: 22,
                  tooltip: tr('Fechar'),
                  onPressed: () => closeFileTab(context, ctl, f),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    Widget tab(FormDoc doc) {
      final sel = identical(doc, d) && ctl.activeFile == null;
      return Tooltip(
        message: [
          doc.name == proj.mainForm ? trf('{0} (formulário principal)', [doc.name]) : doc.name,
          if (doc.dirty) tr('por gravar'),
        ].join(' · '),
        child: IdeHover(
          builder: (context, hovered) => InkWell(
            onTap: () => ctl.activate(doc),
            hoverColor: Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 32,
              margin: const EdgeInsets.only(right: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: sel ? c.surface : (hovered ? c.hover : null),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: sel ? c.border : Colors.transparent),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    doc.name == proj.mainForm ? Icons.star_rounded : Icons.description_outlined,
                    size: 16,
                    color: doc.name == proj.mainForm ? c.star : c.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${unitName(doc.name)}.dart',
                    style: TextStyle(
                      fontSize: IdeDims.font,
                      fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
                      color: sel ? c.text : c.textMuted,
                    ),
                  ),
                  if (doc.dirty) ...[
                    const SizedBox(width: 8),
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(color: c.warning, shape: BoxShape.circle),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    final editor = switch (ctl.view) {
      _ when ctl.activeFile != null => FileEditor(ctl: ctl, file: ctl.activeFile!),
      EditorView.design => DesignSurface(key: ObjectKey(d), ctl: ctl, doc: d),
      EditorView.code => CodeEditor(
        key: ObjectKey(d),
        controller: d.code,
        focusNode: d.codeFocus,
        insight: (before, explicit) => complete(before, d.root, explicit: explicit),
        onDefinition: ctl.codeInsightOn ? (off) => ctl.goToDefinition(d.code, off) : null,
        onRename: ctl.codeInsightOn ? (off) => showSymbolRename(context, ctl, d.code, off) : null,
        onQuickFix: ctl.codeInsightOn ? (off) => showQuickFixes(context, ctl, d.code, off) : null,
        onHover: ctl.codeInsightOn ? (off) => ctl.hoverAt(d.code, off) : null,
        serverComplete: ctl.codeInsightOn ? (off) => ctl.serverCompletions(d.code, off) : null,
        onAcceptServer: ctl.codeInsightOn ? (m) => ctl.addImportsFor(d.code, m) : null,
        signatureAt: ctl.codeInsightOn ? (off) => ctl.signatureAt(d.code, off) : null,
        onReferences: ctl.codeInsightOn ? (off) => ctl.findReferences(d.code, off) : null,
        breakpoints: ctl.breakpointsOf(d.code),
        stoppedLine: ctl.stoppedLineOf(d.code),
        onToggleBreakpoint: ctl.debugger == null ? null : (l) => ctl.toggleBreakpointIn(d.code, l),
      ),
      EditorView.generated => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            color: c.surfaceAlt,
            child: Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 14, color: c.textMuted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    trf(
                      '{0}.g.dart · gerado a partir do desenho do formulário. Não se edita: o teu código fica no separador Código.',
                      [unitName(d.name)],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: IdeDims.font, color: c.textMuted),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: CodeEditor(key: ObjectKey(('gen', d)), controller: page._generated(d), readOnly: true),
          ),
        ],
      ),
    };
    final hint = switch (ctl.view) {
      EditorView.design => tr('Setas movem · Shift+setas redimensionam'),
      EditorView.code => tr('Ctrl+Espaço: sugestões'),
      EditorView.generated => tr('Só de leitura'),
    };
    // (abaixo de _viewBarMinWidth os segmentos ficam só com o ícone: com rótulos a barra não cabe)
    final floating = LayoutBuilder(
      builder: (context, box) {
        final iconsOnly = box.maxWidth < _viewBarMinWidth;
        return Container(
          key: const ValueKey('modern-view-bar'),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: c.raised,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.border),
            boxShadow: m.floatShadow,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (v, icon, label, tip) in [
                (
                  EditorView.design,
                  Icons.design_services_outlined,
                  tr('Desenho'),
                  tr('Desenho do formulário (F12 alterna)'),
                ),
                (EditorView.code, Icons.code_rounded, tr('Código'), tr('O teu código Dart (F12 alterna)')),
                (
                  EditorView.generated,
                  Icons.lock_outline_rounded,
                  tr('Gerado'),
                  tr('Código gerado a partir do formulário (só leitura)'),
                ),
              ])
                ModernSegment(
                  key: ValueKey('modern-view-${v.name}'),
                  icon: icon,
                  label: iconsOnly ? null : label,
                  tooltip: tip,
                  selected: ctl.view == v && ctl.activeFile == null,
                  onTap: () {
                    // (com um ficheiro no editor, volta ao formulário)
                    if (ctl.activeFile != null) ctl.activate(d);
                    ctl.setView(v);
                  },
                ),
              if (!small) ...[
                Container(width: 1, height: 20, color: c.border, margin: const EdgeInsets.symmetric(horizontal: 10)),
                // (Flexible: se a área do meio for estreita, a dica encurta em vez de a barra transbordar)
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.textMuted),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Separadores em pastilha, o + e o grupo de alinhamento.
        SizedBox(
          height: 44,
          child: Row(
            children: [
              Expanded(
                child: DocTabStrip(
                  ctl: ctl,
                  tabs: [
                    for (final doc in ctl.docs) tab(doc),
                    for (final f in ctl.files) fileTab(f),
                  ],
                  trailing: SmallIconButton(
                    icon: Icons.add_rounded,
                    tooltip: tr('Novo formulário'),
                    onPressed: ctl.addForm,
                    size: 18,
                    extent: 30,
                  ),
                ),
              ),
              if (ctl.view == EditorView.design && ctl.activeFile == null)
                Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: c.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (i, (k, icon, t)) in StudioPageState._aligns.indexed)
                        if (!small || i < 6)
                          SmallIconButton(
                            icon: icon,
                            size: 18,
                            extent: 28,
                            tooltip: trf('{0} (o 1.º selecionado é a referência)', [t]),
                            onPressed: canAlign ? () => ctl.alignSelection(k) : null,
                          ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: ctl.view == EditorView.design && ctl.activeFile == null ? c.workspace : c.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: c.border),
            ),
            child: Stack(
              children: [
                Positioned.fill(child: editor),
                Positioned(left: 0, right: 0, bottom: 16, child: Center(child: floating)),
              ],
            ),
          ),
        ),
        if (messagesOpen)
          _ModernSplitter(
            axis: Axis.vertical,
            onDrag: (dy) {
              setState(() => messagesH = (messagesH - dy).clamp(80, 480));
              _save();
            },
          )
        else
          const SizedBox(height: _mGap),
        SizedBox(
          height: messagesOpen ? (small ? math.min(messagesH, 128.0) : messagesH) : IdeDims.header + 2,
          child: _messages(c),
        ),
        const SizedBox(height: _mGap),
      ],
    );
  }

  Widget _messages(IdeColors c) {
    final errors = ctl.messages.where((m) => m.kind == MsgKind.error).length;
    final warnings = ctl.messages.where((m) => m.kind == MsgKind.warning).length;
    Widget badge(String text, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      margin: const EdgeInsets.only(right: 6),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
    return _ModernCard(
      title: tr('Mensagens'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          badge('${ctl.messages.length}', c.textMuted),
          if (errors > 0) badge(trf('{0} erros', [errors]), c.error),
          if (warnings > 0) badge(warningsBadgeLabel(warnings), c.warning),
        ],
      ),
      actions: [
        SmallIconButton(
          icon: Icons.copy_all_rounded,
          size: 18,
          tooltip: tr('Copiar tudo'),
          onPressed: ctl.messages.isEmpty ? null : () => MessagesView.copyAll(ctl),
        ),
        SmallIconButton(
          key: const ValueKey('messages-copy-names'),
          icon: Icons.person_off_outlined,
          size: 18,
          tooltip: MessagesView.copyNamesHint(ctl),
          selected: ctl.settings.copiarSemNomes,
          onPressed: () => ctl.setCopiarSemNomes(!ctl.settings.copiarSemNomes),
        ),
        SmallIconButton(
          icon: Icons.clear_all_rounded,
          size: 18,
          tooltip: tr('Limpar'),
          onPressed: ctl.messages.isEmpty ? null : ctl.clearMessages,
        ),
        SmallIconButton(
          key: const ValueKey('modern-messages-toggle'),
          icon: messagesOpen ? Icons.expand_more_rounded : Icons.expand_less_rounded,
          size: 18,
          tooltip: messagesOpen ? tr('Recolher') : tr('Mostrar'),
          onPressed: () {
            setState(() => messagesOpen = !messagesOpen);
            _save();
          },
        ),
      ],
      child: messagesOpen ? MessagesView(ctl: ctl) : const SizedBox(),
    );
  }

  Widget _inspector(IdeColors c) {
    final sel = ctl.active?.selected;
    final m = IdeModernColors.of(context);
    return _ModernCard(
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: IdeDims.header,
            child: Padding(
              padding: const EdgeInsets.only(left: 14, right: 8),
              child: Row(
                children: [
                  Text(
                    tr('Inspetor de objetos'),
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.text),
                  ),
                ],
              ),
            ),
          ),
          if (sel != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: m.accentSoft, borderRadius: BorderRadius.circular(8)),
                    child: RadComponentIcon(sel.type, size: 20, color: c.accent),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sel.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.text),
                        ),
                        Text(sel.type, style: TextStyle(fontSize: 12, color: c.textMuted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      child: ObjectInspector(key: page._inspectorKey, ctl: ctl),
    );
  }

  Widget _assistant() => _ModernCard(
    title: tr('Assistente'),
    actions: [
      SmallIconButton(
        icon: Icons.settings_outlined,
        size: 18,
        tooltip: tr('Opções do assistente'),
        onPressed: page.assistantOptions,
      ),
      SmallIconButton(
        icon: Icons.close_rounded,
        size: 18,
        tooltip: tr('Esconder (Ctrl+Shift+A)'),
        onPressed: page.toggleAssistant,
      ),
    ],
    child: AssistantPanel(services: page.widget.assistant!),
  );
}

/// A etiqueta dos avisos nas Mensagens: "1 aviso", "2 avisos" (+15, ponto 4).
String warningsBadgeLabel(int n) => n == 1 ? trf('{0} aviso', [n]) : trf('{0} avisos', [n]);
