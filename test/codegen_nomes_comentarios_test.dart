// Os nomes e os comentários que o gerador escreve vêm de um .rform alheio: um nome que não é um
// identificador não entra no modelo nem no código, e um comentário nunca leva fim de linha nem "*/"
// (o MEDIUM da Segurança).
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flow.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:flutter_test/flutter_test.dart';

const _mau = 'x; evil(); int y';

Map<String, Object?> _json({String formName = 'Form1', String childName = 'Painel'}) => {
      'type': 'TForm',
      'name': formName,
      'props': <String, Object?>{},
      'children': [
        {'type': 'TPanel', 'name': childName, 'props': <String, Object?>{}, 'children': <Object?>[]},
      ],
    };

void main() {
  group('CompModel.fromJson exige nomes que sejam identificadores', () {
    test('o nome de um componente com código a mais dá FormatException', () {
      expect(() => CompModel.fromJson(_json(childName: _mau)), throwsFormatException);
    });

    test('o nome do formulário com código a mais dá FormatException', () {
      expect(() => CompModel.fromJson(_json(formName: _mau)), throwsFormatException);
    });

    test('um nome que não é texto também dá FormatException (não um TypeError)', () {
      final j = _json();
      (j['children']! as List<Object?>)[0] = {'type': 'TPanel', 'name': 5, 'props': {}, 'children': []};
      expect(() => CompModel.fromJson(j), throwsFormatException);
    });

    test('o decodeForm de um .rform com um nome assim falha com FormatException (o carregador já a trata)', () {
      final text = jsonEncode({'format': 'dartrad-form/1', 'form': _json(childName: _mau)});
      expect(() => decodeForm(text), throwsFormatException);
    });

    test('nomes legítimos passam, com acentos fora (só ASCII) e sublinhados', () {
      final m = CompModel.fromJson(_json(childName: 'painel_2'));
      expect(m.children.single.name, 'painel_2');
    });
  });

  group('o gerador só escreve nomes seguros', () {
    test('um modelo montado em memória com um nome assim não gera código', () {
      final form = newFormModel('Form1');
      form.children.add(CompModel(type: 'TPanel', name: _mau)..parent = form);
      expect(() => generateFormBase(form), throwsFormatException);
      final root = newFormModel(_mau);
      expect(() => generateFormBase(root), throwsFormatException);
      expect(() => componentConstructionCode(form), throwsFormatException);
    });

    test('um formulário com nomes bons gera como sempre', () {
      final form = newFormModel('Form1');
      form.children.add(CompModel(type: 'TPanel', name: 'Painel1')..parent = form);
      expect(generateFormBase(form), contains('painel1'));
    });
  });

  group('os comentários do fluxograma não saem do comentário', () {
    String gera(FlowStep s) {
      final form = newFormModel('Form1');
      return flowToDart(EventFlow([s]), form, lang: 'pt');
    }

    test('um componente com "a\nevil();" fica numa só linha de comentário', () {
      final code = gera(FlowStep('set', {'comp': 'a\nevil();', 'prop': 'Caption', 'value': 'x'}));
      expect(code, isNot(contains('\nevil();')));
      for (final l in code.split('\n').where((l) => l.trim().isNotEmpty)) {
        expect(l.trim(), startsWith('//'), reason: 'linha fora do comentário: "$l"');
      }
      expect(code, contains('evil();'), reason: 'o texto continua legível, dentro do comentário');
    });

    test('\r, \u2028 e */ também não passam, nos dois idiomas', () {
      for (final lang in ['pt', 'en']) {
        final form = newFormModel('Form1');
        final code = flowToDart(
            EventFlow([FlowStep('validate', {'comp': 'a\r\nb\u2028c */ d'})]), form,
            lang: lang);
        expect(code, isNot(contains('*/')), reason: lang);
        for (final l in code.split(RegExp(r'[\r\n\u2028\u2029]')).where((l) => l.trim().isNotEmpty)) {
          expect(l.trim(), startsWith('//'), reason: '$lang: "$l"');
        }
      }
    });

    test('uma ação desconhecida com quebra de linha no nome fica num comentário', () {
      final code = gera(FlowStep('zzz\nevil();', {}));
      for (final l in code.split('\n').where((l) => l.trim().isNotEmpty)) {
        expect(l.trim(), startsWith('//'), reason: '"$l"');
      }
    });
  });

  group('mais campos hostis do .rform e do .radproj', () {
    test('type em falta, name null, vazio ou com acento: FormatException (nunca um TypeError)', () {
      for (final mau in <Map<String, Object?>>[
        {'name': 'A', 'props': {}, 'children': []},
        {'type': 5, 'name': 'A'},
        {'type': 'TPanel; x()', 'name': 'A'},
        {'type': 'TPanel', 'name': null},
        {'type': 'TPanel', 'name': ''},
        {'type': 'TPanel', 'name': 'Página'},
      ]) {
        expect(() => CompModel.fromJson(mau), throwsFormatException, reason: '$mau');
      }
      expect(() => decodeForm('{"format":"dartrad-form/1"}'), throwsFormatException);
      expect(() => decodeForm('{"form":5}'), throwsFormatException);
    });

    test('o openProject dá RadError (com o caminho) a um .rform com nome mau, e nada fica por gravar', () async {
      final tmp = Directory.systemTemp.createTempSync('dartrad_nomes_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      Directory('${tmp.path}/lib/forms').createSync(recursive: true);
      File('${tmp.path}/P.radproj').writeAsStringSync(jsonEncode({
        'format': 'dartrad-project/1', 'name': 'P', 'title': 'P', 'mainForm': 'Form1', 'forms': ['Form1'],
        'runDevice': 'windows',
      }));
      File('${tmp.path}/lib/forms/form1.rform').writeAsStringSync(
          jsonEncode({'format': 'dartrad-form/1', 'form': _json(childName: _mau)}));
      await expectLater(
        ProjectIO(FlutterTool('flutter'), '// runtime').openProject('${tmp.path}/P.radproj'),
        throwsA(isA<RadError>().having((e) => e.message, 'message', contains('form1.rform'))),
      );
    });

    test('a chave de um fluxo com quebra de linha não sai do comentário do Fluxograma', () {
      final form = newFormModel('Form1');
      final b = CompModel(type: 'TButton', name: 'Botao')..parent = form;
      b.events['OnClick'] = 'ok';
      b.flows['x\nevil();'] = {'steps': <Object?>[]};
      b.events['x\nevil();'] = 'ok';
      form.children.add(b);
      final code = generateFormBase(form);
      for (final l in code.split(RegExp(r'[\r\n\u2028]'))) {
        expect(l.trim(), isNot(startsWith('evil')), reason: l);
      }
    });

    test('o startup do .radproj só entra no main.dart como ficheiro simples e identificador', () {
      for (final mau in ["a.dart'; evil(); import 'b.dart#f", 'a.dart#f(); evil', 'a\b.dart#f', 'a\nb.dart#f', 'a.dart#f\ng']) {
        final proj = RadProject(dir: '.', name: 'P', forms: ['Form1'], mainForm: 'Form1')..startup = mau;
        expect(proj.startupParts, isNull, reason: mau);
        expect(generateMain(proj), isNot(contains('evil')), reason: mau);
      }
      for (final mau in ['file://servidor/partilha/x.dart#f', 'a/../../x.dart#f', '../x.dart#f', 'a//b.dart#f',
        'http://x/y.dart#f', 'C:/x.dart#f', 'dart:io.dart#f', 'package:a/../b.dart#f']) {
        final proj = RadProject(dir: '.', name: 'P', forms: ['Form1'], mainForm: 'Form1')..startup = mau;
        expect(proj.startupParts, isNull, reason: mau);
      }
      for (final bom in ['package:app/arranque.dart#f', 'lib/a.b/arranque.dart#f', 'a..b.dart#f']) {
        final proj = RadProject(dir: '.', name: 'P', forms: ['Form1'], mainForm: 'Form1')..startup = bom;
        expect(proj.startupParts, isNotNull, reason: bom);
      }
      final bom = RadProject(dir: '.', name: 'P', forms: ['Form1'], mainForm: 'Form1')..startup = 'lib/arranque.dart#preparar';
      expect(bom.startupParts, ('lib/arranque.dart', 'preparar'));
    });

    test('\u0085, \r isolado e a ação desconhecida em inglês', () {
      final form = newFormModel('Form1');
      for (final lang in ['pt', 'en']) {
        final code = flowToDart(
            EventFlow([
              FlowStep('set', {'comp': 'a\u0085b\rc', 'prop': 'x'}),
              FlowStep('zzz\r*/ evil();', {}),
            ]),
            form,
            lang: lang);
        for (final l in code.split(RegExp(r'[\r\n\u0085\u2028\u2029]')).where((l) => l.trim().isNotEmpty)) {
          expect(l.trim(), startsWith('//'), reason: '$lang: "$l"');
        }
        expect(code, isNot(contains('*/')));
      }
    });
  });
}
