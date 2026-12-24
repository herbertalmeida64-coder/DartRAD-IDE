// m4-importador-1-2-20: a leitura das gavetas dadas noutros ficheiros da lib (_externalDrawers em
// flutter_types.dart) não segue ligações nem junções para fora da lib: um .dart de fora não dá código à gaveta do
// formulário. Achado da Segurança na revisão do 4117ecf7 (m4-importador-1-2-17).
@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uma gaveta dada num ficheiro de fora, por uma junção dentro da lib, não conta', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_gaveta_ligacao');
    addTearDown(() => tmp.delete(recursive: true));
    final root = '${tmp.path}/app';
    File('$root/pubspec.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync('name: res_app\nenvironment:\n  sdk: ^3.7.0\n');
    File('$root/.dart_tool/package_config.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '{"configVersion":2,"packages":[{"name":"res_app","rootUri":"../","packageUri":"lib/","languageVersion":"3.7"}]}',
      );
    // (o Drawer e o NavigationDrawer do próprio pacote: sem o Flutter, chegam para o _drawerCode)
    final home = File('$root/lib/home.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('''
class Drawer { const Drawer(); }
class NavigationDrawer { const NavigationDrawer(); }
class Home {
  const Home({this.drawer});
  final Object? drawer;
}
''');
    File('$root/lib/dentro.dart').writeAsStringSync(
      "import 'package:res_app/home.dart';\nfinal dentro = Home(drawer: Drawer());\n",
    );
    final fora = Directory('${tmp.path}/fora')..createSync();
    File('${fora.path}/fora.dart').writeAsStringSync(
      "import 'package:res_app/home.dart';\nfinal fora = Home(drawer: NavigationDrawer());\n",
    );
    // (no Windows, uma ligação a uma pasta é uma junção, que não pede administrador)
    Link('$root/lib/ligacao').createSync(fora.path);

    final r = await resolveTypes(home.path);

    // Seguindo a junção, havia duas gavetas diferentes para o mesmo campo e o campo ficava por saber; sem a
    // seguir, só conta a de dentro.
    expect(r.externalDrawers.keys, ['drawer']);
    expect(r.externalDrawers['drawer']!.$1, 'Drawer()');
  });
}
