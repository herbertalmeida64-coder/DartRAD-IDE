// lala-1-1-3: a versão e a data de uma biblioteca do DartRAD, lidas do BIBLIOTECA.json que o setup
// põe em cada acervo, e o aviso quando o setup substituiu o índice (o antigo ficou em .anterior).
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'jarvis.dart' show ideLalaProfileDir;

/// DD/MM/AAAA, ou '?' sem data (a janela do LaLa e a janela Sobre).
String dataCurta(DateTime? d) => d == null
    ? '?'
    : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// O maior projetos.json ou BIBLIOTECA.json que se lê (a janela Sobre lê-os sempre que abre).
const kMaxJsonBiblioteca = 256 * 1024;

/// O JSON de [f], ou null se não existir, passar de [kMaxJsonBiblioteca] bytes ou estiver estragado.
Object? lerJsonPequeno(File f) {
  try {
    if (!f.existsSync() || f.lengthSync() > kMaxJsonBiblioteca) return null;
    return jsonDecode(f.readAsStringSync());
  } on FormatException {
    return null;
  } on FileSystemException {
    return null;
  }
}

class BibliotecaInfo {
  const BibliotecaInfo({
    required this.nome,
    required this.versao,
    required this.feitaEm,
    required this.fontesData,
    required this.indice,
    this.indiceAnterior,
  });

  final String nome;

  /// AAAA.MM.DD (o setup só substitui por uma versão maior).
  final String versao;
  final DateTime? feitaEm;

  /// A data da fonte mais antiga (a que decide quando se refaz a biblioteca).
  final DateTime? fontesData;

  /// Nome do ficheiro de índice (`flutter-e-dart.sqlite`).
  final String indice;

  /// Caminho do índice que o setup guardou ao substituir, ou null.
  final String? indiceAnterior;

  /// Lê `<acervo>/BIBLIOTECA.json`; null se não existir, não for do setup (biblioteca do
  /// utilizador ou da 1.0) ou estiver estragado.
  static BibliotecaInfo? ler(String acervo, String rag) {
    final j = lerJsonPequeno(File(p.join(acervo, 'BIBLIOTECA.json')));
    if (j is! Map || j['origem'] != 'dartrad-setup') return null;
    final indice = '${j['indice'] ?? ''}';
    final fontes = j['fontes'] is List ? j['fontes'] as List : const [];
    final datas = [
      for (final e in fontes)
        if (e is Map) DateTime.tryParse('${e['data']}'),
    ].whereType<DateTime>().toList()
      ..sort();
    final anterior = p.join(rag, '$indice.anterior');
    return BibliotecaInfo(
      nome: '${j['nome'] ?? ''}',
      versao: '${j['versao'] ?? ''}',
      feitaEm: DateTime.tryParse('${j['feita_em']}'),
      fontesData: datas.isEmpty ? null : datas.first,
      indice: indice,
      indiceAnterior: indice.isNotEmpty && File(anterior).existsSync() ? anterior : null,
    );
  }

  /// As bibliotecas do DartRAD registadas no LaLa: lê o projetos.json do perfil do IDE
  /// ([ideLalaProfileDir], lala-ide-1-3-3) e devolve as que têm BIBLIOTECA.json do setup.
  static List<BibliotecaInfo> doPerfil({String? perfil}) {
    final home = perfil ?? ideLalaProfileDir();
    if (home == null) return const [];
    final j = lerJsonPequeno(File(p.join(home, 'projetos.json')));
    if (j is! Map || j['projetos'] is! List) return const [];
    final rag = p.join(home, 'rag');
    return [
      for (final e in j['projetos'] as List)
        if (e is Map && e['caminho'] is String) ler(e['caminho'] as String, rag),
    ].whereType<BibliotecaInfo>().toList(growable: false);
  }
}
