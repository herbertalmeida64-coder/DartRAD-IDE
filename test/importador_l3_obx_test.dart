// L3, o Obx do GetX (condição 2 do Líder): só passa a componentes se o observável der um Stream sem o
// runtime depender do pacote get. Os observáveis reconhecem-se pelos tipos resolvidos (um subtipo do
// RxInterface do pacote get); o código gerado (que está na app, com o get) ouve o `.stream` deles
// pelo TForm.listenStream, genérico. Sem os tipos fica no host, com nota.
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
import 'package:get/get.dart';

class Ctrl {
  final count = 0.obs;
}

class Painel extends StatelessWidget {
  Painel({super.key});
  final ctrl = Ctrl();

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Obx(() => Column(children: [
      const Text('Contador'),
      Text('Total: ${ctrl.count.value}'),
    ])));
  }
}
""";

/// Um pacote Flutter com o package_config do Studio e um `get` mínimo (o RxInterface, o Rx, o .obs e
/// o Obx, com a forma do pacote verdadeiro), sem rede.
Future<String> _getPackage() async {
  final tmp = await Directory.systemTemp.createTemp('dartrad_l3_obx');
  addTearDown(() => tmp.delete(recursive: true));
  final root = '${tmp.path}/app';
  final get = '${tmp.path}/get';
  File('$get/lib/get.dart')
    ..createSync(recursive: true)
    ..writeAsStringSync('''
import 'package:flutter/widgets.dart';
abstract class RxInterface<T> {
  Stream<T> get stream;
}
class Rx<T> implements RxInterface<T> {
  Rx(this.value);
  T value;
  @override
  Stream<T> get stream => const Stream.empty();
}
class RxInt extends Rx<int> {
  RxInt(super.value);
}
extension IntObs on int {
  RxInt get obs => RxInt(this);
}
class Obx extends StatelessWidget {
  const Obx(this.builder, {super.key});
  final Widget Function() builder;
  @override
  Widget build(BuildContext context) => builder();
}
''');
  File('$get/pubspec.yaml').writeAsStringSync('name: get\nenvironment:\n  sdk: ^3.7.0\n');
  File('$root/pubspec.yaml')
    ..createSync(recursive: true)
    ..writeAsStringSync('name: l3_app\nenvironment:\n  sdk: ^3.7.0\n');
  final config = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Map<String, Object?>;
  final packages = [
    for (final p in (config['packages']! as List).cast<Map<String, Object?>>())
      if (p['name'] != 'dartrad_studio' && p['name'] != 'get') p,
    {'name': 'l3_app', 'rootUri': '../', 'packageUri': 'lib/', 'languageVersion': '3.7'},
    {'name': 'get', 'rootUri': Uri.directory(get).toString(), 'packageUri': 'lib/', 'languageVersion': '3.7'},
  ];
  File('$root/.dart_tool/package_config.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(jsonEncode({'configVersion': 2, 'packages': packages}));
  File('$root/lib/painel.dart')
    ..createSync(recursive: true)
    ..writeAsStringSync(_screen);
  return root;
}

void main() {
  // (a cache do analisador partilhada no ficheiro: o SDK e o Flutter analisam-se uma vez)
  setUpAll(shareAnalysisCache);

  test('com os tipos: o Obx passa a componentes e o formulário ouve o .stream do observável', () async {
    final root = await _getPackage();
    final file = File('$root/lib/painel.dart');
    final resolved = await resolveTypes(file.path);
    expect(resolved.isEmpty, isFalse);
    final s = importFlutterSource(file.readAsStringSync(), sourceImport: '../painel.dart', resolved: resolved)
        .screens
        .single;
    expect(s.code, isNot(contains('=> Obx(')), reason: 'já não fica num host');
    expect(s.form.descendants.where((c) => c.type == 'TLabel').map((c) => c.props['Caption']), contains('Contador'));
    expect(s.code, contains('listenStream(ctrl.count.stream, (_) => _updateTexts());'));
    expect(s.code, contains(r"'Total: ${ctrl.count.value}'"));
  });

  test('sem os tipos fica no host, com a nota (o runtime não depende do get)', () {
    final s = importFlutterSource(_screen, sourceImport: '../painel.dart').screens.single;
    expect(s.code, contains('=> Obx('));
    expect(s.todos.where((t) => t.contains('Obx') && t.contains('tipos')), isNotEmpty);
  });
}
