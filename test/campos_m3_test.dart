// Campos com as medidas do Material 3 (m4-importador-1-1-2): o TEdit e o TMemo com FlutterMetrics,
// moldura (Outlined), fundo (Filled), raio dos cantos e margem interior; e o avatar com ícone do
// TListTile. Os casos do banco: ApiKey (moldura de raio 14 e margem 15), FormWidgetsDemo (campo
// cheio com rótulo; descrição de 5 linhas com moldura) e More (CircleAvatar com um Icon).
// Sem as propriedades novas, tudo fica como era.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Põe [control] num TFlowPanel e, por baixo, o widget do Flutter [reference] no mesmo tema, com a
/// densidade e a área de toque de uma app Flutter sem tema próprio.
Future<void> _side(WidgetTester tester, TControl control, Widget reference) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 400;
  f
      .add(
        TFlowPanel()
          ..alignItems = TFlowAlign.faStart
          ..padding = 0
          ..gap = 0
          ..setBounds(0, 0, 400, 400),
      )
      .add(control);
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 400, child: TFormView(form: f)),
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

InputDecoration _decoration(WidgetTester tester, int index) =>
    tester.widget<TextField>(find.byType(TextField).at(index)).decoration!;

void main() {
  group('TEdit', () {
    testWidgets('sem as propriedades novas: como era (sublinhado, sem fundo)', (tester) async {
      await _side(tester, TEdit()..flutterMetrics = true..setBounds(0, 0, 300, 40), const SizedBox());
      final d = _decoration(tester, 0);
      expect(d.border, isNull);
      expect(d.filled, isNull);
      expect(d.contentPadding, isNull);
    });

    testWidgets('ApiKey: moldura de raio 14 e margem 15, do tamanho do TextField do Flutter', (tester) async {
      final e = TEdit()
        ..flutterMetrics = true
        ..outlined = true
        ..borderRadius = 14
        ..contentPadding = 15
        ..textHint = 'Enter your API key'
        ..setBounds(0, 0, 300, 40);
      await _side(
        tester,
        e,
        const SizedBox(
          width: 300,
          child: TextField(
            decoration: InputDecoration(
              contentPadding: EdgeInsets.all(15),
              hintText: 'Enter your API key',
              border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
            ),
          ),
        ),
      );
      final d = _decoration(tester, 0);
      expect(d.border, isA<OutlineInputBorder>());
      expect((d.border! as OutlineInputBorder).borderRadius, const BorderRadius.all(Radius.circular(14)));
      expect(d.contentPadding, const EdgeInsets.all(15));
      expect(tester.getSize(find.byType(TextField).at(0)), tester.getSize(find.byType(TextField).at(1)));
    });

    testWidgets('FormWidgetsDemo: campo cheio (Filled) com rótulo e dica, do tamanho do Flutter', (tester) async {
      final e = TEdit()
        ..flutterMetrics = true
        ..filled = true
        ..labelText = 'Title'
        ..textHint = 'Enter a title...'
        ..setBounds(0, 0, 300, 40);
      await _side(
        tester,
        e,
        const SizedBox(
          width: 300,
          child: TextField(
            decoration: InputDecoration(filled: true, hintText: 'Enter a title...', labelText: 'Title'),
          ),
        ),
      );
      expect(_decoration(tester, 0).filled, isTrue);
      expect(tester.getSize(find.byType(TextField).at(0)), tester.getSize(find.byType(TextField).at(1)));
    });

    testWidgets('moldura sem raio dado: o do Flutter (4)', (tester) async {
      await _side(
        tester,
        TEdit()
          ..flutterMetrics = true
          ..outlined = true
          ..setBounds(0, 0, 300, 40),
        const SizedBox(),
      );
      final b = _decoration(tester, 0).border! as OutlineInputBorder;
      expect(b.borderRadius, const BorderRadius.all(Radius.circular(4)));
    });
  });

  group('TMemo', () {
    testWidgets('sem FlutterMetrics: o campo denso de sempre', (tester) async {
      await _side(tester, TMemo()..setBounds(0, 0, 300, 120), const SizedBox());
      expect(_decoration(tester, 0).isDense, isTrue);
    });

    testWidgets('FormWidgetsDemo: descrição de 5 linhas, moldura e fundo, do tamanho do Flutter', (tester) async {
      final m = TMemo()
        ..flutterMetrics = true
        ..outlined = true
        ..filled = true
        ..labelText = 'Description'
        ..textHint = 'Enter a description...'
        ..autoSize = true
        ..minLines = 5
        ..maxLines = 5
        ..setBounds(0, 0, 300, 120);
      await _side(
        tester,
        m,
        const SizedBox(
          width: 300,
          child: TextField(
            maxLines: 5,
            decoration: InputDecoration(
              border: OutlineInputBorder(),
              filled: true,
              hintText: 'Enter a description...',
              labelText: 'Description',
            ),
          ),
        ),
      );
      final d = _decoration(tester, 0);
      expect(d.border, isA<OutlineInputBorder>());
      expect(d.filled, isTrue);
      expect(d.isDense, isNot(isTrue));
      expect(tester.getSize(find.byType(TextField).at(0)), tester.getSize(find.byType(TextField).at(1)));
    });
  });

  group('casos que faltavam (revisão)', () {
    testWidgets('TMemo de altura fixa (expands) com moldura e rótulo: do tamanho do Flutter', (tester) async {
      await _side(
        tester,
        TMemo()
          ..flutterMetrics = true
          ..outlined = true
          ..labelText = 'Notas'
          ..setBounds(0, 0, 300, 120),
        const SizedBox(
          width: 300,
          height: 120,
          child: TextField(
            expands: true,
            maxLines: null,
            textAlignVertical: TextAlignVertical.top,
            decoration: InputDecoration(border: OutlineInputBorder(), labelText: 'Notas'),
          ),
        ),
      );
      expect(_decoration(tester, 0).border, isA<OutlineInputBorder>());
      expect(tester.getSize(find.byType(TextField).at(0)), tester.getSize(find.byType(TextField).at(1)));
    });

    testWidgets('TEdit com FlutterMetrics: o erro, a ajuda e a Color continuam como eram', (tester) async {
      await _side(
        tester,
        TEdit()
          ..flutterMetrics = true
          ..errorText = 'Obrigatório'
          ..helperText = 'O nome completo'
          ..color = const Color(0xFFEEEEEE)
          ..setBounds(0, 0, 300, 40),
        const SizedBox(),
      );
      final d = _decoration(tester, 0);
      expect(d.errorText, 'Obrigatório');
      expect(d.helperText, 'O nome completo');
      expect(d.helperMaxLines, 3);
      expect(d.errorMaxLines, 3);
      expect(d.filled, isTrue);
      expect(d.fillColor, const Color(0xFFEEEEEE));
      expect(d.border, isNull);
    });

    testWidgets('AvatarIcon com AvatarText: fica o texto', (tester) async {
      await _side(
        tester,
        TListTile()
          ..caption = 'Ana'
          ..avatarText = 'A'
          ..avatarIcon = Icons.person
          ..setBounds(0, 0, 400, 56),
        const SizedBox(),
      );
      final avatar = find.byType(CircleAvatar);
      expect(find.descendant(of: avatar, matching: find.text('A')), findsOneWidget);
      expect(find.descendant(of: avatar, matching: find.byIcon(Icons.person)), findsNothing);
    });

    testWidgets('TMemo com MaxLength: o contador só com ShowCounter (como o TEdit)', (tester) async {
      final m = TMemo()
        ..flutterMetrics = true
        ..maxLength = 200
        ..setBounds(0, 0, 300, 120);
      await _side(tester, m, const SizedBox());
      expect(find.text('0/200'), findsNothing);
      m.showCounter = true;
      await tester.pumpAndSettle();
      expect(find.text('0/200'), findsOneWidget);
      m.flutterMetrics = false;
      await tester.pumpAndSettle();
      expect(find.text('0/200'), findsOneWidget, reason: 'também no campo denso');
      m
        ..maxLength = 0
        ..flutterMetrics = true;
      await tester.pumpAndSettle();
      expect(find.textContaining('/'), findsNothing, reason: 'sem MaxLength não há contador');
    });

    test('ShowCounter do TMemo: metadados e ajuda', () {
      expect(radMeta['TMemo']!.prop('ShowCounter')!.def, false);
      expect(propHelp('TMemo', 'ShowCounter', lang: 'pt'), contains('contador'));
      expect(propHelp('TMemo', 'ShowCounter', lang: 'en'), contains('counter'));
    });
  });

  group('a letra (o bodyLarge do M3, 16, e não os 14 do campo denso)', () {
    double fontOf(WidgetTester tester, int index) =>
        tester.widget<EditableText>(find.byType(EditableText).at(index)).style.fontSize!;

    testWidgets('TEdit com FlutterMetrics e sem letra mudada: a do TextField do Flutter', (tester) async {
      await _side(
        tester,
        TEdit()
          ..flutterMetrics = true
          ..outlined = true
          ..setBounds(0, 0, 300, 40),
        const SizedBox(width: 300, child: TextField(decoration: InputDecoration(border: OutlineInputBorder()))),
      );
      expect(fontOf(tester, 0), fontOf(tester, 1));
      expect(fontOf(tester, 0), 16);
    });

    testWidgets('TMemo com FlutterMetrics e sem letra mudada: a do TextField do Flutter', (tester) async {
      await _side(
        tester,
        TMemo()
          ..flutterMetrics = true
          ..setBounds(0, 0, 300, 120),
        const SizedBox(width: 300, child: TextField(maxLines: 5)),
      );
      expect(fontOf(tester, 0), fontOf(tester, 1));
    });

    testWidgets('com a letra mudada no componente: fica a do componente', (tester) async {
      await _side(
        tester,
        TMemo()
          ..flutterMetrics = true
          ..fontSize = 14
          ..setBounds(0, 0, 300, 120),
        const SizedBox(),
      );
      expect(fontOf(tester, 0), 14);
    });
  });

  group('TListTile', () {
    testWidgets('More: avatar com ícone, do tamanho do ListTile do Flutter', (tester) async {
      final t = TListTile()
        ..caption = 'Clientes'
        ..subtitle = 'Contactos e histórico'
        ..avatarIcon = Icons.people
        ..setBounds(0, 0, 400, 72);
      await _side(
        tester,
        t,
        const SizedBox(
          width: 400,
          child: ListTile(
            leading: CircleAvatar(child: Icon(Icons.people)),
            title: Text('Clientes'),
            subtitle: Text('Contactos e histórico'),
          ),
        ),
      );
      final avatar = find.byType(CircleAvatar).first;
      expect(find.descendant(of: avatar, matching: find.byIcon(Icons.people)), findsOneWidget);
      expect(tester.getSize(find.byType(ListTile).at(0)), tester.getSize(find.byType(ListTile).at(1)));
    });

    testWidgets('sem AvatarIcon: como era (o Icon, sem avatar)', (tester) async {
      await _side(
        tester,
        TListTile()
          ..caption = 'Clientes'
          ..icon = Icons.people
          ..setBounds(0, 0, 400, 56),
        const SizedBox(),
      );
      expect(find.byType(CircleAvatar), findsNothing);
      expect(find.byIcon(Icons.people), findsOneWidget);
    });
  });

  test('código gerado: sem as propriedades fica igual; com elas, uma linha cada', () {
    String gen(String type, Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: type, name: 'C1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return generateFormBase(f);
    }

    for (final type in ['TEdit', 'TMemo']) {
      final plain = gen(type, {});
      expect(gen(type, {'Outlined': false, 'Filled': false, 'BorderRadius': -1, 'ContentPadding': -1}), plain);
      final on = gen(type, {'FlutterMetrics': true, 'Outlined': true, 'Filled': true, 'BorderRadius': 14, 'ContentPadding': 15});
      expect(on, contains('..outlined = true'));
      expect(on, contains('..filled = true'));
      expect(on, contains('..borderRadius = 14'));
      expect(on, contains('..contentPadding = 15'));
    }
    expect(gen('TListTile', {'AvatarIcon': ''}), gen('TListTile', {}));
    expect(gen('TListTile', {'AvatarIcon': 'people'}), contains('..avatarIcon = Icons.people'));
  });

  test('metadados e ajuda (pt e en)', () {
    for (final type in ['TEdit', 'TMemo']) {
      expect(radMeta[type]!.prop('Outlined')!.def, false);
      expect(radMeta[type]!.prop('Filled')!.def, false);
      expect(radMeta[type]!.prop('BorderRadius')!.def, -1);
      expect(radMeta[type]!.prop('ContentPadding')!.def, -1);
      for (final prop in ['Outlined', 'Filled', 'BorderRadius', 'ContentPadding']) {
        expect(propHelp(type, prop, lang: 'pt'), isNotEmpty, reason: '$type.$prop pt');
        expect(propHelp(type, prop, lang: 'en'), isNotEmpty, reason: '$type.$prop en');
      }
    }
    expect(radMeta['TMemo']!.prop('FlutterMetrics')!.def, false);
    expect(radMeta['TListTile']!.prop('AvatarIcon')!.def, '');
    expect(propHelp('TListTile', 'AvatarIcon', lang: 'pt'), contains('ícone'));
    expect(propHelp('TListTile', 'AvatarIcon', lang: 'en'), contains('icon'));
  });
}
