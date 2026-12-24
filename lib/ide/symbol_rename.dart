// O F2 (mudar o nome de um símbolo, m5-ide-1-2-5): o plano e a aplicação, sem IDE nem servidor.
// Regras (decisão A do Líder, 08/12): os nomes do desenhador recusam-se antes de perguntar; o
// WorkspaceEdit aplica-se tudo ou nada, só dentro do projeto, nunca num *.g.dart nem em lib/rad e sem
// operações de ficheiro; se um ficheiro mudou entre o pedido e a aplicação, recusa-se tudo; um só
// desfazer repõe todos (e recusa-se se algum mudou depois).
import 'package:path/path.dart' as p;

import '../core/lsp_cliente.dart';
import '../l10n/ide_l10n.dart';

/// Lê o texto atual de um ficheiro (o do separador aberto, se houver; senão o do disco). Null se
/// não existe ou não se lê.
typedef ReadText = String? Function(String path);

/// Escreve o texto de um ficheiro (no separador aberto, se houver; senão no disco). Pode lançar.
typedef WriteText = void Function(String path, String text);

const _reserved = {
  'abstract', 'as', 'assert', 'async', 'await', 'base', 'break', 'case', 'catch', 'class', 'const',
  'continue', 'covariant', 'default', 'deferred', 'do', 'dynamic', 'else', 'enum', 'export',
  'extends', 'extension', 'external', 'factory', 'false', 'final', 'finally', 'for', 'Function',
  'get', 'hide', 'if', 'implements', 'import', 'in', 'interface', 'is', 'late', 'library', 'mixin',
  'new', 'null', 'of', 'on', 'operator', 'part', 'required', 'rethrow', 'return', 'sealed', 'set',
  'show', 'static', 'super', 'switch', 'sync', 'this', 'throw', 'true', 'try', 'type', 'typedef',
  'var', 'void', 'when', 'while', 'with', 'yield',
};

final _identifier = RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$');

/// Se [name] serve de nome novo: um identificador Dart que não é palavra reservada.
bool isDartIdentifier(String name) => _identifier.hasMatch(name) && !_reserved.contains(name);

/// Porque não se muda o nome [name] com o F2 (null: pode-se). [designerNames] são os nomes dos
/// componentes e dos eventos dos formulários; [path] é o ficheiro onde está o símbolo.
String? designerNameRefusal(String name, Set<String> designerNames, String path) {
  if (designerNames.contains(name) || path.toLowerCase().endsWith('.g.dart')) {
    return tr('Este nome é do desenhador: muda-o no Name do Inspetor (o código acompanha).');
  }
  return null;
}

/// O plano do F2: as edições por ficheiro, o texto de cada um no momento do pedido (para ver se
/// mudou antes de aplicar) e quantas alterações há. Com [refusal], não se aplica nada.
class RenamePlan {
  const RenamePlan._(this.files, this.before, this.refusal);

  const RenamePlan.refused(String why) : this._(const {}, const {}, why);

  final Map<String, List<LspTextEdit>> files;
  final Map<String, String> before;
  final String? refusal;

  int get changes => files.values.fold(0, (n, e) => n + e.length);
}

/// O que desfaz uma aplicação: o texto de antes e o de depois de cada ficheiro (o desfazer só repõe
/// se nada mudou depois).
class RenameUndo {
  const RenameUndo(this.before, this.after);
  final Map<String, String> before;
  final Map<String, String> after;

  /// Junta [next] a este (um comando do Ctrl+. pode aplicar várias vezes): o "antes" é o primeiro de
  /// cada ficheiro e o "depois" o último.
  RenameUndo merge(RenameUndo next) => RenameUndo(
    Map.unmodifiable({...next.before, ...before}),
    Map.unmodifiable({...after, ...next.after}),
  );
}

/// Se [path] está numa zona que o F2 nunca muda (código gerado ou a biblioteca do runtime). Pelo
/// caminho real e sem distinguir maiúsculas: uma junção para lib/rad ou um X.G.DART não passam.
bool _generated(String root, String path) {
  final real = realPath(path);
  final rad = realPath(p.join(root, 'lib', 'rad'));
  return real.toLowerCase().endsWith('.g.dart') ||
      path.toLowerCase().endsWith('.g.dart') ||
      p.equals(rad, real) ||
      p.isWithin(rad, real);
}

/// Se as edições de um ficheiro cabem no texto e não se sobrepõem (senão, o texto ficava estragado).
bool _editsFit(String text, List<LspTextEdit> edits) {
  final lines = text.split('\n');
  int len(int l) {
    final s = lines[l];
    return s.endsWith('\r') ? s.length - 1 : s.length;
  }

  bool inside(int l, int c) => l >= 0 && l < lines.length && c >= 0 && c <= len(l);
  final sorted = [...edits]
    ..sort((a, b) => a.line != b.line ? a.line.compareTo(b.line) : a.column.compareTo(b.column));
  (int, int)? end;
  for (final e in sorted) {
    if (!inside(e.line, e.column) || !inside(e.endLine, e.endColumn)) return false;
    if (e.endLine < e.line || (e.endLine == e.line && e.endColumn < e.column)) return false;
    final prev = end;
    if (prev != null && (e.line < prev.$1 || (e.line == prev.$1 && e.column < prev.$2))) return false;
    end = (e.endLine, e.endColumn);
  }
  return true;
}

