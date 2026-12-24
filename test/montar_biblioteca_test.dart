// O guião tool/montar_biblioteca.dart monta a biblioteca do LaLa com o manual em pt e em en.
// Chama a função do guião diretamente: não depende de haver `dart` no PATH.
import 'dart:io';

import 'package:dartrad_studio/core/help_reference.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/montar_biblioteca.dart';

List<String> _mds(String dir) => Directory(dir)
    .listSync()
    .whereType<File>()
    .where((f) => f.path.endsWith('.md'))
    .map((f) => p.basename(f.path))
    .toList()
  ..sort();

void main() {
  late Directory out;

  setUpAll(() {
    out = Directory.systemTemp.createTempSync('biblioteca_');
    expect(montarBiblioteca(Directory.current.path, out), greaterThan(0));
  });

  tearDownAll(() => out.deleteSync(recursive: true));

  test('o manual em pt fica igual a Docs/ajuda', () {
    final pt = _mds('Docs/ajuda');
    expect(_mds(p.join(out.path, 'ajuda')), pt);
    for (final n in pt) {
      expect(File(p.join(out.path, 'ajuda', n)).readAsBytesSync(), File('Docs/ajuda/$n').readAsBytesSync(),
          reason: n);
    }
  });

  test('a referência pt é a gerada', () {
    final ids = referencePages().keys.toList();
    expect(_mds(p.join(out.path, 'ajuda', 'referencia')).length, ids.length);
    for (final id in ids) {
      expect(File(p.join(out.path, 'ajuda', 'referencia', '$id.md')).readAsStringSync(), referenceMarkdown(id));
    }
  });

  test('o manual em inglês vai para ajuda/en (19 páginas)', () {
    final en = _mds('Docs/ajuda/en');
    expect(en.length, _mds('Docs/ajuda').length); // hoje 19: uma por página pt
    expect(_mds(p.join(out.path, 'ajuda', 'en')), en);
    for (final n in en) {
      expect(File(p.join(out.path, 'ajuda', 'en', n)).readAsBytesSync(), File('Docs/ajuda/en/$n').readAsBytesSync(),
          reason: n);
    }
  });

  test('a referência em inglês vai para ajuda/en/referencia', () {
    final ids = referencePages(lang: 'en').keys.toList();
    expect(ids, isNotEmpty);
    expect(_mds(p.join(out.path, 'ajuda', 'en', 'referencia')).length, ids.length);
    for (final id in ids) {
      expect(File(p.join(out.path, 'ajuda', 'en', 'referencia', '$id.md')).readAsStringSync(),
          referenceMarkdown(id, lang: 'en'));
    }
  });

  test('o LEIA-ME fala do manual em inglês', () {
    final leia = File(p.join(out.path, 'LEIA-ME.md')).readAsStringSync();
    expect(leia, contains('ajuda/en/'));
    expect(leia, contains('ajuda/en/referencia/'));
  });
}
