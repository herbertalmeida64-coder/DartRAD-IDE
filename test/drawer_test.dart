// TDrawer (m4-importador-1-1-13): a gaveta lateral do formulário, o Drawer do Flutter (304 de largura
// por omissão, o raio do Material 3). No designer vê-se no sítio para se desenhar o conteúdo; na app
// não entra no corpo e abre pelo botão de menu da barra (o que o Scaffold põe sozinho) ou em código,
// com open() e close().
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um formulário com barra de título, um botão no corpo e uma gaveta com dois textos.
(TForm, TDrawer, TButton) _form() {
  final f = TForm()
    ..caption = 'Início'
    ..width = 400
    ..height = 700;
  final abrir = f.add(TButton()
    ..caption = 'Abrir'
    ..setBounds(16, 16, 120, 40));
  final gaveta = f.add(TDrawer()..setBounds(0, 0, 304, 600));
  gaveta
    ..add(TLabel()..caption = 'Estudos')
    ..add(TLabel()..caption = 'Avisos');
  return (f, gaveta, abrir);
}

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(400, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a gaveta não entra no corpo; o botão de menu da barra abre-a, com 304 de largura', (tester) async {
    final (f, gaveta, _) = _form();
    await _show(tester, f);
    expect(find.text('Estudos'), findsNothing, reason: 'fechada, não se vê');
    expect(gaveta.isOpen, isFalse);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('Estudos'), findsOneWidget);
    expect(find.text('Avisos'), findsOneWidget);
    expect(tester.getSize(find.byType(Drawer)).width, 304);
    expect(gaveta.isOpen, isTrue);
    expect(tester.getTopLeft(find.text('Avisos')).dy, greaterThan(tester.getTopLeft(find.text('Estudos')).dy),
        reason: 'os filhos em coluna');
  });

  testWidgets('em código: open() abre e close() fecha', (tester) async {
    final (f, gaveta, abrir) = _form();
    abrir.onClick = (_) => gaveta.open();
    await _show(tester, f);
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Estudos'), findsOneWidget);
    gaveta.close();
    await tester.pumpAndSettle();
    expect(find.text('Estudos'), findsNothing);
    expect(gaveta.isOpen, isFalse);
  });

  testWidgets('com um botão da esquerda na barra (tsLeading), é ele que abre, por código', (tester) async {
    final (f, gaveta, _) = _form();
    final menu = f.add(TIconButton()
      ..icon = Icons.dehaze
      ..inTitleBar = true
      ..titleBarSide = TTitleBarSide.tsLeading);
    menu.onClick = (_) => gaveta.open();
    await _show(tester, f);
    expect(find.byIcon(Icons.menu), findsNothing, reason: 'o botão do formulário fica no lugar do automático');
    await tester.tap(find.byIcon(Icons.dehaze));
    await tester.pumpAndSettle();
    expect(find.text('Estudos'), findsOneWidget);
  });

  testWidgets('sem TDrawer, o formulário fica como era (sem gaveta nem botão de menu)', (tester) async {
    final f = TForm()
      ..caption = 'Sem gaveta'
      ..width = 400
      ..height = 700;
    await _show(tester, f);
    expect(find.byIcon(Icons.menu), findsNothing);
    expect(tester.widget<Scaffold>(find.byType(Scaffold)).drawer, isNull);
  });

  testWidgets('o mesmo formulário aberto duas vezes não rebenta; open() abre a página de cima', (tester) async {
    final (f, gaveta, _) = _form();
    await _show(tester, f);
    f.show();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    gaveta.open();
    await tester.pumpAndSettle();
    expect(find.text('Estudos'), findsOneWidget);
  });

  testWidgets('um formulário com gaveta aberto por cima de outro fica com o "voltar"', (tester) async {
    final primeiro = TForm()
      ..caption = 'Primeiro'
      ..width = 400
      ..height = 700;
    await _show(tester, primeiro);
    final (f, gaveta, _) = _form();
    f.show();
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);
    gaveta.open();
    await tester.pumpAndSettle();
    expect(find.text('Estudos'), findsOneWidget, reason: 'a gaveta abre em código');
  });

  testWidgets('uma gaveta dentro de um painel escondido não conta', (tester) async {
    final f = TForm()
      ..caption = 'Início'
      ..width = 400
      ..height = 700;
    final painel = f.add(TPanel()
      ..setBounds(0, 0, 300, 300)
      ..visible = false);
    painel.add(TDrawer()).add(TLabel()..caption = 'Escondida');
    await _show(tester, f);
    expect(find.byIcon(Icons.menu), findsNothing);
  });

  testWidgets('a largura vem do Width', (tester) async {
    final (f, gaveta, _) = _form();
    gaveta.width = 360;
    await _show(tester, f);
    gaveta.open();
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(Drawer)).width, 360);
  });

  test('metadados, ajuda, designer e código gerado', () {
    final m = radMeta['TDrawer']!;
    expect(m.container, isTrue);
    expect(m.width, 304);
    expect(m.prop('Width')?.def, 304);
    expect(propHelp('TDrawer', 'Width', lang: 'pt'), isNotEmpty);
    expect(propHelp('TDrawer', 'Width', lang: 'en'), isNotEmpty);
    expect(createRuntime('TDrawer'), isA<TDrawer>());
    expect(radIcons['TDrawer'], isNotNull);
    expect(TDrawer().width, 304);
    final form = newFormModel('Form1');
    final d = CompModel(type: 'TDrawer', name: 'Drawer1', props: {'Width': 304, 'Height': 500});
    final l = CompModel(type: 'TLabel', name: 'LabelMenu', props: {'Caption': 'Menu'});
    d.children.add(l);
    l.parent = d;
    form.children.add(d);
    d.parent = form;
    final code = generateFormBase(form);
    expect(code, contains('TDrawer()'));
    expect(code, contains('labelMenu'));
  });
}
