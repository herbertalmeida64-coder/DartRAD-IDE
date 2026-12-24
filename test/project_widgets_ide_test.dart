// Os widgets do projeto no IDE (m7-importador-100-11, fatias 1 e 2): um widget da app posto num
// formulário é um TWidgetHost (WidgetCode = a classe e os argumentos, Imports = o import) com a prop
// ProjectClass (fora do meta: nunca vai para o código gerado). Ao abrir, confere-se contra o catálogo e
// o formulário abre na mesma, com aviso, se a classe sumiu, se um argumento mudou de nome ou se falta
// um obrigatório. Conta à parte, como "componente do projeto" (HostLevel.project). O inspetor acrescenta
// só os parâmetros da assinatura lida, recusa o que não passa no parse, num passo do mesmo desfazer.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/host_args.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/project_widgets.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

final _catalogo = projectWidgetsIn('''
class ChartCard extends StatelessWidget {
  const ChartCard({super.key, required this.title, this.value = 0, this.visible = true, this.items});
  final String title;
  final double value;
  final bool visible;
  final List<int>? items;
}
''', importUri: 'package:loja/widgets/chart_card.dart');

CompModel _form(String code, {String cls = 'ChartCard'}) {
  final root = newFormModel('Form1');
  final h = CompModel(type: 'TWidgetHost', name: 'Card1', props: {
    'WidgetCode': code,
    'Imports': ['package:loja/widgets/chart_card.dart'],
    projectClassKey: cls,
    'Width': 300,
    'Height': 120,
  });
  root.children.add(h);
  h.parent = root;
  return root;
}

StudioController _ctl(CompModel root) {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
    (root: root, code: initialUserUnit('Form1')),
  ]);
  ctl.setProjectWidgets(_catalogo);
  return ctl;
}

CompModel _host(StudioController ctl) => ctl.active!.root.find('Card1')!;
String _code(StudioController ctl) => _host(ctl).prop('WidgetCode') as String;

