// Reimportar um ecrã com hosts editados no inspetor (m5-ide-1-2-3, fatia 2). O importador guarda, em
// cada TWidgetHost que cria, a expressão do builder tal como a escreveu (a prop [hostImportedCodeKey]
// do .rform, só de desenho: nunca vai para o código gerado). Com ela sabe-se quem mudou o quê:
// - "manter e comparar": cada host num de quatro estados, argumento a argumento;
// - "substituir": a edição do utilizador só se reaplica quando a origem não mudou; quando mudaram os
//   dois, fica a origem e a edição vai anotada para o relatório, nunca em silêncio.
// Só Dart, sem Flutter: quem o chama é a reimportação do importador.
import 'host_args.dart';

/// A prop do TWidgetHost com a expressão do builder tal como o importador a escreveu. Não está no meta:
/// o inspetor não a mostra, o codegen não a emite e um DartRAD que não a conheça guarda-a como está.
const hostImportedCodeKey = 'ImportedCode';

enum HostCompareState {
  /// O builder do projeto e a origem nova são iguais ao importado.
  same,

  /// Editado no DartRAD; a origem não mudou: a edição fica.
  editedHere,

  /// Mudou na origem; sem edição no DartRAD: pode trazer-se a versão nova.
  changedAtOrigin,

  /// Mudaram os dois: rever (cada argumento com o valor da origem e o editado).
  changedBoth,

  /// O formulário não tem o ImportedCode (importado antes de o haver): só se compara com a origem.
  noOriginal,
}

/// Um argumento que difere: o texto dele no importado ([base]), no projeto ([mine]) e na origem nova
/// ([origin]); null onde não existe.
class HostArgDiff {
  const HostArgDiff(this.path, this.base, this.mine, this.origin);
  final String path;
  final String? base;
  final String? mine;
  final String? origin;
}

class HostComparison {
  const HostComparison(this.state, this.diffs);
  final HostCompareState state;
  final List<HostArgDiff> diffs;
}

/// Compara o builder do projeto ([mine]) e o da origem nova ([origin]) com o importado ([imported];
/// null se o formulário não o tem).
HostComparison compareHost({required String? imported, required String mine, required String origin}) {
  final HostCompareState state;
  if (imported == null) {
    state = HostCompareState.noOriginal;
  } else {
    final edited = mine != imported, moved = origin != imported;
    state = edited && moved
        ? HostCompareState.changedBoth
        : edited
            ? HostCompareState.editedHere
            : moved
                ? HostCompareState.changedAtOrigin
                : HostCompareState.same;
  }
  return HostComparison(state, _diffs(imported, mine, origin));
}

/// Os argumentos que diferem entre os três, pelo caminho (o texto de cada um como está no código).
List<HostArgDiff> _diffs(String? imported, String mine, String origin) {
  Map<String, String> args(String? code) =>
      code == null ? const {} : {for (final a in hostArgs(code).args) a.path: a.source};
  final b = args(imported), m = args(mine), o = args(origin);
  final paths = {...b.keys, ...m.keys, ...o.keys};
  return [
    for (final p in paths)
      if (m[p] != o[p] || (imported != null && (b[p] != m[p] || b[p] != o[p])))
        HostArgDiff(p, imported == null ? null : b[p], m[p], o[p]),
  ];
}

/// Ao substituir pela origem nova: o código que o builder fica a ter, e as notas para o relatório.
/// A edição do projeto só se reaplica quando a origem está igual ao importado; quando mudaram os dois
/// (ou não há o importado), fica a origem e cada edição vai anotada.
({String code, List<String> notes}) reapplyHostEdit(
    {required String? imported, required String mine, required String origin}) {
  // O projeto já tem o que a origem traz: nada a anotar.
  if (mine == origin) return (code: origin, notes: const []);
  final c = compareHost(imported: imported, mine: mine, origin: origin);
  // Uma edição fora dos argumentos (código escrito à mão, outra formatação) não aparece em nenhum
  // diff: vai o código do projeto inteiro, para nunca se perder em silêncio.
  final whole = 'o código que estava no projeto: $mine';
  switch (c.state) {
    case HostCompareState.same:
    case HostCompareState.changedAtOrigin:
      return (code: origin, notes: const []);
    case HostCompareState.editedHere:
      return (code: mine, notes: const []);
    case HostCompareState.changedBoth:
      final edits = [
        for (final d in c.diffs)
          if (d.mine != d.base) '${d.path}: origem ${d.origin ?? '(sem)'}; a tua edição ${d.mine ?? '(sem)'}',
      ];
      return (
        code: origin,
        notes: ['mudou nos dois: ficou a origem; a tua edição está anotada', ...edits, if (edits.isEmpty) whole],
      );
    case HostCompareState.noOriginal:
      final diffs = [
        for (final d in c.diffs) '${d.path}: origem ${d.origin ?? '(sem)'}; no projeto ${d.mine ?? '(sem)'}',
      ];
      return (
        code: origin,
        notes: [
          'sem original guardado: ficou a origem; o que difere no projeto está anotado',
          ...diffs,
          if (diffs.isEmpty) whole,
        ],
      );
  }
}
