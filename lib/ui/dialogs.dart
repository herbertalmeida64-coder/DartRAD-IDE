// Caixas de diálogo do IDE.
import 'dart:io' show Platform;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../assistant/assistant_tools.dart' show AssistantTools;
import '../assistant/biblioteca_info.dart';
import '../core/meta.dart';
import '../core/modelos.dart';
import '../core/traducoes.dart';
import '../ide/controller.dart';
import '../ide/material_icons.g.dart';
import '../ide/registry_ui.dart';
import '../ide/supporters.dart';
import 'logo.dart';
import 'modern/appearance_section.dart';
import 'modern/style_choice.dart' show AutoUpdatesCheckbox;
import 'theme.dart';
import '../l10n/ide_l10n.dart';

/// Versão mostrada no ecrã de boas-vindas e em Ajuda ▸ Sobre.
const kIdeVersion = '1.4.1';

/// O build do pubspec (`version: 1.4.1+29`): as atualizações comparam versão e build.
const kIdeBuild = 29;

const _dialogWidth = 460.0;

/// O que os dois diálogos de projeto novo devolvem.
typedef _NewProject = ({ProjectTemplate? template, String name, String dir});

/// O que está mal no nome de um projeto novo, ou null. "Letras" enganava: "á" também é uma letra
/// (verificação do setup 1.0.0+12, E4).
String? projectNameError(String name) => RegExp(r'^[A-Za-z][A-Za-z0-9_]*$').hasMatch(name)
    ? null
    : tr('Sem acentos nem espaços: só letras de A a Z, números e _ (a começar por letra).');

Future<(String, String)?> showNewProjectDialog(BuildContext context, String defaultDir,
    {String? title, String name = 'Projeto1'}) async {
  final r = await showIdeDialog<_NewProject>(
    context,
    (c) => _NewProjectDialog(
      title: title ?? tr('Novo projeto'),
      name: name,
      defaultDir: defaultDir,
      note: tr('O DartRAD corre "flutter create" (Windows, Android e Web). Pode demorar meio minuto.'),
    ),
  );
  return r == null ? null : (r.name, r.dir);
}

/// Ficheiro ▸ Novo projeto a partir de modelo: escolher o modelo, o nome e a pasta.
Future<({ProjectTemplate template, String name, String dir})?> showTemplateDialog(
    BuildContext context, String defaultDir,
    {List<ProjectTemplate> templates = projectTemplates}) async {
  final r = await showIdeDialog<_NewProject>(
    context,
    (c) => _NewProjectDialog(
      title: tr('Novo projeto a partir de modelo'),
      name: tr(templates.first.defaultName),
      defaultDir: defaultDir,
      templates: templates,
      note: tr('Cada modelo é uma app completa, com dados de exemplo escritos em código (não precisa de internet). O DartRAD corre "flutter create": pode demorar meio minuto.'),
    ),
  );
  return r == null ? null : (template: r.template!, name: r.name, dir: r.dir);
}

/// Nome e pasta de um projeto novo e, com [templates], o modelo de onde parte.
class _NewProjectDialog extends StatefulWidget {
  const _NewProjectDialog({
    required this.title,
    required this.name,
    required this.defaultDir,
    required this.note,
    this.templates,
  });
  final String title;
  final String name;
  final String defaultDir;
  final String note;
  final List<ProjectTemplate>? templates;

  @override
  State<_NewProjectDialog> createState() => _NewProjectDialogState();
}

class _NewProjectDialogState extends State<_NewProjectDialog> {
  late final _name = TextEditingController(text: widget.name);
  late final _dir = TextEditingController(text: widget.defaultDir);
  late ProjectTemplate? _chosen = widget.templates?.first;
  String? _nameError;
  String? _dirError;

  @override
  void dispose() {
    _name.dispose();
    _dir.dispose();
    super.dispose();
  }

  void _ok() {
    final n = _name.text.trim();
    final d = _dir.text.trim();
    // Cada erro aparece por baixo do campo a que diz respeito.
    setState(() {
      _nameError =
          projectNameError(n);
      _dirError = d.isEmpty ? tr('Escolhe a pasta.') : null;
    });
    if (_nameError != null || _dirError != null) return;
    Navigator.pop(context, (template: _chosen, name: n, dir: d));
  }

  void _pick(ProjectTemplate t) => setState(() {
        // O nome sugerido acompanha o modelo, se ainda não foi mudado à mão.
        final chosen = _chosen;
        final untouched = chosen == null || _name.text.trim() == tr(chosen.defaultName);
        if (_name.text.trim().isEmpty || untouched) _name.text = tr(t.defaultName);
        _chosen = t;
        _nameError = null;
      });

  Future<void> _browse() async {
    final d = await getDirectoryPath(initialDirectory: _dir.text);
    if (d == null || !mounted) return;
    setState(() {
      _dir.text = d;
      _dirError = null;
    });
  }

  /// A pasta onde o projeto vai ficar ('' enquanto faltar o nome ou a pasta).
  String get _target {
    final dir = _dir.text.trim();
    final name = _name.text.trim();
    if (dir.isEmpty || name.isEmpty) return '';
    return '$dir${dir.endsWith(Platform.pathSeparator) ? '' : Platform.pathSeparator}$name';
  }

  @override
  Widget build(BuildContext context) {
    final col = IdeColors.of(context);
    final templates = widget.templates;
    final target = _target;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: templates == null ? _dialogWidth : 520,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (templates != null) ...[
              IdeSectionLabel(tr('Modelo')),
              for (final t in templates)
                _TemplateTile(
                  key: ValueKey('modelo-${t.id}'),
                  template: t,
                  selected: identical(t, _chosen),
                  onTap: () => _pick(t),
                ),
              const SizedBox(height: IdeDims.gap8),
            ],
            TextField(
              controller: _name,
              autofocus: templates == null,
              decoration: InputDecoration(labelText: tr('Nome do projeto'), errorText: _nameError),
              onChanged: (_) => setState(() => _nameError = null),
              onSubmitted: (_) => _ok(),
            ),
            const SizedBox(height: IdeDims.gap12),
            IdePathField(
              controller: _dir,
              label: tr('Pasta onde criar'),
              browseTooltip: tr('Escolher pasta'),
              onBrowse: _browse,
              errorText: _dirError,
              onChanged: (_) => setState(() => _dirError = null),
              onSubmitted: (_) => _ok(),
            ),
            if (target.isNotEmpty) ...[
              const SizedBox(height: IdeDims.gap8),
              Text(trf('Fica em: {0}', [target]),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.fontSmall, color: col.textMuted)),
            ],
            const SizedBox(height: IdeDims.gap12),
            IdeNote(widget.note),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        FilledButton(onPressed: _ok, child: Text(tr('Criar'))),
      ],
    );
  }
}

