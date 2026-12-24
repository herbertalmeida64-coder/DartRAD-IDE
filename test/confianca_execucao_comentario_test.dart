// O comentário da lista de confiança (tool/banco/confianca_execucao.txt) diz de quem é cada garantia:
// o --enforce-lockfile e o sem-rede são do exemplos_oficiais.dart (e do fidelidade); no portão só valem
// no caminho oficial (pinnedLockViolation e --offline); o portão normal faz o pub get com rede, sem
// executar. Um texto de confiança não pode prometer ao portão em geral o que ele não faz (m5-ide-1-2-18).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Os problemas do comentário: o que promete sem dizer de quem é, ou o que lhe falta dizer.
List<String> comentarioProblemas(String texto) {
  final comentario = texto
      .split(RegExp(r'\r?\n'))
      .where((l) => l.trimLeft().startsWith('#'))
      .map((l) => l.trimLeft().substring(1).trim())
      .join(' ');
  final problemas = <String>[];
  if (RegExp('sem rede', caseSensitive: false).hasMatch(comentario)) {
    problemas.add('promete «sem rede» sem dizer de quem é');
  }
  for (final falta in const {
    '--enforce-lockfile no exemplos_oficiais.dart': 'o --enforce-lockfile é do exemplos_oficiais.dart',
    'pinnedLockViolation': 'no portão o lock é o pinnedLockViolation, só no caminho oficial',
    '--offline no caminho oficial': 'o --offline só vale no caminho oficial',
    'portão normal faz o seu pub get com rede': 'diz que o portão normal faz o pub get com rede',
  }.entries) {
    if (!comentario.contains(falta.key)) problemas.add('falta: ${falta.value}');
  }
  return problemas;
}

void main() {
  final lista = File(p.join('tool', 'banco', 'confianca_execucao.txt'));

  test('o comentário da lista diz de quem é o --enforce-lockfile e o sem-rede', () {
    expect(comentarioProblemas(lista.readAsStringSync()), isEmpty);
  });

  test('um comentário que promete «sem rede» ao portão em geral é apanhado', () {
    const velho = '# numa cópia em TEMP, com o lock guardado (--enforce-lockfile), sem rede e sem build_runner\n'
        'C:\\x\\example\n';
    final problemas = comentarioProblemas(velho);
    expect(problemas.any((s) => s.contains('sem rede')), isTrue);
    expect(problemas.any((s) => s.contains('exemplos_oficiais.dart')), isTrue);
  });

  test('um comentário que esquece o portão normal com rede é apanhado', () {
    const meio = '# --enforce-lockfile no exemplos_oficiais.dart; pinnedLockViolation; --offline no caminho oficial\n';
    expect(comentarioProblemas(meio), ['falta: diz que o portão normal faz o pub get com rede']);
  });

  test('as linhas de caminho não contam como comentário', () {
    expect(comentarioProblemas('C:\\sem rede\\example\n'), hasLength(4));
  });
}
