import 'dart:io';

import 'package:dartrad_studio/assistant/jarvis.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('python corre isolado (-I) e com stdio em UTF-8 sem depender do ambiente', () {
    final a = JarvisLibrary.pythonArgs('s.py', ['gui']);
    expect(a.take(3), ['-I', '-X', 'utf8']);
    expect(a.skip(3), ['s.py', 'gui']);
  });

  test('o script vai para uma pasta própria e nova, apagada no fim', () async {
    String? visto;
    final r = await JarvisLibrary.withScript('print(1)', 'biblioteca', (path) async {
      visto = path;
      expect(File(path).readAsStringSync(), 'print(1)');
      expect(p.dirname(path), isNot(p.canonicalize(Directory.systemTemp.path)));
      expect(p.isWithin(Directory.systemTemp.path, path), isTrue);
      return 7;
    });
    expect(r, 7);
    expect(Directory(p.dirname(visto!)).existsSync(), isFalse);
  });

  test('a pasta também é apagada quando o processo falha', () async {
    String? visto;
    await expectLater(
        JarvisLibrary.withScript('x', 'indexar', (path) async {
          visto = path;
          throw StateError('falhou');
        }),
        throwsStateError);
    expect(Directory(p.dirname(visto!)).existsSync(), isFalse);
  });

  test('cada chamada tem a sua pasta', () async {
    final dirs = <String>[];
    await JarvisLibrary.withScript('x', 'b', (path) async => dirs.add(p.dirname(path)));
    await JarvisLibrary.withScript('x', 'b', (path) async => dirs.add(p.dirname(path)));
    expect(dirs[0], isNot(dirs[1]));
  });
}
