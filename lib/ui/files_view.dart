// A árvore dos ficheiros do projeto (sem build, .dart_tool, .git…): duplo clique abre no editor;
// o menu do botão direito tem novo ficheiro Dart, nova pasta, mudar o nome e eliminar (para a
// Reciclagem). Serve os dois estilos: o separador "Ficheiros" no Clássico e a barra lateral no
// Moderno.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../ide/controller.dart';
import '../ide/project_files.dart';
import '../l10n/ide_l10n.dart';
import 'code_editor.dart';
import 'dialogs.dart';
import 'git_dialogs.dart';
import 'rename_dialog.dart';
import 'theme.dart';

/// Fecha o separador de [f]; com alterações por gravar, pergunta antes (Gravar, Não gravar,
/// Cancelar).
Future<void> closeFileTab(BuildContext context, StudioController ctl, FileDoc f) async {
  if (f.dirty && !f.readOnly) {
    final r = await confirmSave(context);
    if (r == null) return;
    if (r && !ctl.saveFile(f)) return;
  }
  ctl.closeFile(f);
}

/// O editor de um ficheiro aberto: o texto, com uma faixa por cima quando é só para leitura (e
/// porquê) ou quando mudou fora do IDE com alterações por gravar (qual fica).
class FileEditor extends StatelessWidget {
  const FileEditor({super.key, required this.ctl, required this.file});
  final StudioController ctl;
  final FileDoc file;

  String? _readOnlyText() => switch (file.note) {
    'gerado' => tr('Gerado a partir do desenho do formulário: só de leitura (é refeito ao gravar).'),
    'runtime' => tr('O runtime do DartRAD (lib/rad): só de leitura (o IDE escreve-o ao gravar).'),
    'grande' => tr('Ficheiro grande (mais de 1 MB): aberto só para leitura.'),
    'codificacao' => tr('Este ficheiro não está em UTF-8: aberto só para leitura.'),
    externalNote => tr('Código de fora do projeto (SDK ou pacote): só para leitura, não se grava.'),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    Widget band(IconData icon, String text, Color color, {List<Widget> actions = const []}) => Container(
      constraints: BoxConstraints(minHeight: IdeDims.row),
      padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8, vertical: 2),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: IdeDims.font, color: c.textMuted),
            ),
          ),
          ...actions,
        ],
      ),
    );
    final ro = file.readOnly ? _readOnlyText() : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (file.changedOnDisk)
          band(
            Icons.warning_amber_outlined,
            tr('Este ficheiro mudou fora do IDE e tem alterações por gravar aqui.'),
            c.warning,
            actions: [
              TextButton(
                key: const ValueKey('file-load-disk'),
                onPressed: () => ctl.loadFromDisk(file),
                child: Text(tr('Carregar do disco')),
              ),
              TextButton(
                key: const ValueKey('file-keep-mine'),
                onPressed: () => ctl.keepMine(file),
                child: Text(tr('Manter as minhas')),
              ),
            ],
          ),
        if (ro != null) band(Icons.lock_outline, ro, c.textMuted),
        Expanded(
          child: CodeEditor(
            key: ObjectKey(file),
            controller: file.code,
            focusNode: file.focus,
            readOnly: file.readOnly,
            onDefinition: ctl.codeInsightOn ? (off) => ctl.goToDefinition(file.code, off) : null,
            onRename: ctl.codeInsightOn && !file.readOnly ? (off) => showSymbolRename(context, ctl, file.code, off) : null,
            onQuickFix: ctl.codeInsightOn && !file.readOnly ? (off) => showQuickFixes(context, ctl, file.code, off) : null,
            onHover: ctl.codeInsightOn ? (off) => ctl.hoverAt(file.code, off) : null,
            serverComplete: ctl.codeInsightOn && !file.readOnly ? (off) => ctl.serverCompletions(file.code, off) : null,
            onAcceptServer: ctl.codeInsightOn ? (m) => ctl.addImportsFor(file.code, m) : null,
            signatureAt: ctl.codeInsightOn ? (off) => ctl.signatureAt(file.code, off) : null,
            onReferences: ctl.codeInsightOn ? (off) => ctl.findReferences(file.code, off) : null,
            breakpoints: ctl.breakpointsOf(file.code),
            stoppedLine: ctl.stoppedLineOf(file.code),
            onToggleBreakpoint: ctl.debugger == null ? null : (l) => ctl.toggleBreakpointIn(file.code, l),
          ),
        ),
      ],
    );
  }
}

