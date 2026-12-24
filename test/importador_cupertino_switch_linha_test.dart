// m4-importador-1-3-34 → m5-ide-1-3-78: no cupertino_ui (dialog/cupertino_popup_surface.0, FormPopupSurfaceExample) a
// linha de cima é Row(mainAxisSize: min, [Text('Paint surface'), SizedBox(16), CupertinoSwitch(…)]). Na -34 o
// CupertinoSwitch ficava num host de 59 × 39 (o _kSwitchSize do SDK) sem ContentWidth, para o texto não partir. Na -78
// um CupertinoSwitch simples (só value e onChanged) passa a TSwitch com Style swCupertino, com os mesmos 59 × 39 e o
// mesmo valor e evento; com mais argumentos (cores, onChanged nulo…) continua no host, com os 59 × 39 da -34.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

Iterable<CompModel> _todos(CompModel c) sync* {
  yield c;
  for (final k in c.children) {
    yield* _todos(k);
  }
}

CompModel _switchDoIos(ImportedScreen ecra) {
  final todos = _todos(ecra.form).toList();
  final sw = todos.where((c) => c.type == 'TSwitch').toList();
  expect(sw, hasLength(1), reason: todos.map((c) => '${c.type} ${c.name} ${c.props}').join('\n'));
  expect(todos.where((c) => c.type == 'TWidgetHost' && c.name.contains('CupertinoSwitch')), isEmpty);
  return sw.single;
}

CompModel _hostDoSwitch(ImportedScreen ecra) {
  final hosts = _todos(ecra.form).where((c) => c.type == 'TWidgetHost' && c.name.contains('CupertinoSwitch')).toList();
  expect(hosts, hasLength(1), reason: _todos(ecra.form).map((c) => '${c.type} ${c.name} ${c.props}').join('\n'));
  return hosts.single;
}

void main() {
  test('um CupertinoSwitch simples numa linha é um TSwitch swCupertino de 59 × 39, com o evento', () {
    final ecra = importFlutterSource('''
import 'package:cupertino_ui/cupertino_ui.dart';
class Exemplo extends StatefulWidget {
  const Exemplo({super.key});
  @override
  State<Exemplo> createState() => _ExemploState();
}
class _ExemploState extends State<Exemplo> {
  bool _ligado = true;
  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    child: Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text('Paint surface'),
          const SizedBox(width: 16.0),
          CupertinoSwitch(value: _ligado, onChanged: (bool v) => setState(() => _ligado = v)),
        ],
      ),
    ),
  );
}
''').screens.single;
    final h = _switchDoIos(ecra);
    expect(h.prop('Style'), 'swCupertino');
    expect(h.prop('Width'), 59);
    expect(h.prop('Height'), 39);
    // O `value` é um campo da classe (`bool _ligado = true`), não um literal: como no Switch do Material, o estado
    // inicial chega pelo código do formulário (`switch1.checked = _ligado;`), não pela propriedade Checked.
    expect(ecra.code, contains('${h.name[0].toLowerCase()}${h.name.substring(1)}.checked = _ligado;'));
    expect(h.events['OnClick'], isNotEmpty);
  });

  test('com cor, ou sem onChanged, o CupertinoSwitch fica no host de 59 × 39 da -34', () {
    for (final args in ['value: true, onChanged: null', 'value: _ligado, onChanged: (v) {}, activeTrackColor: Colors.red']) {
      final ecra = importFlutterSource('''
import 'package:cupertino_ui/cupertino_ui.dart';
class Exemplo extends StatefulWidget {
  const Exemplo({super.key});
  @override
  State<Exemplo> createState() => _ExemploState();
}
class _ExemploState extends State<Exemplo> {
  bool _ligado = true;
  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[const Text('A'), CupertinoSwitch($args)])),
  );
}
''').screens.single;
      final h = _hostDoSwitch(ecra);
      expect(h.prop('Width'), 59, reason: args);
      expect(h.prop('Height'), 39, reason: args);
    }
  });

  test('cupertino_popup_surface.0: o TSwitch do iOS tem 59 de largura e o texto não fica espremido', () {
    final fonte = File('test/fixtures/cupertino_ui/cupertino_popup_surface.0.dart.txt')
        .readAsStringSync()
        .replaceAll('\r\n', '\n');
    final ecra = importFlutterSource(fonte).screens.firstWhere((s) => s.form.name == 'FormPopupSurfaceExample');
    final h = _switchDoIos(ecra);
    expect(h.prop('Style'), 'swCupertino');
    expect(h.prop('Width'), 59);
    expect(h.prop('Height'), 39);
    final texto = _todos(ecra.form).firstWhere((c) => c.type == 'TLabel' && c.prop('Caption') == 'Paint surface');
    expect(texto.prop('AutoSize'), isNot(false), reason: 'o texto continua com a largura do conteúdo');
  });

  test('o value vem de um RestorableBool: o handler escreve no campo (.value), não no componente (gallery)', () {
    final ecra = importFlutterSource('''
import 'package:cupertino_ui/cupertino_ui.dart';
class Exemplo extends StatefulWidget {
  const Exemplo({super.key});
  @override
  State<Exemplo> createState() => _ExemploState();
}
class _ExemploState extends State<Exemplo> with RestorationMixin {
  final RestorableBool _valorA = RestorableBool(false);
  @override
  String get restorationId => 'exemplo';
  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_valorA, 'valor_a');
  }
  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    child: Center(
      child: CupertinoSwitch(
        value: _valorA.value,
        onChanged: (bool value) {
          setState(() {
            _valorA.value = value;
          });
        },
      ),
    ),
  );
}
''').screens.single;
    final sw = _switchDoIos(ecra);
    final n = '${sw.name[0].toLowerCase()}${sw.name.substring(1)}';
    // O parâmetro `value` é o novo estado do componente; o `.value` do campo não é o parâmetro.
    expect(ecra.code, contains('_valorA.value = $n.checked;'));
    expect(ecra.code, isNot(contains('_valorA.$n')));
    expect(ecra.code, contains('$n.checked = _valorA.value;'));
  });

  test('o spread do parâmetro também se troca: {...newSelection} e [...newSelection] no SegmentedButton múltiplo', () {
    final ecra = importFlutterSource('''
import 'package:flutter/material.dart';
enum Dia { seg, ter }
class Exemplo extends StatefulWidget {
  const Exemplo({super.key});
  @override
  State<Exemplo> createState() => _ExemploState();
}
class _ExemploState extends State<Exemplo> {
  Set<Dia> escolhidos = <Dia>{Dia.seg};
  List<Dia> lista = <Dia>[];
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SegmentedButton<Dia>(
      multiSelectionEnabled: true,
      segments: const <ButtonSegment<Dia>>[
        ButtonSegment<Dia>(value: Dia.seg, label: Text('Seg')),
        ButtonSegment<Dia>(value: Dia.ter, label: Text('Ter')),
      ],
      selected: escolhidos,
      onSelectionChanged: (Set<Dia> newSelection) {
        setState(() {
          escolhidos = {...newSelection};
          lista = [...newSelection];
        });
      },
    ),
  );
}
''').screens.single;
    // Antes do `.` no lookbehind, o spread ficava com o parâmetro cru (código que não compila).
    expect(ecra.code, isNot(contains('newSelection')));
    expect(ecra.code, contains('escolhidos = {...{for (final i in'));
    expect(ecra.code, contains('lista = [...{for (final i in'));
  });
}
