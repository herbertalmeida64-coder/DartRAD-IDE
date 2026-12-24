// m4-importador-1-3-39 (achado do Produto na m5-ide-1-3-78): com `value: _ligado` e `bool _ligado = true`, o Switch, o
// Checkbox e o CupertinoSwitch importados ficavam sem Checked nas props. O código do formulário leva
// `switch1.checked = _ligado;`, por isso a app arranca ligada em execução, mas o DESIGNER mostrava-os desligados. Com
// um valor inicial literal no campo, o Checked passa a ter esse valor; a ligação ao campo, no código, fica.
@Timeout(Duration(minutes: 2))
library;

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

Iterable<CompModel> _todos(CompModel c) sync* {
  yield c;
  for (final k in c.children) {
    yield* _todos(k);
  }
}

ImportedScreen _ecra(String campo, String widget, {String imp = 'package:flutter/material.dart'}) =>
    importFlutterSource('''
import '$imp';

class Exemplo extends StatefulWidget {
  const Exemplo({super.key});
  @override
  State<Exemplo> createState() => _ExemploState();
}

class _ExemploState extends State<Exemplo> {
  $campo
  @override
  Widget build(BuildContext context) => Center(child: $widget);
}
''').screens.single;

CompModel _caixa(ImportedScreen ecra, String tipo) {
  final cs = _todos(ecra.form).where((c) => c.type == tipo).toList();
  expect(cs, hasLength(1), reason: _todos(ecra.form).map((c) => '${c.type} ${c.name} ${c.props}').join('\n'));
  return cs.single;
}

String _ref(CompModel c) => '${c.name[0].toLowerCase()}${c.name.substring(1)}';

void main() {
  for (final (nome, widget, tipo, imp) in [
    ('Switch', 'Switch(value: _ligado, onChanged: (v) => setState(() => _ligado = v))', 'TSwitch', 'package:flutter/material.dart'),
    ('Checkbox', 'Checkbox(value: _ligado, onChanged: (v) => setState(() => _ligado = v!))', 'TCheckBox', 'package:flutter/material.dart'),
    ('CupertinoSwitch', 'CupertinoSwitch(value: _ligado, onChanged: (v) => setState(() => _ligado = v))', 'TSwitch', 'package:cupertino_ui/cupertino_ui.dart'),
  ]) {
    test('$nome com `bool _ligado = true`: Checked true no designer e a ligação ao campo no código', () {
      final ecra = _ecra('bool _ligado = true;', widget, imp: imp);
      final c = _caixa(ecra, tipo);
      expect(c.props['Checked'], isTrue);
      expect(ecra.code, contains('${_ref(c)}.checked = _ligado;'));
    });

    test('$nome com `bool _ligado = false`: fica desmarcado, com a ligação no código', () {
      final ecra = _ecra('bool _ligado = false;', widget, imp: imp);
      final c = _caixa(ecra, tipo);
      expect(c.props['Checked'] ?? false, isFalse);
      expect(ecra.code, contains('${_ref(c)}.checked = _ligado;'));
    });
  }

  test('um campo sem valor inicial literal (late, ou vindo do widget) não dá Checked', () {
    final ecra = _ecra('late bool _ligado = widget.hashCode.isEven;', 'Switch(value: _ligado, onChanged: (v) {})');
    final c = _caixa(ecra, 'TSwitch');
    expect(c.props.containsKey('Checked'), isFalse);
    expect(ecra.code, contains('${_ref(c)}.checked = _ligado;'));
  });
}