/// Um modelo na lista: ícone, nome e descrição.
class _TemplateTile extends StatelessWidget {
  const _TemplateTile({super.key, required this.template, required this.selected, required this.onTap});
  final ProjectTemplate template;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final col = IdeColors.of(context);
    final radius = BorderRadius.circular(6);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: IdeHover(
        cursor: SystemMouseCursors.click,
        builder: (context, hovered) => InkWell(
          borderRadius: radius,
          hoverColor: Colors.transparent,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: IdeDims.gap8),
            decoration: BoxDecoration(
              color: selected ? col.selection : (hovered ? col.hover : null),
              borderRadius: radius,
              border: Border.all(color: selected ? col.accent : (hovered ? col.borderStrong : col.border)),
              // O contorno do escolhido engrossa para fora: as linhas não mudam de sítio.
              boxShadow: [if (selected) BoxShadow(color: col.accent, spreadRadius: 0.5)],
            ),
            child: Row(children: [
              Icon(radMaterialIcons[template.icon] ?? Icons.apps_outlined,
                  size: 28, color: selected ? col.accent : col.icon),
              const SizedBox(width: IdeDims.gap12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr(template.name),
                      style: TextStyle(fontSize: IdeDims.fontLarge, fontWeight: FontWeight.w600, color: col.text)),
                  const SizedBox(height: 2),
                  Text(tr(template.description),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: IdeDims.font, color: col.textMuted)),
                ]),
              ),
              if (selected) Icon(Icons.check_circle, size: IdeDims.iconTool, color: col.accent),
            ]),
          ),
        ),
      ),
    );
  }
}

Future<List<String>?> showStringListEditor(BuildContext context, String title, List<String> lines) {
  final tc = TextEditingController(text: lines.join('\n'));
  return showIdeDialog<List<String>>(
    context,
    owned: [tc],
    (c) => AlertDialog(
      title: Text(trf('Editor de listas — {0}', [title])),
      content: SizedBox(
        width: _dialogWidth,
        height: 300,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: TextField(
              controller: tc,
              autofocus: true,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: TextStyle(
                  fontFamily: IdeDims.monoFont,
                  fontSize: IdeDims.fontLarge,
                  height: 1.4,
                  color: IdeColors.of(c).text),
              decoration: InputDecoration(hintText: tr('Uma linha por item')),
            ),
          ),
          const SizedBox(height: IdeDims.gap8),
          IdeNote(tr('Cada linha é um item. Enter cria uma linha nova.')),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Cancelar'))),
        FilledButton(
          onPressed: () {
            final t = tc.text.replaceAll('\r', '');
            Navigator.pop(c, t.isEmpty ? <String>[] : t.split('\n'));
          },
          child: Text(tr('OK')),
        ),
      ],
    ),
  );
}

/// O editor dos Items de um TTextos: uma linha por texto do código, com a tradução em [lang] ao
/// lado. Devolve as linhas `texto=tradução` (null se cancelado).
Future<List<String>?> showTextItemsEditor(BuildContext context, String title, String lang, List<String> lines) {
  final rows = [
    for (final e in parseTextItems(lines))
      (text: TextEditingController(text: e.text), translation: TextEditingController(text: e.translation)),
  ];
  if (rows.isEmpty) rows.add((text: TextEditingController(), translation: TextEditingController()));
  List<TextItem> items() => [for (final r in rows) (text: r.text.text, translation: r.translation.text)];
  return showIdeDialog<List<String>>(
    context,
    owned: [for (final r in rows) ...[r.text, r.translation]],
    (c) => StatefulBuilder(builder: (c, setState) {
      final col = IdeColors.of(c);
      final all = items();
      final problems = [for (var i = 0; i < all.length; i++) textItemProblem(all, i)];
      final ok = problems.every((p) => p == null);
      return AlertDialog(
        title: Text(trf('Textos do código — {0}', [title])),
        content: SizedBox(
          width: _dialogWidth * 1.4,
          height: 360,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(tr('Texto no código (TTextos.tr, TTextos.trf)'), style: TextStyle(color: col.textMuted))),
              const SizedBox(width: IdeDims.gap8),
              Expanded(
                child: Text(lang.isEmpty ? tr('Tradução') : trf('Tradução ({0})', [lang]),
                    style: TextStyle(color: col.textMuted)),
              ),
              const SizedBox(width: 36),
            ]),
            const SizedBox(height: IdeDims.gap4),
            Expanded(
              child: ListView(children: [
                for (final (i, r) in rows.indexed)
                  Padding(
                    key: ValueKey(r),
                    padding: const EdgeInsets.only(bottom: IdeDims.gap4),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: TextField(
                          key: ValueKey('textos-texto-$i'),
                          controller: r.text,
                          autofocus: i == 0,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            isDense: true,
                            errorText: problems[i] == null ? null : tr(problems[i]!),
                          ),
                        ),
                      ),
                      const SizedBox(width: IdeDims.gap8),
                      Expanded(
                        child: TextField(
                          key: ValueKey('textos-traducao-$i'),
                          controller: r.translation,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(isDense: true),
                        ),
                      ),
                      IconButton(
                        tooltip: tr('Apagar a linha'),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => setState(() {
                          rows.removeAt(i);
                          if (rows.isEmpty) rows.add((text: TextEditingController(), translation: TextEditingController()));
                        }),
                      ),
                    ]),
                  ),
              ]),
            ),
            TextButton.icon(
              key: const ValueKey('textos-nova-linha'),
              icon: const Icon(Icons.add, size: 18),
              label: Text(tr('Nova linha')),
              onPressed: () => setState(() => rows.add((text: TextEditingController(), translation: TextEditingController()))),
            ),
            IdeNote(tr('No código, TTextos.tr("texto") e TTextos.trf("{0} clientes", [n]) mostram a tradução quando a app está nesta língua; sem tradução, fica o texto.')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Cancelar'))),
          FilledButton(
            onPressed: ok ? () => Navigator.pop(c, formatTextItems(items())) : null,
            child: Text(tr('OK')),
          ),
        ],
      );
    }),
  );
}

