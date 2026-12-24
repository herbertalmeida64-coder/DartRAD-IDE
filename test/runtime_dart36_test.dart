// O runtime (lib/runtime/*.dart) é copiado para as apps, também as adotadas e as convertidas pelo
// importador, e a mais antiga do banco (um projeto real) pede sdk ^3.6.0. Por isso tem de compilar
// em Dart 3.6: nada de elementos null-aware (`?x` numa lista, 3.8), dot shorthands (3.10) nem `_`
// repetido como curinga (3.7). Este teste analisa cada ficheiro como Dart 3.6.
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:flutter_test/flutter_test.dart';

/// A versão mínima do Dart que as apps com o runtime podem pedir.
const _minDart = '3.6';

void main() {
  final ficheiros = Directory('lib/runtime').listSync().whereType<File>().where((f) => f.path.endsWith('.dart'));

  test('há ficheiros do runtime para ver', () => expect(ficheiros, isNotEmpty));

  for (final f in ficheiros) {
    final nome = f.uri.pathSegments.last;

    test('$nome compila em Dart $_minDart (sem sintaxe mais nova)', () {
      // O comentário @dart põe o parser na versão mínima: o que for mais novo dá erro.
      final parsed = parseString(content: '// @dart=$_minDart\n${f.readAsStringSync()}', throwIfDiagnostics: false);
      final erros = [
        for (final e in parsed.errors) 'linha ${parsed.lineInfo.getLocation(e.offset).lineNumber - 1}: ${e.message}',
      ];
      expect(erros, isEmpty, reason: '$nome usa sintaxe acima do Dart $_minDart');
    });

    test('$nome não repete `_` nos parâmetros (só é curinga desde o Dart 3.7)', () {
      final repetido = RegExp(r'\(\s*_\s*,\s*_\s*[,)]|,\s*_\s*,\s*_\s*[,)]');
      final linhas = f.readAsLinesSync();
      final maus = [
        for (final (i, l) in linhas.indexed)
          if (!l.trimLeft().startsWith('//') && repetido.hasMatch(l)) 'linha ${i + 1}: ${l.trim()}',
      ];
      expect(maus, isEmpty, reason: 'usa (_, __, ___) em vez de `_` repetido');
    });
  }
}
