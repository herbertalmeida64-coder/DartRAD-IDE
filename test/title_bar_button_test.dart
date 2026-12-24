// TButton.InTitleBar: um botão com texto (e ícone) nas ações da barra de título, como o
// TextButton.icon nas actions da AppBar do testing_app/FormHome. Sem a propriedade fica no corpo.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

/// O formulário do testing_app: título, o botão "Favorites" na barra e um rótulo no corpo.
({TForm form, TButton fav}) _form({bool inBar = true}) {
  final f = TForm()
    ..caption = 'Testing Sample'
    ..width = 400
    ..height = 500
    ..titleBarHeight = 56;
  final col = f.add(
    TFlowPanel()
      ..align = TAlign.alClient
      ..padding = 0
      ..gap = 0,
  );
  final fav = col.add(
    TButton()
      ..name = 'BtnFavorites'
      ..caption = 'Favorites'
      ..icon = Icons.favorite_border
      ..style = TButtonStyle.bsText
      ..flutterMetrics = true
      ..inTitleBar = inBar
      ..setBounds(0, 0, 120, 40),
  );
  col.add(
    TLabel()
      ..caption = 'corpo'
      ..setBounds(0, 0, 100, 20),
  );
  return (form: f, fav: fav);
}

Finder _inBar(String text) => find.descendant(of: find.byType(AppBar), matching: find.text(text));

void main() {
  testWidgets('vai para as ações da AppBar e não ocupa lugar no corpo; o toque corre o OnClick', (tester) async {
    var n = 0;
    final x = _form();
    x.fav.onClick = (_) => n++;
    await _show(tester, x.form);
    expect(_inBar('Favorites'), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.byIcon(Icons.favorite_border)), findsOneWidget);
    // No corpo, o rótulo fica no topo (o botão não ocupa lugar).
    expect(tester.getTopLeft(find.text('corpo')).dy, 56);
    await tester.tap(_inBar('Favorites'));
    await tester.pumpAndSettle();
    expect(n, 1);
  });

  testWidgets('o mesmo sítio e o mesmo tamanho que o TextButton.icon nas actions da AppBar do Flutter', (tester) async {
    await _show(tester, _form().form);
    final ours = tester.getRect(find.ancestor(of: _inBar('Favorites'), matching: find.byType(TextButton)).first);
    final oursText = tester.getRect(_inBar('Favorites'));
    await tester.pumpWidget(
      MaterialApp(
        // Como numa app Flutter sem tema próprio (o testing_app): densidade e área de toque do telemóvel.
        theme: radTheme().copyWith(
          visualDensity: VisualDensity.standard,
          materialTapTargetSize: MaterialTapTargetSize.padded,
        ),
        home: Scaffold(
          appBar: AppBar(
            title: const Text('Testing Sample'),
            actions: [
              TextButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.favorite_border),
                label: const Text('Favorites'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(ours, tester.getRect(find.byType(TextButton)));
    expect(oursText, tester.getRect(find.text('Favorites')));
  });

  testWidgets('no corpo, com FlutterMetrics e AutoSize: o tamanho dos .icon do Flutter (texto e elevado)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final (st, ref) in [
      (TButtonStyle.bsText, TextButton.icon(onPressed: () {}, icon: const Icon(Icons.add), label: const Text('Novo'))),
      (
        TButtonStyle.bsElevated,
        ElevatedButton.icon(onPressed: () {}, icon: const Icon(Icons.add), label: const Text('Novo')),
      ),
    ]) {
      final f = TForm()
        ..titleBar = false
        ..width = 400
        ..height = 100;
      f
          .add(
            TFlowPanel()
              ..alignItems = TFlowAlign.faStart
              ..padding = 0
              ..gap = 0
              ..setBounds(0, 0, 400, 100),
          )
          .add(
            TButton()
              ..caption = 'Novo'
              ..icon = Icons.add
              ..style = st
              ..flutterMetrics = true
              ..autoSize = true
              ..setBounds(0, 0, 120, 40),
          );
      await tester.pumpWidget(
        MaterialApp(
          theme: radTheme(),
          home: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 100, child: TFormView(form: f)),
              Theme(
                data: radTheme().copyWith(
                  visualDensity: VisualDensity.standard,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                ),
                child: Material(
                  child: Align(alignment: Alignment.topLeft, child: ref),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final texts = find.text('Novo');
      final icons = find.byIcon(Icons.add);
      expect(tester.getSize(icons.at(0)), tester.getSize(icons.at(1)), reason: '$st');
      expect(
        tester.getTopLeft(texts.at(0)).dx - tester.getTopLeft(icons.at(0)).dx,
        tester.getTopLeft(texts.at(1)).dx - tester.getTopLeft(icons.at(1)).dx,
        reason: '$st: espaço entre o ícone e o texto',
      );
      final ours = find.ancestor(of: texts.at(0), matching: find.byType(Material)).first;
      final theirs = find.ancestor(of: texts.at(1), matching: find.byType(Material)).first;
      expect(tester.getSize(ours), tester.getSize(theirs), reason: '$st');
    }
  });

  testWidgets('sem InTitleBar (ou com TitleBar = False) fica no corpo, como era', (tester) async {
    await _show(tester, _form(inBar: false).form);
    expect(_inBar('Favorites'), findsNothing);
    expect(find.text('Favorites'), findsOneWidget);
    final x = _form();
    x.form.titleBar = false;
    await _show(tester, x.form);
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('Favorites'), findsOneWidget);
  });

  testWidgets('designer: desenhado na barra de título com o texto, e selecionável lá', (tester) async {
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
    final d = ctl.active!;
    final b = ctl.addComponent('TButton', d.root, const Offset(40, 40))!;
    ctl.setProp(b, b.meta.prop('Caption')!, 'Favorites');
    ctl.setProp(b, b.meta.prop('InTitleBar')!, true);
    ctl.select(d.root);
    await tester.pumpAndSettle();
    final inTitle = find.byKey(ValueKey('designer-title-action-${b.name}'));
    expect(inTitle, findsOneWidget);
    expect(find.descendant(of: inTitle, matching: find.text('Favorites')), findsOneWidget);
    expect(tester.getRect(inTitle).bottom, lessThanOrEqualTo(tester.getTopLeft(find.byType(RadLayout).first).dy));
    await tester.tap(inTitle);
    await tester.pumpAndSettle();
    expect(d.selected, same(b));
  });

  test('metadados, ajuda e código gerado (igual sem a propriedade)', () {
    expect(radMeta['TButton']!.prop('InTitleBar')!.def, false);
    expect(propHelp('TButton', 'InTitleBar', lang: 'pt'), contains('TextButton.icon'));
    expect(propHelp('TButton', 'InTitleBar', lang: 'en'), contains('TextButton.icon'));
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TButton', name: 'Button1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(generateFormBase(form({'InTitleBar': false})), plain);
    expect(generateFormBase(form({'InTitleBar': true})), contains('..inTitleBar = true'));
  });
}
