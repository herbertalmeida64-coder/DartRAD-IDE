// TEdit com texto de ajuda (HelperText) e contador do MaxLength (ShowCounter): com FlutterMetrics
// fica com a altura do TextField do Flutter com a mesma decoração; sem ShowCounter fica como era.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Põe [control] num TFlowPanel e, por baixo, o widget do Flutter [reference] sem tema próprio.
Future<void> _side(WidgetTester tester, TControl control, Widget reference) async {
  tester.view.physicalSize = const Size(400, 700);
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
      .add(control);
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
              child: Material(
                child: Align(alignment: Alignment.topLeft, child: reference),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Size _ours(WidgetTester tester) => tester.getSize(find.byType(TextField).at(0));
Size _theirs(WidgetTester tester) => tester.getSize(find.byType(TextField).at(1));

void main() {
  testWidgets('FlutterMetrics com HelperText: a altura do TextField com helperText (76 px)', (tester) async {
    final e = TEdit()
      ..labelText = 'Senha'
      ..helperText = 'Mínimo de 8 caracteres'
      ..flutterMetrics = true
      ..setBounds(0, 0, 300, 40);
    await _side(
      tester,
      e,
      const SizedBox(
        width: 300,
        child: TextField(
          decoration: InputDecoration(labelText: 'Senha', helperText: 'Mínimo de 8 caracteres'),
        ),
      ),
    );
    expect(find.text('Mínimo de 8 caracteres'), findsNWidgets(2));
    expect(_ours(tester).height, _theirs(tester).height);
    expect(_ours(tester).height, 76);
  });

  testWidgets('FlutterMetrics com MaxLength e ShowCounter: o contador "0/120" e a altura do Flutter', (tester) async {
    final e = TEdit()
      ..labelText = 'Equipe'
      ..maxLength = 120
      ..showCounter = true
      ..flutterMetrics = true
      ..setBounds(0, 0, 300, 40);
    await _side(
      tester,
      e,
      const SizedBox(
        width: 300,
        child: TextField(maxLength: 120, decoration: InputDecoration(labelText: 'Equipe')),
      ),
    );
    expect(find.text('0/120'), findsNWidgets(2));
    expect(_ours(tester).height, _theirs(tester).height);
    expect(_ours(tester).height, 76);
    await tester.enterText(find.byType(TextField).at(0), 'Azul');
    await tester.pump();
    expect(find.text('4/120'), findsOneWidget);
  });

  testWidgets('FlutterMetrics: um HelperText comprido parte em várias linhas (até 3), como na Senha da Tenda', (
    tester,
  ) async {
    const help = 'Mínimo 12 caracteres. Uma frase fácil de lembrar é melhor do que uma palavra difícil.';
    final e = TEdit()
      ..labelText = 'Nova senha'
      ..helperText = help
      ..password = true
      ..flutterMetrics = true
      ..setBounds(0, 0, 300, 40);
    await _side(
      tester,
      e,
      const SizedBox(
        width: 300,
        child: TextField(
          obscureText: true,
          decoration: InputDecoration(labelText: 'Nova senha', helperText: help, helperMaxLines: 3),
        ),
      ),
    );
    final ours = tester.renderObject<RenderParagraph>(find.text(help).at(0));
    final line = ours.getFullHeightForCaret(const TextPosition(offset: 0));
    expect(tester.getSize(find.text(help).at(0)).height, greaterThan(line * 1.5), reason: 'mais de uma linha');
    final theirs = tester.renderObject<RenderParagraph>(find.text(help).at(1));
    expect(ours.didExceedMaxLines, theirs.didExceedMaxLines, reason: 'as mesmas linhas (3 no máximo)');
    expect(tester.getSize(find.text(help).at(0)), tester.getSize(find.text(help).at(1)));
    expect(_ours(tester).height, _theirs(tester).height);
  });

  testWidgets('MaxLength sem ShowCounter: o limite conta mas o contador não aparece (como era)', (tester) async {
    final e = TEdit()
      ..labelText = 'Equipe'
      ..maxLength = 3
      ..flutterMetrics = true
      ..setBounds(0, 0, 300, 40);
    await _side(
      tester,
      e,
      const SizedBox(
        width: 300,
        child: TextField(decoration: InputDecoration(labelText: 'Equipe')),
      ),
    );
    expect(find.text('0/3'), findsNothing);
    expect(_ours(tester).height, _theirs(tester).height);
    await tester.enterText(find.byType(TextField).at(0), 'Azulão');
    expect(e.text, 'Azu');
  });

  testWidgets('ShowCounter também no campo denso (sem FlutterMetrics); sem MaxLength não há contador', (tester) async {
    final e = TEdit()
      ..maxLength = 10
      ..showCounter = true
      ..autoSize = true
      ..setBounds(0, 0, 300, 32);
    await _side(tester, e, const SizedBox());
    expect(find.text('0/10'), findsOneWidget);
    final none = TEdit()
      ..showCounter = true
      ..setBounds(0, 0, 300, 32);
    await _side(tester, none, const SizedBox());
    expect(find.textContaining('/'), findsNothing);
  });

  test('ShowCounter: no inspetor, com ajuda nas duas línguas; o .rform e o código não mudam sem ele', () {
    expect(radMeta['TEdit']!.prop('ShowCounter')!.def, false);
    expect(propHelp('TEdit', 'ShowCounter', lang: 'pt'), contains('0/120'));
    expect(propHelp('TEdit', 'ShowCounter', lang: 'en'), contains('0/120'));
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TEdit', name: 'C1')..props.addAll({'MaxLength': 120, ...props});
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(plain, isNot(contains('showCounter')));
    expect(generateFormBase(form({'ShowCounter': false})), plain);
    expect(generateFormBase(form({'ShowCounter': true})), contains('..showCounter = true'));
  });
}
