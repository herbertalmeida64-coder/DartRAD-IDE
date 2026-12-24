// Ferramentas ▸ Importar tema (design tokens)…: escolher um ficheiro JSON de
// tokens (W3C, Tokens Studio ou Figma Variables), ver os tokens e a proposta
// (cada linha com o lugar no tema ou "ignorar"), pré-visualizar as cores e
// aplicar ao projeto pelo mesmo caminho das Opções do projeto.
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../core/design_tokens.dart';
import '../core/project_io.dart';
import '../ide/controller.dart';
import '../ide/registry_ui.dart';
import '../runtime/dartrad.dart' show TThemeColor, clHighlight;
import 'theme.dart';
import '../l10n/ide_l10n.dart';

/// Escolhe o ficheiro, mostra o diálogo e aplica o que se aceitar ao projeto aberto.
Future<void> importDesignTokens(BuildContext context, StudioController ctl, {String? path}) async {
  final proj = ctl.project;
  if (proj == null) return;
  path ??= (await openFile(
    acceptedTypeGroups: [
      XTypeGroup(label: tr('Design tokens (JSON)'), extensions: ['json']),
    ],
    initialDirectory: proj.dir,
  ))?.path;
  if (path == null || !context.mounted) return;
  final plan = await showDesignTokensDialog(
    context,
    path: path,
    current: projectThemeOf(proj),
    fonts: ProjectIO.projectFonts(proj.dir).keys.toList(),
  );
  if (plan != null) ctl.applyDesignTokens(plan);
}

/// O diálogo para o ficheiro [path]: devolve a proposta aceite (null = cancelar).
/// [current] é o tema atual do projeto (para a pré-visualização e para o que não muda);
/// [fonts], as famílias de assets/fonts; [read] lê o ficheiro (os testes trocam-no).
Future<TokenImportPlan?> showDesignTokensDialog(
  BuildContext context, {
  required String path,
  required ProjectThemeValues current,
  List<String> fonts = const [],
  String Function(String path)? read,
}) => showIdeDialog<TokenImportPlan>(
  context,
  (_) => _TokensDialog(path: path, current: current, fonts: fonts, read: read ?? (f) => File(f).readAsStringSync()),
);

String slotLabel(ThemeSlot s) => switch (s) {
  ThemeSlot.seed => tr('Cor principal'),
  ThemeSlot.secondary => tr('Cor secundária'),
  ThemeSlot.tertiary => tr('Cor terciária'),
  ThemeSlot.error => tr('Cor de erro'),
  ThemeSlot.font => tr('Fonte do texto'),
};

String _modeLabel(String m) => switch (m) {
  'light' => tr('Claro'),
  'dark' => tr('Escuro'),
  _ => m,
};

String _roleLabel(String? r) => switch (r) {
  'surface' => tr('superfície'),
  'background' => tr('fundo'),
  'text' => tr('texto'),
  'icon' => tr('ícone'),
  'border' => tr('contorno'),
  'success' => tr('sucesso'),
  'warning' => tr('aviso'),
  'info' => tr('informação'),
  'shadow' => tr('sombra'),
  'overlay' => tr('véu'),
  'link' => tr('ligação'),
  'on' => tr('texto sobre a cor'),
  _ => r ?? '?',
};

/// Porque é que a linha não é usada (para mostrar por baixo do nome).
String unusedText(TokenRow r) => switch (r.reason) {
  UnusedReason.type => trf('não usado: o tema não tem lugar para {0}', [r.token.type.isEmpty ? '?' : r.token.type]),
  UnusedReason.role => trf('não usado: o DartRAD gera esta cor ({0}) a partir da principal', [_roleLabel(r.role)]),
  UnusedReason.notChosen => tr('não usado: outro token ficou com este lugar'),
  UnusedReason.noRole => tr('não usado: o nome não diz o papel (escolhe o lugar à mão)'),
  UnusedReason.unresolved => trf('não usado: alias por resolver ({0})', [r.token.aliasOf ?? '${r.token.token.raw}']),
  null => tr('ignorado'),
};

class _TokensDialog extends StatefulWidget {
  const _TokensDialog({required this.path, required this.current, required this.fonts, required this.read});
  final String path;
  final ProjectThemeValues current;
  final List<String> fonts;
  final String Function(String path) read;

  @override
  State<_TokensDialog> createState() => _TokensDialogState();
}

class _TokensDialogState extends State<_TokensDialog> {
  late String path = widget.path;
  TokenFile? file;
  TokenImportPlan? plan;
  String? error;

  @override
  void initState() {
    super.initState();
    _load(path);
  }

  void _load(String f) {
    path = f;
    try {
      file = parseDesignTokens(widget.read(f));
      plan = proposeTokenMapping(file!);
      error = null;
    } on DesignTokensException catch (e) {
      file = null;
      plan = null;
      error = switch (e.problem) {
        TokenFileProblem.invalidJson => trf('O ficheiro não é JSON válido: {0}', [e.detail]),
        TokenFileProblem.noTokens => tr(
          'Não encontrei design tokens neste ficheiro (W3C, Tokens Studio ou Figma Variables).',
        ),
      };
    } on FileSystemException catch (e) {
      file = null;
      plan = null;
      error = trf('Não foi possível ler o ficheiro: {0}', [e.message]);
    }
  }

