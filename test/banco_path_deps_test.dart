// A cópia de medição do banco reescreve as dependências `path:` do pubspec para caminhos absolutos
// (a cópia fica noutra pasta). O `path` de dentro de uma dependência `git:` é o subdiretório no
// repositório, e o pub exige-o relativo: reescrito, o pub get falhava ("The 'path' field of the
// description must be a relative path URL": finamp/isar, io_flip/flame, pilipala/media_kit_libs_video).
import 'package:flutter_test/flutter_test.dart';

import '../tool/banco_importacao.dart';

void main() {
  const orig = 'C:/origem/app';

  test('uma dependência path passa a absoluta; o path de dentro de uma git fica como está', () {
    const pubspec = '''
name: app
dependencies:
  local:
    path: ../local
  isar:
    git:
      url: https://github.com/isar/isar
      ref: v3
      path: packages/isar
  flame:
    git:
      url: https://github.com/flame-engine/flame
      # o subdiretório do pacote
      path: "packages/flame"
dependency_overrides:
  outro:
    path: ./outro
''';
    final (text, changed) = absolutePathDeps(pubspec, orig);
    expect(changed, 2);
    expect(text, contains("path: 'C:/origem/local'"));
    expect(text, contains("path: 'C:/origem/app/outro'"));
    expect(text, contains('      path: packages/isar\n'));
    expect(text, contains('      path: "packages/flame"\n'));
  });

  test('um pacote chamado git com path: é uma dependência path (a revisão); uma plica no caminho fica escapada', () {
    const pubspec = 'dependencies:\n  git:\n    path: ../git\n  b:\n    path: ../b\n';
    final (text, changed) = absolutePathDeps(pubspec, "C:/O'Brien/app");
    expect(changed, 2);
    expect(text, contains("    path: 'C:/O''Brien/git'\n"));
    expect(text, contains("    path: 'C:/O''Brien/b'\n"));
  });

  test('um path sem barra debaixo de um pacote também é um caminho (o flutter_news_example: path: api)', () {
    const pubspec = 'dependencies:\n  path: ^1.9.0\n  api:\n    path: api\n  outro:\n    path: outro # irmão\n';
    final (text, changed) = absolutePathDeps(pubspec, orig);
    expect(changed, 2);
    expect(text, contains("  api:\n    path: 'C:/origem/app/api'\n"));
    expect(text, contains("    path: 'C:/origem/app/outro' # irmão\n"));
    expect(text, contains('  path: ^1.9.0\n'), reason: 'o pacote path, com a versão');
  });

  test('só nas secções de dependências: um path de um asset ou de uma ferramenta fica (a revisão)', () {
    const pubspec = '''
dependencies:
  a:
    path: a
flutter:
  assets:
    - flavors: [free]
      path: assets/a.png
sentry:
  upload:
    path: build/x
''';
    final (text, changed) = absolutePathDeps(pubspec, orig);
    expect(changed, 1);
    expect(text, contains('      path: assets/a.png\n'));
    expect(text, contains('    path: build/x\n'));
  });

  test('com fins de linha do Windows também', () {
    const pubspec = 'dependencies:\r\n  a:\r\n    git:\r\n      url: x\r\n      path: pkgs/a\r\n  b:\r\n    path: ../b\r\n';
    final (text, changed) = absolutePathDeps(pubspec, orig);
    expect(changed, 1);
    expect(text, contains('      path: pkgs/a\r\n'));
    expect(text, contains("    path: 'C:/origem/b'\r\n"));
  });
}
