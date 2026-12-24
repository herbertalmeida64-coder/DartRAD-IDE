// As apps de fora (biblioteca\corpora) como segunda linha de base do portão completo (ORDEM do
// Líder, 09/12 22:45): a lista em tool/banco/corpora.txt, com a base em tool/portao_base_corpora.json.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/portao.dart';

void main() {
  group('corporaProjects', () {
    late Directory root;
    late File list;
    setUp(() {
      root = Directory.systemTemp.createTempSync('corpora_lista_');
      list = File(p.join(root.path, 'corpora.txt'));
    });
    tearDown(() => root.deleteSync(recursive: true));

    Directory app(String rel) =>
        Directory(p.join(root.path, rel, 'lib'))..createSync(recursive: true);

    test('lê um caminho por linha, com o nome do corpus, e salta os comentários', () {
      app('finamp-app_finamp');
      app(p.join('flutter_packages', 'packages', 'animations', 'example'));
      list.writeAsStringSync(
        '# apps de fora\n'
        '${p.join(root.path, 'finamp-app_finamp')}\n'
        '\n'
        '${p.join(root.path, 'flutter_packages', 'packages', 'animations', 'example')}\n',
      );
      final unavailable = <String>[];
      final got = corporaProjects(root: root.path, list.path, const {}, unavailable);
      expect(
        [for (final e in got) e.slug],
        ['finamp_app_finamp', 'animations_example'],
      );
      expect(
        got.first.src,
        p.normalize(p.join(root.path, 'finamp-app_finamp')),
      );
      expect(unavailable, isEmpty);
    });

    test('uma pasta que falta, ou sem lib/, fica indisponível e não entra', () {
      Directory(p.join(root.path, 'so_pasta')).createSync();
      list.writeAsStringSync(
        '${p.join(root.path, 'nao_existe')}\n${p.join(root.path, 'so_pasta')}\n',
      );
      final unavailable = <String>[];
      expect(corporaProjects(root: root.path, list.path, const {}, unavailable), isEmpty);
      expect(unavailable, hasLength(2));
      expect(unavailable.first, contains('corpus indisponível: nao_existe'));
    });

    test('uma linha fora da raiz dos corpora, ou relativa, fica indisponível (o LOW da Segurança)', () {
      final outside = Directory.systemTemp.createTempSync('corpora_fora_');
      addTearDown(() => outside.deleteSync(recursive: true));
      Directory(p.join(outside.path, 'app', 'lib')).createSync(recursive: true);
      app('dentro');
      list.writeAsStringSync(
        '${p.join(outside.path, 'app')}\n'
        '${p.join('dentro')}\n'
        // (um ../ que sai da raiz também conta como fora)
        '${p.join(root.path, '..', p.basename(outside.path), 'app')}\n',
      );
      final unavailable = <String>[];
      expect(corporaProjects(root: root.path, list.path, const {}, unavailable), isEmpty);
      expect(unavailable, hasLength(3));
      expect(unavailable[0], contains('fora de ${p.normalize(root.path)}'));
      expect(unavailable[1], contains('caminho relativo'));
      expect(unavailable[2], contains('fora de'));
    });

    test('uma dependência path: que falta deixa o projeto de fora', () {
      app('mobile');
      File(p.join(root.path, 'mobile', 'pubspec.yaml')).writeAsStringSync(
        'name: mobile\ndependencies:\n  openapi:\n    path: generated/openapi\n',
      );
      list.writeAsStringSync('${p.join(root.path, 'mobile')}\n');
      final unavailable = <String>[];
      expect(corporaProjects(root: root.path, list.path, const {}, unavailable), isEmpty);
      expect(unavailable.single, contains('mobile'));
      expect(unavailable.single, contains('openapi'));
    });

    test(
      'um nome já usado pelos projetos do repositório leva corpus_ à frente',
      () {
        app('tenda');
        list.writeAsStringSync('${p.join(root.path, 'tenda')}\n');
        final got = corporaProjects(root: root.path, list.path, const {'tenda'}, <String>[]);
        expect(got.single.slug, 'corpus_tenda');
      },
    );
  });

  test('as apps de fora correm no máximo 2 de cada vez (o ficheiro de paginação chegou aos 19 GB)', () {
    expect(corporaWorkers(4), 2);
    expect(corporaWorkers(2), 2);
    expect(corporaWorkers(1), 1, reason: 'com --paralelo 1 continua um de cada vez');
  });

  test('splitBases separa os números do repositório e os dos corpora', () {
    final current = <String, Map<String, Object?>>{
      'tenda': {'ecras': 1},
      'finamp_app_finamp': {'ecras': 2},
    };
    final (repo, corpora) = splitBases(current, {'finamp_app_finamp'});
    expect(repo.keys, ['tenda']);
    expect(corpora.keys, ['finamp_app_finamp']);
  });
}
