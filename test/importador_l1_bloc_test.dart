// L1 das bibliotecas de estado (reports/desenho-bibliotecas-estado.md): o `context.watch<XBloc>()`
// do flutter_bloc tem o nome do do Provider, mas um Bloc não é Listenable. O importador gerava
// `_xBloc.addListener(_updateTexts)`, que não compila (os 8 erros do photobooth). Com os tipos
// resolvidos, um T que é StateStreamable (Bloc ou Cubit) passa pelo TForm.listenStream.
// (o analisador do Dart: o primeiro caso de cada ficheiro carrega o SDK e o Flutter, e com os
// ficheiros em paralelo passava dos 30 s de omissão; o lote 31, 11/12)
@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:flutter_test/flutter_test.dart';

const _screen = r"""
import 'package:flutter/material.dart';
import 'package:bloc/bloc.dart';

class CounterCubit extends Cubit<int> {
  CounterCubit() : super(0);
}

class Settings extends ChangeNotifier {
  String get title => 'Contas';
}

extension on BuildContext {
  T watch<T>() => throw UnimplementedError();
}

class CounterScreen extends StatelessWidget {
  const CounterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final count = context.watch<CounterCubit>().state;
    final title = context.watch<Settings>().title;
    return Column(children: [Text(title), Text('$count')]);
  }
}
""";

/// Um pacote Flutter com o package_config do Studio e um `bloc` mínimo (o StateStreamable e o
/// Cubit, com a forma do pacote verdadeiro), sem rede.
Future<String> _blocPackage() async {
  final tmp = await Directory.systemTemp.createTemp('dartrad_l1_bloc');
  addTearDown(() => tmp.delete(recursive: true));
  final root = '${tmp.path}/app';
  final bloc = '${tmp.path}/bloc';
  File('$bloc/lib/bloc.dart')
    ..createSync(recursive: true)
    ..writeAsStringSync('''
abstract class Streamable<State extends Object?> {
  Stream<State> get stream;
}
abstract class StateStreamable<State> implements Streamable<State> {
  State get state;
}
abstract class Cubit<State> implements StateStreamable<State> {
  Cubit(this.state);
  @override
  final State state;
  @override
  Stream<State> get stream => const Stream.empty();
}
''');
  File('$bloc/pubspec.yaml').writeAsStringSync('name: bloc\nenvironment:\n  sdk: ^3.7.0\n');
  File('$root/pubspec.yaml')
    ..createSync(recursive: true)
    ..writeAsStringSync('name: l1_app\nenvironment:\n  sdk: ^3.7.0\n');
  final config = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Map<String, Object?>;
  final packages = [
    for (final p in (config['packages']! as List).cast<Map<String, Object?>>())
      if (p['name'] != 'dartrad_studio' && p['name'] != 'bloc') p,
    {'name': 'l1_app', 'rootUri': '../', 'packageUri': 'lib/', 'languageVersion': '3.7'},
    {'name': 'bloc', 'rootUri': Uri.directory(bloc).toString(), 'packageUri': 'lib/', 'languageVersion': '3.7'},
  ];
  File('$root/.dart_tool/package_config.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(jsonEncode({'configVersion': 2, 'packages': packages}));
  File('$root/lib/screen.dart')
    ..createSync(recursive: true)
    ..writeAsStringSync(_screen);
  return root;
}

void main() {
  // (a cache do analisador partilhada no ficheiro: o SDK e o Flutter analisam-se uma vez)
  setUpAll(shareAnalysisCache);

  test('o resolvedor marca os tipos lidos por watch que são StateStreamable (e só esses)', () async {
    final root = await _blocPackage();
    final resolved = await resolveTypes('$root/lib/screen.dart');
    expect(resolved.isEmpty, isFalse, reason: 'com o package_config, o ficheiro resolve-se');
    expect(resolved.streamables, {'CounterCubit'});
  });

  test('context.watch de um Cubit passa ao listenStream; o de um ChangeNotifier fica no addListener', () async {
    final root = await _blocPackage();
    final file = File('$root/lib/screen.dart');
    final resolved = await resolveTypes(file.path);
    final code = importFlutterSource(
      file.readAsStringSync(),
      sourceImport: '../screen.dart',
      resolved: resolved,
    ).screens.single.code;
    expect(code, contains('_counterCubit = context.read<CounterCubit>();'));
    expect(code, contains('listenStream(_counterCubit.stream, (_) => _updateTexts());'));
    expect(code, isNot(contains('_counterCubit.addListener')), reason: 'um Bloc não é Listenable: não compilava');
    expect(code, isNot(contains('_counterCubit.removeListener')), reason: 'o listenStream larga-se ao fechar');
    expect(code, contains('_counterCubit.state'));
    // O ChangeNotifier continua como estava.
    expect(code, contains('_settings.addListener(_updateTexts);'));
    expect(code, contains('_settings.removeListener(_updateTexts);'));
  });

  test('sem os tipos resolvidos fica o de hoje (addListener): o importador não adivinha pelo nome', () {
    final code = importFlutterSource(_screen, sourceImport: '../screen.dart').screens.single.code;
    expect(code, contains('_counterCubit.addListener(_updateTexts);'));
    expect(code, isNot(contains('listenStream(')));
  });

  test('um formulário que só ouve Blocs não fica com um OnClose vazio', () async {
    final root = await _blocPackage();
    final file = File('$root/lib/screen.dart');
    final src = file.readAsStringSync().replaceFirst(
      "final title = context.watch<Settings>().title;",
      "const title = 'Contas';",
    );
    file.writeAsStringSync(src);
    final resolved = await resolveTypes(file.path);
    final s = importFlutterSource(src, sourceImport: '../screen.dart', resolved: resolved).screens.single;
    expect(s.code, contains('listenStream(_counterCubit.stream'));
    expect(s.code, isNot(contains('void formClose(')));
  });
}
