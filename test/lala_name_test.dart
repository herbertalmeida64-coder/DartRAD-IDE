// O assistente local chama-se LaLa em tudo o que o utilizador vê. "Jarvis" só pode aparecer em
// "OpenJarvis" (de onde o LaLa vem), na pasta de dados ".openjarvis" e na linha de palavras-chave da
// ajuda (para quem procura pelo nome antigo). Os nomes internos (classes, ficheiros, chaves do
// settings.json) não contam: não se veem.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// As ocorrências de "Jarvis" em [text] que não são permitidas, uma por linha, com o número dela.
List<String> visibleJarvis(String text) {
  final out = <String>[];
  final lines = text.split(RegExp(r'\r?\n'));
  for (var i = 0; i < lines.length; i++) {
    final l = lines[i];
    if (l.startsWith('Palavras-chave:') || l.startsWith('Keywords:')) continue;
    final rest = l.replaceAll(RegExp('openjarvis', caseSensitive: false), '');
    if (rest.toLowerCase().contains('jarvis')) out.add('${i + 1}: $l');
  }
  return out;
}

void main() {
  test('a regra deixa OpenJarvis, .openjarvis e as palavras-chave, e apanha o resto', () {
    expect(visibleJarvis('O LaLa (OpenJarvis modificado)\n`%USERPROFILE%\\.openjarvis`'), isEmpty);
    expect(visibleJarvis('Palavras-chave: Jarvis, LaLa\nKeywords: Jarvis, LaLa'), isEmpty);
    expect(visibleJarvis('linha\nLigar o Jarvis'), ['2: Ligar o Jarvis']);
    expect(visibleJarvis('o JARVIS e o OpenJarvis'), hasLength(1));
  });

  test('a ajuda (Docs/ajuda, pt e en) chama LaLa ao assistente local', () {
    final bad = <String>[];
    // Recursivo: apanha o en/ e as referências geradas.
    for (final f in Directory('Docs/ajuda').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.md')) continue;
      for (final l in visibleJarvis(f.readAsStringSync())) {
        bad.add('${f.path}:$l');
      }
    }
    expect(bad, isEmpty, reason: 'troca "Jarvis" por "LaLa"');
  });

  test('o IDE (textos de lib/, ide_en.dart incluído) e o LEIA-ME da biblioteca chamam LaLa ao assistente local', () {
    final bad = <String>[];
    final files = [
      ...Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')),
      File('tool/montar_biblioteca.dart'),
    ];
    for (final f in files) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final l = lines[i];
        if (l.trimLeft().startsWith('//') || !_codeJarvis.hasMatch(l) || _realNames.any(l.contains)) continue;
        if (l.startsWith('Palavras-chave:') || l.startsWith('Keywords:')) continue;
        bad.add('${f.path}:${i + 1}: ${l.trim()}');
      }
    }
    expect(bad, isEmpty, reason: 'troca "Jarvis" por "LaLa" (os nomes internos não contam)');
  });

  test('a regra do código deixa os identificadores, os caminhos reais e o OpenJarvis', () {
    for (final ok in [
      'class JarvisError implements Exception {',
      'a.startJarvis();',
      "p.join(root, 'OpenJarvis', '.venv')",
      "static const _nomePastaAntiga = 'Jarvis';",
      "for (final n in ['LaLa remoto.cmd', 'Jarvis remoto.cmd'])",
    ]) {
      expect(_codeJarvis.hasMatch(ok) && !_realNames.any(ok.contains), isFalse, reason: ok);
    }
    expect(_codeJarvis.hasMatch("tr('Ligar o Jarvis')"), isTrue);
  });
}

/// A palavra Jarvis sozinha (não dentro de um identificador nem de OpenJarvis).
final _codeJarvis = RegExp(r'(?<![A-Za-z_.\\])Jarvis(?![A-Za-z_])');

/// Caminhos e nomes de ficheiros reais, que não mudam.
const _realNames = ["_nomePastaAntiga = 'Jarvis';", "'Jarvis remoto.cmd'"];
