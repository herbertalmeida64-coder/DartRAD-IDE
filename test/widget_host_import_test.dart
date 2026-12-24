// As linhas «Imports» de um TWidgetHost entram no ficheiro gerado: só se aceita o que é um import de uma
// linha (`import '…';`, com as, show, hide ou deferred) ou um caminho simples; o resto, que podia levar
// código Dart atrás, deixa-se de fora (decisão do Líder, 10/12/2026, depois da revisão de segurança).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('widgetHostImport', () {
    test('aceita um caminho simples, com ou sem aspas e ponto e vírgula', () {
      expect(widgetHostImport('package:x/y.dart'), "import 'package:x/y.dart';");
      expect(widgetHostImport("'package:a/b.dart';"), "import 'package:a/b.dart';");
      expect(widgetHostImport('"../screens/home.dart"'), "import '../screens/home.dart';");
      expect(widgetHostImport('  ../a_b-c.dart  '), "import '../a_b-c.dart';");
    });

    test('aceita um import de uma linha, com as, show, hide e deferred', () {
      expect(widgetHostImport("import 'package:x/y.dart';"), "import 'package:x/y.dart';");
      expect(widgetHostImport("import 'package:x/y.dart'"), "import 'package:x/y.dart';");
      expect(widgetHostImport('import "package:x/y.dart" as y;'), "import 'package:x/y.dart' as y;");
      expect(widgetHostImport("import 'a.dart' show A, B;"), "import 'a.dart' show A, B;");
      expect(widgetHostImport("import 'a.dart' hide C;"), "import 'a.dart' hide C;");
      expect(widgetHostImport("import 'a.dart' deferred as lazy;"), "import 'a.dart' deferred as lazy;");
      expect(widgetHostImport("import  'a.dart'   as   z ;"), "import 'a.dart' as z;");
    });

    test('aceita um export de uma linha, só com show ou hide', () {
      expect(widgetHostImport("export 'package:x/y.dart';"), "export 'package:x/y.dart';");
      expect(widgetHostImport('export "a.dart" show A, B'), "export 'a.dart' show A, B;");
      expect(widgetHostImport("export 'a.dart' hide C;"), "export 'a.dart' hide C;");
    });

    test('recusa um export com as/deferred, ou com código atrás', () {
      for (final mau in [
        "export 'a.dart' as y;",
        "export 'a.dart' deferred as y;",
        "export 'a.dart'; void evil() {}",
        "export 'a.dart';\nvoid evil() {}",
        "export 'a'; void evil() {} '",
        "exportar 'a.dart';",
      ]) {
        expect(widgetHostImport(mau), isNull, reason: mau);
      }
    });

    test('recusa o que leva código atrás ou parte a linha', () {
      for (final mau in [
        "import 'a'; void evil() {} '",
        "import 'a.dart';\nvoid evil() {}",
        "import 'a.dart'; void evil() {}",
        "x'; evil(); '",
        "a.dart\nimport 'b.dart';",
        "import 'a.dart' as;",
        "import 'a.dart' show A B;",
        "import 'a.dart'; // comentário",
        "import 'a\$b.dart';",
        "import 'a.dart' as y; import 'b.dart';",
        'package:x/y.dart; evil()',
        "import 'a.dart' show A\r\nvoid x(){}",
        '',
        '   ',
      ]) {
        expect(widgetHostImport(mau), isNull, reason: mau);
      }
    });
  });

  group('no ficheiro gerado', () {
    CompModel form(List<String> imports) {
      final f = newFormModel('Form1');
      f.children.add(CompModel(type: 'TWidgetHost', name: 'Host1', props: {'Imports': imports}));
      f.children.first.parent = f;
      return f;
    }

    test('os imports válidos entram', () {
      final g = generateFormBase(form(['package:x/y.dart', "import 'a.dart' as a;"]));
      expect(g, contains("import 'package:x/y.dart';"));
      expect(g, contains("import 'a.dart' as a;"));
    });

    test('o que não é um import de uma linha não entra, e fica um comentário a dizê-lo', () {
      final g = generateFormBase(form(["import 'a'; void evil() {} '", "x'; evil(); '", 'package:ok/ok.dart']));
      expect(g, isNot(contains('evil')));
      expect(g, contains("import 'package:ok/ok.dart';"));
      expect(g, contains('// Imports ignorado'));
    });

    test('um formulário sem TWidgetHost gera o que gerava', () {
      final g = generateFormBase(newFormModel('Form1'));
      expect(g, isNot(contains('// Imports ignorado')));
    });
  });
}
