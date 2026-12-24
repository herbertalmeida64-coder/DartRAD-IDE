// m5-ide-1-3-62: ao largar o TSplitter, o TToolBar e o TStatusBar na paleta o Align já vem alLeft, alTop e
// alBottom (só nos componentes novos; os do projeto não mudam) e a Ajuda diz isso, em vez de mandar pô-lo à mão.
import 'dart:io';

import 'package:dartrad_studio/core/help_reference.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const alinhamento = {'TSplitter': 'alLeft', 'TToolBar': 'alTop', 'TStatusBar': 'alBottom'};

  for (final e in alinhamento.entries) {
    test('a Ajuda de ${e.key} diz que ao largar na paleta o Align é ${e.value} (pt e en)', () {
      final pt = referenceMarkdown(e.key)!;
      final en = referenceMarkdown(e.key, lang: 'en')!;
      expect(pt, contains('Ao largar na paleta o Align já vem ${e.value}.'));
      expect(en, contains('When dropped from the palette, Align is already ${e.value}.'));
      expect(pt, isNot(contains('Use Align ')), reason: 'já não se manda pôr o Align à mão');
      expect(en, isNot(contains('Use Align ')), reason: 'no longer tells the user to set Align by hand');
    });

    test('os ficheiros de ${e.key} em Docs estão iguais ao gerado', () {
      String read(String path) => File(path).readAsStringSync().replaceAll('\r\n', '\n');
      expect(read('Docs/ajuda/referencia/${e.key}.md'), referenceMarkdown(e.key));
      expect(read('Docs/ajuda/en/referencia/${e.key}.md'), referenceMarkdown(e.key, lang: 'en'));
    });
  }
}
