// TEdit com ícones: PrefixIcon e SuffixIcon (o prefixIcon e o suffixIcon do Flutter), OnSuffixClick
// (o ícone do fim passa a botão) e PasswordToggle (o olho que mostra ou esconde a palavra-passe).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _side(WidgetTester tester, TEdit edit, Widget reference) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 300;
  f
      .add(
        TFlowPanel()
          ..alignItems = TFlowAlign.faStart
          ..padding = 0
          ..gap = 0
          ..setBounds(0, 0, 400, 300),
      )
      .add(edit..setBounds(0, 0, 300, 40));
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 300, child: TFormView(form: f)),
          Builder(
            builder: (context) => Theme(
              data: Theme.of(context)
                  .copyWith(visualDensity: VisualDensity.standard, materialTapTargetSize: MaterialTapTargetSize.padded),
              child: Material(child: SizedBox(width: 300, child: reference)),
            ),
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('com FlutterMetrics: o TextField do Flutter com prefixIcon e suffixIcon', (tester) async {
    final e = TEdit()
      ..textHint = 'Pesquisar'
      ..flutterMetrics = true
      ..prefixIcon = Icons.search
      ..suffixIcon = Icons.clear;
    await _side(
      tester,
      e,
      const TextField(
        decoration: InputDecoration(
          hintText: 'Pesquisar',
          prefixIcon: Icon(Icons.search),
          suffixIcon: Icon(Icons.clear),
        ),
      ),
    );
    expect(tester.getSize(find.byType(TextField).at(0)), tester.getSize(find.byType(TextField).at(1)));
    for (final icon in [Icons.search, Icons.clear]) {
      final a = tester.getRect(find.byIcon(icon).at(0)), b = tester.getRect(find.byIcon(icon).at(1));
      expect(a.left, b.left, reason: '$icon');
      expect(a.size, b.size, reason: '$icon');
    }
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('OnSuffixClick: o ícone do fim passa a botão e corre o evento', (tester) async {
    var n = 0;
    final e = TEdit()
      ..text = 'abc'
      ..suffixIcon = Icons.clear
      ..onSuffixClick = (s) {
        n++;
        (s as TEdit).clear();
      };
    await _side(tester, e, const SizedBox());
    expect(find.byType(IconButton), findsOneWidget);
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(n, 1);
    expect(e.text, '');
  });

  testWidgets('PasswordToggle: o olho mostra e esconde a palavra-passe', (tester) async {
    final e = TEdit()
      ..text = 'segredo'
      ..password = true
      ..passwordToggle = true
      ..suffixIcon = Icons.clear; // o olho ganha ao SuffixIcon
    await _side(tester, e, const SizedBox());
    EditableText editable() => tester.widget<EditableText>(find.byType(EditableText));
    expect(editable().obscureText, isTrue);
    expect(find.byIcon(Icons.visibility), findsOneWidget);
    expect(find.byIcon(Icons.clear), findsNothing);
    await tester.tap(find.byIcon(Icons.visibility));
    await tester.pumpAndSettle();
    expect(editable().obscureText, isFalse);
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
    expect(e.password, isTrue); // a propriedade não muda: só o que se vê
    await tester.tap(find.byIcon(Icons.visibility_off));
    await tester.pumpAndSettle();
    expect(editable().obscureText, isTrue);
  });

  testWidgets('PasswordToggle sem Password: não há olho', (tester) async {
    await _side(tester, TEdit()..passwordToggle = true, const SizedBox());
    expect(find.byIcon(Icons.visibility), findsNothing);
  });

  testWidgets('sem as propriedades: o campo de sempre, sem ícones e com a mesma altura', (tester) async {
    final e = TEdit()..textHint = 'Nome';
    await _side(tester, e, const SizedBox());
    final h = tester.getSize(find.byType(TextField)).height;
    expect(find.byType(Icon), findsNothing);
    e.prefixIcon = Icons.person;
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.person), findsOneWidget);
    // No campo denso o ícone não o faz crescer.
    expect(tester.getSize(find.byType(TextField)).height, h);
  });

  test('código gerado: sem as propriedades fica igual; com elas, uma linha cada', () {
    CompModel form(Map<String, Object?> props, [Map<String, String> events = const {}]) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TEdit', name: 'Edit1')..props.addAll(props);
      c.events.addAll(events);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(generateFormBase(form({'PrefixIcon': '', 'SuffixIcon': '', 'PasswordToggle': false})), plain);
    final on = generateFormBase(
      form(
        {'PrefixIcon': 'search', 'SuffixIcon': 'clear', 'PasswordToggle': true},
        {'OnSuffixClick': 'edit1SuffixClick'},
      ),
    );
    for (final l in [
      '..prefixIcon = Icons.search',
      '..suffixIcon = Icons.clear',
      '..passwordToggle = true',
      'edit1.onSuffixClick = edit1SuffixClick;',
    ]) {
      expect(on, contains(l), reason: l);
    }
  });

  test('metadados e ajuda', () {
    final m = radMeta['TEdit']!;
    expect(m.prop('PrefixIcon')!.def, '');
    expect(m.prop('SuffixIcon')!.def, '');
    expect(m.prop('PasswordToggle')!.def, false);
    expect(m.events, contains('OnSuffixClick'));
    for (final k in ['PrefixIcon', 'SuffixIcon', 'PasswordToggle']) {
      expect(propHelp('TEdit', k, lang: 'pt'), isNotNull, reason: k);
      expect(propHelp('TEdit', k, lang: 'en'), isNotNull, reason: k);
    }
    expect(eventHelp('TEdit', 'OnSuffixClick', lang: 'pt'), contains('SuffixIcon'));
    expect(eventHelp('TEdit', 'OnSuffixClick', lang: 'en'), contains('SuffixIcon'));
  });
}