Future<String?> showColorDialog(BuildContext context, String current) {
  final colorC = TextEditingController(text: _parseColorInput(current) == null ? '' : current);
  final extra = [
    0xFF0B5CAD, 0xFF1565C0, 0xFF00897B, 0xFF2E7D32, 0xFFF9A825, 0xFFEF6C00,
    0xFFC62828, 0xFFAD1457, 0xFF6A1B9A, 0xFF37474F, 0xFFECEFF1, 0xFFFFF8E1,
  ];
  return showIdeDialog<String>(
    context,
    owned: [colorC],
    (c) => StatefulBuilder(
      builder: (c, setState) {
        final typed = _parseColorInput(colorC.text);
        return AlertDialog(
          scrollable: true,
          title: Text(tr('Cor')),
          content: SizedBox(
            width: 402,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              IdeSectionLabel(tr('Cores com nome')),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final e in radColorValues.entries)
                  _swatch(c, e.key, e.value ?? colorPreview(e.key)?.toARGB32(), e.key == current),
              ]),
              const SizedBox(height: IdeDims.gap16),
              IdeSectionLabel(tr('Outras')),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final v in extra)
                  _swatch(c, '#${v.toRadixString(16).toUpperCase()}', v,
                      '#${v.toRadixString(16).toUpperCase()}' == current.toUpperCase()),
              ]),
              const SizedBox(height: IdeDims.gap16),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: colorC,
                    decoration: InputDecoration(
                        labelText: tr('Hexadecimal ou cor do tema'),
                        hintText: tr('#RRGGBB, #AARRGGBB ou clPrimary@77')),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (v) => _submitColor(c, v),
                  ),
                ),
                const SizedBox(width: IdeDims.gap8),
                // Pré-visualização do que se escreveu.
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: typed == null ? null : colorPreview(typed),
                    border: Border.all(color: IdeColors.of(c).borderStrong),
                    borderRadius: BorderRadius.circular(IdeDims.radius),
                  ),
                  child: typed == null
                      ? Icon(Icons.block, size: IdeDims.icon, color: IdeColors.of(c).textFaint)
                      : null,
                ),
              ]),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Cancelar'))),
            FilledButton(
                onPressed: typed == null ? null : () => _submitColor(c, colorC.text), child: Text(tr('OK'))),
          ],
        );
      },
    ),
  );
}

/// Uma cor com nome, um papel com alfa ou uma cor em hexadecimal.
String? _parseColorInput(String v) {
  final name = v.trim();
  if (name != 'clDefault' && radColorValues.containsKey(name)) return name;
  if (parseThemeAlpha(name) != null) return name;
  var s = name.toUpperCase();
  if (s.isEmpty) return null;
  if (!s.startsWith('#')) s = '#$s';
  if (!RegExp(r'^#([0-9A-F]{6}|[0-9A-F]{8})$').hasMatch(s)) return null;
  if (s.length == 7) s = '#FF${s.substring(1)}';
  return s;
}

void _submitColor(BuildContext c, String v) {
  final s = _parseColorInput(v);
  if (s == null) return;
  Navigator.pop(c, colorToJson(colorFromJson(s)!));
}

Widget _swatch(BuildContext c, String name, int? argb, bool selected) {
  final col = IdeColors.of(c);
  return Tooltip(
    message: name,
    child: InkWell(
      onTap: () => Navigator.pop(c, name),
      borderRadius: BorderRadius.circular(IdeDims.radius),
      child: Container(
        width: 28,
        height: 28,
        padding: const EdgeInsets.all(2),
        // O anel de destaque marca a cor atual.
        decoration: BoxDecoration(
          border: Border.all(color: selected ? col.accent : Colors.transparent, width: 2),
          borderRadius: BorderRadius.circular(IdeDims.radius + 1),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: argb == null ? null : Color(argb),
            border: Border.all(color: col.borderStrong),
            borderRadius: BorderRadius.circular(2),
          ),
          child: argb == null ? Icon(Icons.block, size: IdeDims.iconSmall, color: col.textFaint) : null,
        ),
      ),
    ),
  );
}

Future<String?> showTextPrompt(BuildContext context,
    {required String title, required String label, String initial = '', String? help}) {
  final tc = TextEditingController(text: initial);
  return showIdeDialog<String>(
    context,
    owned: [tc],
    (c) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: _dialogWidth,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(
            controller: tc,
            autofocus: true,
            decoration: InputDecoration(labelText: label),
            onSubmitted: (v) => Navigator.pop(c, v),
          ),
          if (help != null) ...[
            const SizedBox(height: IdeDims.gap12),
            IdeNote(help),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Cancelar'))),
        FilledButton(onPressed: () => Navigator.pop(c, tc.text), child: Text(tr('OK'))),
      ],
    ),
  );
}

