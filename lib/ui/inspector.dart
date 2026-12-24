// Object Inspector: propriedades e eventos do componente selecionado.
//
// Teclado (como no Delphi): F11 traz o foco para aqui; setas mudam de linha
// (também a meio de uma edição); → e ← abrem e fecham grupos; Enter alterna
// True/False, percorre enumerados, abre editores ou começa a editar; escrever
// começa a editar o valor; Esc repõe o valor anterior.
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/codegen.dart';
import '../core/host_args.dart';
import '../core/host_builder.dart';
import '../core/project_widgets.dart' show ProjectWidgetParam, projectArgValue;
import '../core/meta.dart';
import '../core/model.dart';
import '../core/prop_help.dart';
import '../core/traducoes.dart';
import '../ide/controller.dart';
import '../ide/material_icons.g.dart';
import '../ide/component_icons.dart';
import '../ide/registry_ui.dart';
import '../l10n/ide_l10n.dart';
import '../runtime/dartrad.dart' show TChart;
import 'dialogs.dart';
import 'modern/modern_palette.dart' show modernFieldDecoration, modernGroupLabel;
import 'modern/modern_widgets.dart';
import 'modern/property_groups.dart';
import 'theme.dart';
import 'widget_code_editor.dart';

/// As ajudas do rodapé, na língua do IDE.
String? _propHelp(String type, String key) => propHelp(type, key, lang: ideLanguage.value);
String? _eventHelp(String type, String event) => eventHelp(type, event, lang: ideLanguage.value);

class ObjectInspector extends StatefulWidget {
  const ObjectInspector({super.key, required this.ctl});
  final StudioController ctl;

  @override
  State<ObjectInspector> createState() => ObjectInspectorState();
}

/// Uma linha do inspetor.
class _Row {
  _Row({
    required this.id,
    required this.label,
    required this.value,
    this.indent = 0,
    this.bold = false,
    this.lead,
    this.onEnter,
    this.onDoubleTap,
    this.helpTitle,
    this.help,
    this.expandKey,
    this.parentId,
    this.textKey,
  });

  /// Identifica a linha (Caption, Font, Font.Size, Anchors.akLeft, OnClick).
  final String id;
  final String label;
  final Widget value;
  final int indent;
  final bool bold;
  final Widget? lead;
  final VoidCallback? onEnter;
  final VoidCallback? onDoubleTap;
  final String? helpTitle;
  final String? help;

  /// Linhas que abrem e fecham (Font, Anchors).
  final String? expandKey;

  /// Linha de um grupo: o grupo a que pertence.
  final String? parentId;

  /// Linhas com campo de texto: para começar a editar pelo teclado.
  final GlobalKey<_TextValueState>? textKey;
}

class ObjectInspectorState extends State<ObjectInspector> {
  int tab = 0;

  /// Pesquisa de propriedades (só no estilo Moderno).
  final _filter = TextEditingController();

  /// Grupos fechados do inspetor do Moderno; e, por linha (índice em _rows), os cabeçalhos de grupo
  /// que vêm antes dela.
  final Set<String> _closedGroups = {};
  Map<int, List<String>> _groupHeads = const {};
  final Set<String> expanded = {'Font', 'WidgetCode'};
  static double get _rowH => IdeDims.row;

  /// Espaço reservado ao ícone de expandir (Anchors, Font), para os nomes
  /// ficarem todos alinhados.
  static const _leadW = 16.0;

  /// Margem direita da lista, onde fica a barra de deslocamento.
  static const _scrollGutter = 10.0;
  double labelW = 120;

  /// Linha ativa em cada separador (lembrada ao mudar de componente).
  String? activeProp;
  String? activeEvent;

  final _focus = FocusNode(debugLabel: 'inspetor');
  final _scroll = ScrollController();
  bool _within = false;
  List<_Row> _rows = const [];
  final Map<String, GlobalKey<_TextValueState>> _textKeys = {};

  /// Cores do tema atual (atualizadas em cada build).
  IdeColors col = IdeColors.light;

  StudioController get ctl => widget.ctl;

  @override
  void dispose() {
    _focus.dispose();
    _scroll.dispose();
    _filter.dispose();
    super.dispose();
  }

  /// F11: foco no inspetor, no separador das propriedades.
  void focusList() {
    if (tab != 0) setState(() => tab = 0);
    _focus.requestFocus();
    _ensureVisible();
  }

  String? get _activeId {
    final want = tab == 0 ? activeProp : activeEvent;
    if (_rows.any((r) => r.id == want)) return want;
    return _rows.isEmpty ? null : _rows.first.id;
  }

  int get _activeIndex {
    final id = _activeId;
    return _rows.indexWhere((r) => r.id == id);
  }

  void _setActive(String id, {bool scroll = true}) {
    if (tab == 0) {
      if (activeProp == id) return;
      activeProp = id;
    } else {
      if (activeEvent == id) return;
      activeEvent = id;
    }
    setState(() {});
    if (scroll) _ensureVisible();
  }

