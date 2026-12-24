// Portão 6b33da4d (material_ui_example, FormTextFieldExampleApp2): a App à raiz passou a abrir o
// FormTextFieldExample, que nunca compilou. O TextField tinha um `late TextEditingController
// _controller;` atribuído no initState; o controller passou ao TEdit, mas a declaração ficava
// `late TextEditingController editController.controller;`, a atribuição `_controller = …` ficava a
// apontar para um campo que já não existe, e o `'$value'` do onSubmitted virava
// `'$editController.text'` (a interpolação sem chavetas lia só o editController).
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

const _src = r'''
import 'package:flutter/material.dart';

class Campo extends StatefulWidget {
  const Campo({super.key});
  @override
  State<Campo> createState() => _CampoState();
}

class _CampoState extends State<Campo> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: 'olá');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextField(
          controller: _controller,
          onSubmitted: (String value) {
            debugPrint('Escreveu "$value", com ${value.length} letras.');
          },
        ),
      ),
    );
  }
}
''';

String _campos(String state, String field) => '''
import 'package:flutter/material.dart';

class Campos extends StatefulWidget {
  const Campos({super.key});
  @override
  State<Campos> createState() => _CamposState();
}

class _CamposState extends State<Campos> {
$state

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [$field]));
  }
}
''';

void main() {
  test('as declarações com valor (`final _a = TextEditingController();`, públicas tipadas) ficam inteiras', () {
    // (HIGH 1 da Segurança: a troca da atribuição cortava a declaração e ficava `final ` solto)
    final s = importFlutterSource(
      _campos(
        '  final _a = TextEditingController();\n  final _b = TextEditingController();\n'
            '  TextEditingController nome = TextEditingController();',
        'TextField(controller: _a), TextField(controller: _b), TextField(controller: nome)',
      ),
    ).screens.single;
    expect(s.code, isNot(matches(RegExp(r'^\s*final\s*$', multiLine: true))), reason: s.code);
    expect(s.code, isNot(matches(RegExp(r'TextEditingController\s*$', multiLine: true))), reason: s.code);
  });

  test("o `'\$text'` de um onChanged com o parâmetro `text` passa a `\${edit.text}` uma vez só", () {
    // (HIGH 2 da Segurança: a segunda troca lia o `text` de `edit1.text` e dava `edit1.edit1.text`)
    final s = importFlutterSource(
      _campos('', r"TextField(onChanged: (text) { debugPrint('vai em $text e ${text.length}'); })"),
    ).screens.single;
    final edit = s.form.descendants.where((c) => c.type == 'TEdit').single;
    final n = '${edit.name[0].toLowerCase()}${edit.name.substring(1)}';
    expect(s.code, contains("'vai em \${$n.text} e \${$n.text.length}'"), reason: s.code);
    expect(s.code, isNot(contains('$n.$n')));
  });

  test('um `TextEditingController(text: …)..addListener(…)` não fica com o parêntese partido', () {
    // (MEDIUM 4 da Segurança: a captura do text: passava o `)`)
    final s = importFlutterSource(
      _campos(
        "  late TextEditingController _c;\n  @override\n  void initState() {\n    super.initState();\n"
            "    _c = TextEditingController(text: 'x')..addListener(_mudou);\n  }\n  void _mudou() {}",
        'TextField(controller: _c)',
      ),
    ).screens.single;
    expect(s.code, isNot(contains("'x')..addListener(_mudou;")), reason: s.code);
    // (MEDIUM D da 2.ª revisão: a declaração saía e a atribuição ficava, com `_c` por declarar)
    expect(s.code, isNot(matches(RegExp(r'(?<![\w$])_c(?![\w$])'))), reason: s.code);
    expect(s.code, contains('.controller..addListener(_mudou);'), reason: s.code);
    expect(s.code, contains(".text = 'x';"), reason: s.code);
  });

  test('uma declaração múltipla partida em linhas fica inteira', () {
    // (MEDIUM A da 2.ª revisão: a 2.ª linha `_b = TextEditingController();` saía e ficava `final _a = …,`)
    final s = importFlutterSource(
      _campos(
        '  final _a = TextEditingController(),\n      _b = TextEditingController();',
        'TextField(controller: _a), TextField(controller: _b)',
      ),
    ).screens.single;
    expect(s.code, isNot(matches(RegExp(r',\s*$', multiLine: true))), reason: s.code);
  });

  test('uma atribuição que não dá para converter deixa a declaração (o código compila)', () {
    // (o resto do MEDIUM D: `_c = widget.c ?? TextEditingController();` não se converte; o _c fica declarado)
    final s = importFlutterSource(
      _campos(
        "  late TextEditingController _c;\n  @override\n  void initState() {\n    super.initState();\n"
            '    _c = TextEditingController.fromValue(TextEditingValue.empty);\n  }',
        'TextField(controller: _c)',
      ),
    ).screens.single;
    expect(s.code, contains('late TextEditingController _c;'), reason: s.code);
    expect(s.code, contains('_c = TextEditingController.fromValue'), reason: s.code);
  });

  test('um controller late atribuído no initState passa ao TEdit sem deixar código partido', () {
    final s = importFlutterSource(_src).screens.single;
    final edit = s.form.descendants.where((c) => c.type == 'TEdit').single;
    final n = '${edit.name[0].toLowerCase()}${edit.name.substring(1)}';
    expect(s.code, isNot(contains('_controller')), reason: s.code);
    expect(s.code, isNot(contains('TextEditingController $n')), reason: 'a declaração sai');
    expect(s.code, contains("$n.text = 'olá';"), reason: 'o texto inicial fica no campo');
    expect(s.code, contains('Escreveu "\${$n.text}", com \${$n.text.length} letras.'));
  });
}