/// Ecrãs que já tinham sido importados ([forms] = os formulários que vieram deles):
/// true = substituir, false = manter os existentes (a versão nova fica ao lado, em
/// reimportacao/, para comparar), null = cancelar.
Future<bool?> confirmReimport(BuildContext context, List<String> forms) => showIdeDialog<bool>(
      context,
      (c) => AlertDialog(
        icon: Icon(Icons.sync_problem_outlined, size: 28, color: IdeColors.of(c).accent),
        title: Text(tr('Ecrãs já importados')),
        content: SizedBox(
          width: 380,
          child: Text(
            trf(
              'Estes formulários já vieram destes ecrãs: {0}. Substituí-los pela importação nova? A versão '
              'anterior fica em importacao_anterior/. Se os mantiveres, a versão nova fica em reimportacao/ '
              'para comparar.',
              [forms.join(', ')],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Cancelar'))),
          OutlinedButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Manter e comparar'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Substituir'))),
        ],
      ),
    );

/// O assistente pede para executar a app: true = executar; false ou null = não. Pede-se sempre,
/// porque o assistente lê o código e os textos do projeto, que podem trazer instruções escondidas.
Future<bool?> confirmAssistantRun(BuildContext context) => showIdeDialog<bool>(
      context,
      (c) => AlertDialog(
        icon: Icon(Icons.play_circle_outline, size: 28, color: IdeColors.of(c).accent),
        title: Text(tr('O assistente quer executar a app')),
        content: SizedBox(
          width: 380,
          child: Text(tr('O assistente pediu para compilar e executar o projeto (como o F9). Só aceites se '
              'foste tu a pedir para executar ou testar. O código do projeto corre no teu computador.')),
        ),
        actions: [
          TextButton(autofocus: true, onPressed: () => Navigator.pop(c, false), child: Text(tr('Não executar'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Executar'))),
        ],
      ),
    );

/// Um agente externo quer escrever código: mostra o que vai escrever. true = aceitar.
Future<bool?> confirmAssistantEdit(BuildContext context, String agent, String preview) {
  final own = agent == AssistantTools.ownAssistant;
  return showIdeDialog<bool>(
      context,
      (c) => AlertDialog(
        key: const ValueKey('confirmar-edicao-externa'),
        icon: Icon(Icons.edit_note, size: 28, color: IdeColors.of(c).accent),
        title: Text(own ? tr('O assistente quer alterar o código') : tr('Um agente externo quer alterar o código')),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(own
                  ? tr('O assistente quer escrever este código no projeto. O código corre no teu computador '
                      'quando executares o projeto: lê-o antes de aceitar.')
                  : trf('O pedido veio de {0}. Só aceites se foste tu a pedir esta alteração: o código corre no '
                      'teu computador quando executares o projeto.', [agent])),
              const SizedBox(height: 8),
              Text(trf('{0} linhas', ['${'\n'.allMatches(preview).length + 1}'])),
              const SizedBox(height: 4),
              _CodigoAVista(preview),
            ],
          ),
        ),
        actions: [
          TextButton(autofocus: true, onPressed: () => Navigator.pop(c, false), child: Text(tr('Recusar'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Alterar'))),
        ],
      ),
    );
}

/// O texto a aprovar, com a barra de deslocamento sempre à vista (senão não se nota que há mais abaixo).
class _CodigoAVista extends StatefulWidget {
  const _CodigoAVista(this.texto);
  final String texto;

  @override
  State<_CodigoAVista> createState() => _CodigoAVistaState();
}

class _CodigoAVistaState extends State<_CodigoAVista> {
  final _barra = ScrollController();

  @override
  void dispose() {
    _barra.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 260),
        child: Scrollbar(
          controller: _barra,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _barra,
            child: SelectableText(widget.texto, style: const TextStyle(fontFamily: 'Consolas', fontSize: 12)),
          ),
        ),
      );
}

/// true = gravar, false = não gravar, null = cancelar.
Future<bool?> confirmSave(BuildContext context) => showIdeDialog<bool>(
      context,
      (c) => AlertDialog(
        icon: Icon(Icons.save_outlined, size: 28, color: IdeColors.of(c).accent),
        title: Text(tr('Alterações por gravar')),
        content: SizedBox(
          width: 340,
          child: Text(tr('Há alterações por gravar. Gravar antes de continuar?'), textAlign: TextAlign.center),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Cancelar'))),
          OutlinedButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Não gravar'))),
          FilledButton(autofocus: true, onPressed: () => Navigator.pop(c, true), child: Text(tr('Gravar'))),
        ],
      ),
    );

/// Grava tudo antes de sair ou fechar o projeto. Se não se gravar tudo (por ex. o pubspec.yaml por
/// resolver), diz-se num diálogo — as Mensagens podem estar escondidas — e devolve false: não se sai.
Future<bool> saveAllOrExplain(BuildContext context, StudioController ctl) async {
  if (await ctl.saveAll()) return true;
  if (!context.mounted) return false;
  await showIdeDialog<void>(
    context,
    (c) => AlertDialog(
      key: const ValueKey('save-failed'),
      icon: Icon(Icons.error_outline, size: 28, color: IdeColors.of(c).accent),
      title: Text(tr('Não foi possível gravar tudo')),
      content: SizedBox(
        width: 340,
        child: Text(tr('Há alterações que não se gravaram (o pormenor está nas Mensagens). O que ficou por '
            'gravar continua aberto.')),
      ),
      actions: [FilledButton(autofocus: true, onPressed: () => Navigator.pop(c), child: Text(tr('OK')))],
    ),
  );
  return false;
}

void showAboutDartRad(BuildContext context) => showIdeDialog<void>(
      context,
      (c) {
        final col = IdeColors.of(c);
        final bibliotecas = BibliotecaInfo.doPerfil();
        final shortcuts = [
          ('F9', tr('Executar (com a app aberta, aplica as alterações a quente)')),
          ('Ctrl+F9', tr('Compilar para Windows')),
          ('Ctrl+F2', tr('Parar')),
          ('F12', tr('Alternar formulário/código')),
          ('F11', tr('Foco no inspetor de objetos')),
          ('F1', tr('Ajuda do componente selecionado')),
          ('Ctrl+S', tr('Gravar tudo')),
          ('Ctrl+Z / Ctrl+Y', tr('Desfazer / refazer')),
          ('Del', tr('Eliminar o que está selecionado')),
          (tr('Setas'), tr('Mover (Ctrl: 1 px; Shift: redimensionar)')),
          (tr('Alt ao arrastar'), tr('Ignorar a grelha')),
          (tr('Shift ao colocar'), tr('Manter o componente escolhido na paleta')),
        ];
        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          title: Row(children: [
            const DartRadLogo(size: 40),
            const SizedBox(width: IdeDims.gap12),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('DartRAD IDE')),
              Text(tr('IDE visual para apps Flutter'),
                  style: TextStyle(fontSize: IdeDims.font, fontWeight: FontWeight.w600, color: col.accent)),
              Text(trf('Versão {0} · VBC SoftSuite', [kIdeVersion]),
                  style: TextStyle(fontSize: IdeDims.font, fontWeight: FontWeight.normal, color: col.textMuted)),
            ]),
          ]),
          content: SizedBox(
            width: 500,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('Desenho visual de formulários ao estilo Delphi, código em Dart, aplicações Flutter para Windows, Android e Web.')),
              const SizedBox(height: IdeDims.gap8),
              Text(
                  trf('{0} componentes em {1} páginas ({2}). Assistentes: LaLa (local) e Claude. F1 abre a Ajuda; Ajuda ▸ Novidades mostra o que mudou.', [
                    radComponents.where((c) => c.page.isNotEmpty).length,
                    radPages.length,
                    radPages.join(', '),
                  ]),
                  style: TextStyle(fontSize: IdeDims.font, height: 1.4, color: col.textMuted)),
              // lala-1-1-3: uma linha com as bibliotecas do DartRAD que o setup instalou (BIBLIOTECA.json).
              if (bibliotecas.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: IdeDims.gap8),
                  child: Text(
                      trf('Bibliotecas do LaLa: {0}', [
                        bibliotecas
                            .map((b) => trf('{0} {1} (fontes de {2})', [b.nome, b.versao, dataCurta(b.fontesData)]))
                            .join(' · '),
                      ]),
                      style: TextStyle(fontSize: IdeDims.font, height: 1.4, color: col.textMuted)),
                ),
              // Os apoiantes (assets/apoiantes): só aparece com nomes.
              FutureBuilder<SupporterLists>(
                future: SupporterLists.load(DefaultAssetBundle.of(c)),
                builder: (c, snap) {
                  final s = snap.data;
                  if (s == null || s.isEmpty) return const SizedBox.shrink();
                  Widget names(String label, List<String> l) => Padding(
                        padding: const EdgeInsets.only(top: IdeDims.gap8),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          IdeSectionLabel(label),
                          Text(l.join(' · '),
                              style: TextStyle(fontSize: IdeDims.font, height: 1.4, color: col.textMuted)),
                        ]),
                      );
                  return Padding(
                    padding: const EdgeInsets.only(top: IdeDims.gap8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (s.founders.isNotEmpty) names(tr('Apoiantes fundadores'), s.founders),
                      if (s.others.isNotEmpty) names(tr('Apoiantes'), s.others),
                    ]),
                  );
                },
              ),
              const SizedBox(height: IdeDims.gap16),
              IdeSectionLabel(tr('Atalhos')),
              for (final (key, what) in shortcuts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                      width: 128,
                      child: Text(key,
                          style: TextStyle(fontSize: IdeDims.font, fontWeight: FontWeight.w600, color: col.text)),
                    ),
                    Expanded(child: Text(what, style: TextStyle(fontSize: IdeDims.font, color: col.textMuted))),
                  ]),
                ),
              const SizedBox(height: IdeDims.gap16),
              // O aviso de marcas: o texto exato dos sites.
              Text(tr('Flutter e o logótipo associado são marcas da Google LLC. Dart e o logótipo associado são marcas da Google LLC. Não somos apoiados pela Google LLC nem temos ligação a ela.'),
                  style: TextStyle(fontSize: IdeDims.fontSmall, height: 1.4, color: col.textMuted)),
            ]),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(c);
                showDartRadLicenses(context);
              },
              child: Text(tr('Licenças')),
            ),
            FilledButton(onPressed: () => Navigator.pop(c), child: Text(tr('OK'))),
          ],
        );
      },
    );

