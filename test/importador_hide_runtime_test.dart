// Um nome de topo que o projeto importado define e que o runtime também exporta (o formatDate do
// app real e o que o runtime do Produto passou a exportar) deixava o formulário gerado com um
// "ambiguous import". Os formulários importam o dartrad.dart com hide desses nomes: nenhum nome
// novo do runtime volta a partir uma app.
import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/runtime_hide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _runtime = '''
import 'package:flutter/material.dart';
String formatDate(DateTime d) => '\${d.day}/\${d.month}';
class TForm {}
enum TAlign { alNone }
typedef TNotifyEvent = void Function(Object sender);
final radNavigatorKey = GlobalKey<NavigatorState>();
extension RadText on String { String get rad => this; }
void _interna() {}
''';

Directory _tmp() {
  final d = Directory.systemTemp.createTempSync('dartrad_hide');
  addTearDown(() => d.deleteSync(recursive: true));
  return d;
}

void main() {
  test('os nomes públicos de topo de um ficheiro (sem os privados)', () {
    expect(topLevelNames(_runtime), {'formatDate', 'TForm', 'TAlign', 'TNotifyEvent', 'radNavigatorKey', 'RadText'});
  });

  test('só os nomes que a unidade vê: os ficheiros do projeto que importa e o que eles exportam', () {
    final dir = _tmp().path;
    File(p.join(dir, 'pubspec.yaml')).writeAsStringSync('name: app\n');
    File(p.join(dir, 'lib', 'util.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync("export 'datas.dart';\nclass Agenda {}\n");
    File(p.join(dir, 'lib', 'datas.dart')).writeAsStringSync('String formatDate(DateTime d) => "x";\n');
    // (um TForm noutro ficheiro que a unidade não importa não conta: escondê-lo partia a unidade)
    File(p.join(dir, 'lib', 'solto.dart')).writeAsStringSync('class TForm {}\n');
    File(p.join(dir, 'lib', 'modelo.dart')).writeAsStringSync('enum TAlign { a }\n');
    const unit = "import 'package:flutter/material.dart';\n"
        "import '../util.dart';\n"
        "import 'package:app/modelo.dart' show Outro;\n"
        "import '../rad/dartrad.dart';\n";
    expect(unitClashes(unit, dir, topLevelNames(_runtime)), {'formatDate'});
  });

  test('um import com prefixo não conta; num diamante de exports o nome chega pelos dois lados', () {
    final dir = _tmp().path;
    File(p.join(dir, 'pubspec.yaml')).writeAsStringSync('name: app\n');
    File(p.join(dir, 'lib', 'a.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync("export 'b.dart';\nexport 'c.dart';\n");
    // (b esconde o formatDate de d; c dá-o: pelo caminho de c tem de chegar)
    File(p.join(dir, 'lib', 'b.dart')).writeAsStringSync("export 'd.dart' hide formatDate;\n");
    File(p.join(dir, 'lib', 'c.dart')).writeAsStringSync("export 'd.dart';\n");
    File(p.join(dir, 'lib', 'd.dart')).writeAsStringSync('String formatDate(DateTime d) => "x";\nclass TForm {}\n');
    final runtime = topLevelNames(_runtime);
    expect(unitClashes("import '../a.dart';\n", dir, runtime), {'formatDate', 'TForm'});
    expect(unitClashes("import '../a.dart' as a;\n", dir, runtime), isEmpty, reason: 'com prefixo não entra no âmbito');
  });

  test('o import do runtime ganha o hide; sem nomes fica igual', () {
    const unit = "import 'package:flutter/material.dart';\nimport '../rad/dartrad.dart';\nimport 'form_x.g.dart';\n";
    expect(hideRuntimeNames(unit, {'formatDate', 'Agenda'}), contains("import '../rad/dartrad.dart' hide Agenda, formatDate;"));
    expect(hideRuntimeNames(unit, {}), unit);
  });

  test('integração: um ecrã de um projeto com formatDate importa o runtime com hide formatDate', () async {
    final root = _tmp();
    final dir = (Directory(p.join(root.path, 'projeto'))..createSync()).path;
    File(p.join(dir, 'pubspec.yaml')).writeAsStringSync(
      'name: projeto\nenvironment:\n  sdk: ">=3.6.0 <4.0.0"\ndependencies:\n  flutter:\n    sdk: flutter\n',
    );
    final io = ProjectIO(FlutterTool('flutter'), _runtime);
    final (proj, forms) = await io.adoptProject(dir);
    File(p.join(dir, 'lib', 'util.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('String formatDate(DateTime d) => "x";\n');
    final ecra = File(p.join(dir, 'lib', 'agenda.dart'))
      ..writeAsStringSync('import \'package:flutter/material.dart\';\n'
          'import \'util.dart\';\n'
          'class Agenda extends StatelessWidget {\n'
          '  const Agenda({super.key});\n'
          '  @override\n'
          '  Widget build(BuildContext context) => Text(formatDate(DateTime.now()));\n'
          '}\n');
    await importScreensIntoProject(io, proj, forms, [ecra.path]);
    final code = forms.last.code;
    expect(code, contains("import '../rad/dartrad.dart' hide formatDate;"));
  });

  test('o banco aplica o mesmo às unidades que grava', () {
    final banco = File('tool/banco_importacao.dart').readAsStringSync();
    expect(banco, contains('unitClashes('));
    expect(banco, contains('hideRuntimeNames('));
  });
}
