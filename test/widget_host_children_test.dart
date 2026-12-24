// TWidgetHost com filhos: o widget feito em código recebe os componentes postos dentro do host
// (`buildChild` dá-os em coluna, `buildChildren` dá a lista) e um host sem filhos fica como era.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

TForm _form() => TForm()
  ..titleBar = false
  ..width = 400
  ..height = 600;

TLabel _label(String text) => TLabel()
  ..caption = text
  ..setBounds(0, 0, 120, 20);

/// Um host a encher o formulário.
TWidgetHost _host(TForm f) => f.add(TWidgetHost()..align = TAlign.alClient);

void main() {
  testWidgets('sem filhos fica como era: mostra o widget do builder, ou nada', (tester) async {
    final f = _form();
    final host = _host(f);
    await _show(tester, f);
    expect(host.controls, isEmpty);
    expect(tester.getSize(find.byWidget(tester.widget(find.byType(Container).last))), const Size(400, 600));
    expect(find.byType(RadFlow), findsNothing);

    host.builder = (context) => const Text('de fora');
    await tester.pumpAndSettle();
    expect(find.text('de fora'), findsOneWidget);
    expect(find.byType(RadFlow), findsNothing);
  });

  testWidgets('um filho: o builder põe-no onde quiser com buildChild', (tester) async {
    final f = _form();
    final host = _host(f);
    host.add(_label('lá dentro'));
    host.builder = (context) => Card(child: host.buildChild(context));
    await _show(tester, f);
    expect(find.descendant(of: find.byType(Card), matching: find.text('lá dentro')), findsOneWidget);
  });

  testWidgets('vários filhos: buildChild dá-os em coluna, pela ordem, à largura toda', (tester) async {
    final f = _form();
    final host = _host(f);
    final btn = TButton()
      ..caption = 'dois'
      ..autoSize = false
      ..setBounds(0, 0, 100, 40);
    host
      ..add(_label('um'))
      ..add(btn)
      ..add(_label('três'));
    host.builder = (context) => Padding(padding: const EdgeInsets.all(10), child: host.buildChild(context));
    await _show(tester, f);
    final a = tester.getRect(find.text('um'));
    final b = tester.getRect(find.byWidgetPredicate((w) => w.key == ObjectKey(btn)));
    final c = tester.getRect(find.text('três'));
    expect(a.top, 10);
    expect(b.top, a.bottom);
    expect(c.top, b.bottom);
    expect(b.left, 10);
    expect(b.width, 380); // a largura toda, sem o Padding de fora
  });

  testWidgets('vários filhos: buildChildren dá a lista, cada um com o seu tamanho', (tester) async {
    final f = _form();
    final host = _host(f);
    host
      ..add(_label('um')..autoSize = false)
      ..add(_label('dois')..autoSize = false);
    host.builder = (context) => Row(children: host.buildChildren(context));
    await _show(tester, f);
    expect(tester.getTopLeft(find.text('dois')).dx, 120);
    expect(tester.getTopLeft(find.text('um')).dy, tester.getTopLeft(find.text('dois')).dy);
  });

  testWidgets('filhos que mudam de estado: o texto muda, e um filho escondido deixa o lugar', (tester) async {
    final f = _form();
    final host = _host(f);
    final um = host.add(_label('um'));
    final dois = host.add(_label('dois'));
    var builds = 0;
    host.builder = (context) {
      builds++;
      return host.buildChild(context);
    };
    await _show(tester, f);
    final before = tester.getTopLeft(find.text('dois')).dy;
    expect(before, greaterThan(0));

    um.caption = 'outro';
    await tester.pumpAndSettle();
    expect(find.text('outro'), findsOneWidget);

    um.visible = false;
    await tester.pumpAndSettle();
    expect(find.text('outro'), findsNothing);
    expect(tester.getTopLeft(find.text('dois')).dy, 0);

    // Um filho novo, posto em código, aparece.
    host.add(_label('novo'));
    await tester.pumpAndSettle();
    expect(find.text('novo'), findsOneWidget);
    expect(dois.visible, isTrue);
    expect(builds, greaterThan(0));
  });

  testWidgets('sem builder, um host com filhos mostra os filhos em coluna', (tester) async {
    final f = _form();
    final host = _host(f);
    host
      ..add(_label('um'))
      ..add(_label('dois'));
    await _show(tester, f);
    expect(tester.getTopLeft(find.text('um')).dy, 0);
    expect(tester.getTopLeft(find.text('dois')).dy, tester.getRect(find.text('um')).bottom);
  });

  testWidgets('um filho alClient enche a altura que o widget de fora dá', (tester) async {
    final f = _form();
    final host = _host(f);
    host.add(_label('topo'));
    final fill = host.add(
      TPanel()
        ..align = TAlign.alClient
        ..setBounds(0, 0, 100, 50),
    );
    host.builder = (context) => Align(
      alignment: Alignment.topCenter,
      child: SizedBox(height: 300, child: host.buildChild(context)),
    );
    await _show(tester, f);
    final top = tester.getRect(find.text('topo'));
    expect(fill.align, TAlign.alClient);
    final panel = tester.getRect(find.byWidgetPredicate((w) => w.key == ObjectKey(fill)));
    expect(panel.top, top.bottom);
    expect(panel.bottom, 300);
  });

  testWidgets('dentro de um TScrollBox, com AutoSize, o host tem a altura dos filhos', (tester) async {
    final f = _form();
    final box = f.add(
      TScrollBox()
        ..align = TAlign.alClient
        ..padding = 0
        ..gap = 0,
    );
    box.add(_label('antes'));
    final host = box.add(
      TWidgetHost()
        ..autoSize = true
        ..setBounds(0, 0, 320, 240),
    );
    host
      ..add(_label('um'))
      ..add(_label('dois'));
    host.builder = (context) => Padding(padding: const EdgeInsets.all(8), child: host.buildChild(context));
    box.add(_label('depois'));
    await _show(tester, f);
    final antes = tester.getRect(find.text('antes'));
    final um = tester.getRect(find.text('um'));
    final dois = tester.getRect(find.text('dois'));
    expect(um.top, antes.bottom + 8);
    expect(um.left, 8);
    expect(dois.top, um.bottom);
    expect(tester.getTopLeft(find.text('depois')).dy, dois.bottom + 8);
  });

  testWidgets('dentro de um TFlowPanel, sem AutoSize, o host fica com o Height e os filhos lá dentro', (tester) async {
    final f = _form();
    final panel = f.add(
      TFlowPanel()
        ..align = TAlign.alClient
        ..padding = 0
        ..gap = 0,
    );
    final host = panel.add(TWidgetHost()..setBounds(0, 0, 320, 240));
    host.add(_label('um'));
    host.builder = (context) => Center(child: host.buildChild(context));
    panel.add(_label('depois'));
    await _show(tester, f);
    expect(tester.getTopLeft(find.text('depois')).dy, 240);
    final um = tester.getRect(find.text('um'));
    expect(um.top, greaterThan(100));
    expect(um.bottom, lessThan(140));
  });
}
