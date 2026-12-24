// A Ajuda diz que os tamanhos Material 3 dos grupos (círculo de 40, barra de 4, linha do separador de 16) só valem
// com a opção «Medidas fiéis ao Flutter» (decisão do Líder de 17/12: projetos existentes iguais).
import 'dart:io';

import 'package:dartrad_studio/core/help_reference.dart';
import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync().replaceAll('\r\n', '\n');

void main() {
  const pt = {
    'TActivityIndicator': 'Com Medidas fiéis ao Flutter e sem Width, Height nem Size, o círculo mede 40 px.',
    'TProgressBar': 'Com Medidas fiéis ao Flutter e sem Height, a barra linear mede 4 px.',
    'TItemList': 'com Medidas fiéis ao Flutter, isDivider centra uma linha de 1 px numa faixa de 16 px.',
  };
  const en = {
    'TActivityIndicator': 'With Flutter-faithful sizing and without Width, Height or Size, the circle measures 40 px.',
    'TProgressBar': 'With Flutter-faithful sizing and without Height, the linear bar is 4 px tall.',
    'TItemList': 'with Flutter-faithful sizing, isDivider centers a 1 px line in a 16 px strip.',
  };

  for (final id in pt.keys) {
    test('a Ajuda de $id diz que o tamanho M3 só vale com a opção (pt e en) e os ficheiros estão iguais ao gerado', () {
      expect(referenceMarkdown(id), contains(pt[id]!));
      expect(referenceMarkdown(id, lang: 'en'), contains(en[id]!));
      expect(_read('Docs/ajuda/referencia/$id.md'), referenceMarkdown(id));
      expect(_read('Docs/ajuda/en/referencia/$id.md'), referenceMarkdown(id, lang: 'en'));
    });
  }
}
