// As datas por extenso do runtime: formatDate e os atalhos, sem o pacote intl, com as quatro línguas
// (pt, en, es, fr). A língua por omissão é a da aplicação (Application.locale); em português os meses
// e os dias da semana ficam em minúsculas. O dateToStr de sempre não muda.
import 'package:dartrad_studio/core/help_reference.dart' show referenceMarkdown;
import 'package:dartrad_studio/core/insight.dart' show globals;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

void main() {
  const pt = Locale('pt');
  const en = Locale('en', 'US');
  const es = Locale('es');
  const fr = Locale('fr');
  final domingo = DateTime(2026, 11, 8); // um domingo
  final quarta = DateTime(2026, 12, 9);
  final quinta = DateTime(2026, 12, 10);

  group('formatDate: os padrões', () {
    test('por extenso, em minúsculas, em português', () {
      expect(formatDateTime(quinta, "d 'de' MMMM 'de' y", pt), '10 de dezembro de 2026');
      expect(formatDateTime(quinta, 'EEEE', pt), 'quinta-feira');
      expect(formatDateTime(domingo, "EEEE, d 'de' MMMM", pt), 'domingo, 8 de novembro');
    });

    test('os campos numéricos', () {
      final t = DateTime(2026, 3, 5, 7, 4, 9);
      expect(formatDateTime(t, 'd/M/y', pt), '5/3/2026');
      expect(formatDateTime(t, 'dd/MM/yy', pt), '05/03/26');
      expect(formatDateTime(t, 'H:mm:ss', pt), '7:04:09');
      expect(formatDateTime(t, 'HH:mm', pt), '07:04');
    });

    test('curto: mês e dia da semana', () {
      expect(formatDateTime(domingo, 'd MMM', pt), '8 nov');
      expect(formatDateTime(domingo, 'E', pt), 'dom');
      expect(formatDateTime(domingo, 'EEE', pt), 'dom');
      expect(formatDateTime(quarta, 'E', pt), 'qua');
    });

    test('texto entre plicas é literal, e duas plicas dão uma', () {
      expect(formatDateTime(quinta, "d 'de' MMMM", pt), '10 de dezembro');
      expect(formatDateTime(quinta, "'dia' d", pt), 'dia 10');
      expect(formatDateTime(quinta, "d ''MMM", pt), "10 'dez");
    });

    test("duas plicas dentro de um literal dão uma (it''s), e um literal por fechar vai até ao fim", () {
      expect(formatDateTime(quinta, "'it''s' d", en), "it's 10");
      expect(formatDateTime(quinta, "d 'abc", pt), '10 abc');
      expect(formatDateTime(quinta, "d '", pt), '10 ');
    });

    test('o que não é reconhecido sai tal e qual', () {
      expect(formatDateTime(quinta, 'd-Q-MMM', pt), '10-Q-dez');
      expect(formatDateTime(quinta, 'ddd', pt), 'ddd');
      expect(formatDateTime(quinta, '', pt), '');
      expect(formatDateTime(quinta, 'dd.MM.yyyy', pt), '10.12.2026');
    });

    test('29 de fevereiro', () {
      final bissexto = DateTime(2028, 2, 29); // uma terça-feira
      expect(formatDateTime(bissexto, "EEEE, d 'de' MMMM 'de' y", pt), 'terça-feira, 29 de fevereiro de 2028');
    });
  });

  group('formatDate: as quatro línguas', () {
    test('inglês', () {
      expect(formatDateTime(domingo, 'MMMM d, y', en), 'November 8, 2026');
      expect(formatDateTime(quarta, 'EEEE, MMMM d', en), 'Wednesday, December 9');
      expect(formatDateTime(domingo, 'E d MMM', en), 'Sun 8 Nov');
    });

    test('espanhol', () {
      expect(formatDateTime(quinta, "d 'de' MMMM 'de' y", es), '10 de diciembre de 2026');
      expect(formatDateTime(quarta, 'EEEE', es), 'miércoles');
      expect(formatDateTime(domingo, 'MMM', es), 'nov');
    });

    test('francês', () {
      expect(formatDateTime(quinta, 'd MMMM y', fr), '10 décembre 2026');
      expect(formatDateTime(quarta, 'EEEE', fr), 'mercredi');
      expect(formatDateTime(DateTime(2026, 8, 1), 'MMMM', fr), 'août');
    });

    test('uma língua sem tabela cai em inglês, e o país não conta', () {
      expect(formatDateTime(quinta, 'MMMM', const Locale('de')), 'December');
      expect(formatDateTime(quinta, 'MMMM', const Locale('pt', 'BR')), 'dezembro');
    });

    test('os doze meses e os sete dias existem nas quatro línguas', () {
      for (final l in [pt, en, es, fr]) {
        final meses = {for (var m = 1; m <= 12; m++) formatDateTime(DateTime(2026, m, 1), 'MMMM', l)};
        final curtos = {for (var m = 1; m <= 12; m++) formatDateTime(DateTime(2026, m, 1), 'MMM', l)};
        final dias = {for (var d = 1; d <= 7; d++) formatDateTime(DateTime(2026, 11, 1 + d), 'EEEE', l)};
        expect(meses, hasLength(12), reason: l.languageCode);
        expect(curtos, hasLength(12), reason: l.languageCode);
        expect(dias, hasLength(7), reason: l.languageCode);
        expect(meses.every((s) => s.isNotEmpty), isTrue);
      }
    });
  });

  group('os atalhos', () {
    test('TDateFormats.long', () {
      expect(formatDateTime(domingo, TDateFormats.long, pt), '8 de novembro de 2026');
      expect(formatDateTime(domingo, TDateFormats.long, en), 'November 8, 2026');
      expect(formatDateTime(domingo, TDateFormats.long, es), '8 de noviembre de 2026');
      expect(formatDateTime(domingo, TDateFormats.long, fr), '8 novembre 2026');
    });

    test('TDateFormats.weekday: a primeira letra maiúscula, como na app-piloto', () {
      expect(formatDateTime(quarta, TDateFormats.weekday, pt), 'Quarta-feira, 9 de dezembro');
      expect(formatDateTime(quarta, TDateFormats.weekday, en), 'Wednesday, December 9');
      expect(formatDateTime(quarta, TDateFormats.weekday, es), 'Miércoles, 9 de diciembre');
      expect(formatDateTime(quarta, TDateFormats.weekday, fr), 'Mercredi 9 décembre');
    });

    test('TDateFormats.short: dia e mês curto em maiúsculas', () {
      expect(formatDateTime(domingo, TDateFormats.short, pt), '8 NOV');
      expect(formatDateTime(DateTime(2026, 2, 3), TDateFormats.short, fr), '3 FÉVR.');
    });
  });

  group('a língua por omissão é a da aplicação', () {
    tearDown(() => Application.locale = null);

    testWidgets('sem língua na aplicação, português', (tester) async {
      Application.locale = null;
      expect(formatDateTime(quinta, 'MMMM'), 'dezembro');
      expect(formatDateTime(quinta, TDateFormats.long), '10 de dezembro de 2026');
    });

    testWidgets('com a língua da aplicação mudada', (tester) async {
      Application.locale = en;
      expect(formatDateTime(quinta, 'MMMM'), 'December');
      expect(formatDateTime(quinta, TDateFormats.long), 'December 10, 2026');
      Application.locale = fr;
      expect(formatDateTime(quinta), '10 décembre 2026'); // sem padrão: o longo da língua
    });

    testWidgets('a língua dada ganha à da aplicação', (tester) async {
      Application.locale = en;
      expect(formatDateTime(quinta, 'MMMM', pt), 'dezembro');
    });
  });

  test('o dateToStr de sempre não muda', () {
    expect(dateToStr(quinta), '10/12/2026');
    expect(dateToStr(DateTime(2026, 3, 5)), '05/03/2026');
  });

  group('a Ajuda e o Code Insight conhecem as rotinas novas', () {
    const novas = ['formatDateTime'];

    test('estão nos globals do Code Insight', () {
      final nomes = {for (final g in globals) g.name};
      for (final n in novas) {
        expect(nomes, contains(n));
      }
    });

    test('têm texto na página das rotinas, em português e em inglês', () {
      for (final lang in ['pt', 'en']) {
        final page = referenceMarkdown('rotinas', lang: lang)!;
        for (final n in novas) {
          expect(RegExp('\\| `$n[^`]*` \\| `[^`]+` \\| \\S').hasMatch(page), isTrue, reason: '$lang: $n');
        }
      }
    });
  });
}