/// As licenças do Flutter, do Dart e dos pacotes usados pelo DartRAD (as apps
/// geradas têm as suas: é o mesmo mecanismo do Flutter).
void showDartRadLicenses(BuildContext context) => showLicensePage(
      context: context,
      applicationName: 'DartRAD IDE',
      applicationVersion: kIdeVersion,
      applicationLegalese: tr('© 2026 Herbert Junior (VBC SoftSuite). O Flutter, o Dart e os pacotes abaixo têm as suas próprias licenças.'),
    );

typedef ProjectOptions = ({
  String title,
  String style,
  bool m3Metrics,
  String mainForm,
  String seedColor,
  String secondaryColor,
  String tertiaryColor,
  String errorColor,
  String fontFamily,
  String themeMode,
  String startup,
});

Future<ProjectOptions?> showProjectOptions(
  BuildContext context, {
  required String title,
  required String style,
  bool m3Metrics = false,
  required String mainForm,
  required List<String> forms,
  String seedColor = '',
  String secondaryColor = '',
  String tertiaryColor = '',
  String errorColor = '',
  String fontFamily = '',
  String themeMode = 'system',
  String startup = '',
  List<String> fonts = const [],
}) {
  final tc = TextEditingController(text: title);
  final seedC = TextEditingController(text: seedColor);
  final secC = TextEditingController(text: secondaryColor);
  final terC = TextEditingController(text: tertiaryColor);
  final errC = TextEditingController(text: errorColor);
  final startC = TextEditingController(text: startup);
  var st = style;
  var mf = mainForm;
  var metrics = m3Metrics;
  var font = fontFamily;
  var mode = themeMode;
  Widget colorField(BuildContext c, TextEditingController ctl, String label, void Function(void Function()) setState) =>
      TextField(
        controller: ctl,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: label,
          hintText: tr('#6C217E (vazio = a do DartRAD)'),
          prefixIcon: Padding(
            padding: const EdgeInsets.all(10),
            child: _Swatchy(color: ctl.text.trim().isEmpty ? null : colorPreview(ctl.text.trim())),
          ),
        ),
      );
  return showIdeDialog<ProjectOptions>(
    context,
    owned: [tc, seedC, secC, terC, errC, startC],
    (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        title: Text(tr('Opções do projeto')),
        scrollable: true,
        content: SizedBox(
          width: _dialogWidth,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(
                controller: tc, autofocus: true, decoration: InputDecoration(labelText: tr('Título da aplicação'))),
            const SizedBox(height: IdeDims.gap16),
            InputDecorator(
              decoration: InputDecoration(
                labelText: tr('Formulário principal'),
                contentPadding: EdgeInsets.fromLTRB(10, 8, 6, 8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: forms.contains(mf) ? mf : forms.first,
                  isExpanded: true,
                  isDense: true,
                  style: TextStyle(
                      fontFamily: IdeDims.uiFont, fontSize: IdeDims.fontLarge, color: IdeColors.of(c).text),
                  items: [for (final f in forms) DropdownMenuItem(value: f, child: Text(f))],
                  onChanged: (v) => setState(() => mf = v ?? mf),
                ),
              ),
            ),
            const SizedBox(height: IdeDims.gap16),
            IdeSectionLabel(tr('Estilo visual dos componentes')),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                      value: 'material', label: Text(tr('Material (moderno)')), icon: Icon(Icons.phone_android)),
                  ButtonSegment(
                      value: 'classic',
                      label: Text(tr('Windows clássico')),
                      icon: Icon(Icons.desktop_windows_outlined)),
                ],
                selected: {st},
                onSelectionChanged: (s) => setState(() => st = s.first),
              ),
            ),
            const SizedBox(height: IdeDims.gap12),
            IdeNote(st == 'classic'
                ? tr('Botões, caixas e grelhas com relevos 3D, como no Delphi 7. Aplica-se ao designer e à aplicação.')
                : tr('Componentes Material do Flutter. Aplica-se ao designer e à aplicação.')),
            if (st == 'material') ...[
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(tr('Medidas fiéis ao Flutter (Material 3 e iOS)')),
                subtitle: Text(tr('Muda o aspeto das abas, das listas pendentes, dos botões flutuantes, dos progressos e do texto das páginas iOS.')),
                value: metrics,
                onChanged: (value) => setState(() => metrics = value ?? metrics),
              ),
              const SizedBox(height: IdeDims.gap16),
              IdeSectionLabel(tr('Tema da aplicação')),
              Row(children: [
                Expanded(child: colorField(c, seedC, tr('Cor principal'), setState)),
                const SizedBox(width: IdeDims.gap12),
                Expanded(child: colorField(c, secC, tr('Cor secundária'), setState)),
              ]),
              const SizedBox(height: IdeDims.gap12),
              Row(children: [
                Expanded(child: colorField(c, terC, tr('Cor terciária'), setState)),
                const SizedBox(width: IdeDims.gap12),
                Expanded(child: colorField(c, errC, tr('Cor de erro'), setState)),
              ]),
              const SizedBox(height: IdeDims.gap12),
              InputDecorator(
                decoration: InputDecoration(
                  labelText: tr('Fonte do texto'),
                  contentPadding: EdgeInsets.fromLTRB(10, 8, 6, 8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: font,
                    isExpanded: true,
                    isDense: true,
                    style: TextStyle(
                        fontFamily: IdeDims.uiFont, fontSize: IdeDims.fontLarge, color: IdeColors.of(c).text),
                    items: [
                      DropdownMenuItem(value: '', child: Text(tr('(a do sistema)'))),
                      for (final f in {...fonts, if (font.isNotEmpty) font}) DropdownMenuItem(value: f, child: Text(f)),
                    ],
                    onChanged: (v) => setState(() => font = v ?? font),
                  ),
                ),
              ),
              const SizedBox(height: IdeDims.gap12),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: 'system', label: Text(tr('Do sistema')), icon: Icon(Icons.brightness_auto)),
                    ButtonSegment(value: 'light', label: Text(tr('Claro')), icon: Icon(Icons.light_mode_outlined)),
                    ButtonSegment(value: 'dark', label: Text(tr('Escuro')), icon: Icon(Icons.dark_mode_outlined)),
                  ],
                  selected: {mode},
                  onSelectionChanged: (s) => setState(() => mode = s.first),
                ),
              ),
              const SizedBox(height: IdeDims.gap8),
              IdeNote(tr('As fontes da lista são as de assets/fonts (ficam registadas no pubspec ao gravar). Para os ecrãs acompanharem o modo escuro, usa as cores do tema (clPrimary, clSurface…) em vez de cores fixas.')),
            ],
            const SizedBox(height: IdeDims.gap16),
            TextField(
              controller: startC,
              decoration: InputDecoration(
                labelText: tr('Arranque (opcional)'),
                hintText: tr('app/arranque.dart#arrancar'),
                helperText: tr('Função async corrida antes do primeiro formulário (caminho a partir de lib/).'),
              ),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Cancelar'))),
          FilledButton(
            onPressed: () => Navigator.pop(c, (
              title: tc.text.trim().isEmpty ? title : tc.text.trim(),
              style: st,
              mainForm: mf,
              seedColor: seedC.text.trim(),
              secondaryColor: secC.text.trim(),
              tertiaryColor: terC.text.trim(),
              errorColor: errC.text.trim(),
              fontFamily: font,
              themeMode: mode,
              m3Metrics: metrics,
              startup: startC.text.trim(),
            )),
            child: Text(tr('OK')),
          ),
        ],
      ),
    ),
  );
}

