// m4-importador-1-2-16: o Badge à volta de um Icon fora da barra de navegação passa ao TIcon com a propriedade
// Badge (do Produto 2, m4-importador-1-2-13); o runtime desenha-a com o mesmo Badge do Flutter.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _one(String fields, String body) => importFlutterSource("""
import 'package:flutter/material.dart';

class Avisos extends StatefulWidget {
  const Avisos({super.key});
  @override
  State<Avisos> createState() => _AvisosState();
}

class _AvisosState extends State<Avisos> {
  $fields

  @override
  Widget build(BuildContext context) => Scaffold(body: $body);
}
""").screens.firstWhere((s) => s.className == 'Avisos');

String _dump(ImportedScreen s) => s.form.descendants.map((c) => '${c.type} ${c.name} ${c.props}').join('\n');

void main() {
  test('Badge com um rótulo escrito à volta de um Icon: o TIcon com o Badge, sem host', () {
    final s = _one('', '''Row(children: [
      Badge(label: Text('3'), child: Icon(Icons.mail, size: 32)),
      Text('Correio'),
    ])''');
    expect(s.hosted, 0, reason: _dump(s));
    final icone = s.form.descendants.firstWhere((c) => c.type == 'TIcon', orElse: () => throw _dump(s));
    expect(icone.props['Icon'], 'mail');
    expect(icone.props['IconSize'], 32);
    expect(icone.props['Badge'], '3');
  });

  test('Badge.count com uma variável: o TIcon recebe o Badge em código', () {
    final s = _one('int porLer = 2;', "Center(child: Badge.count(count: porLer, child: const Icon(Icons.chat)))");
    expect(s.hosted, 0, reason: _dump(s));
    final icone = s.form.descendants.firstWhere((c) => c.type == 'TIcon', orElse: () => throw _dump(s));
    expect(icone.props.containsKey('Badge'), isFalse);
    expect(s.code, contains(".badge = '\${porLer}';"), reason: s.code);
  });

  test('um Badge sem rótulo (o ponto) ou à volta de um botão fica como estava', () {
    final s = _one('', '''Row(children: [
      Badge(child: Icon(Icons.mail)),
      Badge(label: Text('1'), child: IconButton(icon: Icon(Icons.chat), onPressed: () {})),
    ])''');
    expect(s.form.descendants.where((c) => c.props.containsKey('Badge')), isEmpty, reason: _dump(s));
    expect(s.hosted, greaterThan(0), reason: _dump(s));
  });
}