  Future<void> _other() async {
    final f = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(label: tr('Design tokens (JSON)'), extensions: ['json']),
      ],
      initialDirectory: p.dirname(path),
    );
    if (f != null) setState(() => _load(f.path));
  }

  void _setMode(String? m) {
    final keep = plan?.themeMode;
    setState(() => plan = proposeTokenMapping(file!, mode: m)..themeMode = keep);
  }

  @override
  Widget build(BuildContext context) {
    final col = IdeColors.of(context);
    final pl = plan;
    final small = TextStyle(fontSize: IdeDims.font, color: col.textMuted);
    // Numa janela baixa a lista deixa de esticar: fica com altura fixa e o diálogo todo desliza.
    final tight = MediaQuery.sizeOf(context).height < 640;
    Widget fill(Widget child, double height) => tight ? SizedBox(height: height, child: child) : Expanded(child: child);
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.data_object, size: IdeDims.icon, color: col.textMuted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                p.basename(path),
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.font, color: col.text),
              ),
            ),
            if (file != null) Text(file!.format.label, style: small),
            const SizedBox(width: IdeDims.gap8),
            TextButton(onPressed: _other, child: Text(tr('Outro ficheiro…'))),
          ],
        ),
        if (error != null)
          fill(
            Center(
              child: IdeEmptyState(
                icon: Icons.error_outline,
                title: tr('Não deu para usar este ficheiro'),
                text: '${error!}\n${tr('Escolhe outro em "Outro ficheiro…".')}',
              ),
            ),
            180,
          ),
        if (pl != null) ...[
          const SizedBox(height: IdeDims.gap8),
          _modeRow(context, pl),
          const SizedBox(height: IdeDims.gap12),
          IdeSectionLabel(tr('Como fica o tema da aplicação')),
          _Preview(values: pl.apply(widget.current)),
          const SizedBox(height: IdeDims.gap12),
          Text(
            trf('{0} tokens: {1} usados, {2} não usados.', [
              pl.rows.length,
              pl.used.length,
              pl.rows.length - pl.used.length,
            ]),
            style: small,
          ),
          const SizedBox(height: 4),
          fill(
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: col.border),
                borderRadius: BorderRadius.circular(IdeDims.radius),
              ),
              child: IdeAlwaysScrollbar(
                child: ListView.separated(
                  itemCount: pl.rows.length,
                  separatorBuilder: (_, _) => Divider(height: 1, color: col.line),
                  itemBuilder: (c, i) => _row(c, pl, pl.rows[i]),
                ),
              ),
            ),
            220,
          ),
          ..._notes(context, pl),
        ],
      ],
    );
    return AlertDialog(
      title: Text(tr('Importar tema (design tokens)')),
      content: SizedBox(width: 720, height: 500, child: tight ? SingleChildScrollView(child: body) : body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        FilledButton(
          onPressed: pl == null || (pl.used.isEmpty && pl.themeMode == null) ? null : () => Navigator.pop(context, pl),
          child: Text(tr('Aplicar')),
        ),
      ],
    );
  }

  Widget _dropdown<T>(
    BuildContext c,
    T value,
    List<(T, String)> items,
    ValueChanged<T?> onChanged, {
    double? width,
    bool boxed = false,
  }) {
    final col = IdeColors.of(c);
    return Container(
      width: width,
      padding: boxed ? const EdgeInsets.fromLTRB(IdeDims.gap8, 3, IdeDims.gap2, 3) : null,
      decoration: !boxed
          ? null
          : BoxDecoration(
              border: Border.all(color: col.borderStrong),
              borderRadius: BorderRadius.circular(IdeDims.radius),
            ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          isExpanded: width != null,
          style: TextStyle(fontFamily: IdeDims.uiFont, fontSize: IdeDims.font, color: col.text),
          items: [
            for (final (v, label) in items)
              DropdownMenuItem<T>(
                value: v,
                child: Text(label, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _modeRow(BuildContext c, TokenImportPlan pl) {
    final col = IdeColors.of(c);
    final label = TextStyle(fontSize: IdeDims.font, fontWeight: FontWeight.w600, color: col.textMuted);
    final modes = file!.modes;
    Widget labelled(String text, Widget field) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: label),
        const SizedBox(width: IdeDims.gap8),
        field,
      ],
    );
    // Wrap: numa janela estreita a segunda lista passa para a linha de baixo.
    return Wrap(
      spacing: IdeDims.gap16,
      runSpacing: IdeDims.gap8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (modes.isNotEmpty)
          labelled(
            tr('Valores do modo'),
            _dropdown<String?>(c, pl.mode, [for (final m in modes) (m, _modeLabel(m))], _setMode, boxed: true),
          ),
        labelled(
          tr('Modo do tema'),
          _dropdown<String?>(
            c,
            pl.themeMode,
            [
              (null, tr('Manter o do projeto')),
              ('system', tr('Do sistema')),
              ('light', tr('Claro')),
              ('dark', tr('Escuro')),
            ],
            (v) => setState(() => pl.themeMode = v),
            boxed: true,
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext c, TokenImportPlan pl, TokenRow r) {
    final col = IdeColors.of(c);
    final t = r.token;
    final color = t.color == null ? null : colorFromJson(t.color);
    final options = r.options;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8, vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: color != null
                ? _Swatch(color: color, size: 18)
                : Icon(
                    t.fontFamily != null ? Icons.text_fields : Icons.data_object,
                    size: IdeDims.icon,
                    color: col.textMuted,
                  ),
          ),
          const SizedBox(width: IdeDims.gap8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.path,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: IdeDims.font, fontWeight: FontWeight.w600, color: col.text),
                ),
                Text(
                  [
                    t.displayValue,
                    if (t.aliasOf != null) '← {${t.aliasOf}}',
                    if (t.token.set != null) t.token.set!,
                  ].join('   '),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.fontSmall, color: col.textMuted),
                ),
                if (r.slot == null)
                  Text(
                    unusedText(r),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: IdeDims.fontSmall, color: col.textFaint),
                  ),
              ],
            ),
          ),
          const SizedBox(width: IdeDims.gap8),
          if (options.isEmpty)
            SizedBox(
              width: 170,
              child: Text(
                tr('não usado'),
                style: TextStyle(fontSize: IdeDims.font, color: col.textFaint),
              ),
            )
          else
            _dropdown<ThemeSlot?>(
              c,
              r.slot,
              [for (final s in options) (s, slotLabel(s)), (null, tr('ignorar'))],
              (v) => setState(() => pl.assign(r, v)),
              width: 170,
            ),
        ],
      ),
    );
  }

  List<Widget> _notes(BuildContext c, TokenImportPlan pl) {
    final font = pl.valueOf(ThemeSlot.font);
    Widget note(String text) => Padding(
      padding: const EdgeInsets.only(top: IdeDims.gap8),
      child: IdeNote(text),
    );
    return [
      note(
        tr(
          'O DartRAD gera o modo escuro e as outras cores (superfícies, textos, contornos) a partir destas. '
          'Os lugares sem token ficam como estão no projeto.',
        ),
      ),
      if (font != null && !widget.fonts.contains(font))
        note(trf('A fonte {0} não está em assets/fonts: até a juntares, a app usa a do sistema.', [font])),
    ];
  }
}

