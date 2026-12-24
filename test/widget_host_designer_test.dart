// TWidgetHost no designer: sem filhos é a caixa de sempre; com filhos mostra uma faixa com o
// nome e o código e os filhos por baixo, e aceita componentes largados lá dentro.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<StudioController> _studio(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
  ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
  await tester.pumpWidget(
    MaterialApp(
      theme: ideTheme(),
      home: StudioPage(ctl: ctl),
    ),
  );
  await tester.pumpAndSettle();
  return ctl;
}

void main() {
  testWidgets('sem filhos: a caixa de sempre, com o nome e o código ao centro', (tester) async {
    final ctl = await _studio(tester);
    final host = ctl.addComponent('TWidgetHost', ctl.active!.root, const Offset(20, 20))!;
    ctl.setProp(host, host.meta.prop('WidgetCode')!, 'MeuWidget()');
    await tester.pumpAndSettle();
    final text = find.text('${host.name}\nMeuWidget()');
    expect(text, findsOneWidget);
    final rt = ctl.active!.mirror[host]! as TWidgetHost;
    final box = tester.getRect(find.ancestor(of: text, matching: find.byType(Container)).first);
    expect(box.size, Size(rt.width, rt.height));
    expect(tester.getCenter(text), box.center);
    expect(find.byType(RadFlow), findsNothing);
  });

  testWidgets('largar um componente no host põe-no lá dentro, e o host mostra a faixa e os filhos', (tester) async {
    final ctl = await _studio(tester);
    final d = ctl.active!;
    final host = ctl.addComponent('TWidgetHost', d.root, const Offset(20, 20))!;
    ctl.setProp(host, host.meta.prop('WidgetCode')!, 'Card(child: child)');
    final um = ctl.addComponent('TLabel', host, const Offset(4, 4))!;
    final dois = ctl.addComponent('TButton', host, const Offset(4, 4))!;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(um.parent, same(host));
    expect(host.children, [um, dois]);
    final rt = d.mirror[host]! as TWidgetHost;
    expect(rt.controls.length, 2);

    // A faixa em cima, com o nome e o código; os filhos por baixo, pela ordem.
    final strip = tester.getRect(find.text('${host.name}: Card(child: child)'));
    final a = tester.getRect(find.byWidget(tester.widget(find.byKey(ObjectKey(d.mirror[um]!)))));
    final b = tester.getRect(find.byWidget(tester.widget(find.byKey(ObjectKey(d.mirror[dois]!)))));
    expect(strip.bottom, lessThanOrEqualTo(a.top));
    expect(a.bottom, lessThanOrEqualTo(b.top));

    // Muda-se a ordem como num contentor que flui.
    ctl.moveInto([dois], host, 0, snapshot: true);
    await tester.pumpAndSettle();
    expect(host.children, [dois, um]);

    // Desfazer devolve a ordem; apagar os filhos devolve a caixa de sempre.
    ctl.undo();
    await tester.pumpAndSettle();
    expect(ctl.active!.root.children.single.children.map((c) => c.name), [um.name, dois.name]);
  });

  testWidgets('o código que não usa os filhos fica avisado na faixa', (tester) async {
    final ctl = await _studio(tester);
    final d = ctl.active!;
    final host = ctl.addComponent('TWidgetHost', d.root, const Offset(20, 20))!;
    ctl.setProp(host, host.meta.prop('WidgetCode')!, 'MeuWidget()');
    ctl.addComponent('TLabel', host, const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.textContaining('não usa child nem children'), findsOneWidget);
  });

  test('codeUses: a palavra solta conta; o nome de um argumento e um membro não', () {
    bool uses(String code) => TWidgetHost.codeUses(code, 'child');
    expect(uses('Card(child: child)'), isTrue);
    expect(uses('Card(child: Text("a"))'), isFalse);
    expect(uses('Foo(1, child: Text("a"))'), isFalse);
    expect(uses('largo ? child : const SizedBox()'), isTrue);
    expect(uses('Foo(x.child)'), isFalse);
    expect(uses('Foo(children: [...children])'), isFalse);
    expect(TWidgetHost.codeUses('Foo(children: [...children])', 'children'), isTrue);
    expect(TWidgetHost.codeUses('Foo(children: [child])', 'children'), isFalse);
  });

  test('metadados: o host é um contentor que flui, sem Gap nem Padding no inspetor', () {
    final m = radMeta['TWidgetHost']!;
    expect(m.container, isTrue);
    expect(m.flow, isTrue);
    expect(m.prop('Gap'), isNull);
    expect(m.prop('Padding'), isNull);
  });
}