  void _ensureVisible() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final i = _activeIndex;
      if (i < 0 || !_scroll.hasClients) return;
      final top = i * _rowH;
      final view = _scroll.position.viewportDimension;
      if (top < _scroll.offset) {
        _scroll.jumpTo(top);
      } else if (top + _rowH > _scroll.offset + view) {
        _scroll.jumpTo((top + _rowH - view).clamp(0, _scroll.position.maxScrollExtent));
      }
    });
  }

  GlobalKey<_TextValueState> _tk(CompModel c, String id) {
    if (_textKeys.length > 600) _textKeys.clear();
    return _textKeys.putIfAbsent('${identityHashCode(c)}|$tab|$id', () => GlobalKey<_TextValueState>());
  }

  void _move(int delta) {
    if (_rows.isEmpty) return;
    final i = _activeIndex < 0 ? 0 : _activeIndex;
    _setActive(_rows[(i + delta).clamp(0, _rows.length - 1)].id);
    _focus.requestFocus();
  }

  void _toggleExpand(String key) =>
      setState(() => expanded.contains(key) ? expanded.remove(key) : expanded.add(key));

  void _enter(_Row r) {
    if (r.onEnter != null) {
      r.onEnter!();
    } else if (r.textKey != null) {
      r.textKey!.currentState?.startEdit(null);
    } else if (r.expandKey != null) {
      _toggleExpand(r.expandKey!);
    }
  }

  KeyEventResult _onKey(FocusNode n, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    // Só quando a própria lista tem o foco: as teclas de um campo em edição
    // também sobem até aqui e não podem ser tratadas como navegação.
    if (!_focus.hasPrimaryFocus || _rows.isEmpty) return KeyEventResult.ignored;
    final k = e.logicalKey;
    final i = _activeIndex < 0 ? 0 : _activeIndex;
    final step = switch (k) {
      LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.pageDown => 10,
      LogicalKeyboardKey.pageUp => -10,
      LogicalKeyboardKey.home => -_rows.length,
      LogicalKeyboardKey.end => _rows.length,
      _ => 0,
    };
    if (step != 0) {
      _move(step);
      return KeyEventResult.handled;
    }
    final r = _rows[i];
    if (k == LogicalKeyboardKey.arrowRight && r.expandKey != null) {
      if (!expanded.contains(r.expandKey)) _toggleExpand(r.expandKey!);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowLeft) {
      if (r.expandKey != null && expanded.contains(r.expandKey)) {
        _toggleExpand(r.expandKey!);
      } else if (r.parentId != null) {
        _setActive(r.parentId!);
      }
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter || k == LogicalKeyboardKey.f2) {
      _enter(r);
      return KeyEventResult.handled;
    }
    // Começar a escrever edita o valor (como no Delphi).
    final kb = HardwareKeyboard.instance;
    final ch = e.character;
    if (r.textKey != null &&
        ch != null &&
        ch.runes.length == 1 &&
        ch.runes.first >= 32 &&
        !kb.isControlPressed &&
        !kb.isAltPressed) {
      r.textKey!.currentState?.startEdit(ch);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    col = IdeColors.of(context);
    final doc = ctl.active;
    if (doc == null) return const SizedBox();
    final sel = doc.selected ?? doc.root;
    final all = [doc.root, ...doc.root.descendants];
    final current = all.any((m) => identical(m, sel)) ? sel : doc.root;
    _rows = tab == 0 ? _propRows(doc, current) : _eventRows(doc, current);
    // No Moderno: Propriedades | Eventos num segmentado, com pesquisa; o componente está no
    // cabeçalho do painel (a lista dos componentes fica só para a seleção múltipla).
    final modern = ideStyle.modern;
    final q = _filter.text.trim().toLowerCase();
    if (modern && q.isNotEmpty) _rows = [for (final r in _rows) if (r.id.toLowerCase().contains(q)) r];
    // Os grupos (Comum, Posição, Aspeto…): só nas propriedades e sem pesquisa.
    _groupHeads = const {};
    if (modern && tab == 0 && q.isEmpty && !doc.multi) {
      final out = <_Row>[];
      final heads = <int, List<String>>{};
      String? cur;
      for (final r in _rows) {
        final g = inspectorGroupOf(r.parentId ?? r.id.split('.').first);
        if (g != cur) {
          cur = g;
          (heads[out.length] ??= []).add(g);
        }
        if (!_closedGroups.contains(g)) out.add(r);
      }
      _rows = out;
      _groupHeads = heads;
    }
    final activeId = _activeId;
    return Column(children: [
      if (modern) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: ModernSegmented(expand: true, children: [
            ModernSegment(
                key: const ValueKey('inspector-props'),
                label: tr('Propriedades'),
                selected: tab == 0,
                onTap: () => setState(() => tab = 0)),
            ModernSegment(
                key: const ValueKey('inspector-events'),
                label: tr('Eventos'),
                selected: tab == 1,
                onTap: () => setState(() => tab = 1)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: SizedBox(
            height: 34,
            child: TextField(
              key: const ValueKey('inspector-search'),
              controller: _filter,
              style: TextStyle(fontSize: IdeDims.font, color: col.text),
              textAlignVertical: TextAlignVertical.center,
              decoration: modernFieldDecoration(context,
                  hint: tab == 0 ? tr('Procurar propriedade') : tr('Procurar evento'), icon: Icons.search_rounded),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ),
      ],
      if (!modern || doc.multi)
      Padding(
        padding: const EdgeInsets.all(IdeDims.gap4),
        child: Container(
          height: 26,
          padding: const EdgeInsets.only(left: 6, right: 2),
          decoration: BoxDecoration(
            color: col.surface,
            border: Border.all(color: col.borderStrong),
            borderRadius: BorderRadius.circular(IdeDims.radius),
          ),
          child: Row(children: [
            doc.multi
                ? Icon(Icons.select_all, size: IdeDims.icon, color: col.accent)
                : RadComponentIcon(current.type, size: IdeDims.icon, color: col.accent, accent: col.accent),
            const SizedBox(width: 6),
            Expanded(
              child: doc.multi
                  ? Text(trf('{0} componentes selecionados', [doc.selection.length]),
                      style: TextStyle(fontSize: IdeDims.font, fontWeight: FontWeight.w600, color: col.text))
                  : DropdownButtonHideUnderline(
                      child: DropdownButton<CompModel>(
                        isExpanded: true,
                        isDense: true,
                        value: current,
                        iconSize: IdeDims.iconTool,
                        iconEnabledColor: col.textMuted,
                        style: TextStyle(fontFamily: IdeDims.uiFont, fontSize: IdeDims.font, color: col.text),
                        items: [
                          for (final m in all)
                            DropdownMenuItem(
                              value: m,
                              child: Text.rich(
                                TextSpan(children: [
                                  TextSpan(text: m.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  TextSpan(text: ': ${m.type}', style: TextStyle(color: col.textMuted)),
                                ]),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (m) => ctl.select(m),
                      ),
                    ),
            ),
          ]),
        ),
      ),
      if (!modern)
      Container(
        height: IdeDims.header,
        decoration: BoxDecoration(
          color: col.surfaceAlt,
          border: Border(top: BorderSide(color: col.line), bottom: BorderSide(color: col.border)),
        ),
        child: Row(children: [
          IdeTab(label: tr('Propriedades'), selected: tab == 0, onTap: () => setState(() => tab = 0)),
          IdeTab(label: tr('Eventos'), selected: tab == 1, onTap: () => setState(() => tab = 1)),
        ]),
      ),
      if (tab == 0 && !doc.multi && current.meta.props.any((p) => isTranslatable(p.key)))
        _languageBar(doc),
      Expanded(
        child: Focus(
          focusNode: _focus,
          onKeyEvent: _onKey,
          onFocusChange: (f) => setState(() => _within = f),
          child: LayoutBuilder(builder: (context, cons) {
            labelW = (cons.maxWidth * 0.46).clamp(90, 170);
            return IdeAlwaysScrollbar(
              child: ListView(
                controller: _scroll,
                // A barra de deslocamento fica sempre à vista: tem a sua margem, para não
                // tapar as setas das listas nem os botões "…".
                padding: const EdgeInsets.only(right: _scrollGutter),
                children: [
                  for (final (i, r) in _rows.indexed) ...[
                    for (final g in _groupHeads[i] ?? const <String>[]) _groupHeader(g),
                    _buildRow(r, r.id == activeId),
                  ],
                  for (final g in _groupHeads[_rows.length] ?? const <String>[]) _groupHeader(g),
                  if (tab == 1 && !doc.multi && current.meta.events.isNotEmpty)
                    IdeHint(
                      tr('Duplo clique no nome do evento (ou Enter, ou …) cria o procedimento e abre o código. O botão do fluxograma desenha o evento com ações, sem escrever código. Escreve um nome e Enter para usar outro procedimento.'),
                      padding: const EdgeInsets.all(IdeDims.gap8),
                    ),
                  if (tab == 1 && doc.multi) IdeHint(tr('Seleciona um só componente para ver os eventos.')),
                  if (tab == 1 && !doc.multi && current.meta.events.isEmpty)
                    IdeHint(tr('Este componente não tem eventos.')),
                ],
              ),
            );
          }),
        ),
      ),
      _footer(),
    ]);
  }

  /// A língua em que se editam os textos traduzíveis (Caption, Hint…): '' é a do desenho; outra
  /// (`en`) edita as versões `Caption@en`. Fica ao mudar de componente.
  String textLang = '';

  /// A barra "Textos em:" por cima das propriedades: a língua do desenho, as que o formulário já
  /// tem e "Nova língua…".
  Widget _languageBar(FormDoc doc) {
    final langs = {...languagesIn(doc.root), if (textLang.isNotEmpty) textLang}.toList()..sort();
    const add = '+';
    Future<void> pick(String? v) async {
      if (v == null) return;
      if (v != add) return setState(() => textLang = v);
      final code = await showTextPrompt(
        context,
        title: tr('Nova língua dos textos'),
        label: tr('Código da língua (en, es, fr, pt_BR…)'),
        help: tr('Os textos traduzíveis deste formulário ganham uma versão nesta língua; na app, mudam quando o Application.locale muda.'),
      );
      final c = code?.trim() ?? '';
      if (!mounted || c.isEmpty) return;
      if (!languageCode.hasMatch(c)) {
        ctl.log(trf('"{0}" não é um código de língua (por exemplo: en, es, pt_BR).', [c]), MsgKind.warning);
        return;
      }
      setState(() => textLang = c);
    }

    return Padding(
      key: const ValueKey('inspector-lang'),
      padding: const EdgeInsets.fromLTRB(IdeDims.gap8, 0, IdeDims.gap8, IdeDims.gap4),
      child: Row(children: [
        Icon(Icons.translate, size: IdeDims.icon, color: textLang.isEmpty ? col.textMuted : col.accent),
        const SizedBox(width: 6),
        Text(tr('Textos em:'), style: TextStyle(fontSize: IdeDims.font, color: col.textMuted)),
        const SizedBox(width: 6),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              key: const ValueKey('inspector-lang-select'),
              isExpanded: true,
              isDense: true,
              value: textLang,
              style: TextStyle(fontFamily: IdeDims.uiFont, fontSize: IdeDims.font, color: col.text),
              items: [
                DropdownMenuItem(value: '', child: Text(tr('língua do desenho'))),
                for (final l in langs) DropdownMenuItem(value: l, child: Text(l)),
                DropdownMenuItem(value: add, child: Text(tr('Nova língua…'))),
              ],
              onChanged: pick,
            ),
          ),
        ),
      ]),
    );
  }

  /// A linha de um texto traduzível na língua [textLang]: edita a versão `Prop@língua`; vazio
  /// apaga a versão (fica o texto do desenho).
  _Row _versionRow(CompModel c, PropDesc pd, {String? label, int indent = 0, String? parentId}) {
    final vk = versionKey(pd.key, textLang);
    final vpd = PropDesc(vk, PType.string, designOnly: true);
    final design = c.prop(pd.key);
    return _Row(
      id: pd.key,
      label: '${label ?? pd.key} · $textLang',
      value: _text(c, vk,
          value: c.props[vk] as String? ?? '', onCommit: (s) => ctl.setProp(c, vpd, s.isEmpty ? null : s)),
      indent: indent,
      parentId: parentId,
      bold: c.props.containsKey(vk),
      textKey: _tk(c, vk),
      helpTitle: trf('em {0}; no desenho: "{1}"', [textLang, design is String ? design : '']),
      help: _propHelp(c.type, pd.key),
    );
  }

  /// As versões de um texto traduzível, para o rodapé (`en: Customers · es: Clientes`).
  String? _versionsNote(CompModel c, PropDesc pd) {
    if (!isTranslatable(pd.key)) return null;
    final v = versionsOf(c, pd.key);
    if (v.isEmpty) return null;
    return [for (final e in (v.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))) '${e.key}: ${e.value}']
        .join(' · ');
  }

  /// Rodapé: o que é a linha ativa (tipo, predefinido e uma frase).
  Widget _footer() {
    final i = _activeIndex;
    final r = i < 0 ? null : _rows[i];
    final small = TextStyle(fontSize: IdeDims.fontSmall, color: col.textMuted);
    Widget body;
    if (r == null || (r.helpTitle == null && r.help == null)) {
      body = Text.rich(
        TextSpan(children: [
          TextSpan(text: tr('Negrito'), style: TextStyle(fontWeight: FontWeight.w600, color: col.changed)),
          TextSpan(text: tr(': valor diferente do predefinido')),
        ]),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: small,
      );
    } else {
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text.rich(
          TextSpan(children: [
            TextSpan(
                text: r.id.replaceAll('Anchors.', ''),
                style: TextStyle(fontWeight: FontWeight.w600, color: col.text)),
            if (r.helpTitle != null) TextSpan(text: '  ${r.helpTitle}'),
          ]),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: small,
        ),
        if (r.help != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(r.help!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: IdeDims.fontSmall, color: col.text, height: 1.25)),
          ),
      ]);
    }
    return Container(
      height: 56,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8, vertical: 5),
      alignment: Alignment.topLeft,
      decoration: BoxDecoration(color: col.surfaceAlt, border: Border(top: BorderSide(color: col.line))),
      // Corta em vez de transbordar se a letra for maior (escala do Windows).
      child: SingleChildScrollView(physics: const NeverScrollableScrollPhysics(), child: body),
    );
  }

  /// Cabeçalho de um grupo do Moderno (COMUM, POSIÇÃO…), que abre e fecha.
  Widget _groupHeader(String g) {
    final open = !_closedGroups.contains(g);
    return InkWell(
      key: ValueKey('inspector-group-$g'),
      onTap: () => setState(() => open ? _closedGroups.add(g) : _closedGroups.remove(g)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
        child: Row(children: [
          Icon(open ? Icons.expand_more_rounded : Icons.chevron_right_rounded, size: 16, color: col.textFaint),
          const SizedBox(width: 4),
          Text(tr(g).toUpperCase(), style: modernGroupLabel(col)),
        ]),
      ),
    );
  }

  /// Uma linha no Moderno: nome à esquerda e o valor numa caixa arredondada (contorno de acento e
  /// anel suave na linha ativa).
  Widget _buildModernRow(_Row r, bool active) {
    final m = IdeModernColors.of(context);
    return Listener(
      onPointerDown: (_) => _setActive(r.id, scroll: false),
      child: IdeHover(
        builder: (context, hovered) => SizedBox(
          height: _rowH,
          child: Row(children: [
            GestureDetector(
              onTap: () => _focus.requestFocus(),
              onDoubleTap: r.onDoubleTap ?? () => _enter(r),
              child: Container(
                width: labelW,
                padding: EdgeInsets.only(left: 6.0 + r.indent * 12),
                color: Colors.transparent,
                alignment: Alignment.centerLeft,
                child: Row(children: [
                  SizedBox(width: _leadW, child: r.lead),
                  Flexible(
                    child: Text(r.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: IdeDims.font,
                            fontWeight: r.bold ? FontWeight.w600 : FontWeight.normal,
                            color: active ? col.accent : (r.bold ? col.changed : col.text))),
                  ),
                ]),
              ),
            ),
            Expanded(
              child: Container(
                height: 28,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: col.surfaceAlt,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: active ? col.accent : (hovered ? col.borderStrong : col.border)),
                  boxShadow: active && _within ? [BoxShadow(color: m.accentSoft, spreadRadius: 3)] : null,
                ),
                clipBehavior: Clip.antiAlias,
                child: r.value,
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildRow(_Row r, bool active) {
    if (ideStyle.modern) return _buildModernRow(r, active);
    final labelBg = active ? (_within ? col.selection : col.hover) : null;
    final valueBg = active ? Color.alphaBlend(col.selection.withValues(alpha: _within ? 0.45 : 0.25), col.surface) : col.surface;
    return Listener(
      onPointerDown: (_) => _setActive(r.id, scroll: false),
      child: IdeHover(
        builder: (context, hovered) => Container(
          height: _rowH,
          decoration: BoxDecoration(
            color: valueBg,
            border: Border(bottom: BorderSide(color: col.line)),
          ),
          child: Row(children: [
            GestureDetector(
              onTap: () => _focus.requestFocus(),
              onDoubleTap: r.onDoubleTap ?? () => _enter(r),
              child: Container(
                width: labelW,
                padding: EdgeInsets.only(left: 2.0 + r.indent * 12),
                color: labelBg ?? (hovered ? col.hover : col.surfaceAlt),
                alignment: Alignment.centerLeft,
                child: Row(children: [
                  SizedBox(width: _leadW, child: r.lead),
                  Flexible(
                    child: Text(r.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: IdeDims.font,
                            fontWeight: r.bold ? FontWeight.w600 : FontWeight.normal,
                            color: r.bold ? col.changed : col.text)),
                  ),
                ]),
              ),
            ),
            Container(width: 1, color: col.border),
            Expanded(child: r.value),
          ]),
        ),
      ),
    );
  }

  Widget _expander(String key) => InkWell(
        onTap: () => _toggleExpand(key),
        child: Icon(expanded.contains(key) ? Icons.expand_more : Icons.chevron_right,
            size: IdeDims.icon, color: col.textMuted),
      );

  /// Valor só informativo (grupos como Font, conjuntos como Anchors).
  Widget _summary(String text) => Padding(
        padding: const EdgeInsets.only(left: IdeDims.gap4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: IdeDims.font, color: col.textMuted)),
        ),
      );

  bool get _multi => ctl.active?.multi ?? false;

  /// Muda a propriedade no componente (ou em todos os selecionados).
  void _apply(CompModel c, PropDesc pd, Object? v) =>
      _multi ? ctl.setPropAll(pd.key, v) : ctl.setProp(c, pd, v);

  String _title(PropDesc pd, [CompModel? component]) => pd.type == PType.component
      // Uma referência não tem "predefinido": diz-se o que lá cabe.
      ? trf('outro componente do formulário ({0})', [pd.enumType])
      : trf('{0}  ·  predefinido: {1}',
          [propTypeLabel(pd, lang: ideLanguage.value),
           component?.material3Default(pd.key)?.toString() ?? propDefaultLabel(pd, lang: ideLanguage.value)]);

  _TextValue _text(CompModel c, String id,
          {required String value, required ValueChanged<String> onCommit, bool readOnly = false}) =>
      _TextValue(
        key: _tk(c, id),
        value: value,
        readOnly: readOnly,
        onCommit: onCommit,
        onFocus: () => _setActive(id, scroll: false),
        onNavigate: _move,
        onDone: () => _focus.requestFocus(),
      );

  List<_Row> _propRows(FormDoc doc, CompModel c) {
    // Com vários selecionados: só as propriedades que todos têm.
    final common = doc.multi
        ? doc.selection
            .map((s) => {for (final p in s.meta.props) p.key})
            .reduce((a, b) => a.intersection(b))
        : null;
    final rows = <_Row>[
      if (!doc.multi)
        _Row(
          id: 'Name',
          label: 'Name',
          bold: true,
          helpTitle: c.isRoot ? tr('texto  ·  (o nome do formulário não se muda aqui)') : tr('texto'),
          help: _propHelp(c.type, 'Name'),
          textKey: c.isRoot ? null : _tk(c, 'Name'),
          value: _text(c, 'Name', value: c.name, readOnly: c.isRoot, onCommit: (v) {
            final err = ctl.rename(c, v);
            if (err != null) {
              ctl.log(err, MsgKind.error);
              setState(() {});
            }
          }),
        ),
    ];
    // Itens de topo: propriedades simples e grupos (Font), por ordem alfabética.
    final items = <String, List<PropDesc>>{};
    for (final pd in c.meta.props) {
      if (common != null && !common.contains(pd.key)) continue;
      // Os painéis também têm Elevation, mas a omissão é diferente da dos FAB.
      if (pd.key == 'Elevation') {
        final selection = doc.multi ? doc.selection : [c];
        if (selection.any((s) => s.type == 'TButton') &&
            selection.any((s) => s.type != 'TButton' ||
                !const {'bsFab', 'bsFabSmall', 'bsFabLarge'}.contains(s.prop('Style')))) {
          continue;
        }
      }
      // O Slot (o ramo de um TWidgetHost estruturado) só conta nos filhos de um TWidgetHost.
      if (pd.key == 'Slot' && (doc.multi ? doc.selection : [c]).any((s) => s.parent?.type != 'TWidgetHost')) continue;
      // As propriedades da camada só nos filhos de um TLayerPanel; e lá a posição de sempre não conta.
      final inLayers = (doc.multi ? doc.selection : [c]).map((s) => s.parent?.type == 'TLayerPanel');
      if (layerChildProps.contains(pd.key) && inLayers.any((v) => !v)) continue;
      if (layerHiddenProps.contains(pd.key) && inLayers.any((v) => v)) continue;
      items.putIfAbsent(pd.group.isEmpty ? pd.key : pd.group, () => []).add(pd);
    }
    // No Moderno, pela ordem dos grupos (Comum, Posição, Aspeto…); no Clássico, alfabética.
    final names = ideStyle.modern ? sortForInspector(items.keys) : (items.keys.toList()..sort());
    if (!ideStyle.modern && names.contains('Items') && names.remove('CheckedIndices')) {
      names.insert(names.indexOf('Items') + 1, 'CheckedIndices');
    }
    for (final n in names) {
      final list = items[n]!;
      final first = list.first;
      if (first.group.isNotEmpty) {
        final changed = list.any((pd) => c.props.containsKey(pd.key));
        rows.add(_Row(
          id: n,
          label: n,
          value: _summary('(T$n)'),
          bold: changed,
          lead: _expander(n),
          expandKey: n,
          help: _propHelp(c.type, n),
        ));
        if (expanded.contains(n)) {
          for (final pd in list) {
            rows.add(_propRow(c, pd, label: pd.label, indent: 1, parentId: n));
          }
        }
        continue;
      }
      if (first.type == PType.anchors) {
        final v = (c.prop(first.key) as List? ?? const []).cast<String>();
        rows.add(_Row(
          id: first.key,
          label: first.key,
          value: _summary('[${v.join(',')}]'),
          bold: c.props.containsKey(first.key),
          lead: _expander(first.key),
          expandKey: first.key,
          helpTitle: _title(first),
          help: _propHelp(c.type, first.key),
        ));
        if (expanded.contains(first.key)) {
          for (final ak in radAnchorNames) {
            void setAk(bool on) {
              final l = [
                for (final a in radAnchorNames)
                  if (a == ak ? on : v.contains(a)) a,
              ];
              _apply(c, first, l);
            }

            rows.add(_Row(
              id: 'Anchors.$ak',
              label: ak,
              indent: 1,
              parentId: first.key,
              helpTitle: 'True/False',
              help: _propHelp(c.type, 'Anchors.$ak'),
              onEnter: () => setAk(!v.contains(ak)),
              value: _DropValue(
                value: v.contains(ak) ? 'True' : 'False',
                options: const ['False', 'True'],
                onChanged: (s) => setAk(s == 'True'),
              ),
            ));
          }
        }
        continue;
      }
      rows.add(_propRow(c, first));
      if (_isHostCode(c, first) && expanded.contains(first.key)) rows.addAll(_hostArgRows(c));
    }
    return rows;
  }

  /// A linha do código de um TWidgetHost (só com um componente selecionado).
  bool _isHostCode(CompModel c, PropDesc pd) => pd.key == 'WidgetCode' && c.type == 'TWidgetHost' && !_multi;

  /// A última leitura do código de um host (o parse só se repete quando o código muda).
  HostArgs? _argsCache;
  HostArgs _argsOf(String code) {
    final a = _argsCache;
    if (a != null && a.code == code) return a;
    return _argsCache = hostArgs(code);
  }

  /// Os argumentos do código do host, por baixo da linha WidgetCode: os literais editam-se, o resto
  /// fica só de leitura. Código que não se analisa: uma linha só de leitura com o motivo.
  /// A última leitura do builder de um host na unidade (o parse da unidade só se repete quando ela muda).
  ({String unit, String host, HostBuilder? b})? _builderCache;
  HostBuilder? _builderOf(String unit, String host) {
    final k = _builderCache;
    if (k != null && k.host == host && identical(k.unit, unit)) return k.b;
    final b = hostBuilder(unit, host);
    _builderCache = (unit: unit, host: host, b: b);
    return b;
  }

  /// Uma linha só de leitura com o motivo (código que não se analisa, builder que não se edita).
  _Row _readOnlyRow(String id, String why, [String? detail]) => _Row(
        id: id,
        label: tr('(só leitura)'),
        indent: 1,
        parentId: 'WidgetCode',
        helpTitle: detail ?? why,
        value: _summary(detail == null ? why : '$why  $detail'),
      );

  /// Os argumentos do builder de um host importado, na unidade (fatia 2): os literais editam-se lá.
  List<_Row> _unitBuilderRows(CompModel c) {
    final doc = ctl.active;
    if (doc == null) return const [];
    final b = _builderOf(doc.code.text, c.name);
    if (b == null) return const [];
    final why = b.reason;
    if (why != null) return [_readOnlyRow('WidgetCode.(unidade)', tr(why))];
    final a = _argsOf(b.code);
    final err = a.error;
    if (err != null) return [_readOnlyRow('WidgetCode.(unidade)', tr(err), a.detail)];
    return [for (final arg in a.args) _hostArgRow(c, a, arg, builder: b)];
  }

  List<_Row> _hostArgRows(CompModel c) {
    final code = c.prop('WidgetCode') as String? ?? '';
    if (code.trim().isEmpty) return _unitBuilderRows(c);
    final a = _argsOf(code);
    final err = a.error;
    if (err != null) {
      return [
        _Row(
          id: 'WidgetCode.(erro)',
          label: tr('(só leitura)'),
          indent: 1,
          parentId: 'WidgetCode',
          helpTitle: a.detail ?? tr(err),
          value: _summary(a.detail == null ? tr(err) : '${tr(err)}  ${a.detail}'),
        ),
      ];
    }
    return [
      for (final arg in a.args) _hostArgRow(c, a, arg),
      // Num widget do projeto: os parâmetros da assinatura lida que ainda não estão escritos.
      for (final p in ctl.projectArgsToAdd(c)) _addArgRow(c, p),
    ];
  }

  /// "+ parâmetro (tipo)": acrescenta-o ao código do widget do projeto, com a omissão da assinatura.
  _Row _addArgRow(CompModel c, ProjectWidgetParam p) {
    void add() {
      final why = ctl.addProjectArg(c, p);
      if (why != null) ctl.log(why, MsgKind.warning);
    }

    return _Row(
      id: 'WidgetCode.+${p.name}',
      label: '+ ${p.name}',
      indent: 1,
      parentId: 'WidgetCode',
      helpTitle: trf('{0} · omissão: {1}', [p.type, projectArgValue(p)]),
      onEnter: add,
      value: _ButtonValue(text: trf('Acrescentar ({0})', [p.type]), onPressed: add),
    );
  }

  _Row _hostArgRow(CompModel c, HostArgs a, HostArg arg, {HostBuilder? builder}) {
    void set(Object v) {
      // No WidgetCode (fatia 1), ou no builder da unidade (fatia 2, os hosts importados).
      final why = builder == null ? ctl.setHostArg(c, a, arg, v) : ctl.setHostBuilderArg(builder, a, arg, v);
      if (why == null) return;
      ctl.log(why, MsgKind.warning);
      setState(() {});
    }

    final id = 'WidgetCode.${arg.path}';
    VoidCallback? onEnter;
    GlobalKey<_TextValueState>? textKey;
    Widget value;
    switch (arg.kind) {
      case HostArgKind.string:
        textKey = _tk(c, id);
        value = _text(c, id, value: arg.value as String, onCommit: (s) => set(s));
      case HostArgKind.number:
        textKey = _tk(c, id);
        value = _text(c, id, value: '${arg.value}', onCommit: (s) {
          final n = parseFiniteNumber(s);
          if (n != null) return set(n);
          ctl.log(tr('Não é um número.'), MsgKind.warning);
          setState(() {});
        });
      case HostArgKind.boolean:
        onEnter = () => set(arg.value != true);
        value = _DropValue(
            value: '${arg.value}', options: const ['false', 'true'], onChanged: (s) => set(s == 'true'));
      case HostArgKind.enumValue:
        final opts = arg.choices;
        onEnter = () => set(opts[(opts.indexOf(arg.value as String) + 1) % opts.length]);
        value = _DropValue(value: arg.value as String, options: opts, onChanged: (s) => set(s));
      case HostArgKind.color:
        final hex = '#${(arg.value as int).toRadixString(16).toUpperCase().padLeft(8, '0')}';
        Future<void> pick() async {
          final r = await showColorDialog(context, hex);
          _focus.requestFocus();
          if (r == null) return;
          final argb = _argbOf(r);
          if (argb != null) return set(argb);
          ctl.log(tr('Essa cor vem do tema: no código do host escolhe-se uma cor fixa.'), MsgKind.warning);
        }
        onEnter = pick;
        value = _ButtonValue(text: hex, onPressed: pick);
      case HostArgKind.readOnly:
        value = _summary(arg.source.replaceAll(RegExp(r'\s+'), ' '));
    }
    return _Row(
      id: id,
      label: arg.path.split('>').last,
      indent: 1 + '>'.allMatches(arg.path).length,
      parentId: 'WidgetCode',
      value: value,
      onEnter: onEnter,
      textKey: textKey,
      helpTitle: arg.kind == HostArgKind.readOnly ? trf('{0}  ·  só leitura', [arg.path]) : arg.path,
    );
  }

  /// A cor que o seletor devolve (`#RRGGBB`, `#AARRGGBB` ou um nome com valor fixo), em ARGB; null
  /// para as cores do tema, que não cabem num literal.
  static int? _argbOf(String r) {
    if (r.startsWith('#')) {
      final v = int.tryParse(r.substring(1), radix: 16);
      if (v == null) return null;
      return r.length == 7 ? 0xFF000000 | v : (r.length == 9 ? v : null);
    }
    return radColorValues[r];
  }

  _Row _propRow(CompModel c, PropDesc pd, {String? label, int indent = 0, String? parentId}) {
    if (textLang.isNotEmpty && pd.type == PType.string && isTranslatable(pd.key) && !_multi) {
      return _versionRow(c, pd, label: label, indent: indent, parentId: parentId);
    }
    final v = c.prop(pd.key);
    void set(Object? nv) => _apply(c, pd, nv);
    Widget value;
    VoidCallback? onEnter;
    GlobalKey<_TextValueState>? textKey;
    Widget? lead;
    String? expandKey;
    String? warning;
    if (c.type == 'TChart' && pd.key == 'TooltipFormat' && v is String) {
      final unknown = TChart.unknownTooltipMarkers(v);
      if (unknown.isNotEmpty) {
        warning = trf('Marcadores desconhecidos em TooltipFormat: {0}', [unknown.join(', ')]);
        lead = Tooltip(message: warning, child: const Icon(Icons.warning_amber, size: 14));
      }
    }
    switch (pd.type) {
      case PType.string when _isHostCode(c, pd):
        // O código do host: Enter abre o editor (várias linhas, realce, validado); os argumentos
        // aparecem por baixo.
        final code = v as String? ?? '';
        // Um host importado tem o código no builder da unidade: o Enter abre-o no mesmo editor (fatia 3);
        // um builder só de leitura (dois sítios, corpo { }, dentro de um if) abre a unidade no sítio dele.
        final doc = ctl.active;
        final inUnit = code.trim().isEmpty && doc != null ? _builderOf(doc.code.text, c.name) : null;
        Future<void> editCode() async {
          if (inUnit != null && doc != null) {
            if (inUnit.reason != null) return ctl.showCodeAt(doc, inUnit.start);
            final r = await showWidgetCodeEditor(context, '${c.name}.WidgetCode', inUnit.code);
            _focus.requestFocus();
            // O editor devolve só \n: numa unidade CRLF, o OK sem mexer não é uma edição.
            if (r == null || r.replaceAll('\r', '') == inUnit.code.replaceAll('\r', '')) return;
            final why = ctl.setHostBuilderCode(inUnit, r);
            if (why != null) ctl.log(why, MsgKind.warning);
            if (mounted) setState(() {});
            return;
          }
          final r = await showWidgetCodeEditor(context, '${c.name}.WidgetCode', code);
          if (r != null) set(r);
          _focus.requestFocus();
        }
        onEnter = editCode;
        lead = _expander(pd.key);
        expandKey = pd.key;
        value = _ButtonValue(
          text: inUnit != null
              ? tr('(no código da unidade)')
              : (code.trim().isEmpty ? tr('(nenhum)') : code.split('\n').first),
          onPressed: editCode,
        );
      case PType.string when pd.key == 'Slot' && !_multi:
        // O ramo: um dos Slots do TWidgetHost pai, ou '' (o child/children dele).
        final opts = hostSlotChoices(c);
        onEnter = () => set(opts[(opts.indexOf(v as String? ?? '') + 1) % opts.length]);
        value = _DropValue(value: v as String? ?? '', options: opts, onChanged: set);
      case PType.string:
        textKey = _tk(c, pd.key);
        value = _text(c, pd.key, value: v as String? ?? '', onCommit: set);
      case PType.integer:
        textKey = _tk(c, pd.key);
        value = _text(c, pd.key, value: '${(v as num? ?? 0).toInt()}', onCommit: (s) {
          final n = int.tryParse(s.trim());
          n != null ? set(n) : setState(() {});
        });
      case PType.number:
        final n = v as num? ?? 0;
        final scale = pd.key == 'TextScaleFactor';
        final shown = n == n.roundToDouble() ? '${n.toInt()}' : '$n';
        textKey = _tk(c, pd.key);
        value = _text(c, pd.key, value: scale && !validLabelTextScale(v) ? '' : shown, onCommit: (s) {
          if (scale && s.trim().isEmpty) return set(null);
          // (só números finitos: "Infinity" e "NaN" não entram, como qualquer texto que não é um número)
          final x = parseFiniteNumber(s)?.toDouble();
          if (x == null || (scale && !validLabelTextScale(x))) return setState(() {});
          if (c.type == 'TButton' && pd.key == 'Elevation') {
            if (x == -1) return set(null);
            if (x < 0) return setState(() {});
          }
          set(x == x.roundToDouble() ? x.toInt() : x);
        });
      case PType.boolean:
        onEnter = () => set(v != true);
        value = ideStyle.modern
            ? _BoolValue(value: v == true, onChanged: set)
            : _DropValue(
            value: v == true ? 'True' : 'False',
            options: const ['False', 'True'],
            onChanged: (s) => set(s == 'True'));
      case PType.enumeration:
        if (c.type == 'TFlowPanel' && pd.key == 'Footer' &&
            (_multi ? ctl.active!.selection : [c]).any((panel) =>
                panel.parent?.isRoot != true || panel.parent?.prop('PageStyle') != 'psMaterial')) {
          value = _summary(v as String);
          break;
        }
        final opts = radEnumNames[pd.enumType]!;
        onEnter = () => set(opts[(opts.indexOf(v as String) + 1) % opts.length]);
        value = _DropValue(value: v as String, options: opts, onChanged: set);
      case PType.color:
        Future<void> pick() async {
          final r = await showColorDialog(context, v as String? ?? 'clDefault');
          if (r != null) set(r);
        }
        onEnter = pick;
        value = _ColorValue(value: v as String? ?? 'clDefault', onChanged: set, onMore: pick);
      case PType.strings:
        final lines = List<String>.from(v as List? ?? const []);
        Future<void> edit() async {
          // Os Items de um TTextos são pares texto=tradução: editam-se em duas colunas.
          final r = c.type == 'TTextos' && pd.key == 'Items'
              ? await showTextItemsEditor(context, '${c.name}.${pd.key}', c.prop('Lang') as String? ?? '', lines)
              : await showStringListEditor(context, '${c.name}.${pd.key}', lines);
          if (r != null) set(r);
          _focus.requestFocus();
        }
        onEnter = edit;
        value = _ButtonValue(
          text: lines.length == 1 ? tr('(TStrings) 1 linha') : trf('(TStrings) {0} linhas', [lines.length]),
          onPressed: edit,
        );
      case PType.icons:
        final names = List<String>.from(v as List? ?? const []);
        Future<void> editIcons() async {
          // Com Items no mesmo componente, cada ícone aparece ao lado do item a que pertence.
          final items = c.meta.prop('Items') == null ? null : c.prop('Items');
          final r = await showIconListEditor(context, '${c.name}.${pd.key}', names,
              labels: items is List ? List<String>.from(items) : const []);
          if (r != null) set(r);
          _focus.requestFocus();
        }
        onEnter = editIcons;
        final used = [for (final n in names) if (n.trim().isNotEmpty) n.trim()];
        value = _ButtonValue(
          text: used.isEmpty
              ? tr('(nenhum)')
              : used.length == 1
                  ? tr('1 ícone')
                  : trf('{0} ícones', [used.length]),
          icons: [for (final n in used.take(4)) radMaterialIcons[n] ?? Icons.help_outline],
          onPressed: editIcons,
        );
      case PType.picture:
        final path = v as String? ?? '';
        Future<void> pick() async {
          final f = await openFile(acceptedTypeGroups: [
            XTypeGroup(label: tr('Imagens'), extensions: const ['png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp']),
          ]);
          if (f != null) ctl.importPicture(c, pd, f.path);
        }
        onEnter = pick;
        value = _ButtonValue(
            text: path.isEmpty ? tr('(nenhuma)') : path, onClear: path.isEmpty ? null : () => set(''), onPressed: pick);
      case PType.icon:
        final name = v as String? ?? '';
        Future<void> pick() async {
          final r = await showIconPicker(context, name);
          if (r != null) set(r);
          _focus.requestFocus();
        }
        onEnter = pick;
        value = _ButtonValue(
          text: name.isEmpty ? tr('(nenhum)') : name,
          icons: [if (radMaterialIcons[name] != null) radMaterialIcons[name]!],
          onClear: name.isEmpty ? null : () => set(''),
          onPressed: pick,
        );
      case PType.component:
        // Outro componente do formulário (como o DataSource do Delphi): só os do tipo pedido.
        final root = ctl.active?.root;
        // Um controlo só pode ocupar um lugar e não pode conter a própria faixa.
        final unavailable = <Object?>{};
        if (root != null && pd.enumType == 'TControl') {
          for (final rail in root.descendants.where((m) => m.type == 'TNavigationRail')) {
            for (final key in ['Leading', 'Trailing']) {
              if (rail != c || key != pd.key) unavailable.add(rail.props[key]);
            }
          }
          for (var parent = c.parent; parent != null; parent = parent.parent) {
            unavailable.add(parent.name);
          }
        }
        final candidates = [
          if (root != null)
            for (final m in root.descendants)
              if (!identical(m, c) && compIsA(m.type, pd.enumType!) && !unavailable.contains(m.name))
                m,
        ];
        final cur = v as String? ?? '';
        final opts = ['', for (final m in candidates) m.name];
        // Enter percorre os que servem (e "nenhum"); um nome que já não existe sai à primeira.
        onEnter = () => set(opts[(opts.indexOf(cur) + 1) % opts.length]);
        value = _CompRefValue(value: cur, kind: pd.enumType!, candidates: candidates, onChanged: set);
      case PType.anchors:
        value = const SizedBox();
    }
    return _Row(
      id: pd.key,
      label: label ?? pd.key,
      value: value,
      indent: indent,
      parentId: parentId,
      bold: c.props.containsKey(pd.key),
      onEnter: onEnter,
      textKey: textKey,
      lead: lead,
      expandKey: expandKey,
      helpTitle: switch (_versionsNote(c, pd)) {
        final note? => '${_title(pd, c)}  ·  $note',
        _ => _title(pd, c),
      },
      help: warning ?? _propHelp(c.type, pd.key),
    );
  }

  List<_Row> _eventRows(FormDoc doc, CompModel c) {
    if (doc.multi || c.meta.events.isEmpty) return const [];
    final handlers = listHandlers(doc.code.text).toList()..sort();
    return [
      for (final e in c.meta.events)
        _Row(
          id: e,
          label: e,
          bold: c.events.containsKey(e),
          textKey: _tk(c, e),
          helpTitle: c.flows.containsKey(e)
              ? trf('→ {0} · fluxograma', [c.events[e]])
              : c.events.containsKey(e)
                  ? '→ ${c.events[e]}(TComponent sender)'
                  : trf('(sem procedimento: Enter cria {0})', [handlerDefault(c, e)]),
          help: _eventHelp(c.type, e),
          onEnter: () => ctl.editEvent(c, e),
          onDoubleTap: () => ctl.editEvent(c, e),
          value: _EventValue(
            field: _text(c, e, value: c.events[e] ?? '', onCommit: (h) => ctl.assignEvent(c, e, h)),
            value: c.events[e] ?? '',
            handlers: handlers,
            onCommit: (h) => ctl.assignEvent(c, e, h),
            onEdit: () => ctl.editEvent(c, e),
            hasFlow: c.flows.containsKey(e),
            onFlow: () => ctl.editFlow(c, e),
          ),
        ),
    ];
  }
}

// -----------------------------------------------------------------------------
// Editores de valor
// -----------------------------------------------------------------------------

class _TextValue extends StatefulWidget {
  const _TextValue({
    super.key,
    required this.value,
    required this.onCommit,
    this.readOnly = false,
    this.onFocus,
    this.onNavigate,
    this.onDone,
  });
  final String value;
  final ValueChanged<String> onCommit;
  final bool readOnly;

  /// O campo ganhou o foco (a linha passa a ser a ativa).
  final VoidCallback? onFocus;

  /// Seta para cima/baixo a meio da edição: grava e muda de linha.
  final void Function(int delta)? onNavigate;

  /// Enter ou Esc: devolve o foco à lista.
  final VoidCallback? onDone;

  @override
  State<_TextValue> createState() => _TextValueState();
}

class _TextValueState extends State<_TextValue> {
  late final tc = TextEditingController(text: widget.value);
  late final fn = FocusNode(onKeyEvent: _key);
  String? _committed;

  @override
  void initState() {
    super.initState();
    fn.addListener(() {
      if (fn.hasFocus) {
        widget.onFocus?.call();
      } else {
        _commit();
      }
    });
  }

  @override
  void didUpdateWidget(_TextValue old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _committed = null;
    if (!fn.hasFocus && tc.text != widget.value) tc.text = widget.value;
  }

  /// Começa a editar: com [initial] substitui o texto (escrever por cima),
  /// sem ele seleciona tudo.
  void startEdit(String? initial) {
    if (widget.readOnly) return;
    fn.requestFocus();
    if (initial != null) {
      tc.value = TextEditingValue(text: initial, selection: TextSelection.collapsed(offset: initial.length));
    } else {
      tc.selection = TextSelection(baseOffset: 0, extentOffset: tc.text.length);
    }
  }

  KeyEventResult _key(FocusNode n, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) {
      _commit();
      widget.onDone?.call();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.escape) {
      tc.text = widget.value;
      widget.onDone?.call();
      return KeyEventResult.handled;
    }
    if ((k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.arrowDown) && widget.onNavigate != null) {
      _commit();
      widget.onNavigate!(k == LogicalKeyboardKey.arrowDown ? 1 : -1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _commit() {
    final text = tc.text;
    final cb = widget.onCommit;
    if (text != widget.value && text != _committed && !widget.readOnly) {
      _committed = text;
      // Adiado: o foco pode sair a meio de uma reconstrução.
      Future.microtask(() => cb(text));
    }
  }

  @override
  void dispose() {
    tc.dispose();
    fn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return TextField(
      controller: tc,
      focusNode: fn,
      readOnly: widget.readOnly,
      cursorWidth: 1.5,
      style: TextStyle(
          fontFamily: IdeDims.uiFont,
          fontSize: IdeDims.font,
          color: widget.readOnly ? c.textMuted : c.text),
      decoration: const InputDecoration(
        isDense: true,
        border: InputBorder.none,
        filled: false,
        contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      ),
      onSubmitted: (_) {
        _commit();
        widget.onDone?.call();
      },
    );
  }
}

/// Um booleano no Moderno: interruptor pequeno ao lado de True/False (Enter continua a alternar).
class _BoolValue extends StatelessWidget {
  const _BoolValue({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Row(children: [
          SizedBox(
            width: 30,
            height: 18,
            child: FittedBox(
              child: Switch(
                value: value,
                onChanged: onChanged,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(value ? 'True' : 'False', style: TextStyle(fontSize: IdeDims.font, color: c.text)),
        ]),
      ),
    );
  }
}

class _DropValue extends StatelessWidget {
  const _DropValue({required this.value, required this.options, required this.onChanged});
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 2),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          isDense: true,
          focusColor: Colors.transparent,
          value: options.contains(value) ? value : null,
          style: TextStyle(fontFamily: IdeDims.uiFont, fontSize: IdeDims.font, color: c.text),
          iconSize: IdeDims.iconTool,
          iconEnabledColor: c.textMuted,
          items: [for (final o in options) DropdownMenuItem(value: o, child: Text(o))],
          onChanged: (v) {
            if (v != null && v != value) onChanged(v);
          },
        ),
      ),
    );
  }
}

