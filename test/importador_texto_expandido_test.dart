import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a descrição com reticências conserva a altura atribuída pelo Expanded', () {
    final pagina = importFlutterSource('''
import 'package:flutter/material.dart';
class Artigo extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(body: SizedBox(height: 100,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Título', maxLines: 2, overflow: TextOverflow.ellipsis),
      Expanded(flex: 2, child: Text('Descrição', maxLines: 2, overflow: TextOverflow.ellipsis)),
      Expanded(child: Text('Rodapé', maxLines: 1, overflow: TextOverflow.ellipsis)),
    ]),
  ));
}
''').screens.single;
    final rotulos = {
      for (final c in pagina.form.descendants.where((c) => c.type == 'TLabel')) c.props['Caption']: c,
    };
    expect(rotulos['Título']!.props['Align'], 'alTop');
    expect(rotulos['Descrição']!.props['Flex'], 2);
    expect(rotulos['Descrição']!.props['Align'], 'alClient');
    expect(rotulos['Rodapé']!.props['Align'], 'alClient');
    expect(pagina.hosted, 0);
  });
}
