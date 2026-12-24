// lala-1-3-7: o LaLa pela ponte pode devolver o raciocínio no texto (qwen3: «…</think>resposta»). O IDE corta até ao
// ÚLTIMO «</think>», o extractJsonObject prefere o último objeto completo (o raciocínio cita chavetas) e uma resposta
// que só traz raciocínio dá uma mensagem clara em vez de «sem JSON».
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:flutter_test/flutter_test.dart';

const _json = '{"caption": "Entrar", "componentes": [{"tipo": "TButton", "nome": "BtnOk", "propriedades": {"Caption": "OK"}}]}';

void main() {
  group('stripThinking', () {
    test('corta até ao último </think>', () {
      expect(stripThinking('penso {assim}\n</think>\n$_json'), _json);
      expect(stripThinking('a</think>b</think>\n  resposta  '), 'resposta');
    });

    test('sem raciocínio fica igual a hoje', () {
      expect(stripThinking(_json), _json);
      expect(stripThinking('Olá! Cria o formulário em Ficheiro.'), 'Olá! Cria o formulário em Ficheiro.');
    });

    test('só raciocínio: <think> aberto sem fecho', () {
      expect(onlyThinking('<think>\nPreciso de um {formulário} com'), isTrue);
      expect(onlyThinking('<think>a</think>b'), isFalse);
      expect(onlyThinking(_json), isFalse);
    });
  });

  group('extractJsonObject prefere o último objeto completo', () {
    test('o raciocínio com chavetas não engana', () {
      const t = 'O esquema é {"componentes": []} e devo usar {nome}.\n</think>\n$_json';
      expect(extractJsonObject(t), _json);
      expect(extractJsonObject('antes {"x": 1} depois $_json'), _json);
    });

    test('um só objeto (com ou sem ```json) é o de sempre', () {
      expect(extractJsonObject('ok {"a": "}{", "b": {"c": 1}} fim'), '{"a": "}{", "b": {"c": 1}}');
      expect(extractJsonObject('```json\n$_json\n```'), _json);
    });

    test('o JSON cortado a seguir ao raciocínio é «incompleto», não o objeto citado no raciocínio', () {
      expect(() => extractJsonObject('uso {"x": 1} e depois {"caption": "A", "componentes": ['),
          throwsA(isA<FormSpecError>().having((e) => e.message, 'message', contains('incompleto'))));
    });
  });

  group('extractJsonObject com respostas degeneradas (disponibilidade)', () {
    // Um modelo local em ciclo pode devolver centenas de milhares de «{»: a leitura tem de ser linear.
    void dentroDoTempo(String nome, String texto, void Function() prova) {
      test(nome, () {
        final relogio = Stopwatch()..start();
        prova();
        expect(relogio.elapsedMilliseconds, lessThan(1000), reason: '${texto.length} caracteres');
      });
    }

    final abertas = '{' * 100000;
    dentroDoTempo('100 mil «{» sem fechar dão «incompleto» depressa', abertas, () {
      expect(() => extractJsonObject(abertas),
          throwsA(isA<FormSpecError>().having((e) => e.message, 'message', contains('incompleto'))));
    });

    final aninhadas = '{"a": ' * 50000;
    dentroDoTempo('50 mil objetos abertos e aninhados também', aninhadas, () {
      expect(() => extractJsonObject(aninhadas), throwsA(isA<FormSpecError>()));
    });

    final vazias = '{}' * 100000;
    dentroDoTempo('100 mil objetos vazios seguidos devolvem o último', vazias, () {
      expect(extractJsonObject(vazias), '{}');
    });

    final aberturaEJson = '{ ' * 50000 + _json;
    dentroDoTempo('«{» soltas antes de um formulário completo não o escondem', aberturaEJson, () {
      expect(extractJsonObject(aberturaEJson), _json);
    });
  });

  group('lalaFormAnswer', () {
    test('com raciocínio com chavetas devolve o formulário', () {
      final r = parseFormSpec(lalaFormAnswer('Vou usar {tipo: TButton}.\n</think>\n$_json'), formName: 'FormX');
      expect(r.root.find('BtnOk'), isNotNull);
    });

    test('só raciocínio (cortado no teto) dá uma mensagem clara', () {
      for (final t in ['<think>\nPreciso de {um} formulário e I think', 'Vou pensar no ecrã e I think']) {
        expect(
          () => lalaFormAnswer(t),
          throwsA(isA<FormSpecError>().having((e) => e.message, 'message', contains('raciocínio'))),
          reason: t,
        );
      }
    });

    test('uma resposta normal passa tal como está', () {
      expect(lalaFormAnswer(_json), _json);
      expect(lalaFormAnswer('```json\n$_json\n```'), '```json\n$_json\n```');
    });
  });
}
