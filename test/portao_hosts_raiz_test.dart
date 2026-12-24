// m4-importador-1-1-36: o relatório do portão lista os hosts por raiz (o formulário, o host, o
// ficheiro:linha da origem, o widget da raiz e o motivo), com um resumo por motivo (raízes e nós), por
// projeto e no total dos corpora. Só leitura: a conversão não muda.
// (o analisador do Dart: o primeiro caso de cada ficheiro carrega o SDK e o Flutter, e com os
// ficheiros em paralelo passava dos 30 s de omissão; o lote 31, 11/12)
@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/hosts_raiz.dart';

const _ecra = '''
import 'package:flutter/material.dart';
import 'jogador.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Text('Topo'),
          const Jogador(nome: 'Ana'),
        ],
      ),
    );
  }
}
''';

/// A nota «a rever» do host [host] (o motivo está entre o primeiro parêntese e o primeiro `): ` depois dele; o trecho
/// da origem vem depois, sem crases: m4-importador-1-2-33).
String? _causeInTodo(ImportedScreen s, String host) {
  for (final t in s.todos) {
    final m = RegExp('^${RegExp.escape(host)} mostra o código original \\((.*?)\\): ').firstMatch(t);
    if (m != null) return m[1];
  }
  return null;
}

void main() {
  // (a cache do analisador partilhada no ficheiro: o SDK e o Flutter analisam-se uma vez)
  setUpAll(shareAnalysisCache);

  test('cada host fica com a raiz: o widget, o motivo da nota e a linha no ficheiro', () {
    final s = importFlutterSource(_ecra).screens.firstWhere((x) => x.className == 'Ecra');
    expect(s.hosted, greaterThan(0), reason: s.code);
    final root = s.hostRoots.firstWhere((h) => h.widget == 'Jogador', orElse: () => fail('${s.hostRoots}'));
    expect(root.origin, '${_ecra.split('\n').indexWhere((l) => l.contains('Jogador(nome:')) + 1}');
    expect(root.cause, isNotEmpty);
    expect(root.cause, _causeInTodo(s, root.host), reason: s.todos.join('\n'));
    // (só leitura: o host está no formulário com o mesmo nome)
    expect(s.form.descendants.where((c) => c.type == 'TWidgetHost').map((c) => c.name), contains(root.host));
  });

  test('a conversão não muda com o registo das raízes', () {
    final a = importFlutterSource(_ecra).screens.single;
    final b = importFlutterSource(_ecra).screens.single;
    expect(a.code, b.code);
    expect(a.todos, b.todos);
  });

  test('a raiz dentro de um widget de fora diz qual é e a linha na declaração dele', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_hosts_raiz');
    addTearDown(() => tmp.delete(recursive: true));
    final root = tmp.path;
    File('$root/pubspec.yaml').writeAsStringSync('name: amostra\nenvironment:\n  sdk: ^3.7.0\n');
    final config = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Map<String, Object?>;
    File('$root/.dart_tool/package_config.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        jsonEncode({
          'configVersion': 2,
          'packages': [
            for (final p in (config['packages']! as List).cast<Map<String, Object?>>())
              if (p['name'] != 'dartrad_studio') p,
            {'name': 'amostra', 'rootUri': '../', 'packageUri': 'lib/', 'languageVersion': '3.7'},
          ],
        }),
      );
    void write(String f, String text) => File('$root/lib/$f')
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
    write('jogador.dart', '''
import 'package:flutter/widgets.dart';

class Jogador extends StatelessWidget {
  const Jogador({super.key, required this.nome});
  final String nome;
  String get rotulo => nome;
  @override
  Widget build(BuildContext context) => Text(rotulo);
}
''');
    write('lista.dart', '''
import 'package:flutter/material.dart';
import 'package:amostra/jogador.dart';

class Lista extends StatelessWidget {
  const Lista({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [const Text('Lista'), const Jogador(nome: 'Rui')]);
  }
}
''');
    const ecra = '''
import 'package:flutter/material.dart';
import 'package:amostra/lista.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [const Text('Topo'), const Lista()]));
  }
}
''';
    write('ecra.dart', ecra);
    final resolved = await resolveTypes('$root/lib/ecra.dart');
    expect(resolved.externalWidgets.keys, contains('Lista'));
    final s = importFlutterSource(ecra, resolved: resolved, sourceImport: 'package:amostra/ecra.dart').screens.single;
    final r = s.hostRoots.firstWhere((h) => h.widget == 'Jogador', orElse: () => fail('${s.hostRoots}'));
    expect(r.origin, 'Lista (widget de fora), linha 6');
  });

  group('o relatório', () {
    Map<String, Object?> projeto(String nome, List<Map<String, Object?>> raizes) => {
      'nome': nome,
      'ecras': [
        {'ficheiro': 'lib/ecra.dart', 'form': 'Ecra', 'hostsRaiz': raizes},
      ],
    };
    final results = [
      projeto('app', [
        {'host': 'HostJogador', 'origem': 'lib/ecra.dart:12', 'widget': 'Jogador', 'motivo': 'widget da app', 'nos': 3},
        {'host': 'HostMapa', 'origem': 'lib/ecra.dart:20', 'widget': 'GoogleMap', 'motivo': 'widget de um pacote', 'nos': 1},
      ]),
      projeto('fora_um', [
        {'host': 'HostCarta', 'origem': 'lib/ecra.dart:7', 'widget': 'Carta', 'motivo': 'widget da app', 'nos': 2},
      ]),
    ];

    test('uma tabela por projeto, com o formulário, o host, a origem, o widget e o motivo', () {
      final md = renderHostRoots(results, corpora: {'fora_um'});
      expect(md, contains('## app'));
      expect(md, contains('| Ecra | HostJogador | lib/ecra.dart:12 | Jogador | widget da app | 3 |'));
      expect(md, contains('## fora_um'));
      expect(md, contains('| Ecra | HostCarta | lib/ecra.dart:7 | Carta | widget da app | 2 |'));
    });

    test('um resumo por motivo (raízes e nós), por projeto e no total dos corpora', () {
      final md = renderHostRoots(results, corpora: {'fora_um'});
      // (no app: 1 raiz e 3 nós no motivo «widget da app»)
      expect(md, contains('| widget da app | 1 | 3 |'));
      expect(md, contains('| widget de um pacote | 1 | 1 |'));
      // (no total dos corpora só entra o fora_um)
      final total = md.substring(md.indexOf('## Total dos corpora'));
      expect(total, contains('| widget da app | 1 | 2 |'));
      expect(total, isNot(contains('widget de um pacote')));
    });

    test('as linhas da tabela não deixam o texto partir a tabela (| e quebras de linha)', () {
      final md = renderHostRoots([
        projeto('app', [
          {'host': 'H', 'origem': 'x', 'widget': 'A|B', 'motivo': 'um\nmotivo', 'nos': 1},
        ]),
      ]);
      expect(md, contains(r'| Ecra | H | x | A\|B | um motivo | 1 |'));
    });
  });

  test('as linhas de um ecrã: a origem com o ficheiro e os nós do host na unidade', () {
    final s = importFlutterSource(_ecra).screens.single;
    final rows = hostRootRows('lib/ecra.dart', s);
    final row = rows.firstWhere((r) => r['widget'] == 'Jogador');
    expect(row['origem'], startsWith('lib/ecra.dart:'));
    expect(row['nos'], 1);
  });

  // (MEDIUM 1 da revisão: o host dos filhos gerados em código também é opaco e entra no relatório)
  test('o host dos filhos gerados em código entra nas raízes, com o motivo da nota', () {
    const ecra = '''
import 'package:flutter/material.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key, required this.extras});
  final List<Widget> extras;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Text('Topo'),
          ...extras,
        ],
      ),
    );
  }
}
''';
    final s = importFlutterSource(ecra).screens.single;
    final notes = s.todos.where((t) => t.contains('os filhos eram gerados em código')).toList();
    expect(notes, isNotEmpty, reason: s.todos.join('\n'));
    final root = s.hostRoots.firstWhere(
      (h) => h.cause == 'os filhos eram gerados em código',
      orElse: () => fail('${s.hostRoots.map((h) => h.cause)}'),
    );
    expect(notes.single, startsWith('${root.host}:'));
    expect(root.origin, '${ecra.split('\n').indexWhere((l) => l.contains('...extras')) + 1}');
  });

  test('uma célula com uma barra invertida antes do | não parte a tabela', () {
    final md = renderHostRoots([
      {
        'nome': 'app',
        'ecras': [
          {
            'form': 'Ecra',
            'hostsRaiz': [
              {'host': 'H', 'origem': 'x', 'widget': r'a\|b', 'motivo': 'm', 'nos': 1},
            ],
          },
        ],
      },
    ]);
    expect(md, contains(r'| Ecra | H | x | a\\\|b | m | 1 |'));
  });

  // (LOW 3 da revisão da 1-1-36: o formulário e uma moldura com um host com o mesmo nome curto ficavam
  // os dois com os nós do último)
  test('os nós juntam-se pela classe e pelo nome: a moldura e o formulário com o mesmo host', () {
    const code = '''
class TFormEcra extends TFormEcraBase {
  void formCreate(TComponent sender) {
    host1.builder = (context) => Column(children: [Text('a'), Text('b'), Text('c')]);
  }
}

class TFramePainel extends TFramePainelBase {
  void formCreate(TComponent sender) {
    host1.builder = (context) => Text('x');
  }
}
''';
    final s = ImportedScreen(
      className: 'Ecra',
      form: CompModel.fromJson({'type': 'TForm', 'name': 'FormEcra'}),
      code: code,
      converted: 0,
      hosted: 2,
      todos: const [],
      hostRoots: const [
        HostRoot(host: 'Host1', widget: 'Column', cause: 'a', offset: 0, origin: '3'),
        HostRoot(host: 'TFramePainel.Host1', widget: 'Text', cause: 'b', offset: 0, origin: '9'),
      ],
    );
    final rows = hostRootRows('lib/ecra.dart', s);
    expect(rows.firstWhere((r) => r['host'] == 'Host1')['nos'], 4);
    expect(rows.firstWhere((r) => r['host'] == 'TFramePainel.Host1')['nos'], 1);
  });
}

