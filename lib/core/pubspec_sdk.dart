// O SDK pedido pelo pubspec de um projeto importado (DECISÃO do Líder, 10/12/2026).
//
// O runtime (lib/runtime/*.dart) é copiado para lib/rad/ do projeto e usa sintaxe de Dart 3 (records,
// switch expressions). Um projeto que pede um SDK abaixo de 3.0 analisa-o na versão de linguagem dele e
// soma centenas de erros (o photobooth, ">=2.19.0 <3.0.0"). Ao importar, o limite inferior sobe para o
// mínimo do runtime e fica uma nota a rever no relatório.
import 'dart:io';

import 'package:path/path.dart' as p;

import 'atomic_write.dart';

/// A versão mínima do Dart que o runtime garante (a mesma que o runtime_dart36_test confere).
const runtimeMinDart = '3.6.0';

/// O limite que fica no pubspec quando o SDK pedido está abaixo do Dart 3.
const _raisedSdk = "'>=$runtimeMinDart <4.0.0'";

/// A linha `sdk:` dentro do bloco `environment:` (o `sdk: flutter` das dependências fica de fora).
final _environmentSdk = RegExp(
  r'^environment:[ \t]*\r?\n(?:[ \t]+.*\r?\n|[ \t]*\r?\n)*?([ \t]+)sdk:[ \t]*([^\r\n#]*?)[ \t]*(\r?\n|$)',
  multiLine: true,
);

/// A versão maior do limite inferior de [constraint] (`^2.17.0`, `>=2.19.0 <3.0.0`), ou null se não tem.
int? _floorMajor(String constraint) {
  final c = constraint.replaceAll(RegExp('["\']'), '').trim();
  final m = RegExp(r'^(?:\^|>=?)\s*(\d+)\.').firstMatch(c);
  return m == null ? null : int.tryParse(m.group(1)!);
}

/// A nota a rever (linha do relatório) de um SDK [before] que subiu para o mínimo do runtime.
String sdkFloorNote(String before) =>
    '- [ ] O pubspec pedia o SDK `$before`, abaixo do Dart 3: o limite inferior subiu para $runtimeMinDart, '
    'o mínimo de que o runtime do DartRAD (lib/rad/) precisa. Confirma que o código da app compila em Dart 3 '
    '(por ex. uma classe usada como mixin passa a precisar de `mixin class`).';

/// O pubspec [text] com o SDK subido para o mínimo do runtime e a nota a rever, ou null se o SDK pedido
/// já é de Dart 3 (ou o pubspec não diz qual é).
({String text, String note})? raiseSdkFloor(String text) {
  final m = _environmentSdk.firstMatch(text);
  if (m == null) return null;
  final before = m.group(2)!;
  final major = _floorMajor(before);
  if (major == null || major >= 3) return null;
  final start = m.start + m.group(0)!.lastIndexOf('${m.group(1)}sdk:');
  final end = m.end - m.group(3)!.length;
  return (
    text: text.replaceRange(start, end, '${m.group(1)}sdk: $_raisedSdk'),
    note: sdkFloorNote(before),
  );
}

/// Sobe o SDK do pubspec.yaml de [dir] (ver [raiseSdkFloor]) e devolve a nota a rever; null se o
/// pubspec não existe ou não muda (e então não se grava).
String? raiseProjectSdkFloor(String dir) {
  final f = File(p.join(dir, 'pubspec.yaml'));
  if (!f.existsSync()) return null;
  final r = raiseSdkFloor(f.readAsStringSync());
  if (r == null) return null;
  f.writeProjectText(dir, r.text);
  return r.note;
}