class _ColorValue extends StatelessWidget {
  const _ColorValue({required this.value, required this.onChanged, required this.onMore});
  final String value;
  final ValueChanged<String> onChanged;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final names = radColorValues.keys.toList();
    final options = names.contains(value) ? names : [value, ...names];
    return Row(children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(left: 4),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              isDense: true,
              focusColor: Colors.transparent,
              value: value,
              iconSize: IdeDims.iconTool,
              iconEnabledColor: c.textMuted,
              style: TextStyle(fontFamily: IdeDims.uiFont, fontSize: IdeDims.font, color: c.text),
              items: [
                for (final o in options)
                  DropdownMenuItem(
                    value: o,
                    child: Row(children: [
                      _Swatch(color: colorPreview(o)),
                      const SizedBox(width: 6),
                      Flexible(child: Text(o, overflow: TextOverflow.ellipsis)),
                    ]),
                  ),
              ],
              onChanged: (v) {
                if (v != null && v != value) onChanged(v);
              },
            ),
          ),
        ),
      ),
      _DotsButton(onPressed: onMore),
    ]);
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color});
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: c.borderStrong),
        borderRadius: BorderRadius.circular(2),
      ),
      child: color == null ? Icon(Icons.block, size: 10, color: c.textFaint) : null,
    );
  }
}

