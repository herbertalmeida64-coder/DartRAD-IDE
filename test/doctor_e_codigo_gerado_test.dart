// Candidata 1.0.0+14, pormenores da 2.ª verificação na máquina limpa:
// - o Flutter doctor mostrava "versÆo": o Flutter lê o `ver` (página OEM, cp850) com a página ANSI,
//   e o "ã" chega ao IDE como "Æ". Repara-se só o texto da linha "Microsoft Windows […]";
// - em inglês, o código gerado de uma ação por completar dizia "// POR COMPLETAR": o gerador
//   escreve o comentário na língua do IDE.
import 'package:dartrad_studio/core/flow.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

final _portuguese = RegExp('[áàâãéêíóôõúçÁÀÂÃÉÊÍÓÔÕÚÇ]');

void main() {
  group('a linha da versão do Windows no doctor', () {
    test('repara o "versÆo" (cp850 lido como ANSI) e só dentro dos parêntesis retos', () {
      expect(repairWindowsVersionLine('[√] Windows Version (Microsoft Windows [versÆo 10.0.26300.1])'),
          '[√] Windows Version (Microsoft Windows [versão 10.0.26300.1])');
      expect(repairWindowsVersionLine('Microsoft Windows [Versi¢n 10.0.19045]'),
          'Microsoft Windows [Versión 10.0.19045]');
    });

    test('não mexe noutras linhas nem no Windows em inglês', () {
      const en = '[√] Windows Version (Microsoft Windows [Version 10.0.26300.1])';
      expect(repairWindowsVersionLine(en), en);
      const outra = 'Æ fora da linha da versão: [versÆo]';
      expect(repairWindowsVersionLine(outra), outra);
    });
  });

  group('o comentário de uma ação por completar, na língua do IDE', () {
    final form = CompModel(type: 'TForm', name: 'Form1');
    // Uma de cada problema que bloqueia o código, com ramos (os ramos também ficam em comentário).
    final flow = EventFlow([
      FlowStep('form', {}),
      FlowStep('set', {'comp': 'Fantasma', 'prop': 'Caption', 'value': 'x'}),
      FlowStep('validate', {'comp': 'Nada'}),
      FlowStep('dataset', {'comp': 'Tabela', 'op': 'post'}),
      FlowStep('if', {}),
      FlowStep('rest', {'comp': ''}, [FlowStep('message', {'text': 'ok'})], [FlowStep('form', {})]),
      FlowStep('proc', {}),
    ]);

    test('em português', () {
      final code = flowToDart(flow, form, lang: 'pt');
      expect(code, contains('// POR COMPLETAR: Abrir formulário: falta escolher o formulário.'));
    });

    test('em inglês, sem português nos comentários', () {
      final code = flowToDart(flow, form, lang: 'en');
      expect(code, contains('// TO BE COMPLETED: Open form: no form chosen.'));
      expect(code, isNot(contains('POR COMPLETAR')));
      final comentarios = code.split('\n').where((l) => l.trimLeft().startsWith('//'));
      for (final c in comentarios) {
        expect(_portuguese.hasMatch(c), isFalse, reason: c);
      }
    });

    test('sem lang, segue flowCodeLanguage (o IDE acerta-o ao mudar de língua)', () {
      addTearDown(() => flowCodeLanguage = 'pt');
      flowCodeLanguage = 'en';
      expect(flowToDart(flow, form), contains('// TO BE COMPLETED: '));
      flowCodeLanguage = 'pt';
      expect(flowToDart(flow, form), contains('// POR COMPLETAR: '));
    });
  });
}
