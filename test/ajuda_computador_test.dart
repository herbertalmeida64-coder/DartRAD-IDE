// m5-ide-1-3-57. O leitor deve encontrar os requisitos e poder fazer a primeira
// execução no Chrome sem receber depois uma instrução exclusiva do Windows. A Web abre no Chrome ou,
// sem ele, no Edge (m5-ide-1-4-36).
import 'dart:io';

import 'package:dartrad_studio/core/help_docs.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final lang in ['pt', 'en']) {
    final pt = lang == 'pt';
    final dir = pt ? 'Docs/ajuda' : 'Docs/ajuda/en';
    final help = HelpLibrary({
      for (final id in ['faq', '01-comecar']) id: File('$dir/$id.md').readAsStringSync(),
    }, lang: lang);

    test('a pergunta sobre o computador encontra os requisitos na FAQ ($lang)', () {
      final question = pt ? 'Que computador preciso?' : 'What computer do I need?';
      final faq = help.page('faq')!.markdown;
      expect(help.search(question).map((hit) => hit.page.id), contains('faq'));
      expect(faq, contains('**$question**'));
      final answer = faq.split('**$question**').last.trimLeft().split('\n\n').first;
      for (final part in ['Windows 10', '1809', 'x64', '8 GB', '1366 x 768', '16 GB', 'Visual Studio',
        'Build Tools', 'C++', 'Chrome', 'Edge', 'Android Studio']) {
        expect(answer, contains(part));
      }
    });

    test('o primeiro F9 permite escolher Web e não força o Windows ($lang)', () {
      final intro = help.page('01-comecar')!.markdown;
      final tip = pt
          ? 'Se estás a começar, escolhe o destino **Web** antes de carregar em F9: a app abre no Chrome (ou no Edge, se o Chrome não estiver instalado) e não precisas de instalar o Visual Studio nem o Android Studio.'
          : 'New to it? Pick the **Web** target before you press F9: the app opens in Chrome (or in Edge if Chrome is not installed) and you do not need to install Visual Studio or Android Studio.';
      expect(intro, contains(tip));
      expect(intro.indexOf(tip), lessThan(intro.indexOf('**F9**')));
      expect(intro, isNot(contains('flutter run -d windows')));
    });
  }
}
