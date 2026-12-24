// TitleBarHeight do TForm: a altura da barra de título (44 por omissão; a AppBar do Flutter
// tem 56, e um ecrã importado fica com o conteúdo no sítio do original).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TForm _form() {
  final f = TForm()
    ..caption = 'Título'
    ..width = 400
    ..height = 300;
  f.add(
    TLabel()
      ..caption = 'Primeiro'
      ..setBounds(0, 0, 100, 20),
  );
  return f;
}

void main() {
  testWidgets('por omissão a barra tem 44 px; com TitleBarHeight = 56 o conteúdo desce 12', (tester) async {
    final f = _form();
    await tester.pumpWidget(RadApp(title: 'App', form: f));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AppBar)).height, 44);
    final before = tester.getTopLeft(find.text('Primeiro')).dy;

    f.titleBarHeight = 56;
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AppBar)).height, 56);
    expect(tester.getTopLeft(find.text('Primeiro')).dy, before + 12);
  });

  testWidgets('com 56 px o título fica onde o põe a AppBar do Flutter (y = 14 com o tema por omissão)', (tester) async {
    // A referência: uma AppBar do Flutter com o mesmo tema.
    await tester.pumpWidget(
      MaterialApp(
        theme: radTheme(),
        home: Scaffold(appBar: AppBar(title: const Text('Nossa Igreja'))),
      ),
    );
    final ref = tester.getRect(find.text('Nossa Igreja'));
    final refBar = tester.getSize(find.byType(AppBar)).height;
    expect(refBar, 56);

    final f = _form()
      ..caption = 'Nossa Igreja'
      ..titleBarHeight = 56;
    await tester.pumpWidget(RadApp(title: 'App', form: f));
    await tester.pumpAndSettle();
    final r = tester.getRect(find.text('Nossa Igreja'));
    expect(r.top, ref.top);
    expect(r.height, ref.height);
    expect(r.left, ref.left);
    // O conteúdo começa logo por baixo da barra, como o body de um Scaffold.
    expect(tester.getTopLeft(find.text('Primeiro')).dy, 56);

    // A 44 px (por omissão) o título fica 6 px acima.
    f.titleBarHeight = 44;
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Nossa Igreja')).top, ref.top - 6);
  });

  testWidgets('showModal soma a altura da barra à do formulário', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: radNavigatorKey,
        home: const Scaffold(body: SizedBox.expand()),
      ),
    );
    final f = _form()..titleBarHeight = 56;
    f.showModal();
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(TFormView)), const Size(400, 356));
  });

  test('metadados, ajuda e código gerado', () {
    final p = formMeta.props.firstWhere((p) => p.key == 'TitleBarHeight');
    expect(p.def, 44);
    expect(propHelp('TForm', 'TitleBarHeight', lang: 'pt'), isNotEmpty);
    expect(propHelp('TForm', 'TitleBarHeight', lang: 'en'), isNotEmpty);
    final root = newFormModel('Form1');
    expect(generateFormBase(root), isNot(contains('titleBarHeight')));
    root.props['TitleBarHeight'] = 56;
    expect(generateFormBase(root), contains('titleBarHeight = 56'));
  });
}
