// m5-ide-1-2-13, parte 1: contraste WCAG 2.2 (razão entre luminâncias relativas, com alfa composto sobre o fundo).
// Os 12 vetores vêm do parecer A3 (11/12/2026), conferidos à parte com precisão decimal.
import 'package:dartrad_studio/core/tema_contraste.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const vetores = <(String, int, int, int?, double, bool)>[
    ('Preto sobre branco', 0xFF000000, 0xFFFFFFFF, null, 21.0, true),
    ('Branco sobre preto', 0xFFFFFFFF, 0xFF000000, null, 21.0, true),
    ('Cor idêntica', 0xFF135724, 0xFF135724, null, 1.0, false),
    ('Cinza imediatamente abaixo de AA', 0xFF777777, 0xFFFFFFFF, null, 4.4780894536, false),
    ('Cinza imediatamente acima de AA', 0xFF767676, 0xFFFFFFFF, null, 4.5422249596, true),
    ('Frente totalmente transparente', 0x00887766, 0xFFFFFFFF, null, 1.0, false),
    ('Preto semitransparente', 0x80000000, 0xFFFFFFFF, null, 4.0041069566, false),
    ('Fundo transparente sobre branco', 0xFF767676, 0x00000000, 0xFFFFFFFF, 4.5422249596, true),
    ('Duas camadas translúcidas', 0x80123456, 0x80654321, 0xFFFFFFFF, 2.1845205908, false),
    ('Canais junto do limiar sRGB', 0xFF0A0B0C, 0xFFECEE55, null, 15.8782684987, true),
    ('Exemplo claro', 0xFFFFFFFF, 0xFF31543C, null, 8.5228243025, true),
    ('Exemplo escuro', 0xFF163721, 0xFFABD0AE, null, 7.7159064799, true),
  ];

  test('os 12 vetores de referência: a razão e o veredicto AA de texto normal (4,5:1, sem arredondar)', () {
    for (final (nome, frente, fundo, base, razao, passa) in vetores) {
      final r = contrastRatio(frente, fundo, base: base);
      expect(r, closeTo(razao, 1e-8), reason: nome);
      expect(r >= kContrastText, passa, reason: nome);
    }
  });

  test('o limiar compara o valor completo: 4,49999 falha, 4,5 passa; texto grande pede 3:1', () {
    expect(const ContrastReading(mode: 'Claro', pair: 'x', ratio: 4.49999).passes, isFalse);
    expect(const ContrastReading(mode: 'Claro', pair: 'x', ratio: 4.5).passes, isTrue);
    expect(const ContrastReading(mode: 'Claro', pair: 'x', ratio: 3.0, large: true).passes, isTrue);
  });

  test('um fundo translúcido sem base opaca é recusado; cores fora de 32 bits também', () {
    expect(() => contrastRatio(0xFF000000, 0x88FFFFFF), throwsArgumentError);
    expect(() => contrastRatio(0xFF000000, 0x88FFFFFF, base: 0x00FFFFFF), throwsArgumentError);
    expect(() => contrastRatio(-1, 0xFFFFFFFF), throwsRangeError);
    expect(() => contrastRatio(0xFFFFFFFF, 0x100000000), throwsRangeError);
  });

  test('o aviso diz o modo, o par e a razão em número (sem depender de ver cores)', () {
    const r = ContrastReading(mode: 'Escuro', pair: 'onPrimary sobre primary', ratio: 4.4780894536);
    expect(r.warning(), 'Escuro · onPrimary sobre primary · 4,47:1 · mínimo 4,5:1');
    expect(const ContrastReading(mode: 'Claro', pair: 'a', ratio: 7).warning(), isNull);
  });

  test('o número do aviso arredonda para baixo (4,499 não pode parecer 4,50) e segue a língua', () {
    const r = ContrastReading(mode: 'Dark', pair: 'onPrimary on primary', ratio: 4.499);
    expect(r.warning(), 'Dark · onPrimary on primary · 4,49:1 · mínimo 4,5:1');
    expect(r.warning(english: true), 'Dark · onPrimary on primary · 4.49:1 · minimum 4.5:1');
    expect(const ContrastReading(mode: 'Dark', pair: 'x', ratio: 2.9999, large: true).warning(english: true),
        'Dark · x · 2.99:1 · minimum 3:1');
  });
}
