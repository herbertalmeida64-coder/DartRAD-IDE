// TDrawer.Side na página Material e no Scaffold exterior de uma página iOS.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// A mesma conversão do inspetor. Permite correr o teste antes de existir o enumerado.
void _side(TDrawer drawer, String value) {
  final prop = metaOf('TDrawer').prop('Side')!;
  drawer.setProperty(prop.dart, jsonToRuntime(prop, value));
}

TDrawer _end(TForm f) {
  final drawer = f.add(TDrawer()..width = 260);
  _side(drawer, 'dsEnd');
  drawer.add(TLabel()..caption = 'Filtros');
  return drawer;
}

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(400, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

void main() {
  test('o formulário existente conserva os bytes e o lado inicial não muda o código', () {
    const old = '''
{
  "format": "dartrad-form/1",
  "form": {
    "type": "TForm",
    "name": "Form1",
    "children": [
      {
        "type": "TDrawer",
        "name": "Drawer1",
        "props": {
          "Width": 320
        }
      }
    ]
  }
}''';
    final form = decodeForm(old);
    expect(encodeForm(form), old);
    final original = generateFormBase(form);
    expect(original, isNot(contains('..side')));
    form.children.single.props['Side'] = 'dsStart';
    expect(generateFormBase(form), original);
  });

  test('o lado do fim passa pelo inspetor, .rform, gerador e Ajuda', () {
    final prop = metaOf('TDrawer').prop('Side');
    expect(prop?.type, PType.enumeration);
    expect(prop?.enumType, 'TDrawerSide');
    expect(prop?.def, 'dsStart');
    expect(radEnumNames['TDrawerSide'], ['dsStart', 'dsEnd']);
    expect(runtimeEnums['TDrawerSide']!.map((e) => e.name), ['dsStart', 'dsEnd']);
    final form = newFormModel('Form1');
    form.children.add(CompModel(type: 'TDrawer', name: 'Drawer1', props: {'Side': 'dsEnd'}));
    final saved = decodeForm(encodeForm(form));
    expect(saved.children.single.prop('Side'), 'dsEnd');
    expect(generateFormBase(saved), contains('..side = TDrawerSide.dsEnd'));
    for (final lang in ['pt', 'en']) {
      expect(propHelp('TDrawer', 'Side', lang: lang), contains('endDrawer'));
      expect(referenceMarkdown('TDrawer', lang: lang), contains('TDrawerSide'));
    }
  });

  testWidgets('a barra põe o menu à direita e abre a gaveta encostada ao fim', (tester) async {
    final f = TForm();
    final end = _end(f);
    await _show(tester, f);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.drawer, isNull);
    expect(scaffold.endDrawer, isNotNull);
    expect(find.byType(DrawerButton), findsNothing);
    final menu = find.byType(EndDrawerButton);
    expect(tester.getCenter(menu).dx, greaterThan(350));
    expect(end.isOpen, isFalse);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(end.isOpen, isTrue);
    expect(find.text('Filtros'), findsOneWidget);
    final rect = tester.getRect(find.byType(Drawer));
    expect(rect.width, 260);
    expect(rect.right, closeTo(400, 0.01));
    end.close();
    await tester.pumpAndSettle();
    expect(end.isOpen, isFalse);
    expect(find.text('Filtros'), findsNothing);
  });

  testWidgets('uma gaveta de cada lado, com estados independentes e sem barra', (tester) async {
    final f = TForm()..titleBar = false;
    final end = _end(f);
    final start = f.add(TDrawer());
    start.add(TLabel()..caption = 'Início');
    await _show(tester, f);
    start.open();
    await tester.pumpAndSettle();
    expect((start.isOpen, end.isOpen), (true, false));
    expect(find.text('Início'), findsOneWidget);
    start.close();
    await tester.pumpAndSettle();
    end.open();
    await tester.pumpAndSettle();
    expect((start.isOpen, end.isOpen), (false, true));
    expect(find.text('Filtros'), findsOneWidget);
    expect(find.text('Início'), findsNothing);
    end.close();
    await tester.pumpAndSettle();
    expect((start.isOpen, end.isOpen), (false, false));
  });

  testWidgets('as ações explícitas substituem o menu automático e podem abrir a gaveta', (tester) async {
    final f = TForm();
    final end = _end(f);
    f.add(TIconButton()
      ..inTitleBar = true
      ..icon = Icons.tune
      ..onClick = (_) => end.open());
    await _show(tester, f);
    expect(find.byType(EndDrawerButton), findsNothing);
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    expect(end.isOpen, isTrue);
    expect(find.text('Filtros'), findsOneWidget);
  });

  testWidgets('numa página iOS a gaveta do fim abre e fecha por código', (tester) async {
    final f = TForm()..pageStyle = TPageStyle.psCupertino;
    final end = _end(f);
    await _show(tester, f);
    expect(find.byType(EndDrawerButton), findsNothing);
    end.open();
    await tester.pumpAndSettle();
    expect(end.isOpen, isTrue);
    expect(find.text('Filtros'), findsOneWidget);
    end.close();
    await tester.pumpAndSettle();
    expect(end.isOpen, isFalse);
  });

  testWidgets('mudar Side com a gaveta fechada muda o menu da barra', (tester) async {
    final f = TForm();
    final drawer = f.add(TDrawer());
    await _show(tester, f);
    expect(find.byType(DrawerButton), findsOneWidget);
    _side(drawer, 'dsEnd');
    await tester.pumpAndSettle();
    expect(find.byType(DrawerButton), findsNothing);
    expect(find.byType(EndDrawerButton), findsOneWidget);
    _side(drawer, 'dsStart');
    await tester.pumpAndSettle();
    expect(find.byType(DrawerButton), findsOneWidget);
    expect(find.byType(EndDrawerButton), findsNothing);
  });

  testWidgets('no segundo formulário ficam o voltar e o menu do fim', (tester) async {
    await _show(tester, TForm());
    final f = TForm();
    final end = _end(f);
    f.show();
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);
    await tester.tap(find.byType(EndDrawerButton));
    await tester.pumpAndSettle();
    expect(end.isOpen, isTrue);
  });

  testWidgets('por lado só conta a primeira gaveta visível', (tester) async {
    final f = TForm();
    final hidden = _end(f)..visible = false;
    final first = _end(f);
    final other = _end(f);
    await _show(tester, f);
    other.open();
    await tester.pumpAndSettle();
    expect(first.isOpen, isFalse);
    first.open();
    await tester.pumpAndSettle();
    expect(first.isOpen, isTrue);
    expect(hidden.isOpen, isFalse);
    expect(other.isOpen, isFalse);
    expect(find.text('Filtros'), findsOneWidget);
  });
}
