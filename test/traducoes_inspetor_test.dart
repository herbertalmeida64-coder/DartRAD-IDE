// O lado do designer da tradução dos textos da app (m4-importador-1-1-8): as versões por língua
// no inspetor (lib/core/traducoes.dart) e o editor dos Items do TTextos.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/traducoes.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CompModel _form() => CompModel.fromJson({
  'type': 'TForm',
  'name': 'Form1',
  'props': {'Caption': 'Clientes', 'Caption@en': 'Customers'},
  'children': [
    {
      'type': 'TButton',
      'name': 'BtnNovo',
      'props': {'Caption': 'Novo', 'Caption@en': 'New', 'Hint@fr': 'Nouveau', 'Width@en': 90},
    },
    {
      'type': 'TTextos',
      'name': 'Textos1',
      'props': {
        'Lang': 'es',
        'Items': ['Cliente gravado.=Cliente guardado.'],
      },
    },
  ],
});

void main() {
  widgetTests();

  test('a chave de uma versão é a propriedade com a língua', () {
    expect(versionKey('Caption', 'en'), 'Caption@en');
  });

  test('as línguas do formulário: as das versões de textos traduzíveis e as dos TTextos', () {
    // (Width@en não conta: Width não é um texto traduzível)
    expect(languagesIn(_form()), ['en', 'es', 'fr']);
  });

  test('as versões de uma propriedade, sem a da língua do desenho', () {
    final btn = _form().children.first;
    expect(versionsOf(btn, 'Caption'), {'en': 'New'});
    expect(versionsOf(btn, 'Hint'), {'fr': 'Nouveau'});
    expect(versionsOf(btn, 'TextHint'), isEmpty);
  });

  test('os códigos de língua aceites', () {
    for (final ok in ['en', 'pt', 'pt_BR', 'fil']) {
      expect(languageCode.hasMatch(ok), isTrue, reason: ok);
    }
    for (final bad in ['EN', 'english', 'pt-BR', '', 'e']) {
      expect(languageCode.hasMatch(bad), isFalse, reason: bad);
    }
  });

  group('Items do TTextos', () {
    test('lê pares texto=tradução; a tradução pode ter "="; sem "=" é um texto por traduzir', () {
      expect(parseTextItems(['Olá=Hello', 'a=b=c', 'Sem tradução', '  ']), [
        (text: 'Olá', translation: 'Hello'),
        (text: 'a', translation: 'b=c'),
        (text: 'Sem tradução', translation: ''),
      ]);
    });

    test('escreve de volta as linhas, sem as que não têm texto', () {
      expect(
        formatTextItems([
          (text: 'Olá', translation: 'Hello'),
          (text: ' ', translation: 'x'),
          (text: 'Por traduzir', translation: ''),
        ]),
        ['Olá=Hello', 'Por traduzir='],
      );
    });

    test('ida e volta não perde nada', () {
      const lines = ['Cliente gravado.=Customer saved.', '{0} clientes={0} customers', 'x=a=b'];
      expect(formatTextItems(parseTextItems(lines)), lines);
    });

    test('avisa de um texto com "=" e de um texto repetido', () {
      final items = [
        (text: 'Olá', translation: 'Hello'),
        (text: 'Olá', translation: 'Hi'),
        (text: 'a=b', translation: 'c'),
      ];
      expect(textItemProblem(items, 0), isNull);
      expect(textItemProblem(items, 1), contains('acima'));
      expect(textItemProblem(items, 2), contains('"="'));
    });
  });
}

// O inspetor a sério: escolher a língua e editar a versão, e o editor dos Items do TTextos.
CompModel _uiForm() => CompModel.fromJson({
  'type': 'TForm',
  'name': 'Form1',
  'props': {'Caption': 'Clientes', 'Width': 480, 'Height': 320},
  'children': [
    {
      'type': 'TButton',
      'name': 'BtnNovo',
      'props': {'Left': 8, 'Top': 8, 'Width': 120, 'Height': 36, 'Caption': 'Novo', 'Caption@en': 'New'},
    },
    {
      'type': 'TTextos',
      'name': 'Textos1',
      'props': {
        'Left': 200,
        'Top': 8,
        'Lang': 'en',
        'Items': ['Cliente gravado.=Customer saved.'],
      },
    },
  ],
});

Future<StudioController> _ide(WidgetTester tester) async {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
    (root: _uiForm(), code: initialUserUnit('Form1')),
  ]);
  tester.view.physicalSize = const Size(1440, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
  await tester.pumpAndSettle();
  return ctl;
}

void widgetTests() {
  testWidgets('inspetor: "Textos em:" escolhe a língua e a linha do Caption edita a versão', (tester) async {
    final ctl = await _ide(tester);
    final btn = ctl.active!.root.find('BtnNovo')!;
    ctl.select(btn);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('inspector-lang')), findsOneWidget);
    expect(find.textContaining('en: New'), findsNothing, reason: 'o rodapé só mostra as versões da linha ativa');

    await tester.tap(find.byKey(const ValueKey('inspector-lang-select')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('en').last);
    await tester.pumpAndSettle();
    expect(find.text('Caption · en'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'New'), findsWidgets);

    await tester.enterText(find.widgetWithText(TextField, 'New').first, 'Add');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(btn.props['Caption@en'], 'Add');
    expect(btn.props['Caption'], 'Novo', reason: 'o texto do desenho não muda');
    expect(tester.takeException(), isNull);
  });

  testWidgets('editor do TTextos: duas colunas, nova linha e o "=" no texto é recusado', (tester) async {
    await _ide(tester);
    final ctx = tester.element(find.byType(StudioPage));
    final result = showTextItemsEditor(ctx, 'Textos1.Items', 'en', ['Cliente gravado.=Customer saved.']);
    await tester.pumpAndSettle();
    expect(find.text('Tradução (en)'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Customer saved.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('textos-nova-linha')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('textos-texto-1')), 'a=b');
    await tester.pumpAndSettle();
    expect(find.textContaining('não pode ter "="'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('textos-texto-1')), '{0} clientes');
    await tester.enterText(find.byKey(const ValueKey('textos-traducao-1')), '{0} customers');
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(await result, ['Cliente gravado.=Customer saved.', '{0} clientes={0} customers']);
  });
}