class _ButtonValue extends StatelessWidget {
  const _ButtonValue({required this.text, required this.onPressed, this.onClear, this.icons = const []});
  final String text;

  /// Ícones mostrados antes do texto (o da propriedade Icon; os primeiros de Icons).
  final List<IconData> icons;
  final VoidCallback onPressed;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return Row(children: [
      for (final i in icons) ...[
        const SizedBox(width: 4),
        Icon(i, size: IdeDims.icon, color: c.text),
      ],
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: IdeDims.font, color: c.text)),
        ),
      ),
      if (onClear != null)
        Tooltip(
          message: tr('Limpar'),
          child: InkWell(
            onTap: onClear,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Icon(Icons.close, size: IdeDims.iconSmall, color: c.textMuted),
            ),
          ),
        ),
      _DotsButton(onPressed: onPressed),
    ]);
  }
}

/// Botão pequeno dentro de uma célula de valor ("…", fluxograma). Com [active]
/// fica com a cor de destaque (o evento já tem fluxograma).
class _CellButton extends StatelessWidget {
  const _CellButton({required this.icon, required this.onPressed, this.tooltip, this.active = false});
  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final button = IdeHover(
      builder: (context, hovered) => InkWell(
        onTap: onPressed,
        hoverColor: Colors.transparent,
        child: Container(
          width: 22,
          height: 18,
          margin: const EdgeInsets.only(right: 3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? c.selection : (hovered ? c.hover : c.surfaceAlt),
            border: Border.all(color: active ? c.accent : (hovered ? c.borderStrong : c.border)),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Icon(icon, size: IdeDims.iconSmall, color: active ? c.accent : c.icon),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}

class _DotsButton extends StatelessWidget {
  const _DotsButton({required this.onPressed, this.tooltip});
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => _CellButton(icon: Icons.more_horiz, onPressed: onPressed, tooltip: tooltip);
}

/// Valor que aponta para outro componente do formulário (DataSource, DataSet,
/// Client…), como no Delphi: só aparecem os do tipo pedido, com o ícone e o tipo.
class _CompRefValue extends StatelessWidget {
  const _CompRefValue({required this.value, required this.kind, required this.candidates, required this.onChanged});

  /// O nome do componente ('' = nenhum).
  final String value;

  /// O tipo pedido (TDataSource, TDataSet…).
  final String kind;
  final List<CompModel> candidates;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    // O nome ficou a apontar para um componente que foi apagado ou que não serve.
    final missing = value.isNotEmpty && !candidates.any((m) => m.name == value);
    final style = TextStyle(fontFamily: IdeDims.uiFont, fontSize: IdeDims.font, color: c.text);
    Widget none() => Text(tr('(nenhum)'), style: TextStyle(color: c.textMuted));
    final field = Padding(
      padding: const EdgeInsets.only(left: 4, right: 2),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          isDense: true,
          focusColor: Colors.transparent,
          value: value,
          style: style,
          iconSize: IdeDims.iconTool,
          iconEnabledColor: c.textMuted,
          // Na célula só cabe o nome; o ícone e o tipo ficam para a lista aberta.
          selectedItemBuilder: (_) => [
            for (final v in ['', if (missing) value, for (final m in candidates) m.name, if (candidates.isEmpty) '\u0000'])
              Align(
                alignment: Alignment.centerLeft,
                child: v.isEmpty
                    ? none()
                    : Row(children: [
                        if (missing && v == value) ...[
                          Icon(Icons.warning_amber_outlined, size: IdeDims.iconSmall, color: c.warning),
                          const SizedBox(width: 4),
                        ],
                        Flexible(child: Text(v, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ]),
              ),
          ],
          items: [
            DropdownMenuItem(value: '', child: none()),
            if (missing)
              DropdownMenuItem(
                value: value,
                child: Row(children: [
                  Icon(Icons.warning_amber_outlined, size: IdeDims.icon, color: c.warning),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(trf('{0} (já não existe)', [value]),
                        overflow: TextOverflow.ellipsis, style: TextStyle(color: c.warning)),
                  ),
                ]),
              ),
            for (final m in candidates)
              DropdownMenuItem(
                value: m.name,
                child: Row(children: [
                  RadComponentIcon(m.type, size: IdeDims.icon, color: c.icon, accent: c.accent),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: m.name),
                        TextSpan(text: ': ${m.type}', style: TextStyle(color: c.textMuted)),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ]),
              ),
            if (candidates.isEmpty)
              DropdownMenuItem(
                value: '\u0000',
                enabled: false,
                child: Text(trf('Não há nenhum {0} no formulário', [kind]),
                    overflow: TextOverflow.ellipsis, style: TextStyle(color: c.textFaint)),
              ),
          ],
          onChanged: (v) {
            if (v != null && v != value) onChanged(v);
          },
        ),
      ),
    );
    return missing ? Tooltip(message: trf('{0} já não existe neste formulário.', [value]), child: field) : field;
  }
}

class _EventValue extends StatelessWidget {
  const _EventValue({
    required this.field,
    required this.value,
    required this.handlers,
    required this.onCommit,
    required this.onEdit,
    this.hasFlow = false,
    this.onFlow,
  });
  final Widget field;
  final String value;
  final List<String> handlers;
  final ValueChanged<String> onCommit;
  final VoidCallback onEdit;

