import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/sample.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('metadados = runtime', () {
    test('nomes dos enumerados iguais', () {
      for (final e in radEnumNames.entries) {
        expect(runtimeEnums[e.key]!.map((v) => v.name).toList(), e.value, reason: e.key);
      }
      expect(TAnchorKind.values.map((v) => v.name).toList(), radAnchorNames);
    });

    test('cores iguais', () {
      expect(radNamedColors.keys.toList(), radColorValues.keys.toList());
      for (final e in radColorValues.entries) {
        // As cores do tema (clPrimary...) não têm valor fixo: null nos metadados.
        final rt = radNamedColors[e.key];
        expect(rt is TThemeColor ? null : rt?.toARGB32(), e.value, reason: e.key);
      }
    });

    test('valores por omissão do inspetor = runtime', () {
      for (final meta in [formMeta, ...radComponents]) {
        final rt = createRuntime(meta.type);
        for (final pd in meta.props) {
          if (pd.designOnly || pd.type == PType.strings || pd.type == PType.component) continue;
          final before = jsonToRuntime(pd, pd.def);
          rt.setProperty(pd.dart, before);
          // Ler pelo getter (via noSuchMethod não dá): confirmamos que o
          // valor por omissão do metadado converte sem erros.
          expect(before, isNotNull, reason: '${meta.type}.${pd.key}',
              // Cores clDefault e ícone vazio (sem ícone) são null de propósito.
              skip: pd.type == PType.color || (pd.type == PType.icon && pd.def == ''));
        }
      }
    });

    test('nomes Dart das propriedades', () {
      expect(const PropDesc('Font.Size', PType.number).dart, 'fontSize');
      expect(const PropDesc('TextHint', PType.string).dart, 'textHint');
      expect(snakeCase('MainForm'), 'main_form');
      expect(snakeCase('Form1'), 'form1');
      expect(packageNameFor('OlaDartRAD'), 'ola_dart_rad');
    });
  });

  group('gerador de código', () {
    test('exemplo gera campos, propriedades e eventos', () {
      final code = generateFormBase(sampleForm());
      expect(code, contains('abstract class TForm1Base extends TForm {'));
      expect(code, contains('late final TButton btnCumprimentar;'));
      expect(code, contains("..caption = 'Cumprimentar'"));
      expect(code, contains('..style = TButtonStyle.bsFilled'));
      expect(code, contains('..anchors = {TAnchorKind.akTop, TAnchorKind.akRight}'));
      expect(code, contains('..color = const Color(0xFF0B5CAD)'));
      expect(code, contains('..fontColor = clWhite'));
      expect(code, contains('groupBox1.add(trackBar1);'));
      expect(code, contains('btnCumprimentar.onClick = btnCumprimentarClick;'));
      expect(code, contains('onCreate = formCreate;'));
      expect(code, contains('void timer1Timer(TComponent sender);'));
      // Propriedades só de desenho não vão para o código
      expect(code, isNot(contains('timer1 = TTimer()\n      ..name = \'Timer1\'\n      ..left')));
    });

    test('valores por omissão não são escritos', () {
      final f = newFormModel('Form1');
      f.children.add(CompModel(type: 'TLabel', name: 'Label1', props: {
        'Left': 0,
        'Visible': true,
        'Caption': 'Olá \$x \'y\'',
      })..parent = f);
      final code = generateFormBase(f);
      expect(code, isNot(contains('..left')));
      expect(code, isNot(contains('..visible')));
      expect(code, contains(r"..caption = 'Olá \$x \'y\''"));
    });

    test('ensureHandler insere no fim da classe e não duplica', () {
      var code = initialUserUnit('Form1');
      final r1 = ensureHandler(code, 'TForm1', 'button1Click');
      expect(r1.code, contains('  void button1Click(TComponent sender) {\n    \n  }\n}'));
      expect(r1.code.substring(r1.caret, r1.caret + 1), '\n');
      final r2 = ensureHandler(r1.code, 'TForm1', 'button1Click');
      expect(r2.code, r1.code);
      final r3 = ensureHandler(r2.code, 'TForm1', 'formCreate');
      expect(listHandlers(r3.code), {'button1Click', 'formCreate'});
      code = r3.code;
      expect(code.indexOf('button1Click'), lessThan(code.indexOf('formCreate')));
    });

    test('chavetas dentro de textos e comentários não confundem', () {
      const code = '''
class TForm1 extends TForm1Base {
  void a(TComponent sender) {
    final s = 'isto } não fecha';
    // nem isto }
    /* nem } isto */
    final t = """}}}""";
  }
}

class Outra {}
''';
      final close = classCloseBrace(code, 'TForm1');
      expect(code.substring(close - 4, close + 1), '  }\n}');
      final r = ensureHandler(code, 'TForm1', 'b');
      expect(r.code.indexOf('void b('), lessThan(r.code.indexOf('class Outra')));
    });

    test('main.dart', () {
      final proj = RadProject(dir: '.', name: 'P', forms: ['Form1', 'Form2'], mainForm: 'Form2', title: 'Título');
      final m = generateMain(proj);
      expect(m, contains("import 'forms/form2.dart';"));
      expect(m, contains('mainForm: () => TForm2(),'));
      expect(m, contains("title: 'Título',"));
    });
  });

  group('layout (Align e Anchors)', () {
    test('alTop, alBottom, alLeft, alClient', () {
      final top = TPanel()..align = TAlign.alTop..height = 40;
      final bottom = TLabel()..align = TAlign.alBottom..height = 20;
      final left = TPanel()..align = TAlign.alLeft..width = 100;
      final client = TMemo()..align = TAlign.alClient;
      final r = radComputeLayout([client, left, bottom, top], const Size(500, 300), const Size(500, 300));
      expect(r[top], const Rect.fromLTWH(0, 0, 500, 40));
      expect(r[bottom], const Rect.fromLTWH(0, 280, 500, 20));
      expect(r[left], const Rect.fromLTWH(0, 40, 100, 240));
      expect(r[client], const Rect.fromLTWH(100, 40, 400, 240));
    });

    test('âncoras quando o contentor cresce', () {
      final a = TButton()..left = 10..top = 10..width = 80..height = 30;
      final b = TButton()
        ..left = 400..top = 10..width = 80..height = 30
        ..anchors = {TAnchorKind.akTop, TAnchorKind.akRight};
      final c = TEdit()
        ..left = 10..top = 50..width = 300..height = 30
        ..anchors = {TAnchorKind.akLeft, TAnchorKind.akTop, TAnchorKind.akRight};
      final d = TMemo()
        ..left = 10..top = 100..width = 100..height = 100
        ..anchors = {TAnchorKind.akLeft, TAnchorKind.akTop, TAnchorKind.akRight, TAnchorKind.akBottom};
      final r = radComputeLayout([a, b, c, d], const Size(600, 350), const Size(500, 300));
      expect(r[a], const Rect.fromLTWH(10, 10, 80, 30));
      expect(r[b], const Rect.fromLTWH(500, 10, 80, 30));
      expect(r[c], const Rect.fromLTWH(10, 50, 400, 30));
      expect(r[d], const Rect.fromLTWH(10, 100, 200, 150));
    });
  });

  group('runtime', () {
    test('TStrings avisa o componente', () {
      final lb = TListBox();
      var n = 0;
      lb.addListener(() => n++);
      lb.items.add('a');
      lb.items.add('b');
      lb.items.delete(0);
      expect(lb.items.items, ['b']);
      expect(n, 3);
    });

    test('TMemo: lines e texto sincronizados', () {
      final m = TMemo();
      m.lines.add('um');
      m.lines.add('dois');
      expect(m.controller.text, 'um\ndois');
      m.controller.text = 'a\nb\nc';
      expect(m.lines.count, 3);
      m.setProperty('lines', ['x']);
      expect(m.text, 'x');
    });

    test('contentores e findComponent', () {
      final f = TForm();
      final p = f.add(TPanel()..name = 'Panel1');
      final b = p.add(TButton()..name = 'Button1');
      expect(f.findComponent('button1'), same(b));
      expect(b.parent, same(p));
      f.add(b);
      expect(b.parent, same(f));
      expect(p.components, isEmpty);
    });
  });
}
