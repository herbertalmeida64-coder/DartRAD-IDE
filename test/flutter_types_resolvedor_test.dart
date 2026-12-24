// O resolvedor de tipos partilhado (DECISÃO do Líder, 10/12): uma AnalysisContextCollection por
// pacote, reutilizada em todos os ficheiros, e um limite de tempo por ficheiro. Antes era uma
// coleção nova por ficheiro, e o invoiceninja (526 ficheiros) não acabava no corpora-cab6f41.
// (o analisador do Dart: o primeiro caso de cada ficheiro carrega o SDK e o Flutter, e com os
// ficheiros em paralelo passava dos 30 s de omissão; o lote 31, 11/12)
@Timeout(Duration(minutes: 3))
library;

import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um pacote Dart pequeno, com o package_config, e [n] ficheiros que usam uma classe do pacote.
Future<List<String>> _package(Directory tmp, int n) async {
  final root = tmp.path;
  File('$root/pubspec.yaml').writeAsStringSync('name: res_app\nenvironment:\n  sdk: ^3.7.0\n');
  File('$root/.dart_tool/package_config.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(
      '{"configVersion":2,"packages":[{"name":"res_app","rootUri":"../","packageUri":"lib/","languageVersion":"3.7"}]}',
    );
  File('$root/lib/model.dart')
    ..createSync(recursive: true)
    ..writeAsStringSync('class Model { final int count = 1; }\n');
  return [
    for (var i = 0; i < n; i++)
      (File('$root/lib/f$i.dart')
            ..writeAsStringSync("import 'package:res_app/model.dart';\nfinal m$i = Model();\nfinal c$i = m$i.count;\n"))
          .path,
  ];
}

/// Um resolvedor em que a análise dos ficheiros de [slow] nunca acaba e a dos outros é imediata.
class _Lento extends TypeResolver {
  _Lento(this.slow, {super.limit});
  final Set<String> slow;
  final analysed = <String>[];

  @override
  Future<ResolvedTypes> analyse(String file) {
    analysed.add(file);
    return slow.contains(file) ? Completer<ResolvedTypes>().future : Future.value(const ResolvedTypes({'0:1': 'int'}, {}));
  }
}

/// Um resolvedor verdadeiro em que os ficheiros de [slow] analisam (criam a coleção) e depois
/// nunca acabam: a análise que passou do limite e continua a correr na coleção.
class _PresoNaColecao extends TypeResolver {
  _PresoNaColecao(this.slow, {super.limit});
  final Set<String> slow;

  @override
  Future<ResolvedTypes> analyse(String file) async {
    final r = await super.analyse(file);
    if (slow.contains(file)) await Completer<void>().future;
    return r;
  }
}