void main() {
  group('o .rform e o nível', () {
    test('conta à parte, como componente do projeto (não é nativo nem host opaco)', () {
      final f = _form("ChartCard(title: 'Vendas')");
      expect(hostLevel(f.find('Card1')!), HostLevel.project);
      final n = hostLevels(f);
      expect((n.project, n.opaque, n.native), (1, 0, 0));
    });

    test('a classe, o import e os argumentos voltam do .rform byte a byte; a ProjectClass não vai para o código', () {
      final f = _form("ChartCard(title: 'Vendas', value: 3)");
      final text = encodeForm(f);
      final back = decodeForm(text);
      expect(encodeForm(back), text);
      expect(back.find('Card1')!.prop(projectClassKey), 'ChartCard');
      final code = generateFormBase(back);
      expect(code, contains("ChartCard(title: 'Vendas', value: 3)"));
      expect(code, isNot(contains(projectClassKey)));
    });
  });

  group('conferido contra o catálogo ao abrir', () {
    test('tudo certo: sem avisos', () {
      expect(projectWidgetProblems(_form("ChartCard(title: 'Vendas')").find('Card1')!, _catalogo), isEmpty);
    });

    test('a classe sumiu, um argumento mudou de nome, falta um obrigatório: avisa', () {
      expect(projectWidgetProblems(_form("Sumido(title: 'x')", cls: 'Sumido').find('Card1')!, _catalogo).join(),
          contains('Sumido'));
      expect(projectWidgetProblems(_form("ChartCard(title: 'x', valor: 3)").find('Card1')!, _catalogo).join(),
          contains('valor'));
      expect(projectWidgetProblems(_form('ChartCard(value: 3)').find('Card1')!, _catalogo).join(), contains('title'));
    });

    test('o formulário abre na mesma, e o registo avisa', () {
      final ctl = _ctl(_form("Sumido(title: 'x')", cls: 'Sumido'));
      expect(ctl.active!.root.find('Card1'), isNotNull);
      expect(ctl.messages.map((m) => m.text).join('\n'), contains('Sumido'));
      expect(ctl.projectProblems(_host(ctl)), isNotEmpty);
    });
  });

  group('casos da revisão', () {
    final outros = projectWidgetsIn('''
class Filho extends StatelessWidget {
  const Filho({super.key, required this.child, this.color});
  final Widget child;
  final Color? color;
}
class Base extends StatelessWidget {
  const Base(this.titulo);
  final String titulo;
}
class P extends StatelessWidget {
  const P(super.titulo, this.b);
  final int b;
}
''', importUri: 'package:loja/w.dart');
    CompModel host(String cls, String code) {
      final f = _form(code, cls: cls);
      return f.find('Card1')!;
    }

    test('um argumento escrito com um valor que não é literal conta como escrito (sem avisos, sem oferta)', () {
      const code = 'Filho(child: Padding(padding: EdgeInsets.all(2)), color: Color.fromARGB(255, 1, 2, 3))';
      final h = host('Filho', code);
      expect(projectWidgetProblems(h, outros), isEmpty);
      final w = outros.firstWhere((x) => x.className == 'Filho');
      expect(addableProjectArgs(w, hostArgs(code)), isEmpty);
      expect(editHostAddArg(hostArgs(code), code, 'color', 'Colors.red').code, isNull, reason: 'seria um duplicado');
    });

    test('um prefixo de import conta como a mesma classe', () {
      expect(projectWidgetProblems(host('ChartCard', "w.ChartCard(title: 'x')"), _catalogo), isEmpty);
    });

    test('os posicionais contam também o super.x: nada de avisos falsos, e o que falta diz-se', () {
      expect(projectWidgetProblems(host('P', "P('x', 2)"), outros), isEmpty);
      expect(projectWidgetProblems(host('P', "P('x')"), outros).join(), contains('b'));
    });

    test('uma omissão com um nome privado não chega ao formulário: vai a amostra neutra', () {
      const p = ProjectWidgetParam(
          name: 'gap', type: 'double', kind: ProjectParamKind.number, named: true, required: false, defaultSource: '_kGap');
      expect(projectArgValue(p), '0');
    });

    test('duas classes com o mesmo nome na app: o registo avisa', () {
      final ctl = _ctl(_form("ChartCard(title: 'x')"));
      ctl.setProjectWidgets([..._catalogo, ...projectWidgetsIn('''
class ChartCard extends StatelessWidget { const ChartCard({super.key}); }
''', importUri: 'package:loja/outro.dart')]);
      expect(ctl.messages.map((m) => m.text).join('\n'), contains('duas classes ChartCard'));
    });
  });

  group('acrescentar argumento', () {
    test('só oferece os parâmetros nomeados da assinatura que ainda não estão escritos (e literais)', () {
      final ctl = _ctl(_form("ChartCard(title: 'Vendas')"));
      expect(ctl.projectArgsToAdd(_host(ctl)).map((p) => p.name), ['value', 'visible']);
    });

    test('acrescenta com a omissão da assinatura, só esse pedaço muda, e o desfazer volta byte a byte', () {
      const code = "ChartCard(title: 'Vendas', )";
      final ctl = _ctl(_form(code));
      final value = ctl.projectArgsToAdd(_host(ctl)).firstWhere((p) => p.name == 'value');
      expect(ctl.addProjectArg(_host(ctl), value), isNull);
      expect(_code(ctl), "ChartCard(title: 'Vendas', value: 0, )");
      ctl.undo();
      expect(_code(ctl), code);
    });

    test('recusa um parâmetro que não é da assinatura lida, e o que não passa no parse', () {
      final ctl = _ctl(_form("ChartCard(title: 'Vendas')"));
      const fora = ProjectWidgetParam(
          name: 'inventado', type: 'int', kind: ProjectParamKind.integer, named: true, required: false);
      final antes = _code(ctl);
      expect(ctl.addProjectArg(_host(ctl), fora), isNotNull);
      expect(_code(ctl), antes);
      final a = hostArgs("ChartCard(title: 'Vendas')");
      expect(editHostAddArg(a, "ChartCard(title: 'Vendas')", 'value', '1 +').code, isNull);
      expect(editHostAddArg(a, "ChartCard(title: 'Vendas')", 'title', "'x'").code, isNull, reason: 'já está escrito');
    });
  });
}
