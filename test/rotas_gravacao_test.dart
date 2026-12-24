// A gravação do projeto com o mapa de rotas (m7-importador-100-7, a ligação no project_io): com um
// rotas.json válido, o saveProject grava o lib/rad/rotas.g.dart (pela escrita atómica, dentro do
// projeto) e o main liga-o; com erros, só os regista (e nada de unidade); sem rotas.json, o projeto
// fica exatamente como antes. Num projeto adotado (o main é do programador) não se toca em nada.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/atomic_write.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/route_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _rotas = '{"format":"dartrad-routes/1","routes":['
    '{"path":"/","form":"FormHome"},{"path":"/livros/:id","form":"FormLivro","name":"livro"}]}';

/// Um projeto de dois formulários numa pasta nova; [rotas] é o rotas.json (null = sem ele).
Future<({RadProject proj, List<FormSource> forms, Directory dir})> _projeto({String? rotas, bool adopted = false}) async {
  final tmp = await Directory.systemTemp.createTemp('dartrad_rotas_');
  addTearDown(() => tmp.delete(recursive: true));
  File(p.join(tmp.path, 'pubspec.yaml')).writeAsStringSync('name: x\n\ndependencies:\n  flutter:\n    sdk: flutter\n');
  if (rotas != null) File(p.join(tmp.path, routesFile)).writeAsStringSync(rotas);
  final proj = RadProject(dir: tmp.path, name: 'X', forms: ['FormHome', 'FormLivro'], mainForm: 'FormHome')
    ..adopted = adopted;
  final forms = <FormSource>[
    (root: newFormModel('FormHome'), code: initialUserUnit('FormHome')),
    (root: newFormModel('FormLivro'), code: initialUserUnit('FormLivro')),
  ];
  return (proj: proj, forms: forms, dir: tmp);
}

ProjectIO _io() => ProjectIO(FlutterTool('flutter'), '// runtime\n', unitSources: ProjectIO.unitSourcesFrom('.'));

/// Todos os ficheiros da pasta [d] (caminho relativo → bytes).
Map<String, List<int>> _ficheiros(Directory d) => {
  for (final f in d.listSync(recursive: true).whereType<File>()) p.relative(f.path, from: d.path): f.readAsBytesSync(),
};

void main() {
  test('sem rotas.json: o projeto fica byte a byte como antes (o main de sempre, sem rotas.g.dart)', () async {
    final x = await _projeto();
    final registo = <String>[];
    await _io().saveProject(x.proj, x.forms, log: (l, _) => registo.add(l));
    final fs = _ficheiros(x.dir);
    expect(fs.keys.where((k) => k.contains('rotas')), isEmpty);
    expect(utf8.decode(fs[p.join('lib', 'main.dart')]!), generateMain(x.proj));
    expect(registo, isEmpty);
    // A mesma gravação sem o log (como a chamam o importador e o project_io): os mesmos bytes.
    final y = await _projeto();
    await _io().saveProject(y.proj, y.forms);
    final gs = _ficheiros(y.dir);
    expect(gs.keys.toSet(), fs.keys.toSet());
    for (final k in fs.keys) {
      expect(gs[k], fs[k], reason: k);
    }
  });

  test('com um rotas.json válido: grava o rotas.g.dart e o main liga-o', () async {
    final x = await _projeto(rotas: _rotas);
    final registo = <String>[];
    await _io().saveProject(x.proj, x.forms, log: (l, _) => registo.add(l));
    final unit = File(p.join(x.dir.path, routesUnitFile));
    expect(unit.readAsStringSync(), generateRoutesUnit(decodeRouteMap(_rotas)));
    expect(File(p.join(x.dir.path, 'lib', 'main.dart')).readAsStringSync(), generateMain(x.proj, routes: true));
    expect(registo, isEmpty);
    expect(removeAtomicTemps(x.dir.path), 0, reason: 'sem temporários esquecidos');
  });

  test('com erros no rotas.json: vão para o registo, e nem unidade nem main com rotas', () async {
    final x = await _projeto(rotas: _rotas.replaceFirst('FormLivro', 'FormQueNaoHa'));
    final registo = <(String, bool)>[];
    await _io().saveProject(x.proj, x.forms, log: (l, e) => registo.add((l, e)));
    expect(File(p.join(x.dir.path, routesUnitFile)).existsSync(), isFalse);
    expect(File(p.join(x.dir.path, 'lib', 'main.dart')).readAsStringSync(), generateMain(x.proj));
    expect(registo, hasLength(1));
    expect(registo.single.$1, allOf(contains(routesFile), contains('FormQueNaoHa')));
    expect(registo.single.$2, isTrue, reason: 'é um aviso');
  });

  test('um rotas.json estragado também só vai para o registo', () async {
    final x = await _projeto(rotas: '{');
    final registo = <String>[];
    await _io().saveProject(x.proj, x.forms, log: (l, _) => registo.add(l));
    expect(File(p.join(x.dir.path, routesUnitFile)).existsSync(), isFalse);
    expect(registo.single, contains('JSON'));
  });

  test('o mapa fica sem efeito se deixar de ter rotas: o main volta ao de sempre', () async {
    final x = await _projeto(rotas: _rotas);
    await _io().saveProject(x.proj, x.forms);
    File(p.join(x.dir.path, routesFile)).deleteSync();
    await _io().saveProject(x.proj, x.forms);
    expect(File(p.join(x.dir.path, 'lib', 'main.dart')).readAsStringSync(), generateMain(x.proj));
  });

  test('num projeto adotado (o main é do programador) as rotas não se gravam', () async {
    final x = await _projeto(rotas: _rotas, adopted: true);
    await _io().saveProject(x.proj, x.forms);
    expect(File(p.join(x.dir.path, routesUnitFile)).existsSync(), isFalse);
    expect(File(p.join(x.dir.path, 'lib', 'main.dart')).existsSync(), isFalse);
  });

  test('um rotas.json que é uma pasta não se lê: vai para o registo', () async {
    final x = await _projeto();
    Directory(p.join(x.dir.path, routesFile)).createSync();
    final registo = <String>[];
    await _io().saveProject(x.proj, x.forms, log: (l, _) => registo.add(l));
    expect(File(p.join(x.dir.path, routesUnitFile)).existsSync(), isFalse);
    expect(registo.single, contains(routesFile));
  });
}
