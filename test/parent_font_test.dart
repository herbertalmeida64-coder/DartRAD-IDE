// ParentFont no TLabel e no TIcon (DECISÃO do Líder, 08/12/2026), à maneira da VCL: com ParentFont, o
// rótulo herda a letra do DefaultTextStyle à volta (o que um widget do Flutter passa aos filhos, como o
// ListTile ou o AppBar) e o ícone a cor e o tamanho do IconTheme. As partes da letra escritas no
// componente (um valor diferente da omissão) continuam a mandar. Por omissão False: um formulário que
// já existe fica exatamente como está.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/designer.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _pai = TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Color(0xFFAA0000), fontFamily: 'Pai');

/// [c] desenhado dentro de um DefaultTextStyle e de um IconTheme conhecidos.
Future<void> _dentro(WidgetTester tester, TControl c) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Material(
        child: DefaultTextStyle(
          style: _pai,
          child: IconTheme(
            data: const IconThemeData(size: 40, color: Color(0xFF00AA00)),
            child: Center(child: SizedBox(width: 300, height: 60, child: Builder(builder: c.build))),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

TextStyle _estilo(WidgetTester tester, String text) =>
    tester.widget<RichText>(find.descendant(of: find.text(text), matching: find.byType(RichText)).first).text.style!;

IconThemeData _icone(WidgetTester tester) {
  final el = find.byType(Icon).evaluate().single;
  final icon = el.widget as Icon;
  final theme = IconTheme.of(el);
  return IconThemeData(size: icon.size ?? theme.size, color: icon.color ?? theme.color);
}

void main() {
  group('TLabel', () {
    testWidgets('por omissão (False): fica como sempre, com a letra dele e não a do pai', (tester) async {
      final l = TLabel()..caption = 'Olá';
      expect(l.parentFont, isFalse);
      await _dentro(tester, l);
      final s = _estilo(tester, 'Olá');
      expect(s.fontSize, 14);
      expect(s.fontWeight, FontWeight.normal);
    });

    testWidgets('ParentFont: herda o tamanho, o peso, a cor e a família do DefaultTextStyle', (tester) async {
      await _dentro(tester, TLabel()
        ..caption = 'Olá'
        ..parentFont = true);
      final s = _estilo(tester, 'Olá');
      expect(s.fontSize, 22);
      expect(s.fontWeight, FontWeight.w600);
      expect(s.color, const Color(0xFFAA0000));
      expect(s.fontFamily, 'Pai');
    });

    testWidgets('ParentFont: as partes escritas no componente continuam a mandar', (tester) async {
      await _dentro(tester, TLabel()
        ..caption = 'Olá'
        ..parentFont = true
        ..fontColor = const Color(0xFF0000AA)
        ..fontItalic = true);
      final s = _estilo(tester, 'Olá');
      expect(s.color, const Color(0xFF0000AA));
      expect(s.fontStyle, FontStyle.italic);
      expect(s.fontSize, 22, reason: 'o tamanho não foi escrito: vem do pai');
      expect(s.fontWeight, FontWeight.w600);

      await _dentro(tester, TLabel()
        ..caption = 'Dois'
        ..parentFont = true
        ..fontSize = 18
        ..fontBold = true);
      final d = _estilo(tester, 'Dois');
      expect(d.fontSize, 18);
      expect(d.fontWeight, FontWeight.bold);
      expect(d.fontFamily, 'Pai');
    });

    testWidgets('ParentFont: a família, o peso e o espaçamento escritos mandam', (tester) async {
      await _dentro(tester, TLabel()
        ..caption = 'Olá'
        ..parentFont = true
        ..fontName = 'Minha'
        ..fontWeight = 300
        ..fontLetterSpacing = 1.5);
      final s = _estilo(tester, 'Olá');
      expect(s.fontFamily, 'Minha');
      expect(s.fontWeight, FontWeight.w300);
      expect(s.letterSpacing, 1.5);
      expect(s.fontSize, 22);
    });

    testWidgets('limitação documentada: um Font.Size de 14 escrito conta como não escrito', (tester) async {
      await _dentro(tester, TLabel()
        ..caption = 'Olá'
        ..parentFont = true
        ..fontSize = 14);
      expect(_estilo(tester, 'Olá').fontSize, 22);
    });

    testWidgets('ParentFont: a altura da linha escrita calcula-se com o tamanho herdado', (tester) async {
      await _dentro(tester, TLabel()
        ..caption = 'Olá'
        ..parentFont = true
        ..fontLineHeight = 33);
      expect(_estilo(tester, 'Olá').height, closeTo(33 / 22, 1e-9));
    });
  });

  group('TIcon', () {
    testWidgets('por omissão (False): o tamanho dele (24), a cor do IconTheme como sempre', (tester) async {
      final i = TIcon();
      expect(i.parentFont, isFalse);
      await _dentro(tester, i);
      expect(_icone(tester).size, 24);
    });

    testWidgets('ParentFont: o tamanho e a cor do IconTheme; os escritos continuam a mandar', (tester) async {
      await _dentro(tester, TIcon()..parentFont = true);
      expect(_icone(tester).size, 40);
      expect(_icone(tester).color, const Color(0xFF00AA00));
      await _dentro(tester, TIcon()
        ..parentFont = true
        ..iconSize = 30
        ..iconColor = const Color(0xFF0000AA));
      expect(_icone(tester).size, 30);
      expect(_icone(tester).color, const Color(0xFF0000AA));
    });

    testWidgets('limitação documentada: um IconSize de 24 escrito conta como não escrito', (tester) async {
      await _dentro(tester, TIcon()
        ..parentFont = true
        ..iconSize = 24);
      expect(_icone(tester).size, 40);
    });
  });

  group('IDE', () {
    test('no registo, por omissão False, com ajuda nas duas línguas', () {
      for (final t in ['TLabel', 'TIcon']) {
        final pd = radMeta[t]!.prop('ParentFont')!;
        expect(pd.type, PType.boolean, reason: t);
        expect(pd.def, false, reason: t);
        expect(propHelp(t, 'ParentFont', lang: 'pt'), isNotEmpty, reason: t);
        expect(propHelp(t, 'ParentFont', lang: 'en'), isNotEmpty, reason: t);
      }
    });

    test('grava-se só quando True: o código gerado e o .rform de antes ficam iguais', () {
      CompModel form(Map<String, Object?> props) {
        final f = newFormModel('Form1');
        final c = CompModel(type: 'TLabel', name: 'Label1')..props.addAll({'Caption': 'Olá', ...props});
        f.children.add(c);
        c.parent = f;
        return f;
      }

      final antes = form({});
      expect(generateFormBase(antes), isNot(contains('parentFont')));
      expect(encodeForm(antes), isNot(contains('ParentFont')));
      expect(generateFormBase(form({'ParentFont': false})), generateFormBase(antes));
      expect(generateFormBase(form({'ParentFont': true})), contains('..parentFont = true'));
    });

    test('TIcon: também só com True no código gerado e no .rform', () {
      CompModel form(Map<String, Object?> props) {
        final f = newFormModel('Form1');
        final c = CompModel(type: 'TIcon', name: 'Icon1')..props.addAll(props);
        f.children.add(c);
        c.parent = f;
        return f;
      }

      final antes = form({});
      expect(generateFormBase(antes), isNot(contains('parentFont')));
      expect(encodeForm(antes), isNot(contains('ParentFont')));
      expect(generateFormBase(form({'ParentFont': false})), generateFormBase(antes));
      expect(generateFormBase(form({'ParentFont': true})), contains('..parentFont = true'));
    });

    testWidgets('o designer mostra o mesmo que a app: o espelho recebe o ParentFont', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
      await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
      await tester.pumpAndSettle();
      final d = ctl.active!;
      final m = ctl.addComponent('TLabel', d.root, const Offset(40, 40))!;
      ctl.setProp(m, m.meta.prop('Caption')!, 'Herdado');
      ctl.setProp(m, m.meta.prop('ParentFont')!, true);
      await tester.pumpAndSettle();
      final rt = d.mirror[m]! as TLabel;
      expect(rt.parentFont, isTrue);
      // No designer, como na app: o rótulo não fixa o tamanho (vem do DefaultTextStyle à volta)...
      final text = find.descendant(of: find.byType(DesignSurface), matching: find.text('Herdado'));
      expect(tester.widget<Text>(text).style!.fontSize, isNull);
      // ...e sem ParentFont volta a fixá-lo (14), como sempre.
      ctl.setProp(m, m.meta.prop('ParentFont')!, false);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(text).style!.fontSize, 14);
    });
  });
}