  /// O evento está desenhado em fluxograma.
  final bool hasFlow;
  final VoidCallback? onFlow;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return Row(children: [
      Expanded(child: field),
      if (handlers.isNotEmpty)
        PopupMenuButton<String>(
          tooltip: tr('Procedimentos existentes'),
          padding: EdgeInsets.zero,
          iconSize: IdeDims.iconTool,
          icon: Icon(Icons.arrow_drop_down, color: c.textMuted),
          onSelected: onCommit,
          itemBuilder: (_) => [
            for (final h in handlers)
              PopupMenuItem(
                  value: h,
                  height: 28,
                  child: Text(h, style: TextStyle(fontSize: IdeDims.font, color: c.text))),
            if (value.isNotEmpty)
              PopupMenuItem(
                  value: '',
                  height: 28,
                  child: Text(tr('(desligar)'), style: TextStyle(fontSize: IdeDims.font, color: c.textMuted))),
          ],
        ),
      if (onFlow != null)
        _CellButton(
          icon: Icons.account_tree_outlined,
          active: hasFlow,
          tooltip: hasFlow ? tr('Editar o fluxograma') : tr('Desenhar em fluxograma (sem escrever código)'),
          onPressed: onFlow!,
        ),
      _DotsButton(onPressed: onEdit, tooltip: hasFlow ? tr('Editar o fluxograma') : tr('Abrir o código do evento')),
    ]);
  }
}