/// Quadradinho com a cor escolhida (vazio = cor por omissão).
class _Swatchy extends StatelessWidget {
  const _Swatchy({required this.color});
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: IdeColors.of(context).border),
        ),
        child: color == null ? Icon(Icons.block, size: 14, color: IdeColors.of(context).textFaint) : null,
      );
}

/// Escolher um ícone Material: pesquisa pelo nome (em inglês, como no Flutter:
/// church, book, play…). Devolve o nome, '' para "sem ícone", ou null se cancelar.
Future<String?> showIconPicker(BuildContext context, String current, {bool allowNone = true}) {
  final search = TextEditingController();
  var variant = '';
  return showIdeDialog<String>(
    context,
    owned: [search],
    (c) => StatefulBuilder(builder: (c, setState) {
      final q = search.text.trim().toLowerCase().replaceAll(' ', '_');
      final names = radMaterialIcons.keys.where((n) {
        final isVariant = n.endsWith('_outlined') || n.endsWith('_rounded') || n.endsWith('_sharp');
        if (variant.isEmpty ? isVariant : !n.endsWith(variant)) return false;
        return q.isEmpty || n.contains(q);
      }).take(240).toList();
      final colors = IdeColors.of(c);
      return AlertDialog(
        title: Text(tr('Ícone')),
        content: SizedBox(
          width: 560,
          height: 440,
          child: Column(children: [
            Row(children: [
              Expanded(
                child: TextField(
                  controller: search,
                  autofocus: true,
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: tr('Pesquisar (em inglês: church, book, play, music…)'),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: IdeDims.gap8),
              DropdownButton<String>(
                value: variant,
                items: [
                  DropdownMenuItem(value: '', child: Text(tr('Cheio'))),
                  DropdownMenuItem(value: '_outlined', child: Text(tr('Contorno'))),
                  DropdownMenuItem(value: '_rounded', child: Text(tr('Arredondado'))),
                  DropdownMenuItem(value: '_sharp', child: Text(tr('Cantos vivos'))),
                ],
                onChanged: (v) => setState(() => variant = v ?? ''),
              ),
            ]),
            const SizedBox(height: IdeDims.gap8),
            Expanded(
              child: names.isEmpty
                  ? IdeEmptyState(icon: Icons.search_off, title: trf('Nenhum ícone com "{0}".', [q]))
                  : GridView.extent(
                      maxCrossAxisExtent: 92,
                      childAspectRatio: 1.05,
                      children: [
                        for (final n in names)
                          Tooltip(
                            message: n,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: () => Navigator.pop(c, n),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  border: n == current ? Border.all(color: colors.accent, width: 2) : null,
                                ),
                                padding: const EdgeInsets.all(4),
                                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  Icon(radMaterialIcons[n], size: 28, color: colors.text),
                                  const SizedBox(height: 4),
                                  Text(n,
                                      maxLines: 2,
                                      textAlign: TextAlign.center,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 10, color: colors.textMuted)),
                                ]),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ]),
        ),
        actions: [
          if (allowNone) TextButton(onPressed: () => Navigator.pop(c, ''), child: Text(tr('Sem ícone'))),
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Cancelar'))),
        ],
      );
    }),
  );
}

/// Editor da lista de ícones de um componente (TSegmentedButton.Icons): um ícone por
/// item, escolhido no seletor de ícones em vez de se escrever o nome de cor. Com
/// [labels] (os Items do componente) cada linha diz a que item pertence. Devolve os
/// nomes ('' = sem ícone), ou null se cancelar.
Future<List<String>?> showIconListEditor(BuildContext context, String title, List<String> icons,
        {List<String> labels = const []}) =>
    showIdeDialog<List<String>>(context, (c) => _IconListDialog(title: title, icons: icons, labels: labels));

class _IconListDialog extends StatefulWidget {
  const _IconListDialog({required this.title, required this.icons, required this.labels});
  final String title;
  final List<String> icons;
  final List<String> labels;

  @override
  State<_IconListDialog> createState() => _IconListDialogState();
}

class _IconListDialogState extends State<_IconListDialog> {
  late final List<String> _icons = [
    ...widget.icons,
    // Um lugar por item, mesmo para os que ainda não têm ícone.
    for (var i = widget.icons.length; i < widget.labels.length; i++) '',
  ];

  Future<void> _pick(int i) async {
    final r = await showIconPicker(context, _icons[i]);
    if (r != null && mounted) setState(() => _icons[i] = r);
  }

  Future<void> _add() async {
    final r = await showIconPicker(context, '', allowNone: false);
    if (r != null && mounted) setState(() => _icons.add(r));
  }

  void _move(int i, int delta) => setState(() => _icons.insert(i + delta, _icons.removeAt(i)));

  void _ok() {
    // Os lugares vazios do fim não se guardam.
    final out = [..._icons];
    while (out.isNotEmpty && out.last.trim().isEmpty) {
      out.removeLast();
    }
    Navigator.pop(context, out);
  }

  Widget _row(IdeColors col, int i) {
    final name = _icons[i].trim();
    final label = i < widget.labels.length ? widget.labels[i] : null;
    return IdeHover(
      builder: (context, hovered) => InkWell(
        key: ValueKey('icone-$i'),
        onTap: () => _pick(i),
        hoverColor: Colors.transparent,
        child: Container(
          height: 34,
          padding: const EdgeInsets.only(left: IdeDims.gap8, right: IdeDims.gap4),
          decoration: BoxDecoration(
            color: hovered ? col.hover : null,
            border: Border(bottom: BorderSide(color: col.line)),
          ),
          child: Row(children: [
            SizedBox(
              width: 20,
              child: Text('${i + 1}', style: TextStyle(fontSize: IdeDims.font, color: col.textMuted)),
            ),
            SizedBox(
              width: 28,
              child: Icon(name.isEmpty ? Icons.block : (radMaterialIcons[name] ?? Icons.help_outline),
                  size: IdeDims.iconLarge, color: name.isEmpty ? col.textFaint : col.text),
            ),
            const SizedBox(width: IdeDims.gap8),
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  if (label != null)
                    TextSpan(text: '$label   ', style: const TextStyle(fontWeight: FontWeight.w600)),
                  TextSpan(
                      text: name.isEmpty ? tr('(sem ícone)') : name,
                      style: TextStyle(
                          color: name.isNotEmpty && !radMaterialIcons.containsKey(name) ? col.error : col.textMuted)),
                ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: IdeDims.fontLarge, color: col.text),
              ),
            ),
            SmallIconButton(
                icon: Icons.arrow_upward,
                size: IdeDims.icon,
                tooltip: tr('Subir'),
                onPressed: i > 0 ? () => _move(i, -1) : null),
            SmallIconButton(
                icon: Icons.arrow_downward,
                size: IdeDims.icon,
                tooltip: tr('Descer'),
                onPressed: i < _icons.length - 1 ? () => _move(i, 1) : null),
            SmallIconButton(
                icon: Icons.close,
                size: IdeDims.icon,
                tooltip: tr('Tirar da lista'),
                onPressed: () => setState(() => _icons.removeAt(i))),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final col = IdeColors.of(context);
    return AlertDialog(
      title: Text(trf('Ícones — {0}', [widget.title])),
      content: SizedBox(
        width: _dialogWidth,
        height: 340,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: col.border),
                borderRadius: BorderRadius.circular(IdeDims.radius),
              ),
              child: _icons.isEmpty
                  ? Center(
                      child: IdeEmptyState(
                        icon: Icons.interests_outlined,
                        title: tr('Sem ícones'),
                        text: tr('Carrega em "Adicionar ícone" para escolher o primeiro.'),
                      ),
                    )
                  : IdeAlwaysScrollbar(
                      child: ListView(children: [for (var i = 0; i < _icons.length; i++) _row(col, i)]),
                    ),
            ),
          ),
          const SizedBox(height: IdeDims.gap4),
          TextButton.icon(
            onPressed: _add,
            icon: Icon(Icons.add, size: IdeDims.icon),
            label: Text(tr('Adicionar ícone')),
          ),
          const SizedBox(height: IdeDims.gap4),
          IdeNote(widget.labels.isEmpty
              ? tr('Um ícone por item, pela mesma ordem. Clica numa linha para escolher o ícone.')
              : tr('Um ícone por item, pela ordem dos Items. Clica numa linha para escolher o ícone; um item sem ícone mostra só o texto.')),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        FilledButton(onPressed: _ok, child: Text(tr('OK'))),
      ],
    );
  }
}