/// Dois pacotes vazios (p e q, cada um com o seu pubspec.yaml) numa pasta temporária; devolve o
/// caminho de um ficheiro (não escrito) de um deles.
Future<String Function(String, String)> _twoPackages() async {
  final tmp = await Directory.systemTemp.createTemp('dartrad_resolvedor_pacotes');
  addTearDown(() => tmp.delete(recursive: true));
  for (final n in ['p', 'q']) {
    File('${tmp.path}/$n/pubspec.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync('name: $n\n');
  }
  return (pkg, name) => '${tmp.path}/$pkg/lib/$name.dart';
}

void main() {
  // (a cache do analisador partilhada no ficheiro: o SDK e o Flutter analisam-se uma vez)
  setUpAll(shareAnalysisCache);

  test('uma coleção por pacote: vários ficheiros do mesmo pacote, uma coleção só', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_resolvedor');
    addTearDown(() => tmp.delete(recursive: true));
    final files = await _package(tmp, 3);
    final resolver = TypeResolver();
    addTearDown(resolver.dispose);
    for (final f in files) {
      final r = await resolver.resolve(f);
      expect(r.isEmpty, isFalse, reason: 'cada ficheiro resolve-se com a coleção partilhada: $f');
      expect(r.types.values, contains('Model'));
    }
    expect(resolver.collections, 1, reason: 'a coleção do pacote reutiliza-se');
    expect(resolver.timedOut, isEmpty);
  });

  test('o resultado com a coleção partilhada é o mesmo do resolveTypes de um ficheiro só', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_resolvedor_igual');
    addTearDown(() => tmp.delete(recursive: true));
    final files = await _package(tmp, 2);
    final resolver = TypeResolver();
    addTearDown(resolver.dispose);
    for (final f in files) {
      final shared = await resolver.resolve(f);
      final alone = await resolveTypes(f);
      expect(shared.types, alone.types);
      expect(shared.imports, alone.imports);
      expect(shared.shadowed, alone.shadowed);
      expect(shared.constants, alone.constants);
      expect(shared.widgets, alone.widgets);
      expect(shared.screens, alone.screens);
      expect(shared.widgetness, alone.widgetness);
      expect(shared.slots, alone.slots);
      expect(shared.externalWidgets.keys, alone.externalWidgets.keys);
      expect(shared.externalDrawers.keys, alone.externalDrawers.keys);
    }
  });

  test('o limite por ficheiro: o que passa do tempo segue sem tipos e fica registado', () async {
    final never = Completer<ResolvedTypes>();
    var late = false;
    final r = await withTimeLimit(never.future, const Duration(milliseconds: 10), () => late = true);
    expect(r.isEmpty, isTrue, reason: 'sem tipos, como sem o pub get');
    expect(late, isTrue);
  });

  test('sem limite (o IDE), espera pelo resultado', () async {
    final done = Completer<ResolvedTypes>();
    var called = false;
    final f = withTimeLimit(done.future, null, () => called = true);
    done.complete(const ResolvedTypes({'0:1': 'int'}, {}));
    expect((await f).types, {'0:1': 'int'});
    expect(called, isFalse);
  });

  test('o resolvedor com limite regista o ficheiro que passou do tempo e segue para o próximo', () async {
    final resolver = _Lento({'lento.dart'}, limit: const Duration(milliseconds: 20));
    addTearDown(resolver.dispose);
    expect((await resolver.resolve('lento.dart')).isEmpty, isTrue, reason: 'passou do limite: segue sem tipos');
    expect((await resolver.resolve('rapido.dart')).types, {'0:1': 'int'}, reason: 'o seguinte não fica à espera');
    expect(resolver.timedOut, ['lento.dart']);
  });

  test('depois de um corte, a coleção larga-se e o ficheiro seguinte começa numa nova (não fica atrás da análise presa)', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_resolvedor_corte');
    addTearDown(() => tmp.delete(recursive: true));
    final files = await _package(tmp, 2);
    final resolver = _PresoNaColecao({files.first}, limit: const Duration(seconds: 8));
    addTearDown(resolver.dispose);
    expect((await resolver.resolve(files.first)).isEmpty, isTrue);
    expect(resolver.timedOut, [files.first]);
    expect(resolver.collections, 0, reason: 'a coleção da análise presa larga-se');
    final next = await resolver.resolve(files.last);
    expect(next.isEmpty, isFalse, reason: 'o seguinte resolve-se numa coleção nova');
    expect(resolver.collections, 1);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('o disjuntor: depois de 2 cortes seguidos, o resto do pacote segue sem tipos e não abre coleção', () async {
    final f = await _twoPackages();
    final resolver = _Lento({f('p', 'a'), f('p', 'b')}, limit: const Duration(milliseconds: 20));
    addTearDown(resolver.dispose);
    await resolver.resolve(f('p', 'a'));
    await resolver.resolve(f('p', 'b'));
    final antes = resolver.analysed.length;
    expect((await resolver.resolve(f('p', 'c'))).isEmpty, isTrue, reason: 'o pacote está desligado');
    expect(resolver.analysed.length, antes, reason: 'não se analisa mais nada desse pacote');
    expect(resolver.disabledPackages, hasLength(1));
    expect(resolver.timedOut, [f('p', 'a'), f('p', 'b')], reason: 'o c não foi cortado: foi saltado');
    expect((await resolver.resolve(f('q', 'd'))).isEmpty, isFalse, reason: 'outro pacote continua');
  });

  test('o disjuntor conta só cortes seguidos: um ficheiro bom pelo meio recomeça a conta', () async {
    final f = await _twoPackages();
    final resolver = _Lento({f('p', 'a'), f('p', 'c')}, limit: const Duration(milliseconds: 20));
    addTearDown(resolver.dispose);
    await resolver.resolve(f('p', 'a'));
    expect((await resolver.resolve(f('p', 'b'))).isEmpty, isFalse);
    await resolver.resolve(f('p', 'c'));
    expect(resolver.disabledPackages, isEmpty);
    expect((await resolver.resolve(f('p', 'd'))).isEmpty, isFalse);
  });

  test('a nota do pacote desligado diz o pacote, pela raiz relativa', () {
    expect(typesDisabledNote('packages/api'), 'tipos: desligados no pacote packages/api após 2 cortes');
    expect(
      typesDisabledNote('.'),
      'tipos: desligados no pacote da raiz do projeto após 2 cortes',
      reason: 'o pacote do próprio projeto',
    );
  });

  test('no Windows, a mesma pasta com maiúsculas diferentes é o mesmo pacote', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_resolvedor_maius');
    addTearDown(() => tmp.delete(recursive: true));
    final files = await _package(tmp, 2);
    final resolver = TypeResolver();
    addTearDown(resolver.dispose);
    await resolver.resolve(files.first);
    await resolver.resolve(Platform.isWindows ? files.last.toUpperCase() : files.last);
    expect(resolver.collections, 1);
  }, skip: !Platform.isWindows);

  test('largar os outros pacotes (o IDE, ao passar a ficheiros de outro pacote)', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_resolvedor_outros');
    addTearDown(() => tmp.delete(recursive: true));
    final um = Directory('${tmp.path}/um')..createSync();
    final dois = Directory('${tmp.path}/dois')..createSync();
    final a = await _package(um, 1);
    final b = await _package(dois, 1);
    final resolver = TypeResolver();
    addTearDown(resolver.dispose);
    await resolver.resolve(a.single);
    await resolver.releaseOthers(b.single);
    expect(resolver.collections, 0, reason: 'a coleção do outro pacote largou-se');
    expect((await resolver.resolve(b.single)).isEmpty, isFalse);
    await resolver.releaseOthers(b.single);
    expect(resolver.collections, 1, reason: 'a do próprio pacote fica');
  });

  test('a nota do ficheiro que passou do limite', () {
    expect(
      typesTimeoutNote('lib/ui/big.dart', const Duration(seconds: 90)),
      'tipos: lib/ui/big.dart passou o limite de 90 s e foi importado sem os tipos resolvidos',
    );
  });

  test('um ficheiro sem pacote nem SDK não pára o resolvedor', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_resolvedor_solto');
    addTearDown(() => tmp.delete(recursive: true));
    final resolver = TypeResolver(sdkPath: '${tmp.path}/sem_sdk');
    addTearDown(resolver.dispose);
    final f = File('${tmp.path}/solto.dart')..writeAsStringSync('final x = 1;\n');
    expect((await resolver.resolve(f.path)).isEmpty, isTrue);
  });
}