/// Amostras do tema que fica, no modo claro e no escuro.
class _Preview extends StatelessWidget {
  const _Preview({required this.values});
  final ProjectThemeValues values;

  static Color? _c(String s) {
    final c = s.trim().isEmpty ? null : colorFromJson(s.trim());
    return c is TThemeColor ? null : c;
  }

  ColorScheme _scheme(Brightness b) => ColorScheme.fromSeed(
    seedColor: _c(values.seedColor) ?? clHighlight,
    secondary: _c(values.secondaryColor),
    tertiary: _c(values.tertiaryColor),
    error: _c(values.errorColor),
    brightness: b,
  );

  @override
  Widget build(BuildContext context) {
    final col = IdeColors.of(context);
    final font = values.fontFamily.trim().isEmpty ? null : values.fontFamily.trim();
    Widget line(String label, ColorScheme s) => IdeOverflowRow(
      children: [
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: TextStyle(fontSize: IdeDims.font, color: col.textMuted),
          ),
        ),
        for (final (name, c) in [
          (tr('Principal'), s.primary),
          (tr('Secundária'), s.secondary),
          (tr('Terciária'), s.tertiary),
          (tr('Erro'), s.error),
          (tr('Superfície'), s.surfaceContainer),
        ])
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Tooltip(
              message: name,
              child: _Swatch(color: c, size: 22),
            ),
          ),
        const SizedBox(width: IdeDims.gap8),
        Container(
          height: 22,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: s.surface,
            border: Border.all(color: col.border),
            borderRadius: BorderRadius.circular(IdeDims.radius),
          ),
          child: Text(
            tr('Texto de exemplo'),
            style: TextStyle(fontFamily: font, fontSize: IdeDims.fontLarge, color: s.onSurface),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          height: 22,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: s.primary, borderRadius: BorderRadius.circular(11)),
          child: Text(
            tr('Botão'),
            style: TextStyle(fontFamily: font, fontSize: IdeDims.font, color: s.onPrimary),
          ),
        ),
      ],
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(IdeDims.gap8),
      decoration: BoxDecoration(
        color: col.surfaceAlt,
        border: Border.all(color: col.line),
        borderRadius: BorderRadius.circular(IdeDims.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          line(tr('Claro'), _scheme(Brightness.light)),
          const SizedBox(height: 6),
          line(tr('Escuro'), _scheme(Brightness.dark)),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: IdeColors.of(context).borderStrong),
    ),
  );
}