class ProjectFilesView extends StatefulWidget {
  const ProjectFilesView({super.key, required this.ctl});
  final StudioController ctl;

  @override
  State<ProjectFilesView> createState() => _ProjectFilesViewState();
}

class _ProjectFilesViewState extends State<ProjectFilesView> {
  /// Pastas abertas (caminhos relativos). A lib abre por omissão; as das plataformas, não.
  final Set<String> _open = {'lib'};
  String? _selected;

  StudioController get ctl => widget.ctl;

  IconData _icon(String path, bool dir) {
    if (dir) return Icons.folder_outlined;
    return switch (p.extension(path).toLowerCase()) {
      '.dart' => Icons.code,
      '.yaml' || '.yml' => Icons.settings_outlined,
      '.json' || '.arb' => Icons.data_object,
      '.xml' || '.gradle' || '.kts' || '.plist' => Icons.android,
      '.md' || '.txt' => Icons.description_outlined,
      '.png' || '.jpg' || '.jpeg' || '.gif' || '.webp' || '.ico' => Icons.image_outlined,
      _ => Icons.insert_drive_file_outlined,
    };
  }

  /// As linhas visíveis: (caminho, profundidade, é pasta).
  List<(String, int, bool)> _rows(String root) {
    final out = <(String, int, bool)>[];
    void walk(Directory d, int depth) {
      List<FileSystemEntity> items;
      try {
        items = d.listSync(followLinks: false);
      } on FileSystemException {
        return;
      }
      final dirs = items.whereType<Directory>().where((x) => !hiddenProjectDirs.contains(p.basename(x.path))).toList()
        ..sort((a, b) => p.basename(a.path).toLowerCase().compareTo(p.basename(b.path).toLowerCase()));
      final files = items.whereType<File>().toList()
        ..sort((a, b) => p.basename(a.path).toLowerCase().compareTo(p.basename(b.path).toLowerCase()));
      for (final x in dirs) {
        out.add((x.path, depth, true));
        if (_open.contains(ctl.relPath(x.path))) walk(x, depth + 1);
      }
      for (final x in files) {
        out.add((x.path, depth, false));
      }
    }

    walk(Directory(root), 0);
    return out;
  }

  /// A pasta onde se cria (a selecionada, a de um ficheiro selecionado, ou a lib).
  String _targetDir() {
    final root = ctl.project!.dir;
    final s = _selected;
    if (s == null) return Directory(p.join(root, 'lib')).existsSync() ? p.join(root, 'lib') : root;
    return FileSystemEntity.isDirectorySync(s) ? s : p.dirname(s);
  }

  Future<void> _newFile([String? dir]) async {
    final name = await showTextPrompt(
      context,
      title: tr('Novo ficheiro Dart'),
      label: tr('Nome (ex.: cliente ou ClienteApi)'),
    );
    if (name == null || name.trim().isEmpty || !mounted) return;
    final target = dir ?? _targetDir();
    _open.add(ctl.relPath(target));
    ctl.newDartFile(target, name);
  }

  Future<void> _newFolder([String? dir]) async {
    final name = await showTextPrompt(context, title: tr('Nova pasta'), label: tr('Nome da pasta'));
    if (name == null || name.trim().isEmpty || !mounted) return;
    final target = dir ?? _targetDir();
    _open.add(ctl.relPath(target));
    ctl.newFolder(target, name);
  }