/// Faz o plano do `WorkspaceEdit` [edit] que o servidor deu, dentro de [root]. [read] dá o texto de
/// cada ficheiro NO MOMENTO DO PEDIDO (o que o servidor viu); a aplicação compara com o atual.
RenamePlan planRename(String root, Object? edit, ReadText read) {
  if (workspaceEditHasFileOps(edit)) {
    return RenamePlan.refused(tr('O F2 não muda nomes de ficheiro: a mudança foi recusada inteira.'));
  }
  // O mesmo ficheiro com maiúsculas diferentes (ou em changes e documentChanges) junta-se num só.
  final all = <String, List<LspTextEdit>>{};
  final firstPath = <String, String>{};
  workspaceEditFiles(edit).forEach((path, edits) {
    if (edits.isEmpty) return;
    // Pelo caminho real: o mesmo ficheiro por dois caminhos (maiúsculas, junção) é um só.
    final key = pathKey(realPath(path));
    final at = firstPath.putIfAbsent(key, () => path);
    all.putIfAbsent(at, () => []).addAll(edits);
  });
  if (all.isEmpty) return RenamePlan.refused(tr('O Code Insight não deu nada a mudar.'));
  final split = editsInsideProject(root, all);
  if (split.refused.isNotEmpty) {
    return RenamePlan.refused(
      trf('A mudança foi recusada inteira: toca num ficheiro fora do projeto ({0}).', [split.refused.first]),
    );
  }
  final before = <String, String>{};
  for (final e in all.entries) {
    final path = e.key;
    if (_generated(root, path)) {
      return RenamePlan.refused(
        trf('A mudança foi recusada inteira: toca em código gerado ({0}).', [p.relative(path, from: root)]),
      );
    }
    final text = read(path);
    if (text == null) {
      return RenamePlan.refused(trf('A mudança foi recusada inteira: {0} não existe.', [p.basename(path)]));
    }
    if (!_editsFit(text, e.value)) {
      return RenamePlan.refused(
        trf('A mudança foi recusada inteira: as alterações de {0} não batem certo com o texto.', [p.basename(path)]),
      );
    }
    before[path] = text;
  }
  return RenamePlan._(Map.unmodifiable(all), Map.unmodifiable(before), null);
}

/// Escreve [texts] tudo ou nada: se uma escrita falhar, repõe [restore] nos que já se escreveram e
/// devolve o motivo (null se correu bem).
String? _writeAll(Map<String, String> texts, Map<String, String> restore, WriteText write) {
  final done = <String>[];
  for (final e in texts.entries) {
    try {
      write(e.key, e.value);
      done.add(e.key);
    } on Object catch (err) {
      final stuck = <String>[];
      // O que falhou também se repõe (um escritor que não seja atómico pode tê-lo cortado).
      for (final d in [e.key, ...done.reversed]) {
        try {
          write(d, restore[d]!);
        } on Object {
          stuck.add(p.basename(d)); // os outros ainda se repõem; este diz-se
        }
      }
      final why = trf('A mudança foi recusada inteira: não foi possível escrever {0} ({1}).', [p.basename(e.key), '$err']);
      return stuck.isEmpty
          ? why
          : '$why ${trf('Ficaram mudados (repõe-nos à mão): {0}.', [stuck.join(', ')])}';
    }
  }
  return null;
}

/// Aplica [plan]: confirma primeiro que nenhum ficheiro mudou desde o pedido (senão recusa tudo e
/// não escreve nada), calcula todos os textos novos e só depois escreve, tudo ou nada.
({String? refusal, RenameUndo? undo}) applyRenamePlan(RenamePlan plan, ReadText read, WriteText write) {
  final why = plan.refusal;
  if (why != null) return (refusal: why, undo: null);
  for (final e in plan.before.entries) {
    if (read(e.key) != e.value) {
      return (
        refusal: trf('{0} mudou entretanto: a mudança foi recusada inteira (carrega outra vez em F2).', [
          p.basename(e.key),
        ]),
        undo: null,
      );
    }
  }
  final after = <String, String>{
    for (final e in plan.files.entries) e.key: applyTextEdits(plan.before[e.key]!, e.value),
  };
  final failed = _writeAll(after, plan.before, write);
  if (failed != null) return (refusal: failed, undo: null);
  return (refusal: null, undo: RenameUndo(plan.before, Map.unmodifiable(after)));
}

/// Desfaz uma aplicação: repõe o texto de antes em todos os ficheiros, tudo ou nada. Recusa se algum
/// mudou depois da aplicação (não se apaga o que se escreveu entretanto). Devolve o motivo ou null.
String? undoRename(RenameUndo undo, ReadText read, WriteText write) {
  for (final e in undo.after.entries) {
    if (read(e.key) != e.value) {
      return trf('{0} mudou depois da mudança de nome: o desfazer foi recusado.', [p.basename(e.key)]);
    }
  }
  return _writeAll(undo.before, undo.after, write);
}
