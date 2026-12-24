// MEDIUM 4 da Segurança (origem bbd550b2): um FutureBuilder sem <T> cujo future é um Future<void> de
// um tipo que o importador não conhece pelo texto dava `_fbData = await …` (use_of_void_result) e o
// ecrã deixava de compilar. Com os tipos do analisador, o T é void; sem eles, o resultado lê-se
// `as dynamic`, que um void deixa.
// (o analisador do Dart: o primeiro caso de cada ficheiro carrega o SDK e o Flutter, e com os
// ficheiros em paralelo passava dos 30 s de omissão; o lote 31, 11/12)
@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/results.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _pkg = 'amostra';

const _servico = '''
class Servico {
  Future<void> guardar() async {}
}

final servico = Servico();
''';

const _ecra = '''
import 'package:flutter/material.dart';
import 'package:$_pkg/servico.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder(
        future: servico.guardar(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Text('A guardar');
          }
          return const Text('Guardado');
        },
      ),
    );
  }
}
''';

Future<String> _flutterPackage() async {
  final tmp = await Directory.systemTemp.createTemp('dartrad_fv');
  addTearDown(() => tmp.delete(recursive: true));
  final root = tmp.path;
  File('$root/pubspec.yaml').writeAsStringSync('name: $_pkg\nenvironment:\n  sdk: ^3.7.0\n');
  final config = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Map<String, Object?>;
  final packages = [
    for (final p in (config['packages']! as List).cast<Map<String, Object?>>())
      if (p['name'] != 'dartrad_studio') p,
    {'name': _pkg, 'rootUri': '../', 'packageUri': 'lib/', 'languageVersion': '3.7'},
  ];
  File('$root/.dart_tool/package_config.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(jsonEncode({'configVersion': 2, 'packages': packages}));
  void write(String f, String text) => File('$root/lib/$f')
    ..createSync(recursive: true)
    ..writeAsStringSync(text);
  write('servico.dart', _servico);
  write('ecra.dart', _ecra);
  write('rad/dartrad.dart', '');
  return root;
}

/// Os erros de void (e os casts a mais) da unidade [code], escrita em lib/forms do pacote e analisada.
Future<List<String>> _voidErrors(String root, String code) async {
  final file = File(p.join(root, 'lib', 'forms', 'form_fv.dart'))
    ..createSync(recursive: true)
    ..writeAsStringSync(code);
  final fr = Platform.environment['FLUTTER_ROOT'];
  final coll = newAnalysisCollection([root], sdkPath: fr == null ? null : p.join(fr, 'bin', 'cache', 'dart-sdk'));
  addTearDown(coll.dispose);
  final r = await coll.contextFor(file.path).currentSession.getResolvedUnit(file.path);
  if (r is! ResolvedUnitResult) fail('a unidade não se analisou');
  return [
    for (final d in r.diagnostics)
      // (e o unnecessary_cast: o `as dynamic` não pode sobrar quando o tipo já é dynamic)
      if (d.diagnosticCode.lowerCaseName.contains('void') || d.diagnosticCode.lowerCaseName == 'unnecessary_cast')
        '${d.diagnosticCode.lowerCaseName}: ${d.message}',
  ];
}

String _code(ResolvedTypes resolved) => importFlutterSource(
  _ecra,
  resolved: resolved,
  sourceImport: 'package:$_pkg/ecra.dart',
).screens.firstWhere((x) => x.className == 'Ecra').code;

void main() {
  // (a cache do analisador partilhada no ficheiro: o SDK e o Flutter analisam-se uma vez)
  setUpAll(shareAnalysisCache);

  test('com os tipos do analisador, o Future<void> sem <T> fica void (sem _fbData)', () async {
    final root = await _flutterPackage();
    final code = _code(await resolveTypes('$root/lib/ecra.dart'));
    expect(code, contains('_fbLoad'), reason: code);
    expect(code, isNot(contains('_fbData')), reason: code);
    expect(await _voidErrors(root, code), isEmpty, reason: code);
  });

  test('sem os tipos, o resultado de um Future que não se conhece lê-se as dynamic', () async {
    final root = await _flutterPackage();
    final code = _code(ResolvedTypes.empty);
    expect(code, contains('_fbLoad'), reason: code);
    expect(await _voidErrors(root, code), isEmpty, reason: code);
  });
}
