// TWidgetHost com filhos no gerador e na gravação: o builder declara `child` e `children` só
// quando o host tem filhos e o código os usa; sem filhos o código gerado é o de sempre.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

CompModel _form(String code, {List<CompModel> kids = const []}) {
  final form = newFormModel('Form1');
  final host = CompModel(type: 'TWidgetHost', name: 'Host1', children: [...kids])..props['WidgetCode'] = code;
  form.children.add(host);
  host.parent = form;
  return form;
}

CompModel _label(String name) => CompModel(type: 'TLabel', name: name);

void main() {
  test('sem filhos: o builder de sempre, mesmo que o código diga child', () {
    expect(generateFormBase(_form('MeuWidget()')), contains('    host1.builder = (context) => MeuWidget();\n'));
    final code = generateFormBase(_form('Card(child: child)'));
    expect(code, contains('    host1.builder = (context) => Card(child: child);\n'));
    expect(code, isNot(contains('buildChild')));
  });

  test('com filhos e child: o builder declara child', () {
    final code = generateFormBase(_form('Card(child: child)', kids: [_label('Label1')]));
    expect(
      code,
      contains(
        '    host1.builder = (context) {\n'
        '      final child = host1.buildChild(context);\n'
        '      return Card(child: child);\n'
        '    };\n',
      ),
    );
    expect(code, isNot(contains('buildChildren')));
    // Os filhos entram no host pelo caminho geral.
    expect(code, contains('    host1.add(label1);\n'));
    expect(code, contains('  late final TLabel label1;\n'));
  });

  test('com filhos e children: o builder declara children; com os dois, os dois', () {
    final kids = [_label('Label1'), _label('Label2')];
    var code = generateFormBase(_form('Wrap(children: children)', kids: kids));
    expect(
      code,
      contains(
        '    host1.builder = (context) {\n'
        '      final children = host1.buildChildren(context);\n'
        '      return Wrap(children: children);\n'
        '    };\n',
      ),
    );
    expect(code, isNot(contains('buildChild(')));

    code = generateFormBase(_form('Foo(header: children.first, child: child)', kids: [_label('A'), _label('B')]));
    expect(code, contains('      final child = host1.buildChild(context);\n'));
    expect(code, contains('      final children = host1.buildChildren(context);\n'));
  });

  test('com filhos mas sem os usar: o builder de sempre (os filhos referem-se pelo nome do campo)', () {
    final code = generateFormBase(
      _form('largo ? panelLargo.build(context) : panelEstreito.build(context)', kids: [_label('PanelLargo')]),
    );
    expect(
      code,
      contains('    host1.builder = (context) => largo ? panelLargo.build(context) : panelEstreito.build(context);\n'),
    );
  });

  test('com filhos e sem WidgetCode: não há builder (o host mostra os filhos)', () {
    final code = generateFormBase(_form('', kids: [_label('Label1')]));
    expect(code, isNot(contains('host1.builder')));
    expect(code, contains('    host1.add(label1);\n'));
  });

  test('gravar e reabrir: os filhos do host ficam em children, como nos outros contentores', () {
    final form = _form('Card(child: child)', kids: [_label('Label1'), _label('Label2')]);
    final json = form.toJson();
    final hostJson = (json['children'] as List).single as Map;
    expect((hostJson['children'] as List).map((c) => (c as Map)['name']), ['Label1', 'Label2']);
    final back = CompModel.fromJson(json);
    expect(back.children.single.children.map((c) => c.name), ['Label1', 'Label2']);
    expect(back.children.single.children.first.parent, same(back.children.single));
    expect(generateFormBase(back), generateFormBase(form));

    // Um host sem filhos grava-se sem a chave children, como antes.
    final plain = (_form('MeuWidget()').toJson()['children'] as List).single as Map;
    expect(plain.containsKey('children'), isFalse);
  });

  test('hostCodeUses: igual ao do runtime', () {
    expect(hostCodeUses('Card(child: child)', 'child'), isTrue);
    expect(hostCodeUses('Card(child: Text("a"))', 'child'), isFalse);
    expect(hostCodeUses('a ? child : b', 'child'), isTrue);
    expect(hostCodeUses('Foo(children: [...children])', 'children'), isTrue);
    expect(hostCodeUses('Foo(children: [...children])', 'child'), isFalse);
    expect(hostCodeUses('x.child', 'child'), isFalse);
  });
}
