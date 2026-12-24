// m4-importador-1-3-34 (família 1b): no cupertino_ui (nav_bar/cupertino_navigation_bar.2, FormNavBarExample3 no projeto do portão, FormNavBarExample sozinho) o
// contador é `Text('$_count', style: CupertinoTheme.of(context).textTheme.navLargeTitleTextStyle)`: 34 px no
// original e 17 no convertido (o importador só conhecia os estilos do textTheme do Material, e o texto ficava com
// a letra da página do iOS). Os estilos do CupertinoTextThemeData (text_theme.dart do SDK) passam a ter as medidas
// deles: o navLargeTitleTextStyle 34, w700, espaçamento 0,38, CupertinoSystemDisplay; o navTitleTextStyle 17,
// w600, −0,41, CupertinoSystemText.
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

CompModel _rotulo(String estilo) {
  final ecra = importFlutterSource('''
import 'package:cupertino_ui/cupertino_ui.dart';
class Exemplo extends StatelessWidget {
  const Exemplo({super.key});
  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    child: Center(child: Text('Olá', style: CupertinoTheme.of(context).textTheme.$estilo)),
  );
}
''').screens.single;
  return _todos(ecra.form).firstWhere(
    (c) => c.type == 'TLabel' && c.prop('Caption') == 'Olá',
    orElse: () => fail(_todos(ecra.form).map((c) => '${c.type} ${c.name} ${c.props}').join('\n')),
  );
}

void main() {
  test('navLargeTitleTextStyle: 34, negrito, espaçamento 0,38, CupertinoSystemDisplay', () {
    final l = _rotulo('navLargeTitleTextStyle');
    expect(l.prop('Font.Size'), 34);
    expect(l.prop('Font.Bold'), true);
    expect(l.props.containsKey('Font.Weight'), isFalse, reason: '700 é o negrito, sem peso à parte');
    expect(l.prop('Font.LetterSpacing'), 0.38);
    expect(l.prop('Font.Name'), 'CupertinoSystemDisplay');
  });

  test('navTitleTextStyle: 17, peso 600, espaçamento −0,41, CupertinoSystemText', () {
    final l = _rotulo('navTitleTextStyle');
    expect(l.prop('Font.Size'), 17);
    expect(l.prop('Font.Bold'), true);
    expect(l.prop('Font.Weight'), 600);
    expect(l.prop('Font.LetterSpacing'), -0.41);
    expect(l.prop('Font.Name'), 'CupertinoSystemText');
  });

  test('cupertino_navigation_bar.2: o contador tem a letra do título grande (34)', () {
    final fonte = File('test/fixtures/cupertino_ui/cupertino_navigation_bar.2.dart.txt')
        .readAsStringSync()
        .replaceAll('\r\n', '\n');
    final ecra = importFlutterSource(fonte).screens.firstWhere((s) => s.form.name == 'FormNavBarExample');
    final contador = _todos(ecra.form).firstWhere((c) => c.name == 'LabelCount');
    expect(contador.prop('Font.Size'), 34, reason: '${contador.props}');
    expect(contador.prop('Font.Bold'), true);
    expect(contador.prop('Font.Name'), 'CupertinoSystemDisplay');
    // O texto de cima, sem estilo, continua com a letra da página do iOS.
    final cima = _todos(ecra.form).firstWhere((c) => c.prop('Caption') == 'You have pushed the button this many times:');
    expect(cima.prop('Font.Size'), 17);
  });
}
