// O setup compila o IDE com --obfuscate. A ofuscação do Dart AOT
// troca os nomes das classes: medido a 06/12/2026 com uma sonda compilada com e sem --obfuscate,
//   ficam iguais: Enum.name, Enum.toString() ("Cor.azulClaro"), values.byName, toString() escrito à mão;
//   mudam:        Type.toString(), runtimeType.toString(), '$UmTipo' e o toString() por omissão
//                 ("Instance of 'Ki'").
// Estes testes não deixam o código do IDE depender do que muda. Os testes normais correm sem
// ofuscação e nunca o apanhariam.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// As linhas de lib/ (menos o código gerado) que casam com [re].
List<String> _linhas(RegExp re, {bool Function(String ficheiro, String linha)? excecao}) {
  final out = <String>[];
  for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
    if (!f.path.endsWith('.dart') || f.path.endsWith('.g.dart')) continue;
    final linhas = f.readAsLinesSync();
    for (var i = 0; i < linhas.length; i++) {
      final l = linhas[i];
      if (l.trimLeft().startsWith('//')) continue;
      if (re.hasMatch(l) && !(excecao?.call(f.path, l) ?? false)) out.add('${f.path}:${i + 1}: ${l.trim()}');
    }
  }
  return out;
}

final _runtimeType = RegExp(r'\bruntimeType\b');
// Type.toString(), (Type).toString(), describeEnum, '$Tipo' e '${Tipo}' (mas não '${Tipo.membro}').
final _tipoEmTexto =
    RegExp(r'\b[A-Z]\w*\.toString\(\)|describeEnum\(|\(\s*[A-Z]\w*\s*\)\.toString\(\)|\$\{?[A-Z]\w*\b(?!\.)\}?');
// Uma variável do tipo Type acaba em texto mais cedo ou mais tarde.
final _variavelType = RegExp(r'(?<![\w.])Type\??\s+\w+\s*[=;,)]');
// Construtor seguido de toString() (ex.: Duration(seconds: 2).toString()): não é um nome de tipo.
final _construtor = RegExp(r'\b[A-Z]\w*\([^)]*\)\.toString\(\)');

/// [l] sem as chamadas a construtores, para a exceção não esconder o resto da linha.
String _semConstrutores(String l) => l.replaceAll(_construtor, '');

void main() {
  test('as regras apanham o que devem (e só isso)', () {
    expect(_runtimeType.hasMatch("if (w.runtimeType.toString() == 'TButton') {}"), isTrue);
    expect(_runtimeType.hasMatch(r"String get nome => '$runtimeType';"), isTrue, reason: 'sem ponto');
    expect(_tipoEmTexto.hasMatch("final n = TButton.toString();"), isTrue);
    expect(_tipoEmTexto.hasMatch("final n = (TEdit).toString();"), isTrue);
    expect(_tipoEmTexto.hasMatch(r"log('tipo: $TButton');"), isTrue);
    expect(_tipoEmTexto.hasMatch(r"log('tipo: ${T}');"), isTrue);
    expect(_tipoEmTexto.hasMatch(r"log('${Colors.red}');"), isFalse, reason: 'membro de um tipo');
    expect(_tipoEmTexto.hasMatch("final n = MsgKind.error.toString();"), isFalse, reason: 'enum: fica igual');
    expect(_tipoEmTexto.hasMatch("final n = kind.name;"), isFalse);
    expect(_variavelType.hasMatch('final Type t = TButton;'), isTrue);
    expect(_variavelType.hasMatch('void f(Type t) {}'), isTrue);
    expect(_variavelType.hasMatch('PType type = PType.string;'), isFalse);
    expect(_tipoEmTexto.hasMatch(_semConstrutores('a = Duration(seconds: 2).toString() + TButton.toString();')), isTrue,
        reason: 'o construtor não esconde o resto da linha');
  });

  test('nenhuma variável do tipo Type', () {
    final achados = _linhas(_variavelType);
    expect(achados, isEmpty, reason: achados.join('\n'));
  });

  test('nada usa runtimeType (o nome muda com --obfuscate)', () {
    final achados = _linhas(
      _runtimeType,
      // meta.dart só lista "runtimeType" como nome reservado, em texto.
      excecao: (f, l) => f.endsWith('meta.dart') && l.contains("'runtimeType'"),
    );
    expect(achados, isEmpty, reason: achados.join('\n'));
  });

  test('nenhum nome de tipo vira texto (Type.toString, \$Tipo, describeEnum)', () {
    final achados = _linhas(_tipoEmTexto,
        // Só conta o resto da linha, sem as chamadas a construtores (que têm toString() próprio).
        excecao: (f, l) => !_tipoEmTexto.hasMatch(_semConstrutores(l)));
    expect(achados, isEmpty, reason: achados.join('\n'));
  });
}