/// Ferramentas ▸ Opções: o caminho do Flutter e a língua do IDE. Devolve null se cancelar.
/// [codeInsight]: o estado do Code Insight (null: o IDE corre sem ele e a opção não aparece).
Future<({String flutterPath, String language, String style, String theme, bool? codeInsight, bool? autoUpdates})?> showToolOptions(
    BuildContext context,
    {required String flutterPath,
    required String language,
    String? style,
    String? theme,
    bool? codeInsight,
    bool? autoUpdates,
    Future<void> Function()? onCheckNow}) {
  final tc = TextEditingController(text: flutterPath);
  var lang = language;
  var insight = codeInsight;
  var auto = autoUpdates;
  // Aparência: o estilo do IDE e o tema.
  var ideStyleChoice = style ?? ideStyle.value;
  var themeChoice = theme ?? ideDarkMode.mode;
  return showIdeDialog<({String flutterPath, String language, String style, String theme, bool? codeInsight, bool? autoUpdates})>(
    context,
    owned: [tc],
    (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        title: Text(tr('Opções')),
        content: SizedBox(
          width: 720,
          child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(
              controller: tc,
              autofocus: true,
              decoration: InputDecoration(labelText: tr('Caminho do flutter.bat')),
            ),
            const SizedBox(height: IdeDims.gap8),
            IdeNote(tr('Deixa vazio para procurar automaticamente.')),
            const SizedBox(height: IdeDims.gap16),
            DropdownButtonFormField<String>(
              initialValue: lang,
              decoration: InputDecoration(labelText: tr('Língua do IDE')),
              items: [
                DropdownMenuItem(value: 'system', child: Text(tr('A do Windows'))),
                for (final e in ideLanguages.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => lang = v ?? lang),
            ),
            const SizedBox(height: IdeDims.gap8),
            IdeNote(tr('A Ajuda abre na mesma língua. As mensagens do Flutter continuam em inglês.')),
            const SizedBox(height: IdeDims.gap24),
            AppearanceSection(
              style: ideStyleChoice,
              theme: themeChoice,
              onStyle: (s) => setState(() => ideStyleChoice = s),
              onTheme: (t) => setState(() => themeChoice = t),
            ),
            if (insight != null) ...[
              const SizedBox(height: IdeDims.gap24),
              SwitchListTile(
                key: const ValueKey('options-code-insight'),
                contentPadding: EdgeInsets.zero,
                value: insight!,
                onChanged: (v) => setState(() => insight = v),
                title: Text(tr('Code Insight')),
              ),
              IdeNote(tr('Erros e avisos do Dart no editor e no painel Problemas, e os import corrigidos ao mudar o '
                  'nome de um ficheiro. Usa o servidor de linguagem do Dart, que ocupa cerca de 1 GB de memória '
                  'com um projeto aberto. Desligado, o IDE fica como sem ele.')),
            ],
            if (auto != null) ...[
              const SizedBox(height: IdeDims.gap24),
              Text(tr('Atualizações'), style: Theme.of(c).textTheme.titleSmall),
              const SizedBox(height: IdeDims.gap8),
              AutoUpdatesCheckbox(value: auto!, onChanged: (v) => setState(() => auto = v)),
              if (onCheckNow != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    key: const ValueKey('options-check-updates'),
                    onPressed: onCheckNow,
                    icon: Icon(Icons.system_update_alt, size: IdeDims.icon),
                    label: Text(tr('Procurar agora')),
                  ),
                ),
            ],
          ])),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Cancelar'))),
          FilledButton(
            onPressed: () => Navigator.pop(
                c,
                (
                  flutterPath: tc.text,
                  language: lang,
                  style: ideStyleChoice,
                  theme: themeChoice,
                  codeInsight: insight,
                  autoUpdates: auto,
                )),
            child: Text(tr('OK')),
          ),
        ],
      ),
    ),
  );
}
