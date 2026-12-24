// Monta a biblioteca "DartRAD Studio" do Jarvis/LaLa: o conhecimento sobre o DartRAD
// que o assistente local pesquisa antes de responder.
//   dart run tool/montar_biblioteca.dart [pasta de saída]   (por omissão installer/biblioteca/dartrad)
//
// Conteúdo (só texto, para o índice ser portável entre PCs):
//   ajuda/              o manual (Docs/ajuda/*.md)
//   ajuda/referencia/   a referência gerada de todos os componentes
//   ajuda/en/           o manual e a referência em inglês (Docs/ajuda/en/*.md + referencia/)
//   runtime/            o runtime comentado (lib/runtime/dartrad*.dart): a API exata
//   LEIA-ME.md          o que é esta biblioteca
// A pasta é apagada e refeita. Os ficheiros são copiados byte a byte: o índice do
// rag.py reconhece-os pelo sha256 do texto, por isso um índice feito aqui serve no
// PC de quem instala (mesmo nome de biblioteca, mesmos ficheiros, mesmo modelo).
import 'dart:io';

import 'package:dartrad_studio/core/help_reference.dart';
import 'package:path/path.dart' as p;

void main(List<String> args) {
  final root = p.dirname(p.dirname(Platform.script.toFilePath()));
  final out = Directory(args.isNotEmpty ? args.first : p.join(root, 'installer', 'biblioteca', 'dartrad'));
  final n = montarBiblioteca(root, out);
  stdout.writeln('$n ficheiros em ${out.path}');
}

/// Monta a biblioteca em [out] (apagada e refeita) a partir do repositório em [root].
/// Devolve o número de ficheiros escritos. O teste chama-a diretamente, sem `dart run`.
int montarBiblioteca(String root, Directory out) {
  if (out.existsSync()) out.deleteSync(recursive: true);
  out.createSync(recursive: true);

  var n = 0;
  void copy(File src, String rel) {
    final dst = File(p.join(out.path, rel));
    dst.parent.createSync(recursive: true);
    dst.writeAsBytesSync(src.readAsBytesSync());
    n++;
  }

  // O manual e a referência, em português (ajuda/) e em inglês (ajuda/en/).
  for (final (lang, rel) in [('pt', 'ajuda'), ('en', p.join('ajuda', 'en'))]) {
    for (final f in Directory(p.join(root, 'Docs', rel)).listSync().whereType<File>()) {
      if (f.path.endsWith('.md')) copy(f, p.join(rel, p.basename(f.path)));
    }
    // A referência: gerada agora (igual à de Docs/<rel>/referencia, que o teste mantém em dia).
    for (final id in referencePages(lang: lang).keys) {
      final dst = File(p.join(out.path, rel, 'referencia', '$id.md'));
      dst.parent.createSync(recursive: true);
      dst.writeAsStringSync(referenceMarkdown(id, lang: lang)!);
      n++;
    }
  }
  // O runtime comentado.
  for (final f in Directory(p.join(root, 'lib', 'runtime')).listSync().whereType<File>()) {
    if (p.basename(f.path).startsWith('dartrad') && f.path.endsWith('.dart')) {
      copy(f, p.join('runtime', p.basename(f.path)));
    }
  }
  File(p.join(out.path, 'LEIA-ME.md')).writeAsStringSync(_leiaMe);
  n++;
  return n;
}

const _leiaMe = '''# Biblioteca "DartRAD Studio"

Palavras-chave: DartRAD, biblioteca, assistente, Jarvis, LaLa, manual, referência, runtime.

Conhecimento do assistente local (LaLa) sobre o DartRAD Studio, o IDE ao estilo Delphi que gera apps
Flutter. O assistente pesquisa aqui antes de responder.

- `ajuda/`: o manual do DartRAD (o mesmo da janela Ajuda do IDE).
- `ajuda/referencia/`: uma página por componente (propriedades, eventos, métodos, exemplos), mais TForm,
  Application, TStrings, rotinas globais, cores e propriedades comuns.
- `ajuda/en/` e `ajuda/en/referencia/`: o mesmo manual e a mesma referência em inglês (the same manual
  and component reference in English), para responder a quem pergunta em inglês.
- `runtime/`: o código comentado dos componentes (`dartrad.dart` e as unidades opcionais): a API exata.

Gerada por `tool/montar_biblioteca.dart` do DartRAD. Não edites aqui: é refeita a cada versão.
''';
