// m4-importador-1-3-27: os projetos convertidos pelo importador nascem com as Medidas Material 3
// (radproj.m3Metrics, lote 80): o .radproj leva a chave true e cada formulário gerado escreve
// super.m3Metrics = true. Um projeto que já existia sem a chave fica como estava (false): importar ecrãs
// para ele não lhe muda as medidas.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _pubspec = '''
name: app
environment:
  sdk: ^3.6.0

dependencies:
  flutter:
    sdk: flutter
''';

const _ecra = '''
import 'package:flutter/material.dart';

class Ola extends StatelessWidget {
  const Ola({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('ola'));
}
''';

/// Uma app Flutter numa pasta temporária, com um ecrã fora de lib/ para importar.
(String dir, String ecra) _app() {
  final root = Directory.systemTemp.createTempSync('m3_metrics_');
  addTearDown(() => root.deleteSync(recursive: true));
  final dir = (Directory(p.join(root.path, 'app'))..createSync()).path;
  File(p.join(dir, 'pubspec.yaml')).writeAsStringSync(_pubspec);
  final ecra = File(p.join(root.path, 'ecra.dart'))..writeAsStringSync(_ecra);
  return (dir, ecra.path);
}

Map<String, Object?> _radproj(String dir) {
  final f = Directory(dir).listSync().whereType<File>().singleWhere((f) => f.path.endsWith('.radproj'));
  return jsonDecode(f.readAsStringSync()) as Map<String, Object?>;
}

/// O código gerado de todos os formulários (lib/forms), junto.
String _gerado(String dir) => [
      for (final f in Directory(p.join(dir, 'lib', 'forms')).listSync().whereType<File>())
        if (f.path.endsWith('.dart')) f.readAsStringSync(),
    ].join('\n');

void main() {
  final io = ProjectIO(FlutterTool('flutter'), '// runtime');

  test('uma app convertida pelo importador fica com as Medidas Material 3 no .radproj e no código', () async {
    final (dir, ecra) = _app();
    final (proj, forms) = await io.adoptProject(dir);
    await importScreensIntoProject(io, proj, forms, [ecra]);
    expect(_radproj(dir)['m3Metrics'], isTrue);
    expect(_gerado(dir), contains('super.m3Metrics = true;'));
    final (aberto, _) = await io.openProject(proj.file);
    expect(aberto.m3Metrics, isTrue, reason: 'ao reabrir, a chave lida dá true');
  });

  test('um projeto que já existia sem a chave fica sem ela ao importar ecrãs (medidas de antes)', () async {
    final (dir, ecra) = _app();
    final (novo, iniciais) = await io.adoptProject(dir);
    novo.m3Metrics = false; // como um .radproj anterior à 1.3
    await io.saveProject(novo, iniciais);
    expect(_radproj(dir).containsKey('m3Metrics'), isFalse);

    final (proj, forms) = await io.adoptProject(dir); // abre o .radproj que lá está
    expect(proj.m3Metrics, isFalse);
    await importScreensIntoProject(io, proj, forms, [ecra]);
    expect(_radproj(dir).containsKey('m3Metrics'), isFalse);
    expect(_gerado(dir), isNot(contains('m3Metrics')));
  });

  test('o banco converte numa cópia sem o .radproj da origem: o projeto convertido nasce com a opção', () {
    final banco = File('tool/banco_importacao.dart').readAsStringSync();
    expect(banco, contains('await io.adoptProject(dest)'));
    expect(banco, contains("name.endsWith('.radproj')"), reason: 'a cópia não leva o .radproj da origem');
    expect(banco, isNot(contains('m3Metrics = false')));
  });
}
