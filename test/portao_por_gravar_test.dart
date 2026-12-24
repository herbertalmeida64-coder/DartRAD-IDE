// Os formulários que a gravação não chegou a escrever contam como não compilam, e uma exceção
// fora da conversão (a gravação, a cobertura com interior) fecha o portão mesmo sem linha de base
// (DECISÃO do Líder, 09/12: no cab6f41 o saveProject rebentou com o Infinity a meio do wonderous
// e os 65 formulários que ficaram por gravar contavam como «compilam»).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/banco_importacao.dart' as banco;
import '../tool/portao.dart';

Map<String, Object?> _screen(String unit, String form) => {'unidade': unit, 'form': form};

void main() {
  group('formsNotWritten', () {
    late Directory dest;
    setUp(() {
      dest = Directory.systemTemp.createTempSync('por_gravar_');
      Directory(p.join(dest.path, 'lib', 'forms')).createSync(recursive: true);
    });
    tearDown(() => dest.deleteSync(recursive: true));

    test('devolve as unidades sem o .dart em lib/forms, por ordem', () {
      File(p.join(dest.path, 'lib', 'forms', 'form_a.dart')).writeAsStringSync('');
      // (só o .g.dart não chega: a unidade do formulário é o .dart)
      File(p.join(dest.path, 'lib', 'forms', 'form_c.g.dart')).writeAsStringSync('');
      expect(banco.formsNotWritten(dest.path, ['form_c', 'form_a', 'form_b']), ['form_b', 'form_c']);
    });

    test('sem lib/forms, nenhum está gravado', () {
      Directory(p.join(dest.path, 'lib')).deleteSync(recursive: true);
      expect(banco.formsNotWritten(dest.path, ['form_a']), ['form_a']);
    });
  });

  group('existingFormsNote', () {
    late Directory src;
    setUp(() => src = Directory.systemTemp.createTempSync('origem_forms_'));
    tearDown(() => src.deleteSync(recursive: true));

    test('avisa quando a origem já traz .dart em lib/forms (esconderia um «por gravar»)', () {
      Directory(p.join(src.path, 'lib', 'forms')).createSync(recursive: true);
      File(p.join(src.path, 'lib', 'forms', 'form_a.dart')).writeAsStringSync('');
      File(p.join(src.path, 'lib', 'forms', 'form_b.dart')).writeAsStringSync('');
      final note = banco.existingFormsNote(src.path);
      expect(note, isNotNull);
      expect(note, contains('lib/forms'));
      expect(note, contains('2'));
    });

    test('sem lib/forms, ou sem .dart lá dentro, não avisa', () {
      expect(banco.existingFormsNote(src.path), isNull);
      Directory(p.join(src.path, 'lib', 'forms')).createSync(recursive: true);
      File(p.join(src.path, 'lib', 'forms', 'leia.md')).writeAsStringSync('');
      expect(banco.existingFormsNote(src.path), isNull);
    });
  });

  test('unsavedNote diz quantos e quais, até seis', () {
    final note = banco.unsavedNote([for (var i = 1; i <= 8; i++) 'form_$i']);
    expect(note, contains('8 formulários por gravar'));
    expect(note, contains('form_6'));
    expect(note, isNot(contains('form_7')));
    expect(note, contains('…'));
  });

  group('notCompilingForms', () {
    test('um ecrã sem formulário gravado não compila, mesmo sem erros', () {
      final r = <String, Object?>{
        'ecras': [_screen('form_a', 'FormA'), _screen('form_b', 'FormB'), _screen('form_c', 'FormC')],
        'diagnosticos': [
          {'sev': 'ERROR', 'ficheiro': 'lib/forms/form_c.g.dart'},
        ],
        'porGravar': ['form_b'],
      };
      expect(notCompilingForms(r), ['FormB', 'FormC']);
    });

    test('sem porGravar (resumos antigos) só contam os erros', () {
      final r = <String, Object?>{
        'ecras': [_screen('form_a', 'FormA')],
        'diagnosticos': const [],
      };
      expect(notCompilingForms(r), isEmpty);
    });
  });

  group('phaseFailures', () {
    test('formulários por gravar fecham o portão, com os nomes', () {
      final lines = phaseFailures('wonderous', {'porGravar': ['form_x', 'form_y']}, const {});
      expect(lines, hasLength(1));
      expect(lines.single, contains('wonderous'));
      expect(lines.single, contains('2 formulários por gravar'));
      expect(lines.single, contains('form_x'));
    });

    test('uma exceção fora da conversão fecha o portão; uma de um ficheiro não', () {
      final lines = phaseFailures('gallery', const {}, {
        'excecoes': [
          '(saveProject): Unsupported operation: Infinity',
          'lib/shared/af_image.dart: Stack Overflow',
        ],
      });
      expect(lines, hasLength(1));
      expect(lines.single, contains('(saveProject): Unsupported operation: Infinity'));
    });

    test('nada por gravar e sem exceções de fase: nada', () {
      expect(phaseFailures('io_flip', {'porGravar': <String>[]}, {'excecoes': <String>[]}), isEmpty);
    });
  });
}
