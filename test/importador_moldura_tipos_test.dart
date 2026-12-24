// Portão 6b33da4d (io_flip, FormMainMenu, dynamic 0 → 3): o LeaderboardView vem doutro ficheiro do
// pacote (os widgets da app de fora, lacuna 4) e passou a moldura (L2). As variáveis do build dele
// ficavam `dynamic`: o código de fora entra no fim da fonte e os tipos resolvidos só tinham as
// posições do ficheiro do ecrã. Os tipos do widget de fora passam a vir com as posições deslocadas.
// (o analisador do Dart: o primeiro caso de cada ficheiro carrega o SDK e o Flutter, e com os
// ficheiros em paralelo passava dos 30 s de omissão; o lote 31, 11/12)
@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:flutter_test/flutter_test.dart';

Future<String> _flutterPackage(String name) async {
  final tmp = await Directory.systemTemp.createTemp('dartrad_$name');
  addTearDown(() => tmp.delete(recursive: true));
  final root = tmp.path;
  File('$root/pubspec.yaml').writeAsStringSync('name: $name\nenvironment:\n  sdk: ^3.7.0\n');
  final config = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Map<String, Object?>;
  final packages = [
    for (final p in (config['packages']! as List).cast<Map<String, Object?>>())
      if (p['name'] != 'dartrad_studio') p,
    {'name': name, 'rootUri': '../', 'packageUri': 'lib/', 'languageVersion': '3.7'},
  ];
  File('$root/.dart_tool/package_config.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(jsonEncode({'configVersion': 2, 'packages': packages}));
  return root;
}

const _servico = r'''
import 'package:flutter/widgets.dart';

class Contador extends ChangeNotifier {
  int valor = 0;
  List<String> nomes = const [];
  List<String>? talvez;
}

extension Ver on BuildContext {
  T watch<T>() => throw UnimplementedError();
  R select<T, R>(R Function(T value) f) => throw UnimplementedError();
}
''';

const _painel = r'''
import 'package:flutter/material.dart';
import 'package:tipos_app/servico.dart';

class Painel extends StatelessWidget {
  const Painel({super.key});

  @override
  Widget build(BuildContext context) {
    const destaque = Colors.amber;
    final contador = context.watch<Contador>();
    final valor = contador.valor;
    final nomes = contador.nomes;
    final talvez = context.select((Contador c) => c.talvez) ?? [];
    if (valor < 0) {
      return const Center(child: Text('Nada'));
    }
    return Column(
      children: [
        Text('Valor $valor', style: const TextStyle(color: destaque)),
        Text(nomes.join(', ')),
        Text(talvez.join(', ')),
      ],
    );
  }
}
''';

const _ecra = r'''
import 'package:flutter/material.dart';
import 'package:tipos_app/painel.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [const Text('Topo'), const Painel()]));
  }
}
''';

void main() {
  // (a cache do analisador partilhada no ficheiro: o SDK e o Flutter analisam-se uma vez)
  setUpAll(shareAnalysisCache);

  test('as variáveis do build de um widget doutro ficheiro, passado a moldura, ficam com o tipo do Dart', () async {
    final root = await _flutterPackage('tipos_app');
    File('$root/lib/servico.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync(_servico);
    File('$root/lib/painel.dart').writeAsStringSync(_painel);
    final ecra = File('$root/lib/ecra.dart')..writeAsStringSync(_ecra);
    final resolved = await resolveTypes(ecra.path);
    expect(resolved.externalWidgets.keys, contains('Painel'));
    final r = importFlutterSource(_ecra, resolved: resolved, sourceImport: 'package:tipos_app/ecra.dart');
    final s = r.screens.firstWhere((x) => x.className == 'Ecra');
    expect(s.code, contains('TFramePainel'), reason: 'o Painel ouve um serviço: é uma moldura');
    expect(s.code, isNot(contains('dynamic')), reason: s.code);
    expect(s.code, contains('late int valor;'));
    expect(s.code, contains('late List<String> nomes;'));
    expect(s.code, contains('late List<String> talvez;'), reason: 'o news FormHome2: select ?? []');
    // (MEDIUM 3 da Segurança: a moldura que o _put tira larga o que ouvia)
    expect(s.code, contains('if (c is TFrame) c.release();'));
    // (MEDIUM C da 2.ª revisão: a moldura ouve pelo listenTo, que o release() larga; o addListener ficava)
    expect(s.code, contains('listenTo(_contador, _updateTexts);'), reason: s.code);
    expect(s.code, isNot(contains('_contador.addListener(')), reason: s.code);
  });

  test('um tipo cujo nome, no ficheiro de fora, é outro elemento não se escreve (fica dynamic)', () async {
    // (completo de c5d216bf, io_flip FormMainMenu: `List<LeaderboardPlayer>` era o modelo do
    // game_domain, e no leaderboard_view o nome é o widget LeaderboardPlayer; o import do tipo
    // tornava os dois ambíguos e o ecrã deixava de compilar)
    final root = await _flutterPackage('tipos_app');
    void write(String f, String text) => File('$root/lib/$f')
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
    write('modelo.dart', 'class Jogador {\n  const Jogador(this.nome);\n  final String nome;\n}\n');
    write('servico.dart', '''
import 'package:flutter/widgets.dart';
import 'package:tipos_app/modelo.dart';

class Contador extends ChangeNotifier {
  int valor = 0;
  List<Jogador> jogadores = const [];
}

extension Ver on BuildContext {
  T watch<T>() => throw UnimplementedError();
}
''');
    write('jogador.dart', '''
import 'package:flutter/widgets.dart';

class Jogador extends StatelessWidget {
  const Jogador({super.key, required this.nome});
  final String nome;
  @override
  Widget build(BuildContext context) => Text(nome);
}
''');
    write('painel.dart', '''
import 'package:flutter/material.dart';
import 'package:tipos_app/jogador.dart';
import 'package:tipos_app/servico.dart';

class Painel extends StatelessWidget {
  const Painel({super.key});

  @override
  Widget build(BuildContext context) {
    final contador = context.watch<Contador>();
    final valor = contador.valor;
    final jogadores = contador.jogadores;
    if (valor < 0) {
      return const Center(child: Text('Nada'));
    }
    return Column(children: [Text('Valor \$valor'), for (final j in jogadores) Jogador(nome: j.nome)]);
  }
}
''');
    final ecra = File('$root/lib/ecra.dart')..writeAsStringSync(_ecra);
    final resolved = await resolveTypes(ecra.path);
    // (o lote 17, 88f5793c: sem o tipo do analisador, o índice dos membros do projeto, que o banco
    // passa, dava `List<LeaderboardPlayer>` por texto, e na unidade o nome era o widget)
    final s = importFlutterSource(
      _ecra,
      resolved: resolved,
      sourceImport: 'package:tipos_app/ecra.dart',
      memberTypes: const {'Contador.jogadores': 'List<Jogador>', 'Contador.valor': 'int'},
    ).screens.firstWhere((x) => x.className == 'Ecra');
    expect(s.code, contains('TFramePainel'));
    expect(s.code, contains('late int valor;'), reason: 'o que não choca continua com tipo');
    expect(s.code, contains('dynamic jogadores;'), reason: s.code);
    expect(s.code, isNot(contains('List<Jogador>')), reason: s.code);
    expect(s.code, isNot(contains("import 'package:tipos_app/modelo.dart'")), reason: s.code);
  });

  test('um tipo que o ficheiro de fora nem importa escreve-se, com o import (não há com que chocar)', () async {
    // (HIGH 1 da Segurança: o modelo de um bloc que o widget de fora nunca importa ficava dynamic)
    final root = await _flutterPackage('tipos_app');
    void write(String f, String text) => File('$root/lib/$f')
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
    write('modelo.dart', 'class Jogador {\n  const Jogador(this.nome);\n  final String nome;\n}\n');
    write('servico.dart', '''
import 'package:flutter/widgets.dart';
import 'package:tipos_app/modelo.dart';

class Contador extends ChangeNotifier {
  int valor = 0;
  List<Jogador> jogadores = const [];
}

extension Ver on BuildContext {
  T watch<T>() => throw UnimplementedError();
}
''');
    write('painel.dart', '''
import 'package:flutter/material.dart';
import 'package:tipos_app/servico.dart';

class Painel extends StatelessWidget {
  const Painel({super.key});

  @override
  Widget build(BuildContext context) {
    final contador = context.watch<Contador>();
    final valor = contador.valor;
    final jogadores = contador.jogadores;
    if (valor < 0) {
      return const Center(child: Text('Nada'));
    }
    return Column(children: [Text('Valor \$valor'), for (final j in jogadores) Text(j.nome)]);
  }
}
''');
    final ecra = File('$root/lib/ecra.dart')..writeAsStringSync(_ecra);
    final resolved = await resolveTypes(ecra.path);
    final s = importFlutterSource(_ecra, resolved: resolved, sourceImport: 'package:tipos_app/ecra.dart')
        .screens
        .firstWhere((x) => x.className == 'Ecra');
    expect(s.code, contains('TFramePainel'));
    expect(s.code, contains('late List<Jogador> jogadores;'), reason: s.code);
    expect(s.code, contains("import 'package:tipos_app/modelo.dart'"), reason: s.code);
  });
}
