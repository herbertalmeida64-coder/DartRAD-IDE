import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

// Forma retirada da lista de hosts: material_ui, expansion_tile.1.dart:28.
// Os exemplos abaixo são nossos. O formulário tem de expor a barra e o corpo.
const _home = "Scaffold(appBar: AppBar(title: const Text('Oficina')), "
    "body: const Center(child: Icon(Icons.star, size: 32)))";

ImportedScreen _importar(String raiz, {String material = 'package:flutter/material.dart', String declaracoes = ''}) => importFlutterSource('''
import '$material';
$declaracoes

class Oficina extends StatelessWidget {
  const Oficina({super.key});
  @override
  Widget build(BuildContext context) => $raiz;
}
''').screens.single;

void main() {
  test('o Scaffold do home dá a barra e os componentes do formulário', () {
    for (final args in ['', 'debugShowCheckedModeBanner: false,', 'theme: ThemeData(useMaterial3: true),']) {
      final ecra = _importar('MaterialApp($args home: $_home)');
      expect(ecra.hostRoots, isEmpty, reason: args);
      expect(ecra.form.props['TitleBar'], isTrue);
      expect(ecra.form.props['Caption'], 'Oficina');
      expect(ecra.form.descendants.where((c) => c.type == 'TIcon'), hasLength(1));
      expect(ecra.appTheme, isEmpty, reason: 'o tema desta página é local');
      if (args.startsWith('debugShowCheckedModeBanner')) {
        expect(ecra.code, contains('debugShowCheckedModeBanner: false'));
      }
    }
  });

  test('o const da App permite construir o formulário em execução', () {
    final ecra = _importar('const MaterialApp(home: Scaffold(body: Center(child: Icon(Icons.star))))');
    expect(ecra.hostRoots, isEmpty);
    expect(ecra.form.descendants.where((c) => c.type == 'TIcon'), hasLength(1));
    expect(ecra.code, isNot(contains('const MaterialApp(home: page')));
  });

  // Host da lista do lote 51: material_ui, filled_button.0.dart:19.
  test('a cor semente literal fica no tema da página com barra editável', () {
    for (final material in ['package:flutter/material.dart', 'package:material_ui/material_ui.dart']) {
      for (final argumento in [
        'colorSchemeSeed: const Color(0xff137b61)',
        'useMaterial3: true, colorSchemeSeed: Colors.green',
        'colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff137b61))',
      ]) {
        final ecra = _importar('MaterialApp(theme: ThemeData($argumento), home: $_home)', material: material);
        expect(ecra.hostRoots, isEmpty, reason: '$material $argumento');
        expect(ecra.form.props['Caption'], 'Oficina');
        expect(ecra.form.props['TitleBar'], isTrue);
        expect(ecra.code, contains(argumento.contains('Colors.green') ? 'Colors.green' : '0xff137b61'));
        if (material.startsWith('package:material_ui/')) {
          expect(ecra.code, contains(argumento.contains('Colors.green')
              ? 'radMaterialSdk.Colors.green' : 'radMaterialSdk.Color(0xff137b61)'));
          if (argumento.startsWith('colorScheme:')) {
            expect(ecra.code, contains('radMaterialSdk.ColorScheme.fromSeed'));
          }
        }
        expect(ecra.appTheme, isEmpty, reason: 'a semente pertence apenas a este ecrã');
      }
    }
  });

  test('uma semente calculada ou um esquema personalizado conserva a MaterialApp em host', () {
    for (final argumento in [
      'colorSchemeSeed: Theme.of(context).colorScheme.primary',
      'colorSchemeSeed: Color(0xff000000 + 1)',
      'useMaterial3: false, colorSchemeSeed: Colors.green',
      'colorSchemeSeed: Colors.green, fontFamily: "Oficina"',
      'colorScheme: ColorScheme.fromSeed(seedColor: Colors.green, contrastLevel: 1)',
    ]) {
      final ecra = _importar('MaterialApp(theme: ThemeData($argumento), home: $_home)');
      expect(ecra.hostRoots.single.widget, 'MaterialApp', reason: argumento);
      expect(ecra.hostRoots.single.cause, contains('theme'));
    }
    final paletaLocal = _importar('MaterialApp(theme: ThemeData(colorSchemeSeed: Colors.green), home: $_home)',
        declaracoes: 'const Colors = (green: Color(0xff113344),);');
    expect(paletaLocal.hostRoots.single.widget, 'MaterialApp');
    expect(paletaLocal.hostRoots.single.cause, contains('theme'));
  });

  test('opções do Scaffold e da barra sem representação conservam o original', () {
    for (final home in [
      'Scaffold(extendBodyBehindAppBar: true, body: const SizedBox())',
      'Scaffold(appBar: AppBar(centerTitle: true, title: const Text("Oficina")), body: const SizedBox())',
    ]) {
      final ecra = _importar('MaterialApp(home: $home)');
      expect(ecra.hostRoots.single.widget, 'MaterialApp');
      expect(ecra.hostRoots.single.cause, contains(home.contains('centerTitle') ? 'centerTitle' : 'extendBodyBehindAppBar'));
    }
  });

  test('uma opção que não se consegue representar conserva a App inteira e o motivo', () {
    for (final opcao in [
      'theme: ThemeData(fontFamily: "Oficina")',
      'theme: ThemeData(useMaterial3: false)',
      'darkTheme: ThemeData.dark()',
      'routes: {"/oficina": (_) => const SizedBox()}',
      'debugShowCheckedModeBanner: MediaQuery.of(context).boldText',
    ]) {
      final ecra = _importar('MaterialApp($opcao, home: $_home)');
      final host = ecra.hostRoots.single;
      expect(host.widget, 'MaterialApp', reason: opcao);
      expect(host.cause, contains(opcao.split(':').first), reason: opcao);
      expect(ecra.form.props['TitleBar'], isFalse);
    }
  });

  test('o home de uma App aninhada conserva a sua posição na árvore', () {
    final ecra = _importar('Center(child: MaterialApp(home: $_home))');
    expect(ecra.hostRoots.map((h) => h.widget), contains('MaterialApp'));
    expect(ecra.form.props['TitleBar'], isFalse);
  });

  test('o contexto do build original é exterior ao tema da MaterialApp', () {
    final ecra = _importar('MaterialApp(home: Scaffold(body: Text(Theme.of(context).brightness.name)))');
    expect(ecra.hostRoots.single.widget, 'MaterialApp');
    expect(ecra.hostRoots.single.cause, contains('context'));
  });

  test('o comando de expansão continua ligado ao painel do corpo', () {
    final ecra = importFlutterSource('''
import 'package:material_ui/material_ui.dart';
class Revisao extends StatelessWidget {
  final comando = ExpansibleController();
  @override
  Widget build(BuildContext context) => MaterialApp(home: Scaffold(
    appBar: AppBar(title: const Text('Revisão')),
    body: Column(children: [
      ExpansionTile(controller: comando, title: const Text('Detalhes')),
      TextButton(onPressed: comando.expand, child: const Text('Consultar')),
    ]),
  ));
}
''').screens.single;
    expect(ecra.form.props['Caption'], 'Revisão');
    expect(ecra.hostRoots.single.widget, 'Column');
    expect(ecra.code, contains('controller: comando'));
    expect(ecra.code, contains('onPressed: comando.expand'));
  });

  test('a App de material_ui conserva o seu ambiente e expõe o Scaffold no formulário', () {
    final ecra = _importar('MaterialApp(home: $_home)', material: 'package:material_ui/material_ui.dart');
    expect(ecra.hostRoots, isEmpty);
    expect(ecra.form.props['Caption'], 'Oficina');
    expect(ecra.form.descendants.where((c) => c.type == 'TIcon'), hasLength(1));
    expect(ecra.code, contains('package:material_ui/material_ui.dart'));
  });

  test('uma biblioteca de origem desconhecida conserva o host e o motivo', () {
    final ecra = _importar('MaterialApp(home: $_home)', material: 'package:oficina/pecas.dart');
    expect(ecra.hostRoots.single.widget, 'MaterialApp');
    expect(ecra.hostRoots.single.cause, contains('origem'));
  });

  test('uma barra definida no ficheiro conserva o desenho que a função lhe dá', () {
    final ecra = importFlutterSource('''
import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as sdk;

PreferredSizeWidget AppBar({required Widget title}) => sdk.AppBar(centerTitle: true, title: title);
class Oficina extends StatelessWidget {
  const Oficina({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(home: $_home);
}
''').screens.single;
    expect(ecra.hostRoots.single.widget, 'MaterialApp');
    expect(ecra.hostRoots.single.cause, contains('AppBar'));
  });
}
