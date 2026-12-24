// m4-importador-1-3-17 (resto): numa página do iOS um Text herda a família do CupertinoTheme
// ('CupertinoSystemText', a do _kDefaultTextStyle do Flutter e do pacote cupertino_ui). O TLabel
// convertido levava o 17 e o −0,41, mas não a família: o runtime dava-lhe a do tema Material (a do
// bodyMedium), com outra altura de linha. Na fidelidade do cupertino_ui (f83205e6) era a causa n.º 1
// da fasquia: «Text → TLabel, altura de linha» em 20 ecrãs, as letras com 20,4 px em vez de 17
// (FormCupertinoIndicatorExample: «Default», 17 → 20,4; as duas linhas de «radius: 20.0…», 34 → 44,4).
@Timeout(Duration(minutes: 2))
library;

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

const _familia = 'CupertinoSystemText';

/// O caso real reduzido (o cupertino_activity_indicator.0.dart do cupertino_ui): textos soltos numa
/// página do iOS, um com tamanho escrito, um com família escrita.
ImportedScreen _ios() => importFlutterSource('''
import 'package:flutter/cupertino.dart';

class IndicadorPage extends StatelessWidget {
  const IndicadorPage({super.key});

  @override
  Widget build(BuildContext context) => const CupertinoPageScaffold(
    navigationBar: CupertinoNavigationBar(middle: Text('Indicador')),
    child: Center(
      child: Column(children: [
        CupertinoActivityIndicator(),
        SizedBox(height: 10),
        Text('Default'),
        Text('radius: 20.0\\nanimating: false', textAlign: TextAlign.center),
        Text('Maior', style: TextStyle(fontSize: 20)),
        Text('Outra', style: TextStyle(fontFamily: 'Courier')),
      ]),
    ),
  );
}
''').screens.single;

CompModel _label(ImportedScreen s, String caption) =>
    s.form.descendants.firstWhere((c) => c.type == 'TLabel' && c.props['Caption'] == caption);

void main() {
  test('na página do iOS, um Text sem estilo fica com a família do CupertinoTheme', () {
    final s = _ios();
    for (final c in ['Default', 'radius: 20.0\nanimating: false']) {
      final p = _label(s, c).props;
      expect(p['Font.Name'], _familia, reason: c);
      expect(p['Font.Size'], 17, reason: c);
      expect(p['Font.LetterSpacing'], -0.41, reason: c);
    }
    expect(generateFormBase(s.form), contains("..fontName = '$_familia'"));
  });

  test('um Text com tamanho escrito também herda a família (o Text junta o estilo ao de fora)', () {
    final p = _label(_ios(), 'Maior').props;
    expect(p['Font.Size'], 20);
    expect(p['Font.Name'], _familia);
  });

  test('uma família escrita no original fica a dele', () {
    expect(_label(_ios(), 'Outra').props['Font.Name'], 'Courier');
  });

  test('numa página Material não se escreve família (fica a do tema)', () {
    final s = importFlutterSource('''
import 'package:flutter/material.dart';

class MaterialPage2 extends StatelessWidget {
  const MaterialPage2({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('Default'));
}
''').screens.single;
    expect(_label(s, 'Default').props.containsKey('Font.Name'), isFalse);
  });

  // (o texto com ParentFont, sem a família, está no flutter_import_test: «os ramos dos widgets que
  // passam o estilo levam ParentFont», que precisa dos tipos resolvidos)
}