  Future<void> _rename(String path) async {
    final name = await showTextPrompt(
      context,
      title: tr('Mudar o nome'),
      label: tr('Nome novo'),
      initial: p.basename(path),
    );
    if (name == null || name.trim().isEmpty || name == p.basename(path) || !mounted) return;
    // Só os separadores desse ficheiro (ou dentro dessa pasta) se gravam antes: os outros não têm nada a
    // ver. Se algum não se gravar (ou mudou fora do IDE), não se muda o nome: o separador fechava-se e as
    // alterações perdiam-se.
    final pending = <String>[];
    for (final f in [...ctl.files]) {
      if (!f.dirty || f.readOnly || !(p.equals(f.path, path) || p.isWithin(path, f.path))) continue;
      if (f.changedOnDisk || !ctl.saveFile(f, quiet: true)) pending.add(ctl.relPath(f.path));
    }
    if (pending.isNotEmpty) {
      await _renameRefused(path, pending);
      return;
    }
    final now = await ctl.renamePathFixingImports(path, name);
    if (!mounted) return;
    if (now != null) setState(() => _selected = now);
  }

  /// O nome não mudou porque [pending] (separadores desse caminho) ficaram por gravar: diz-se num
  /// diálogo (o pormenor fica nas Mensagens).
  Future<void> _renameRefused(String path, List<String> pending) => showIdeDialog<void>(
        context,
        (c) => AlertDialog(
          key: const ValueKey('files-rename-refused'),
          title: Text(tr('Mudar o nome')),
          content: Text(trf(
            'O nome de "{0}" não mudou: ficaram alterações por gravar em {1}. Vê as Mensagens.',
            [ctl.relPath(path), pending.join(', ')],
          )),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: Text(tr('OK')))],
        ),
      );

  Future<void> _delete(String path) async {
    final rel = ctl.relPath(path);
    final ok = await showIdeDialog<bool>(
      context,
      (c) => AlertDialog(
        title: Text(tr('Eliminar')),
        content: Text(
          trf('Eliminar "{0}"? Vai para a Reciclagem do Windows.', [rel]) +
              (path.endsWith('.dart')
                  ? '\n${tr('Os imports que apontam para este ficheiro deixam de funcionar.')}'
                  : ''),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancelar'))),
          FilledButton(
            key: const ValueKey('files-delete-ok'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(tr('Eliminar')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    if (await ctl.deletePath(path)) setState(() => _selected = null);
  }

  Future<void> _menu(Offset at, String path, bool dir) async {
    final rel = ctl.relPath(path);
    // As unidades dos formulários, e a pasta delas (ou uma acima), não mudam de nome nem se eliminam aqui.
    final isUnit = formUnitOf(rel) != null || ctl.holdsFormUnits(path);
    final choice = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(at.dx, at.dy, at.dx, at.dy),
      items: [
        if (!dir) PopupMenuItem(value: 'open', child: Text(tr('Abrir'))),
        PopupMenuItem(value: 'file', child: Text(tr('Novo ficheiro Dart…'))),
        PopupMenuItem(value: 'folder', child: Text(tr('Nova pasta…'))),
        const PopupMenuDivider(),
        PopupMenuItem(value: 'rename', enabled: !isUnit, child: Text(tr('Mudar o nome…'))),
        PopupMenuItem(value: 'delete', enabled: !isUnit, child: Text(tr('Eliminar…'))),
        const PopupMenuDivider(),
        PopupMenuItem(value: 'explorer', child: Text(tr('Mostrar no Explorador'))),
        if (!dir && ctl.git?.markOf(path) != null && ctl.git?.markOf(path) != '?')
          PopupMenuItem(value: 'diff', child: Text(tr('Ver alterações'))),
      ],
    );
    if (!mounted) return;
    final folder = dir ? path : p.dirname(path);
    switch (choice) {
      case 'open':
        ctl.openFile(path);
      case 'file':
        await _newFile(folder);
      case 'folder':
        await _newFolder(folder);
      case 'rename':
        await _rename(path);
      case 'delete':
        await _delete(path);
      case 'explorer':
        ctl.openFolder(folder);
      case 'diff':
        await showFileDiffDialog(context, ctl, path);
    }
  }

  /// A marca do git de [path] na árvore (null sem mudanças ou sem repositório).
  String? _gitMark(String path, bool dir) {
    final git = ctl.git;
    if (git == null || !git.hasRepo) return null;
    if (dir) return git.hasChangesIn(path) ? '•' : null;
    return git.markOf(path);
  }

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final proj = ctl.project;
    if (proj == null) return const SizedBox();
    final rows = _rows(proj.dir);
    final active = ctl.activeFile?.path;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: IdeDims.toolButton,
          child: Row(
            children: [
              const SizedBox(width: IdeDims.gap4),
              SmallIconButton(
                key: const ValueKey('files-new-file'),
                icon: Icons.note_add_outlined,
                size: IdeDims.icon,
                tooltip: tr('Novo ficheiro Dart…'),
                onPressed: _newFile,
              ),
              SmallIconButton(
                icon: Icons.create_new_folder_outlined,
                size: IdeDims.icon,
                tooltip: tr('Nova pasta…'),
                onPressed: _newFolder,
              ),
              const Spacer(),
              SmallIconButton(
                icon: Icons.refresh,
                size: IdeDims.icon,
                tooltip: tr('Atualizar'),
                onPressed: () => setState(() {}),
              ),
              const SizedBox(width: IdeDims.gap4),
            ],
          ),
        ),
        Expanded(
          child: IdeAlwaysScrollbar(
            child: ListView.builder(
              itemCount: rows.length,
              itemExtent: IdeDims.treeRow,
              itemBuilder: (context, i) {
                final (path, depth, dir) = rows[i];
                final rel = ctl.relPath(path);
                final open = dir && _open.contains(rel);
                final sel = _selected == path || (!dir && active != null && p.equals(active, path));
                final faint = !dir && (!isTextFile(path) || generatedReason(rel) != null);
                return GestureDetector(
                  onSecondaryTapDown: (e) {
                    setState(() => _selected = path);
                    _menu(e.globalPosition, path, dir);
                  },
                  child: IdeHover(
                    builder: (context, hovered) => InkWell(
                      key: ValueKey('file-$rel'),
                      hoverColor: Colors.transparent,
                      onTap: () => setState(() {
                        _selected = path;
                        if (dir) open ? _open.remove(rel) : _open.add(rel);
                      }),
                      onDoubleTap: dir ? null : () => ctl.openFile(path),
                      child: Container(
                        color: sel ? c.selection : (hovered ? c.hover : null),
                        padding: EdgeInsets.only(left: 6.0 + depth * 14, right: 6),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 16,
                              child: dir
                                  ? Icon(open ? Icons.expand_more : Icons.chevron_right, size: 14, color: c.textMuted)
                                  : null,
                            ),
                            Icon(_icon(path, dir), size: IdeDims.icon, color: dir ? c.warning : c.icon),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                p.basename(path),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: IdeDims.font, color: faint ? c.textMuted : c.text),
                              ),
                            ),
                            // A marca do git (M mudado, A novo, ? fora do git, D apagado, R mudado de nome);
                            // uma pasta com mudanças dentro fica com um ponto.
                            if (_gitMark(path, dir) case final m?)
                              Padding(
                                padding: const EdgeInsets.only(left: 4, right: 6),
                                child: Text(
                                  m,
                                  key: ValueKey('git-mark-${p.basename(path)}'),
                                  style: TextStyle(fontSize: IdeDims.font, color: m == '?' ? c.textMuted : c.warning),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
