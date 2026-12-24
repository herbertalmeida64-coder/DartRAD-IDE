// A guarda do guião das capturas (11/12, ordem do Líder): a ponte do LaLa só arranca com um OPENJARVIS_HOME de
// demonstração. O perfil do utilizador traz a memória dele, e uma resposta trouxe o nome do utilizador.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:dartrad_studio/core/perfil_lala_captura.dart';

import '../tool/ponte_captura.dart';

const _env = {'USERPROFILE': r'C:\Users\ana', 'USERNAME': 'ana'};

void main() {
  late Directory raiz;
  setUp(() => raiz = Directory.systemTemp.createTempSync('ponte_captura_'));
  tearDown(() => raiz.deleteSync(recursive: true));

  /// Uma pasta Demo-… válida, fora de um perfil, sem memória.
  String demo([String nome = 'Demo-interface']) =>
      (Directory(p.join(raiz.path, 'LaLa', nome))..createSync(recursive: true)).path;

  test('recusa sem OPENJARVIS_HOME ou vazio', () {
    expect(motivoPerfilLalaRecusado({..._env}), isNotNull);
    expect(motivoPerfilLalaRecusado({..._env, 'OPENJARVIS_HOME': ''}), isNotNull);
    expect(motivoPerfilLalaRecusado({..._env, 'OPENJARVIS_HOME': '   '}), isNotNull);
  });

  test('recusa o perfil do utilizador e tudo o que está dentro dele', () {
    for (final h in [r'C:\Users\ana\.openjarvis', r'c:\users\ANA\Demo-x', r'C:\Users\ana']) {
      expect(motivoPerfilLalaRecusado({..._env, 'OPENJARVIS_HOME': h}), isNotNull, reason: h);
    }
  });

  test('recusa um caminho com o nome do utilizador, mesmo fora do perfil', () {
    final h = demo('Demo-ana');
    expect(motivoPerfilLalaRecusado({..._env, 'OPENJARVIS_HOME': h}), contains('nome do utilizador'));
  });

  test('recusa um caminho relativo, uma pasta que não é Demo-… e uma que não existe', () {
    expect(motivoPerfilLalaRecusado({..._env, 'OPENJARVIS_HOME': r'LaLa\Demo-x'}), isNotNull);
    final outra = (Directory(p.join(raiz.path, 'LaLa', 'perfil'))..createSync(recursive: true)).path;
    expect(motivoPerfilLalaRecusado({..._env, 'OPENJARVIS_HOME': outra}), contains('Demo-'));
    expect(motivoPerfilLalaRecusado({..._env, 'OPENJARVIS_HOME': p.join(raiz.path, 'Demo-falta')}), isNotNull);
  });

  test('recusa uma pasta Demo-… com qualquer coisa além do config.toml e do que a ponte cria', () {
    for (final f in ['MEMORY.md', 'USER.md', 'SOUL.md', 'CONHECIMENTO.md', 'lembretes.json', 'projetos.json']) {
      final h = demo('Demo-f${f.hashCode}');
      File(p.join(h, f)).writeAsStringSync('x');
      expect(motivoPerfilLalaRecusado({..._env, 'OPENJARVIS_HOME': h}), contains(f), reason: f);
    }
    for (final d in ['historico', 'rag', 'acervo', 'bibliotecas']) {
      final h = demo('Demo-d${d.hashCode}');
      Directory(p.join(h, d)).createSync();
      expect(motivoPerfilLalaRecusado({..._env, 'OPENJARVIS_HOME': h}), contains(d), reason: d);
    }
  });

  test('aceita o config.toml e o que a própria ponte escreve ao arrancar', () {
    final h = demo('Demo-ponte');
    for (final f in ['config.toml', 'ponte_token.txt', 'audit.db', 'telemetry.db', 'telemetry.db-wal', 'telemetry.db-shm']) {
      File(p.join(h, f)).writeAsStringSync('x');
    }
    Directory(p.join(h, 'skills')).createSync();
    expect(motivoPerfilLalaRecusado({..._env, 'OPENJARVIS_HOME': h}), isNull);
  });

  test('aceita uma pasta LaLa\\Demo-… nova, fora do perfil e sem o nome do utilizador', () {
    final h = demo();
    // (o caminho do teste vive no TEMP do sistema, que pode ter o nome da conta: o teste usa um utilizador falso)
    expect(motivoPerfilLalaRecusado({..._env, 'OPENJARVIS_HOME': h}), isNull);
  });

  test('o guião não arranca a ponte quando a guarda recusa', () async {
    final arrancou = <String>[];
    final codigo = await arrancarPonteCaptura(
      {..._env},
      portaOcupada: () async => false,
      arrancar: (env) async {
        arrancou.add(env['OPENJARVIS_HOME'] ?? '');
        return 1;
      },
      escrever: (_) {},
    );
    expect(codigo, isNot(0));
    expect(arrancou, isEmpty);
  });

  test('com uma pasta válida, arranca a ponte com esse OPENJARVIS_HOME', () async {
    final h = demo();
    final arrancou = <String>[];
    final codigo = await arrancarPonteCaptura(
      {..._env, 'OPENJARVIS_HOME': h},
      portaOcupada: () async => false,
      arrancar: (env) async {
        arrancou.add(env['OPENJARVIS_HOME']!);
        return 4321;
      },
      escrever: (_) {},
    );
    expect(codigo, 0);
    expect(arrancou, [h]);
  });

  test('recusa se a porta da ponte (8765) já estiver ocupada: podia ser uma ponte com o perfil verdadeiro', () async {
    final h = demo();
    final arrancou = <String>[];
    final linhas = <String>[];
    final codigo = await arrancarPonteCaptura(
      {..._env, 'OPENJARVIS_HOME': h},
      portaOcupada: () async => true,
      arrancar: (env) async {
        arrancou.add(env['OPENJARVIS_HOME']!);
        return 4321;
      },
      escrever: linhas.add,
    );
    expect(codigo, isNot(0));
    expect(arrancou, isEmpty);
    expect(linhas.join(), contains('8765'));
  });
}
